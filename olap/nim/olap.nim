# v7 (docs/V7.md ; olap/SPEC.md) : le banc OLAP en Nim (compilé en C par clang). Les primitives qui dépendent du
# niveau sont dans un fichier inclus : portable.nim (aucune vectorisation explicite) ou special.nim (-d:special).
#
# Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
#   requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
#   sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
#              le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
import std/[algorithm, atomics, bitops, locks, macros, monotimes, os, posix, strutils, times]

const
  PBITS = 10                  # bits de partition
  VEC = 2048                  # lignes d'un vecteur
  CHUNK = 16384               # octets utiles d'un morceau de tampon de partition
  BLOCK = 65536               # lignes d'un bloc : un morceau
  STEP = 2048                 # lignes entre deux jalons du format ; VEC en est un multiple
  ENC_FOR = 0'u32             # encodage d'un bloc : autour du minimum,
  ENC_DICT = 1'u32            # dictionnaire,
  ENC_RLE = 2'u32             # plages ; 3 : deltas
  VK_DIM = 128                # VK : composantes d'un vecteur
  VK_K = 10                   # VK : voisins gardés
  VK_TILE = 64                # VK : vecteurs de base d'une tranche (32 Kio)
  NPART = 1 shl PBITS         # partitions des grandes tables
  MAXT = 64                   # fils au plus
  ARENA_BYTES = 32 shl 20     # octets d'un bloc d'arène
  HUGE_PAGE = 1 shl 21        # octets d'une page large
  AHEAD {.used.} = 16         # tuples d'avance pour le préchargement (niveau spécialisé)
  HK1 = 0x9E3779B97F4A7C15'u64
  HK2 = 0xC2B2AE3D27D4EB4F'u64

type
  Arr[T] = ptr UncheckedArray[T]

proc printf(fmt: cstring) {.importc, header: "<stdio.h>", varargs.}
proc c_memset(p: pointer, c: cint, n: csize_t) {.importc: "memset", header: "<string.h>".}
proc madvise(p: pointer, n: csize_t, advice: cint): cint {.importc, header: "<sys/mman.h>".}
proc c_memcmp(a, b: pointer, n: csize_t): cint {.importc: "memcmp", header: "<string.h>".}

template `+!`[T](p: ptr T, n: SomeInteger): ptr T = cast[ptr T](cast[uint](p) + uint(n) * uint(sizeof(T)))
template `+!`[T](p: Arr[T], n: SomeInteger): Arr[T] = cast[Arr[T]](cast[uint](p) + uint(n) * uint(sizeof(T)))
template at(p: pointer, n: SomeInteger): pointer = cast[pointer](cast[uint](p) + uint(n))

proc die(msg: string) =
  stderr.writeLine("olap : " & msg)
  quit(2)

# ------------------------------------------------------------------------------------------------ mémoire, arènes
# Toute la mémoire du programme (colonnes chargées, arènes, vecteurs de travail) vient du système par zones alignées
# sur 2 Mio et signalées comme pages larges.
proc hugeAlloc(n0: int): pointer =
  let n = (n0 + HUGE_PAGE - 1) and not (HUGE_PAGE - 1)
  if posix_memalign(addr result, csize_t(HUGE_PAGE), csize_t(n)) != 0: die("mémoire")
  discard madvise(result, csize_t(n), 14)  # MADV_HUGEPAGE

# Une arène par fil : allocation par déplacement d'un pointeur, remise à zéro du pointeur à chaque exécution ; la
# mémoire est gardée d'une répétition à l'autre.
type
  ArenaBlock = object  # 64 octets
    next: ptr ArenaBlock
    cap, used: int
    pad: array[40, uint8]
  Arena = object
    first, cur: ptr ArenaBlock

proc alloc(a: var Arena, n0: int): pointer =
  let n = (n0 + 63) and not 63
  while true:
    let b = a.cur
    if b != nil and b.used + n <= b.cap:
      result = at(b, sizeof(ArenaBlock) + b.used)
      b.used += n
      return
    if b != nil and b.next != nil and b.next.cap >= n:
      a.cur = b.next
      a.cur.used = 0
      continue
    let cap = max(n, ARENA_BYTES - sizeof(ArenaBlock))
    let nb = cast[ptr ArenaBlock](hugeAlloc(sizeof(ArenaBlock) + cap))
    nb.cap = cap
    nb.used = 0
    if b != nil:
      nb.next = b.next
      b.next = nb
    else:
      nb.next = nil
      a.first = nb
    a.cur = nb

template make(a: var Arena, T: typedesc, count: SomeInteger): Arr[T] = cast[Arr[T]](alloc(a, int(count) * sizeof(T)))

proc rewind(a: var Arena) =
  a.cur = a.first
  if a.cur != nil: a.cur.used = 0

# ------------------------------------------------------------------------------------------------ fils persistants
# Les fils sont créés une fois ; entre deux phases, ils attendent, bloqués, sur une condition. Le fil principal est
# le fil 0.
type TaskFn = proc (tid: int) {.nimcall, gcsafe.}

var
  NT: int
  poolLock: Lock
  poolWork, poolDone: Cond
  poolFn: TaskFn
  poolGen: uint64
  poolPending: int
  poolThreads: array[MAXT, Thread[int]]

proc worker(tid: int) {.thread.} =
  var seen = 0'u64
  while true:
    acquire(poolLock)
    while poolGen == seen: wait(poolWork, poolLock)
    seen = poolGen
    let fn = poolFn
    release(poolLock)
    fn(tid)
    acquire(poolLock)
    dec poolPending
    if poolPending == 0: signal(poolDone)
    release(poolLock)

proc poolStart() =
  initLock(poolLock)
  initCond(poolWork)
  initCond(poolDone)
  for i in 1 ..< NT: createThread(poolThreads[i], worker, i)

# Exécute fn sur tous les fils et attend la fin de tous.
proc run(fn: TaskFn) =
  if NT > 1:
    acquire(poolLock)
    poolFn = fn
    poolPending = NT - 1
    inc poolGen
    broadcast(poolWork)
    release(poolLock)
  fn(0)
  if NT > 1:
    acquire(poolLock)
    while poolPending != 0: wait(poolDone, poolLock)
    release(poolLock)

# Compteur de morceaux partagé : la seule opération atomique.
type Counter = object
  next: Atomic[uint64]
  n: uint64

proc start(c: var Counter, n: SomeInteger) =
  c.next.store(0)
  c.n = uint64(n)

proc take(c: var Counter): int {.inline.} =
  let i = c.next.fetchAdd(1, moRelaxed)
  if i < c.n: int(i) else: -1

# ------------------------------------------------------------------------------------------------ colonnes
type
  Entry = object  # une entrée du répertoire des blocs : 48 octets
    min, max: int64
    dataOff, auxOff: uint64
    width, count, enc, par: uint32
  Col = object
    base: Arr[uint8]
    size: int
    kind, vtype: uint32
    nrows, nblocks, auxCount: int
    dir: Arr[Entry]
    data: Arr[uint64]
    aux: Arr[uint8]

var dataDir: string

proc colOpen(table, name: string): Col =
  let path = dataDir & "/" & table & "/" & name & ".msc"
  let fd = open(cstring(path), O_RDONLY)
  if fd < 0: die("ouverture de " & path)
  var st: Stat
  discard fstat(fd, st)
  result.size = int(st.st_size)
  let base = cast[Arr[uint8]](hugeAlloc(result.size + 64))  # la colonne est lue en entier, en pages larges
  var off = 0
  while off < result.size:
    let r = pread(fd, addr base[off], result.size - off, Off(off))
    if r <= 0: die("lecture")
    off += r
  zeroMem(addr base[result.size], 64)
  discard close(fd)
  result.base = base
  if base[0] != uint8('M') or base[1] != uint8('S') or base[2] != uint8('C') or base[3] != uint8('2'): die("format")
  var h32: array[3, uint32]
  var h64: array[6, uint64]
  copyMem(addr h32, addr base[4], 12)
  copyMem(addr h64, addr base[16], 48)
  result.kind = h32[0]
  result.vtype = h32[1]
  if h32[2] != BLOCK: die("taille de bloc")
  result.nrows = int(h64[0])
  result.nblocks = int(h64[1])
  result.dir = cast[Arr[Entry]](addr base[h64[2]])
  result.data = cast[Arr[uint64]](addr base[h64[3]])
  result.aux = cast[Arr[uint8]](addr base[h64[4]])
  result.auxCount = int(h64[5])

template blockWords(c: Col, b: int): Arr[uint64] = c.data +! (c.dir[b].dataOff div 8)

# Octets d'une entrée de dictionnaire : ils suivent la table des positions.
proc dictEntry(c: Col, code: int, len: var int): Arr[uint8] =
  var pos: array[2, uint32]
  copyMem(addr pos, addr c.aux[4 * code], 8)
  len = int(pos[1] - pos[0])
  c.aux +! (4 * (c.auxCount + 1) + int(pos[0]))

# ------------------------------------------------------------------------------------------------ décodage
# Une routine par largeur, instance d'un générique sur une constante : un groupe de 64 valeurs occupe « largeur »
# mots ; les positions sont des constantes. Deux formes, comme la référence : quand la largeur divise 64, chaque
# valeur tient dans un mot ; sinon, deux mots voisins sont toujours combinés, et le groupe est déroulé par une macro.
macro unroll64(j: untyped, body: untyped): untyped =
  result = newStmtList()
  for i in 0 ..< 64:
    result.add newBlockStmt(newStmtList(newConstStmt(j, newLit(i)), body.copyNimTree))

proc unpackW[W: static int](inp {.noalias.}: Arr[uint64], outp {.noalias.}: Arr[int32], n, base: uint32) =
  # Les positions sont des indices à partir des deux pointeurs reçus : un pointeur refait par conversion en entier
  # perdrait la garantie de non-recouvrement, et la vectorisation avec elle.
  const mask = (1'u64 shl W) - 1
  var
    g = 0
    o = 0
  while g < int(n):
    when 64 mod W == 0:
      for j in 0 ..< 64:
        let bit = j * W
        outp[g + j] = cast[int32](uint32((inp[o + (bit shr 6)] shr (bit and 63)) and mask) + base)
    else:
      unroll64(j):
        const
          idx = (j * W) shr 6
          sh = (j * W) and 63
        let v = (inp[o + idx] shr sh) or ((inp[o + idx + 1] shl 1) shl (63 - sh))
        outp[g + j] = cast[int32](uint32(v and mask) + base)
    o += W
    g += 64

type UnpackFn = proc (inp: Arr[uint64], outp: Arr[int32], n, base: uint32) {.nimcall.}

macro makeUnpackTable(): untyped =
  # [UnpackFn(nil), UnpackFn(unpackW[1]), ..., UnpackFn(unpackW[32])]
  result = newNimNode(nnkBracket)
  result.add newCall(ident"UnpackFn", newNilLit())
  for w in 1 .. 32:
    result.add newCall(ident"UnpackFn", newNimNode(nnkBracketExpr).add(ident"unpackW", newLit(w)))

let unpackTab = makeUnpackTable()

# Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute base ; écrit des groupes entiers de 64.
proc unpackBitsPortable(inp: Arr[uint64], w, n, base: uint32, outp: Arr[int32]) {.inline, used.} =
  if w == 0:
    for i in 0 ..< int(n): outp[i] = cast[int32](base)
    return
  unpackTab[w](inp, outp, n, base)

# Les mêmes valeurs aux positions pos (rangs à partir du mot inp), dans l'ordre : outp[i] est celle de pos[i].
proc selBits(inp: Arr[uint64], w, base: uint32, pos {.noalias.}: Arr[int32], n: uint32,
             outp {.noalias.}: Arr[int32]) {.inline.} =
  if w == 0:
    for i in 0 ..< int(n): outp[i] = cast[int32](base)
    return
  let mask = (1'u64 shl w) - 1
  for i in 0 ..< int(n):
    let
      bit = uint64(pos[i]) * w
      idx = bit shr 6
      sh = bit and 63
      v = (inp[idx] shr sh) or ((inp[idx + 1] shl 1) shl (63 - sh))
    outp[i] = cast[int32](uint32(v and mask) + base)

# ------------------------------------------------------------------------------------------------ hachage
proc load64(p: pointer): uint64 {.inline.} =
  copyMem(addr result, p, 8)

proc hash64(k: uint64): uint64 {.inline.} =
  let x = k * HK1
  x xor (x shr 32)

template hashKey(k: SomeSignedInt): uint64 = hash64(cast[uint64](int64(k)))

# Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
proc hashBytes(p0: pointer, n0: uint32): uint64 {.inline.} =
  var
    p = p0
    n = n0
    h1 = HK1 xor n
    h2 = HK2
  while n >= 16:
    h1 = (rotateLeftBits(h1, 5) xor load64(p)) * HK1
    h2 = (rotateLeftBits(h2, 5) xor load64(at(p, 8))) * HK2
    p = at(p, 16)
    n -= 16
  if n >= 8:
    h1 = (rotateLeftBits(h1, 5) xor load64(p)) * HK1
    p = at(p, 8)
    n -= 8
  if n > 0:
    h2 = (rotateLeftBits(h2, 5) xor (load64(p) and ((1'u64 shl (8 * n)) - 1))) * HK2
  var h = (h1 xor rotateLeftBits(h2, 32)) * HK1
  h = h xor (h shr 32)
  if h == 0: 1'u64 else: h  # 0 marque une case vide

template partOf(h: uint64): int = int(h shr (64 - PBITS))

# ------------------------------------------------------------------------------------------------ table de hachage
# Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case ; doublement
# quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide.
type
  Cell = object
    key, val: int64
  Map = object
    cells: Arr[Cell]
    mask, count: uint64
    arena: ptr Arena

proc init(m: var Map, a: ptr Arena, cap: uint64) =
  m.arena = a
  m.mask = cap - 1
  m.count = 0
  m.cells = make(a[], Cell, cap)
  c_memset(m.cells, 0xFF, csize_t(cap) * csize_t(sizeof(Cell)))

proc pow2For(n: uint64): uint64 =  # capacité pour n clés : au moins le double, 16 au moins
  result = 16
  while result < 2 * n: result *= 2

# Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés.
proc pow2Start(n: uint64): uint64 = pow2For(n div 8)

proc findH(m: Map, key: int64, h: uint64): ptr Cell {.inline.} =  # h : hachage de la clé
  var i = h and m.mask
  while true:
    let c = addr m.cells[i]
    if c.key == key: return c
    if c.key == -1: return nil
    i = (i + 1) and m.mask

proc find(m: Map, key: int64): ptr Cell {.inline.} = findH(m, key, hashKey(key))

proc grow(m: var Map) =
  let old = m
  init(m, old.arena, 2 * (old.mask + 1))
  for j in 0'u64 .. old.mask:
    if old.cells[j].key != -1:
      var i = hashKey(old.cells[j].key) and m.mask
      while m.cells[i].key != -1: i = (i + 1) and m.mask
      m.cells[i] = old.cells[j]
  m.count = old.count

# Rend la case de la clé, créée avec la valeur 0 si elle manquait (fresh le dit).
proc upsert(m: var Map, key: int64, fresh: var bool): ptr Cell {.inline.} =
  if (m.count + 1) * 2 > m.mask + 1: grow(m)
  var i = hashKey(key) and m.mask
  while true:
    let c = addr m.cells[i]
    if c.key == key:
      fresh = false
      return c
    if c.key == -1:
      c.key = key
      c.val = 0
      inc m.count
      fresh = true
      return c
    i = (i + 1) and m.mask

proc upsert(m: var Map, key: int64): ptr Cell {.inline.} =
  var fresh: bool
  upsert(m, key, fresh)

# Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
# 64 bits. Un refus est sûr ; une acceptation se confirme dans la table.
type Bloom = object
  bits: Arr[uint64]
  mask: uint64

proc init(f: var Bloom, a: ptr Arena, nkeys: uint64) =
  var words = 64'u64
  while words * 4 < nkeys: words *= 2
  f.bits = make(a[], uint64, words)
  zeroMem(f.bits, int(words) * 8)
  f.mask = words - 1

template bloomBits(h: uint64): uint64 = (1'u64 shl (h and 63)) or (1'u64 shl ((h shr 6) and 63))

proc add(f: var Bloom, h: uint64) {.inline.} =
  f.bits[(h shr 12) and f.mask] = f.bits[(h shr 12) and f.mask] or bloomBits(h)

proc test(f: Bloom, h: uint64): bool {.inline.} =
  let m = bloomBits(h)
  (f.bits[(h shr 12) and f.mask] and m) == m

# Même table pour des clés faites d'un entier et d'une chaîne : la case garde le hachage, l'entier, la position et
# la longueur de la chaîne, et un compte. Hachage nul : case vide.
type
  SCell = object
    hash: uint64
    ikey: int64
    pos: uint64
    len, count: uint32
  SMap = object
    cells: Arr[SCell]
    mask, n: uint64
    arena: ptr Arena
    bytes: Arr[uint8]

proc init(m: var SMap, a: ptr Arena, cap: uint64, bytes: Arr[uint8]) =
  m.arena = a
  m.mask = cap - 1
  m.n = 0
  m.bytes = bytes
  m.cells = make(a[], SCell, cap)
  zeroMem(m.cells, int(cap) * sizeof(SCell))

proc grow(m: var SMap) =
  let old = m
  init(m, old.arena, 2 * (old.mask + 1), old.bytes)
  for j in 0'u64 .. old.mask:
    if old.cells[j].hash != 0:
      var i = old.cells[j].hash and m.mask
      while m.cells[i].hash != 0: i = (i + 1) and m.mask
      m.cells[i] = old.cells[j]
  m.n = old.n

proc add(m: var SMap, hash: uint64, ikey: int64, pos: uint64, len: uint32) {.inline.} =
  if (m.n + 1) * 2 > m.mask + 1: grow(m)
  var i = hash and m.mask
  while true:
    let c = addr m.cells[i]
    if c.hash == hash and c.ikey == ikey and c.len == len and
        c_memcmp(addr m.bytes[c.pos], addr m.bytes[pos], csize_t(len)) == 0:
      inc c.count
      return
    if c.hash == 0:
      c[] = SCell(hash: hash, ikey: ikey, pos: pos, len: len, count: 1)
      inc m.n
      return
    i = (i + 1) and m.mask

# ------------------------------------------------------------------------------------------------ deux niveaux
type
  Agg1 = object  # un groupe de T1
    qty, base, discPrice, charge, disc, count: int64
    pad: array[2, int64]
  PChunk = object  # en-tête d'un morceau de tampon de partition : 64 octets, suivis de CHUNK octets de tuples
    next: ptr PChunk
    used, pad: uint32
    fill: array[48, uint8]

when defined(special):
  include special
else:
  include portable

# ------------------------------------------------------------------------------------------------ encodages
# Dictionnaire : chaque code devient sa valeur.
proc dictMap(dict, outp: Arr[int32], n: uint32) {.inline.} =
  for i in 0 ..< int(n): outp[i] = dict[cast[uint32](outp[i])]

# Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon.
proc fillRuns(marks: Arr[uint32], val: Arr[int32], fin: Arr[uint32], start, n: uint32, outp: Arr[int32]) {.inline.} =
  let stop = start + n
  var
    r = marks[start div STEP]
    row = start
  while row < stop:
    let
      e = min(fin[r], stop)
      v = val[r]
    while row < e:
      outp[row - start] = v
      inc row
    inc r

# Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de STEP si le bloc est en plages ou en
# deltas). Hors plages, écrit des groupes entiers de 64 (de 16 au niveau spécialisé).
proc unpack(c: Col, b: int, start, n: uint32, outp: Arr[int32]) {.inline.} =
  let
    e = addr c.dir[b]
    w = e.width
  var inp = blockWords(c, b)
  case e.enc
  of ENC_FOR:
    unpackBits(inp +! (int(start div 64) * int(w)), w, n, cast[uint32](int32(e.min)), outp)
  of ENC_DICT:  # le dictionnaire, complété à un mot, puis les codes
    unpackBits(inp +! (int((e.par + 1) div 2) + int(start div 64) * int(w)), w, n, 0'u32, outp)
    dictMap(cast[Arr[int32]](inp), outp, n)
  of ENC_RLE:  # jalons, valeurs, fins
    let marks = cast[Arr[uint32]](inp)
    fillRuns(marks, cast[Arr[int32]](marks +! (BLOCK div STEP)), marks +! (BLOCK div STEP + int(e.par)), start, n, outp)
  else:  # deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts
    let
      first = cast[Arr[int32]](inp)
      dmin = cast[uint32](first[BLOCK div STEP])
    inp = inp +! ((BLOCK div STEP + 2) div 2)
    var o = 0'u32
    while o < n:  # vecteur par vecteur : chacun repart de son jalon
      let m = min(n - o, uint32(STEP))
      unpackBits(inp +! (int((start + o) div 64) * int(w)), w, m, dmin, outp +! o)
      prefixSum(outp +! o, m, first[(start + o) div STEP])
      o += STEP

# Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : outp[i] est celle de pos[i].
# Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp.
proc unpackSel(c: Col, b: int, pos {.noalias.}: Arr[int32], n: uint32, outp {.noalias.}: Arr[int32],
               tmp: Arr[int32]) {.inline.} =
  let
    e = addr c.dir[b]
    inp = blockWords(c, b)
  if e.enc == ENC_FOR:
    selBits(inp, e.width, cast[uint32](int32(e.min)), pos, n, outp)
  elif e.enc == ENC_DICT:
    selBits(inp +! int((e.par + 1) div 2), e.width, 0'u32, pos, n, outp)
    dictMap(cast[Arr[int32]](inp), outp, n)
  else:
    var cur = high(uint32)
    for i in 0 ..< int(n):
      let
        p = cast[uint32](pos[i])
        v = p div STEP
      if v != cur:
        cur = v
        unpack(c, b, v * STEP, min(e.count - v * STEP, uint32(STEP)), tmp)
      outp[i] = tmp[p mod STEP]

proc partsCount(p: var openArray[Parts], k: int): uint64 =
  for t in 0 ..< NT:
    var c = p[t].head[k]
    while c != nil:
      result += uint64(c.used div p[t].tsize)
      c = c.next

# Parcours des tuples (de type T) de la partition k dans les tampons de tous les fils : le corps voit le tuple (un
# pointeur) et la fin de son morceau, que le niveau spécialisé lit pour précharger les tuples à venir.
template partsEach(T: typedesc, t, e: untyped, parts: untyped, k: int, body: untyped) =
  for th in 0 ..< NT:
    var c = parts[th].head[k]
    while c != nil:
      var t = cast[ptr T](at(c, sizeof(PChunk)))
      let e {.used.} = cast[ptr T](at(c, sizeof(PChunk) + int(c.used)))
      while cast[uint](t) < cast[uint](e):
        body
        t = t +! 1
      c = c.next

# ------------------------------------------------------------------------------------------------ état des fils
type Scratch = object
  a, b, c, d, e, f, g, sel, sel2, sel3, pos, tmp: array[VEC + 16, int32]
  x, y: array[VEC + 16, int64]
  h: array[VEC + 16, uint64]
  len, rows: array[BLOCK + 64, int32]

var
  arena: array[MAXT, Arena]
  scratch: array[MAXT, ptr Scratch]
  parts, parts2: array[MAXT, Parts]

template p32(a: untyped): Arr[int32] = cast[Arr[int32]](addr a[0])
template p64(a: untyped): Arr[int64] = cast[Arr[int64]](addr a[0])

# Liste d'entiers de 64 bits dans une arène.
type List = object
  v: Arr[int64]
  n, cap: int
  a: ptr Arena

proc init(l: var List, a: ptr Arena) =
  l.v = nil
  l.n = 0
  l.cap = 0
  l.a = a

proc push(l: var List, x: int64) {.inline.} =
  if l.n == l.cap:
    let cap = if l.cap > 0: 2 * l.cap else: 1024
    let v = make(l.a[], int64, cap)
    if l.n > 0: copyMem(v, l.v, l.n * 8)
    l.v = v
    l.cap = cap
  l.v[l.n] = x
  inc l.n

# ------------------------------------------------------------------------------------------------ résultat
var
  res: Arr[char]
  resLen, resCap: int

proc outBytes(p: pointer, n: int) =
  if resLen + n > resCap:
    resCap = 2 * (resLen + n) + 4096
    res = cast[Arr[char]](realloc(res, resCap))
  if n > 0: copyMem(addr res[resLen], p, n)
  resLen += n

proc outStr(s: string) =
  if s.len > 0: outBytes(unsafeAddr s[0], s.len)

proc fnv1a(p: Arr[char], n: int): uint64 =
  result = 0xCBF29CE484222325'u64
  for i in 0 ..< n:
    result = (result xor uint64(uint8(p[i]))) * 0x100000001B3'u64

# ------------------------------------------------------------------------------------------------ dates
proc daysFromCivil(y0, m, d: int): int32 =  # jours depuis le 1er janvier 1970
  let
    y = if m <= 2: y0 - 1 else: y0
    era = (if y >= 0: y else: y - 399) div 400
    yoe = y - era * 400
    doy = (153 * (m + (if m > 2: -3 else: 9)) + 2) div 5 + d - 1
    doe = yoe * 365 + yoe div 4 - yoe div 100 + doy
  int32(era * 146097 + doe - 719468)

var yearStart: array[200, int32]  # premier jour de chaque année à partir de 1970

proc yearOf(days: int32): int64 {.inline.} =
  var y = int(days) div 366
  while yearStart[y + 1] <= days: inc y
  int64(1970 + y)

# ------------------------------------------------------------------------------------------------ sous-chaînes
# Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
# d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
# l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans
# une ligne, et une ligne compte une fois.
const
  ONES = 0x0101010101010101'u64
  HIGHS = 0x8080808080808080'u64

proc zeroBytes(x: uint64): uint64 {.inline.} =  # bit de poids fort de chaque octet nul de x, exactement
  (not (((x and not HIGHS) + not HIGHS) or x)) and HIGHS

proc searchBlock(buf: Arr[uint8], nbytes: uint64, len: Arr[int32], needle: cstring, m: uint64, rows: Arr[int32]): int =
  var
    r = 0
    k = 0
    rowEnd = if nbytes > 0: uint64(len[0]) else: 0'u64
    i = 0'u64
  let
    c0 = uint8(needle[0])
    c1 = uint8(needle[m - 1])
    first = ONES * c0
    last = ONES * c1
    stop = if nbytes >= m: nbytes - m + 1 else: 0'u64  # positions de départ possibles : [0, stop)
  while i < stop:
    var
      cand = 0'u64
      step = 8'u64
      shift = 3  # un bit candidat par octet du mot : rang du bit / 8
    when SEARCH_STEP > 0:
      # plusieurs positions d'un coup, un bit candidat par position ; la boucle ne s'arrête qu'à une candidate
      while i + SEARCH_STEP + m - 1 <= nbytes:
        cand = searchCandidates(addr buf[i], m, c0, c1)
        if cand != 0: break
        i += SEARCH_STEP
    if cand != 0:
      step = SEARCH_STEP
      shift = 0
    else:
      while i + 8 <= stop:  # boucle serrée sur les mots sans candidate
        cand = zeroBytes((load64(addr buf[i]) xor first) or (load64(addr buf[i + m - 1]) xor last))
        if cand != 0: break
        i += 8
      if cand == 0:  # fin du bloc : moins de 8 positions, octet par octet
        for j in i ..< stop:
          if buf[j] == c0 and buf[j + m - 1] == c1: cand = cand or (0x80'u64 shl (8 * (j - i)))
    var next = i + step
    while cand != 0:
      let pos = i + (uint64(countTrailingZeroBits(cand)) shr shift)
      cand = cand and (cand - 1)
      if c_memcmp(addr buf[pos + 1], unsafeAddr needle[1], csize_t(m - 2)) != 0: continue
      while rowEnd <= pos:
        inc r
        rowEnd += uint64(len[r])
      if pos + m <= rowEnd:  # la suite de la ligne est sautée
        rows[k] = int32(r)
        inc k
        next = rowEnd
        break
    i = next
  k

# Longueurs d'un bloc de chaînes (dans len) ; rend le nombre de ses octets.
proc blockLengths(c: Col, b: int, len: Arr[int32]): uint64 =
  let n = c.dir[b].count
  unpack(c, b, 0, n, len)
  for i in 0 ..< int(n): result += uint64(len[i])

# ------------------------------------------------------------------------------------------------ dix premiers
type
  Top = object
    count, len: uint32
    ikey: int64
    pos: uint64
  Top10 = object
    t: array[10, Top]
    n: int

var topBytes: Arr[uint8]

proc topBefore(a, b: Top): bool =  # ordre : compte décroissant, entier croissant, chaîne croissante
  if a.count != b.count: return a.count > b.count
  if a.ikey != b.ikey: return a.ikey < b.ikey
  let c = c_memcmp(addr topBytes[a.pos], addr topBytes[b.pos], csize_t(min(a.len, b.len)))
  if c != 0: c < 0 else: a.len < b.len

proc add(t: var Top10, x: Top) =
  if t.n == 10 and not topBefore(x, t.t[9]): return
  var i = 9
  if t.n < 10:
    i = t.n
    inc t.n
  while i > 0 and topBefore(x, t.t[i - 1]):
    t.t[i] = t.t[i - 1]
    dec i
  t.t[i] = x

# ================================================================================================ T1 (TPC-H Q1)
type T1 = object
  ship, rf, ls, qty, ext, disc, tax: Col
  ctr: Counter
  cut: int32
  agg: array[MAXT, array[6, Agg1]]

var t1: T1

proc t1Task(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let s = scratch[tid]
    var agg: array[6, Agg1]
    while true:
      let b = t1.ctr.take()
      if b < 0: break
      let e = addr t1.ship.dir[b]
      if e.min > t1.cut: continue  # bloc exclu par sa carte de zones
      let all = e.max <= t1.cut    # bloc retenu en entier : le filtre n'est pas évalué
      var st = 0'u32
      while st < e.count:
        let n = min(e.count - st, VEC)
        unpack(t1.rf, b, st, n, p32(s.a))
        unpack(t1.ls, b, st, n, p32(s.b))
        unpack(t1.qty, b, st, n, p32(s.c))
        unpack(t1.ext, b, st, n, p32(s.d))
        unpack(t1.disc, b, st, n, p32(s.e))
        unpack(t1.tax, b, st, n, p32(s.f))
        for i in 0 ..< int(n): s.x[i] = int64(s.d[i]) * int64(100 - s.e[i])
        for i in 0 ..< int(n): s.y[i] = s.x[i] * int64(100 + s.f[i])
        for i in 0 ..< int(n): s.g[i] = s.a[i] * 2 + s.b[i]
        var ship: Arr[int32] = nil
        if not all:
          unpack(t1.ship, b, st, n, p32(s.pos))
          ship = p32(s.pos)
        t1Aggregate(addr agg[0], p32(s.g), p32(s.c), p32(s.d), p32(s.e), p64(s.x), p64(s.y), ship, t1.cut, n, p32(s.sel))
        st += VEC
    t1.agg[tid] = agg

proc t1Open() =
  t1.ship = colOpen("lineitem", "l_shipdate")
  t1.rf = colOpen("lineitem", "l_returnflag")
  t1.ls = colOpen("lineitem", "l_linestatus")
  t1.qty = colOpen("lineitem", "l_quantity")
  t1.ext = colOpen("lineitem", "l_extendedprice")
  t1.disc = colOpen("lineitem", "l_discount")
  t1.tax = colOpen("lineitem", "l_tax")
  t1.cut = daysFromCivil(1998, 9, 2)

proc t1Run() =
  t1.ctr.start(t1.ship.nblocks)
  run(t1Task)
  for g in 0 ..< 6:
    var a: Agg1
    for t in 0 ..< NT:
      let x = addr t1.agg[t][g]
      a.qty += x.qty
      a.base += x.base
      a.discPrice += x.discPrice
      a.charge += x.charge
      a.disc += x.disc
      a.count += x.count
    if a.count == 0: continue
    var n1, n2: int
    let
      rf = dictEntry(t1.rf, g div 2, n1)
      ls = dictEntry(t1.ls, g mod 2, n2)
    outBytes(rf, n1)
    outStr("|")
    outBytes(ls, n2)
    outStr("|" & $a.qty & "|" & $a.base & "|" & $a.discPrice & "|" & $a.charge & "|" & $a.disc & "|" & $a.count & "\n")

# ================================================================================================ T6 (TPC-H Q6)
type T6 = object
  ship, disc, qty, ext: Col
  ctr: Counter
  lo, hi: int32
  sum: array[MAXT, array[8, int64]]

var t6: T6

proc t6Task(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let s = scratch[tid]
    var sum = 0'i64
    while true:
      let b = t6.ctr.take()
      if b < 0: break
      let e = addr t6.ship.dir[b]
      if e.max < t6.lo or e.min >= t6.hi: continue
      var st = 0'u32
      while st < e.count:
        let n = min(e.count - st, VEC)
        let st0 = st
        st += VEC
        unpack(t6.ship, b, st0, n, p32(s.a))
        let k = selBetween(p32(s.a), n, t6.lo, t6.hi - 1, st0, p32(s.pos))
        if k == 0: continue
        unpackSel(t6.disc, b, p32(s.pos), k, p32(s.b), p32(s.tmp))
        let k2 = keepBetween(p32(s.b), p32(s.pos), p32(s.b), k, 5, 7, p32(s.sel), p32(s.c))
        if k2 == 0: continue
        unpackSel(t6.qty, b, p32(s.sel), k2, p32(s.d), p32(s.tmp))
        let k3 = keepBetween(p32(s.d), p32(s.sel), p32(s.c), k2, low(int32), 2399, p32(s.sel2), p32(s.e))
        if k3 == 0: continue
        unpackSel(t6.ext, b, p32(s.sel2), k3, p32(s.f), p32(s.tmp))
        for i in 0 ..< int(k3): sum += int64(s.f[i]) * int64(s.e[i])
    t6.sum[tid][0] = sum

proc t6Open() =
  t6.ship = colOpen("lineitem", "l_shipdate")
  t6.disc = colOpen("lineitem", "l_discount")
  t6.qty = colOpen("lineitem", "l_quantity")
  t6.ext = colOpen("lineitem", "l_extendedprice")
  t6.lo = daysFromCivil(1994, 1, 1)
  t6.hi = daysFromCivil(1995, 1, 1)

proc t6Run() =
  t6.ctr.start(t6.ship.nblocks)
  run(t6Task)
  var sum = 0'i64
  for t in 0 ..< NT: sum += t6.sum[t][0]
  outStr($sum & "\n")

# ================================================================================================ T9 (TPC-H Q9)
# 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
# 2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
# 4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
# 5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
#    commandes ; agrégat par nation et année.
type
  T9Tuple = object
    okey, nation: int32
    amount: int64
  T9Order = object
    okey, date: int32
  T9 = object
    pPartkey, pName, psPartkey, psSuppkey, psCost, sSuppkey, sNationkey, nNationkey, nName, lPartkey, lSuppkey,
      lOrderkey, lQty, lExt, lDisc, oOrderkey, oOrderdate: Col
    ctr: Counter
    l1, l2: array[MAXT, List]  # listes des fils
    part, ps, supp: Map
    agg: array[MAXT, Map]
    fpart: Bloom

var t9: T9

proc t9PartTask(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let s = scratch[tid]
    init(t9.l1[tid], addr arena[tid])
    while true:
      let b = t9.ctr.take()
      if b < 0: break
      let nbytes = blockLengths(t9.pName, b, p32(s.len))
      let k = searchBlock(t9.pName.aux +! t9.pName.dir[b].auxOff, nbytes, p32(s.len), "green", 5, p32(s.rows))
      var i = 0
      while i < k:
        let n = min(k - i, VEC)
        unpackSel(t9.pPartkey, b, p32(s.rows) +! i, uint32(n), p32(s.a), p32(s.tmp))
        for j in 0 ..< n: push(t9.l1[tid], s.a[j])
        i += VEC

# Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans la table, derrière son filtre.
proc semi(f: Bloom, m: Map, key: Arr[int32], n, st: uint32, pos, outp: Arr[int32]): uint32 {.inline.} =
  var k = 0
  for i in 0 ..< int(n):
    let h = hashKey(key[i])
    if f.test(h) and m.findH(key[i], h) != nil:
      pos[k] = int32(st) + int32(i)
      outp[k] = key[i]
      inc k
  uint32(k)

proc t9PsTask(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let s = scratch[tid]
    init(t9.l1[tid], addr arena[tid])
    init(t9.l2[tid], addr arena[tid])
    while true:
      let b = t9.ctr.take()
      if b < 0: break
      let count = t9.psPartkey.dir[b].count
      var st = 0'u32
      while st < count:
        let n = min(count - st, VEC)
        let st0 = st
        st += VEC
        unpack(t9.psPartkey, b, st0, n, p32(s.a))
        let k = semi(t9.fpart, t9.part, p32(s.a), n, st0, p32(s.pos), p32(s.b))
        if k == 0: continue
        unpackSel(t9.psSuppkey, b, p32(s.pos), k, p32(s.c), p32(s.tmp))
        unpackSel(t9.psCost, b, p32(s.pos), k, p32(s.d), p32(s.tmp))
        for i in 0 ..< int(k):
          push(t9.l1[tid], (int64(s.b[i]) shl 32) or int64(s.c[i]))
          push(t9.l2[tid], s.d[i])

proc t9LineTask(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let s = scratch[tid]
    let p = addr parts[tid]
    init(p[], addr arena[tid], uint32(sizeof(T9Tuple)))
    while true:
      let b = t9.ctr.take()
      if b < 0: break
      let count = t9.lPartkey.dir[b].count
      var st = 0'u32
      while st < count:
        let n = min(count - st, VEC)
        let st0 = st
        st += VEC
        unpack(t9.lPartkey, b, st0, n, p32(s.a))
        let k = semi(t9.fpart, t9.part, p32(s.a), n, st0, p32(s.pos), p32(s.b))
        if k == 0: continue
        unpackSel(t9.lSuppkey, b, p32(s.pos), k, p32(s.c), p32(s.tmp))
        unpackSel(t9.lOrderkey, b, p32(s.pos), k, p32(s.d), p32(s.tmp))
        unpackSel(t9.lQty, b, p32(s.pos), k, p32(s.e), p32(s.tmp))
        unpackSel(t9.lExt, b, p32(s.pos), k, p32(s.f), p32(s.tmp))
        unpackSel(t9.lDisc, b, p32(s.pos), k, p32(s.g), p32(s.tmp))
        when SPECIAL:
          for i in 0 ..< int(k):  # les cases des deux tables sont préchargées pour tout le vecteur
            prefetch(addr t9.ps.cells[hashKey((int64(s.b[i]) shl 32) or int64(s.c[i])) and t9.ps.mask])
            prefetch(addr t9.supp.cells[hashKey(s.c[i]) and t9.supp.mask])
        for i in 0 ..< int(k):
          let
            cost = t9.ps.find((int64(s.b[i]) shl 32) or int64(s.c[i])).val
            nation = t9.supp.find(s.c[i]).val
            t = cast[ptr T9Tuple](push(p[], partOf(hashKey(s.d[i]))))
          t.okey = s.d[i]
          t.nation = int32(nation)
          t.amount = int64(s.f[i]) * int64(100 - s.g[i]) - cost * int64(s.e[i])
    close(p[])

proc t9OrdersTask(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let s = scratch[tid]
    let p = addr parts2[tid]
    init(p[], addr arena[tid], uint32(sizeof(T9Order)))
    while true:
      let b = t9.ctr.take()
      if b < 0: break
      let count = t9.oOrderkey.dir[b].count
      var st = 0'u32
      while st < count:
        let n = min(count - st, VEC)
        unpack(t9.oOrderkey, b, st, n, p32(s.a))
        unpack(t9.oOrderdate, b, st, n, p32(s.b))
        for i in 0 ..< int(n): s.h[i] = hashKey(s.a[i])
        for i in 0 ..< int(n):
          let t = cast[ptr T9Order](push(p[], partOf(s.h[i])))
          t.okey = s.a[i]
          t.date = s.b[i]
        st += VEC
    close(p[])

proc t9JoinTask(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let agg = addr t9.agg[tid]
    init(agg[], addr arena[tid], 1024)
    while true:
      let k = t9.ctr.take()
      if k < 0: break
      let n = partsCount(parts, k)
      if n == 0: continue
      let
        tu = make(arena[tid], T9Tuple, n)
        next = make(arena[tid], int32, n)
      var m: Map  # commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande
      init(m, addr arena[tid], pow2For(n))
      var i = 0
      partsEach(T9Tuple, t, e, parts, k):
        var fresh: bool
        let c = m.upsert(t.okey, fresh)
        tu[i] = t[]
        next[i] = if fresh: -1'i32 else: int32(c.val)
        c.val = i
        inc i
      partsEach(T9Order, o, e, parts2, k):
        when SPECIAL:
          if cast[uint](o +! AHEAD) < cast[uint](e):
            prefetch(addr m.cells[hashKey((o +! AHEAD).okey) and m.mask])
        let c = m.find(o.okey)
        if c != nil:
          let year = yearOf(o.date)
          var j = int32(c.val)
          while j >= 0:
            let a = agg[].upsert((int64(tu[j].nation) shl 16) or year)
            a.val += tu[j].amount
            j = next[j]

proc t9Open() =
  t9.pPartkey = colOpen("part", "p_partkey")
  t9.pName = colOpen("part", "p_name")
  t9.psPartkey = colOpen("partsupp", "ps_partkey")
  t9.psSuppkey = colOpen("partsupp", "ps_suppkey")
  t9.psCost = colOpen("partsupp", "ps_supplycost")
  t9.sSuppkey = colOpen("supplier", "s_suppkey")
  t9.sNationkey = colOpen("supplier", "s_nationkey")
  t9.nNationkey = colOpen("nation", "n_nationkey")
  t9.nName = colOpen("nation", "n_name")
  t9.lPartkey = colOpen("lineitem", "l_partkey")
  t9.lSuppkey = colOpen("lineitem", "l_suppkey")
  t9.lOrderkey = colOpen("lineitem", "l_orderkey")
  t9.lQty = colOpen("lineitem", "l_quantity")
  t9.lExt = colOpen("lineitem", "l_extendedprice")
  t9.lDisc = colOpen("lineitem", "l_discount")
  t9.oOrderkey = colOpen("orders", "o_orderkey")
  t9.oOrderdate = colOpen("orders", "o_orderdate")

type T9Row = object
  name: Arr[uint8]
  len: int
  year, sum: int64

proc t9Cmp(a, b: T9Row): int =  # nom de la nation, puis année décroissante
  let c = c_memcmp(a.name, b.name, csize_t(min(a.len, b.len)))
  if c != 0: return int(c)
  if a.len != b.len: return cmp(a.len, b.len)
  cmp(b.year, a.year)

proc t9Run() =
  let
    a0 = addr arena[0]
    s = scratch[0]
  t9.ctr.start(t9.pName.nblocks)
  run(t9PartTask)
  var n = 0
  for t in 0 ..< NT: n += t9.l1[t].n
  init(t9.part, a0, pow2For(uint64(n)))
  init(t9.fpart, a0, uint64(n))
  for t in 0 ..< NT:
    for i in 0 ..< t9.l1[t].n:
      discard t9.part.upsert(t9.l1[t].v[i])
      t9.fpart.add(hashKey(t9.l1[t].v[i]))
  t9.ctr.start(t9.psPartkey.nblocks)
  run(t9PsTask)
  n = 0
  for t in 0 ..< NT: n += t9.l1[t].n
  init(t9.ps, a0, pow2For(uint64(n)))
  for t in 0 ..< NT:
    for i in 0 ..< t9.l1[t].n: t9.ps.upsert(t9.l1[t].v[i]).val = t9.l2[t].v[i]
  init(t9.supp, a0, pow2For(uint64(t9.sSuppkey.nrows)))
  for b in 0 ..< t9.sSuppkey.nblocks:
    let count = t9.sSuppkey.dir[b].count
    var st = 0'u32
    while st < count:
      let m = min(count - st, VEC)
      unpack(t9.sSuppkey, b, st, m, p32(s.a))
      unpack(t9.sNationkey, b, st, m, p32(s.b))
      for i in 0 ..< int(m): t9.supp.upsert(s.a[i]).val = s.b[i]
      st += VEC
  t9.ctr.start(t9.lPartkey.nblocks)
  run(t9LineTask)
  t9.ctr.start(t9.oOrderkey.nblocks)
  run(t9OrdersTask)
  t9.ctr.start(NPART)
  run(t9JoinTask)
  # fusion ; nation -> nom ; tri par nom puis année décroissante
  var total: Map
  init(total, a0, 1024)
  for t in 0 ..< NT:
    for j in 0'u64 .. t9.agg[t].mask:
      if t9.agg[t].cells[j].key != -1:
        let c = total.upsert(t9.agg[t].cells[j].key)
        c.val += t9.agg[t].cells[j].val
  var nat: Map
  init(nat, a0, 64)
  unpack(t9.nNationkey, 0, 0, uint32(t9.nNationkey.nrows), p32(s.a))
  unpack(t9.nName, 0, 0, uint32(t9.nName.nrows), p32(s.b))
  for i in 0 ..< t9.nNationkey.nrows: nat.upsert(s.a[i]).val = s.b[i]
  var rows = make(a0[], T9Row, total.count + 1)
  var nr = 0
  for j in 0'u64 .. total.mask:
    if total.cells[j].key != -1:
      let r = addr rows[nr]
      inc nr
      r.name = dictEntry(t9.nName, int(nat.find(total.cells[j].key shr 16).val), r.len)
      r.year = total.cells[j].key and 0xFFFF
      r.sum = total.cells[j].val
  sort(toOpenArray(rows, 0, nr - 1), t9Cmp)
  for i in 0 ..< nr:
    outBytes(rows[i].name, rows[i].len)
    outStr("|" & $rows[i].year & "|" & $rows[i].sum & "\n")

# ================================================================================================ T18 (TPC-H Q18)
type
  KQ = object
    key, qty: int32
  T18Row = object
    okey, cust, date, price, sum: int64
    name: Arr[uint8]
    len: int
  T18 = object
    lOrderkey, lQty, oOrderkey, oCustkey, oOrderdate, oTotalprice, cCustkey, cName: Col
    ctr: Counter
    l1, l2, l3, l4: array[MAXT, List]
    big, cust: Map
    sums: array[MAXT, Map]
    fbig, fcust: Bloom

var t18: T18

proc t18ScatterTask(tid: int) {.nimcall, gcsafe.} =  # lineitem réparti par commande
  {.cast(gcsafe).}:
    let s = scratch[tid]
    let p = addr parts[tid]
    init(p[], addr arena[tid], uint32(sizeof(KQ)))
    while true:
      let b = t18.ctr.take()
      if b < 0: break
      let count = t18.lOrderkey.dir[b].count
      var st = 0'u32
      while st < count:
        let n = min(count - st, VEC)
        unpack(t18.lOrderkey, b, st, n, p32(s.a))
        unpack(t18.lQty, b, st, n, p32(s.b))
        for i in 0 ..< int(n): s.h[i] = hashKey(s.a[i])
        for i in 0 ..< int(n):
          let t = cast[ptr KQ](push(p[], partOf(s.h[i])))
          t.key = s.a[i]
          t.qty = s.b[i]
        st += VEC
    close(p[])

proc t18AggTask(tid: int) {.nimcall, gcsafe.} =  # une partition : somme par commande ; garde celles de plus de 300
  {.cast(gcsafe).}:
    init(t18.l1[tid], addr arena[tid])
    while true:
      let k = t18.ctr.take()
      if k < 0: break
      var m: Map
      init(m, addr arena[tid], pow2Start(partsCount(parts, k)))
      partsEach(KQ, t, e, parts, k):
        when SPECIAL:
          if cast[uint](t +! AHEAD) < cast[uint](e):
            prefetch(addr m.cells[hashKey((t +! AHEAD).key) and m.mask])
        let c = m.upsert(t.key)
        c.val += t.qty
      for j in 0'u64 .. m.mask:
        if m.cells[j].key != -1 and m.cells[j].val > 30000: push(t18.l1[tid], m.cells[j].key)

proc t18OrdersTask(tid: int) {.nimcall, gcsafe.} =  # commandes retenues : client, date, prix
  {.cast(gcsafe).}:
    let s = scratch[tid]
    init(t18.l1[tid], addr arena[tid])
    init(t18.l2[tid], addr arena[tid])
    init(t18.l3[tid], addr arena[tid])
    init(t18.l4[tid], addr arena[tid])
    while true:
      let b = t18.ctr.take()
      if b < 0: break
      let count = t18.oOrderkey.dir[b].count
      var st = 0'u32
      while st < count:
        let n = min(count - st, VEC)
        let st0 = st
        st += VEC
        unpack(t18.oOrderkey, b, st0, n, p32(s.a))
        let k = semi(t18.fbig, t18.big, p32(s.a), n, st0, p32(s.pos), p32(s.b))
        if k == 0: continue
        unpackSel(t18.oCustkey, b, p32(s.pos), k, p32(s.c), p32(s.tmp))
        unpackSel(t18.oOrderdate, b, p32(s.pos), k, p32(s.d), p32(s.tmp))
        unpackSel(t18.oTotalprice, b, p32(s.pos), k, p32(s.e), p32(s.tmp))
        for i in 0 ..< int(k):
          push(t18.l1[tid], s.b[i])
          push(t18.l2[tid], s.c[i])
          push(t18.l3[tid], s.d[i])
          push(t18.l4[tid], s.e[i])

proc t18CustTask(tid: int) {.nimcall, gcsafe.} =  # clients de ces commandes : position et longueur de leur nom
  {.cast(gcsafe).}:
    let s = scratch[tid]
    init(t18.l1[tid], addr arena[tid])
    init(t18.l2[tid], addr arena[tid])
    init(t18.l3[tid], addr arena[tid])
    while true:
      let b = t18.ctr.take()
      if b < 0: break
      let count = t18.cCustkey.dir[b].count
      var pos = t18.cName.dir[b].auxOff
      var st = 0'u32
      while st < count:
        let n = min(count - st, VEC)
        unpack(t18.cCustkey, b, st, n, p32(s.a))
        unpack(t18.cName, b, st, n, p32(s.b))
        for i in 0 ..< int(n):
          let h = hashKey(s.a[i])
          if t18.fcust.test(h) and t18.cust.findH(s.a[i], h) != nil:
            push(t18.l1[tid], s.a[i])
            push(t18.l2[tid], int64(pos))
            push(t18.l3[tid], s.b[i])
          pos += uint64(s.b[i])
        st += VEC

proc t18SumTask(tid: int) {.nimcall, gcsafe.} =  # lineitem des commandes retenues : somme des quantités
  {.cast(gcsafe).}:
    let s = scratch[tid]
    let m = addr t18.sums[tid]
    init(m[], addr arena[tid], 1024)
    while true:
      let b = t18.ctr.take()
      if b < 0: break
      let count = t18.lOrderkey.dir[b].count
      var st = 0'u32
      while st < count:
        let n = min(count - st, VEC)
        let st0 = st
        st += VEC
        unpack(t18.lOrderkey, b, st0, n, p32(s.a))
        let k = semi(t18.fbig, t18.big, p32(s.a), n, st0, p32(s.pos), p32(s.b))
        if k == 0: continue
        unpackSel(t18.lQty, b, p32(s.pos), k, p32(s.c), p32(s.tmp))
        for i in 0 ..< int(k):
          let c = m[].upsert(s.b[i])
          c.val += s.c[i]

proc t18Open() =
  t18.lOrderkey = colOpen("lineitem", "l_orderkey")
  t18.lQty = colOpen("lineitem", "l_quantity")
  t18.oOrderkey = colOpen("orders", "o_orderkey")
  t18.oCustkey = colOpen("orders", "o_custkey")
  t18.oOrderdate = colOpen("orders", "o_orderdate")
  t18.oTotalprice = colOpen("orders", "o_totalprice")
  t18.cCustkey = colOpen("customer", "c_custkey")
  t18.cName = colOpen("customer", "c_name")

proc t18Cmp(a, b: T18Row): int =  # prix décroissant, date, commande
  if a.price != b.price: return cmp(b.price, a.price)
  if a.date != b.date: return cmp(a.date, b.date)
  cmp(a.okey, b.okey)

proc t18Run() =
  let a0 = addr arena[0]
  # 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
  t18.ctr.start(t18.lOrderkey.nblocks)
  run(t18ScatterTask)
  t18.ctr.start(NPART)
  run(t18AggTask)
  var n = 0
  for t in 0 ..< NT: n += t18.l1[t].n
  init(t18.big, a0, pow2For(uint64(n)))
  init(t18.fbig, a0, uint64(n))
  for t in 0 ..< NT:
    for i in 0 ..< t18.l1[t].n:
      discard t18.big.upsert(t18.l1[t].v[i])
      t18.fbig.add(hashKey(t18.l1[t].v[i]))
  # 4. leurs lignes dans orders
  t18.ctr.start(t18.oOrderkey.nblocks)
  run(t18OrdersTask)
  var rows = make(a0[], T18Row, n + 1)
  var nr = 0
  init(t18.cust, a0, pow2For(uint64(n)))
  init(t18.fcust, a0, uint64(n))
  for t in 0 ..< NT:
    for i in 0 ..< t18.l1[t].n:
      rows[nr] = T18Row(okey: t18.l1[t].v[i], cust: t18.l2[t].v[i], date: t18.l3[t].v[i], price: t18.l4[t].v[i])
      inc nr
      discard t18.cust.upsert(t18.l2[t].v[i])
      t18.fcust.add(hashKey(t18.l2[t].v[i]))
  # 5. leurs clients ; 6. leurs lignes dans lineitem
  t18.ctr.start(t18.cCustkey.nblocks)
  run(t18CustTask)
  var name: Map  # client -> rang dans les listes des fils
  init(name, a0, pow2For(uint64(n)))
  var pos, len: List
  init(pos, a0)
  init(len, a0)
  for t in 0 ..< NT:
    for i in 0 ..< t18.l1[t].n:
      name.upsert(t18.l1[t].v[i]).val = pos.n
      push(pos, t18.l2[t].v[i])
      push(len, t18.l3[t].v[i])
  t18.ctr.start(t18.lOrderkey.nblocks)
  run(t18SumTask)
  for i in 0 ..< nr:
    for t in 0 ..< NT:
      let c = t18.sums[t].find(rows[i].okey)
      if c != nil: rows[i].sum += c.val
    let j = name.find(rows[i].cust).val
    rows[i].name = t18.cName.aux +! pos.v[j]
    rows[i].len = int(len.v[j])
  sort(toOpenArray(rows, 0, nr - 1), t18Cmp)
  for i in 0 ..< min(nr, 100):
    outBytes(rows[i].name, rows[i].len)
    outStr("|" & $rows[i].cust & "|" & $rows[i].okey & "|" & $rows[i].date & "|" & $rows[i].price & "|" &
           $rows[i].sum & "\n")

# ================================================================================================ TS (tri de orders)
# Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
# bits hauts, date sur les 16 bits bas), puis clé de commande.
const TS_RANKS = 10_000  # rangs par ligne du résultat
type
  TSTuple = object
    key, okey: int64
  TS = object
    price, date, okey: Col
    ctr: Counter
    pmax, total, nblocks: int
    shift: int                                 # partition : écart au prix maximal shr shift
    base: array[NPART, uint64]                 # rang de départ de chaque partition
    sum, lkey, lokey: array[MAXT, Arr[int64]]  # par fil et par bloc de rangs : somme, dernière ligne

var ts: TS

proc tsScatterTask(tid: int) {.nimcall, gcsafe.} =  # tuples répartis par plages de prix
  {.cast(gcsafe).}:
    let s = scratch[tid]
    let p = addr parts[tid]
    init(p[], addr arena[tid], uint32(sizeof(TSTuple)))
    while true:
      let b = ts.ctr.take()
      if b < 0: break
      let count = ts.price.dir[b].count
      var st = 0'u32
      while st < count:
        let n = min(count - st, VEC)
        unpack(ts.price, b, st, n, p32(s.a))
        unpack(ts.date, b, st, n, p32(s.b))
        unpack(ts.okey, b, st, n, p32(s.c))
        for i in 0 ..< int(n): s.x[i] = ts.pmax - s.a[i]
        for i in 0 ..< int(n):
          let t = cast[ptr TSTuple](push(p[], int(s.x[i] shr ts.shift)))
          t.key = (s.x[i] shl 16) or s.b[i]
          t.okey = s.c[i]
        st += VEC
    close(p[])

proc less(a, b: TSTuple): bool {.inline.} = a.key < b.key or (a.key == b.key and a.okey < b.okey)

# Tri d'une partition (SPEC 4.8), générique : la comparaison `less` du type est liée à l'instanciation.
proc quickSort[T](first: Arr[T], count: int) =
  mixin less
  var
    a = first
    n = count
  while n > 24:
    let (m, l) = (n div 2, n - 1)
    if less(a[m], a[0]): swap(a[0], a[m])
    if less(a[l], a[0]): swap(a[0], a[l])
    if less(a[l], a[m]): swap(a[m], a[l])
    let pivot = a[m]
    var (i, j) = (0, n - 1)
    while true:
      inc i
      while less(a[i], pivot): inc i
      dec j
      while less(pivot, a[j]): dec j
      if i >= j: break
      swap(a[i], a[j])
    let left = j + 1  # a[0 ..< left] <= pivot <= a[left ..< n]
    if left < n - left:
      quickSort(a, left)
      a = a +! left
      n -= left
    else:
      quickSort(a +! left, n - left)
      n = left
  for i in 1 ..< n:
    let x = a[i]
    var j = i
    while j > 0 and less(x, a[j - 1]):
      a[j] = a[j - 1]
      dec j
    a[j] = x

proc tsSortTask(tid: int) {.nimcall, gcsafe.} =  # une partition : recopiée, triée, puis parcourue avec ses rangs
  {.cast(gcsafe).}:
    let
      a = addr arena[tid]
      sum = make(a[], int64, ts.nblocks)
      lkey = make(a[], int64, ts.nblocks)
      lokey = make(a[], int64, ts.nblocks)
    ts.sum[tid] = sum
    ts.lkey[tid] = lkey
    ts.lokey[tid] = lokey
    for b in 0 ..< ts.nblocks:
      sum[b] = 0
      lokey[b] = -1
    while true:
      let k = ts.ctr.take()
      if k < 0: break
      let n = int(partsCount(parts, k))
      if n == 0: continue
      let tu = make(a[], TSTuple, n)
      var i = 0
      partsEach(TSTuple, t, e, parts, k):
        tu[i] = t[]
        inc i
      quickSort(tu, n)
      var r = int(ts.base[k])  # rang de la ligne qui précède la partition
      for i in 0 ..< n:
        inc r
        let b = (r - 1) div TS_RANKS
        sum[b] += r * (tu[i].okey mod 1000)
        if r mod TS_RANKS == 0 or r == ts.total:
          lkey[b] = tu[i].key
          lokey[b] = tu[i].okey

proc tsOpen() =
  ts.price = colOpen("orders", "o_totalprice")
  ts.date = colOpen("orders", "o_orderdate")
  ts.okey = colOpen("orders", "o_orderkey")
  var pmin = high(int)
  ts.pmax = low(int)
  for b in 0 ..< ts.price.nblocks:  # bornes du prix : cartes de zones
    pmin = min(pmin, int(ts.price.dir[b].min))
    ts.pmax = max(ts.pmax, int(ts.price.dir[b].max))
  ts.total = ts.price.nrows
  ts.nblocks = (ts.total + TS_RANKS - 1) div TS_RANKS
  ts.shift = 0
  while (ts.pmax - pmin) shr ts.shift >= NPART: inc ts.shift

proc tsRun() =
  ts.ctr.start(ts.price.nblocks)
  run(tsScatterTask)
  var rank = 0'u64
  for k in 0 ..< NPART:
    ts.base[k] = rank
    rank += partsCount(parts, k)
  ts.ctr.start(NPART)
  run(tsSortTask)
  for b in 0 ..< ts.nblocks:
    var (sum, key, okey) = (0'i64, 0'i64, -1'i64)
    for t in 0 ..< NT:
      sum += ts.sum[t][b]
      if ts.lokey[t][b] >= 0:
        key = ts.lkey[t][b]
        okey = ts.lokey[t][b]
    outStr($min((b + 1) * TS_RANKS, ts.total) & "|" & $okey & "|" & $(ts.pmax - (key shr 16)) & "|" & $(key and 0xFFFF) &
           "|" & $sum & "\n")

# ================================================================================================ C4
type C4 = object
  uid: Col
  ctr: Counter
  count: array[MAXT, array[8, uint64]]
  minus1: array[MAXT, array[16, int32]]

var c4: C4

proc c4ScatterTask(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let s = scratch[tid]
    let p = addr parts[tid]
    init(p[], addr arena[tid], 8)
    while true:
      let b = c4.ctr.take()
      if b < 0: break
      let count = c4.uid.dir[b].count
      let v = cast[Arr[int64]](blockWords(c4.uid, b))  # 64 bits : valeurs telles quelles
      var st = 0'u32
      while st < count:
        let n = min(count - st, VEC)
        for i in 0 ..< int(n): s.h[i] = hashKey(v[int(st) + i])
        for i in 0 ..< int(n): cast[ptr int64](push(p[], partOf(s.h[i])))[] = v[int(st) + i]
        st += VEC
    close(p[])

proc c4CountTask(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    var
      count = 0'u64
      minus1 = 0'i32
    while true:
      let k = c4.ctr.take()
      if k < 0: break
      var m: Map
      init(m, addr arena[tid], pow2Start(partsCount(parts, k)))
      partsEach(int64, t, e, parts, k):
        when SPECIAL:
          if cast[uint](t +! AHEAD) < cast[uint](e):
            prefetch(addr m.cells[hashKey((t +! AHEAD)[]) and m.mask])
        if t[] == -1: minus1 = 1  # la valeur qui marque les cases vides est comptée à part
        else: discard m.upsert(t[])
      count += m.count
    c4.count[tid][0] = count
    c4.minus1[tid][0] = minus1

proc c4Open() =
  c4.uid = colOpen("hits", "UserID")

proc c4Run() =
  c4.ctr.start(c4.uid.nblocks)
  run(c4ScatterTask)
  c4.ctr.start(NPART)
  run(c4CountTask)
  var
    count = 0'u64
    minus1 = 0'i32
  for t in 0 ..< NT:
    count += c4.count[t][0]
    minus1 = minus1 or c4.minus1[t][0]
  outStr($(count + uint64(minus1)) & "\n")

# ================================================================================================ agrégations par chaîne
# C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
# fil garde ses dix premiers groupes.
type
  STuple = object
    hash: uint64
    ikey: int64
    pos: uint64
    len, pad: uint32
  CS = object
    str, uid, counter, date, dch, refresh: Col
    ctr: Counter
    mode: int  # 12, 16, 33, 36
    lo, hi: int32
    top: array[MAXT, Top10]

var cs: CS

proc csScatterTask(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let s = scratch[tid]
    let p = addr parts[tid]
    init(p[], addr arena[tid], uint32(sizeof(STuple)))
    let bytes = cs.str.aux
    while true:
      let b = cs.ctr.take()
      if b < 0: break
      let count = cs.str.dir[b].count
      if cs.mode == 36:  # cartes de zones : compteur et date
        let
          ec = addr cs.counter.dir[b]
          ed = addr cs.date.dir[b]
        if ec.min > 62 or ec.max < 62 or ed.max < cs.lo or ed.min > cs.hi: continue
      let uid = if cs.mode == 16: cast[Arr[int64]](blockWords(cs.uid, b)) else: nil
      var pos = cs.str.dir[b].auxOff
      var st = 0'u32
      while st < count:
        let n = min(count - st, VEC)
        let st0 = int(st)
        st += VEC
        unpack(cs.str, b, uint32(st0), n, p32(s.a))  # longueurs
        for i in 0 ..< int(n):
          s.x[i] = int64(pos)
          pos += uint64(s.a[i])
        var k = 0'u32
        if cs.mode == 36:
          unpack(cs.counter, b, uint32(st0), n, p32(s.b))
          k = selBetween(p32(s.b), n, 62, 62, uint32(st0), p32(s.pos))
          if k == 0: continue
          unpackSel(cs.date, b, p32(s.pos), k, p32(s.c), p32(s.tmp))
          unpackSel(cs.dch, b, p32(s.pos), k, p32(s.d), p32(s.tmp))
          unpackSel(cs.refresh, b, p32(s.pos), k, p32(s.e), p32(s.tmp))
          var k2 = 0
          for i in 0 ..< int(k):
            let j = int(s.pos[i]) - st0
            s.sel[k2] = int32(j)
            k2 += int(s.c[i] >= cs.lo) and int(s.c[i] <= cs.hi) and int(s.d[i] == 0) and int(s.e[i] == 0) and
                  int(s.a[j] > 0)
          k = uint32(k2)
        elif cs.mode == 12:
          k = selBetween(p32(s.a), n, 1, high(int32), 0, p32(s.sel))
        else:
          for i in 0 ..< int(n): s.sel[i] = int32(i)
          k = n
        for j in 0 ..< int(k):
          let i = s.sel[j]
          s.h[j] = hashBytes(addr bytes[s.x[i]], uint32(s.a[i]))
        if uid != nil:
          for j in 0 ..< int(k):
            let h = hash64(s.h[j] xor (cast[uint64](uid[st0 + s.sel[j]]) * HK2))
            s.h[j] = if h == 0: 1'u64 else: h
        for j in 0 ..< int(k):
          let i = s.sel[j]
          let t = cast[ptr STuple](push(p[], partOf(s.h[j])))
          t.hash = s.h[j]
          t.ikey = if uid != nil: uid[st0 + i] else: 0
          t.pos = uint64(s.x[i])
          t.len = uint32(s.a[i])
    close(p[])

proc csAggTask(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let top = addr cs.top[tid]
    top.n = 0
    while true:
      let k = cs.ctr.take()
      if k < 0: break
      var m: SMap
      init(m, addr arena[tid], pow2Start(partsCount(parts, k)), cs.str.aux)
      partsEach(STuple, t, e, parts, k):
        when SPECIAL:
          if cast[uint](t +! AHEAD) < cast[uint](e):
            # à AHEAD tuples : la case et les octets du tuple ; à mi-distance : les octets de la case
            prefetch(addr m.cells[(t +! AHEAD).hash and m.mask])
            prefetch(addr m.bytes[(t +! AHEAD).pos])
            let c = addr m.cells[(t +! (AHEAD div 2)).hash and m.mask]
            if c.hash == (t +! (AHEAD div 2)).hash: prefetch(addr m.bytes[c.pos])
        m.add(t.hash, t.ikey, t.pos, t.len)
      for j in 0'u64 .. m.mask:
        if m.cells[j].hash != 0:
          top[].add(Top(count: m.cells[j].count, len: m.cells[j].len, ikey: m.cells[j].ikey, pos: m.cells[j].pos))

proc csOpen(mode: int) =
  cs.mode = mode
  cs.str = colOpen("hits", if mode == 12 or mode == 16: "SearchPhrase" else: "URL")
  if mode == 16: cs.uid = colOpen("hits", "UserID")
  if mode == 36:
    cs.counter = colOpen("hits", "CounterID")
    cs.date = colOpen("hits", "EventDate")
    cs.dch = colOpen("hits", "DontCountHits")
    cs.refresh = colOpen("hits", "IsRefresh")
    cs.lo = daysFromCivil(2013, 7, 1)
    cs.hi = daysFromCivil(2013, 7, 31)

proc csRun() =
  cs.ctr.start(cs.str.nblocks)
  run(csScatterTask)
  topBytes = cs.str.aux
  cs.ctr.start(NPART)
  run(csAggTask)
  var all: Top10
  for t in 0 ..< NT:
    for i in 0 ..< cs.top[t].n: all.add(cs.top[t].t[i])
  for i in 0 ..< all.n:
    if cs.mode == 16: outStr($all.t[i].ikey & "|")
    outBytes(addr cs.str.aux[all.t[i].pos], int(all.t[i].len))
    outStr("|" & $all.t[i].count & "\n")

# ================================================================================================ C20
type C20 = object
  url: Col
  ctr: Counter
  count: array[MAXT, array[8, uint64]]

var c20: C20

proc c20Task(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let s = scratch[tid]
    var count = 0'u64
    while true:
      let b = c20.ctr.take()
      if b < 0: break
      let nbytes = blockLengths(c20.url, b, p32(s.len))
      count += uint64(searchBlock(c20.url.aux +! c20.url.dir[b].auxOff, nbytes, p32(s.len), "google", 6, p32(s.rows)))
    c20.count[tid][0] = count

proc c20Open() =
  c20.url = colOpen("hits", "URL")

proc c20Run() =
  c20.ctr.start(c20.url.nblocks)
  run(c20Task)
  var count = 0'u64
  for t in 0 ..< NT: count += c20.count[t][0]
  outStr($count & "\n")

# ================================================================================================ VK
# Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
# de la base. Morceaux de VEC vecteurs de base, par tranches de VK_TILE vecteurs : les normes de la tranche, puis la
# tranche, transposée une fois (SPEC, 4.9), et les distances de chaque requête à ses vecteurs : norme de la requête +
# norme du vecteur - 2 x produit. Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par
# (distance, identifiant).
type
  Near = object
    d: float32
    id: int32
  VK = object
    base, query: Col
    bv, qv, qn: Arr[float32]
    nq: int
    best: Arr[Near]
    ctr: Counter

var vk: VK

# Le couple (d, id) précède-t-il x ? x est reçu par adresse : reçu par valeur, ses deux champs sont lus d'un seul mot
# de 64 bits puis séparés, ce qui coûte un passage par les registres entiers à chaque comparaison.
proc nearBefore(d: float32, id: int32, x: ptr Near): bool {.inline.} = d < x.d or (d == x.d and id < x.id)

proc nearInsert(b: Arr[Near], d: float32, id: int32) {.inline.} =
  var j = VK_K - 1
  while j > 0 and nearBefore(d, id, addr b[j - 1]):
    b[j] = b[j - 1]
    dec j
  b[j].d = d
  b[j].id = id

proc nearClear(b: Arr[Near], n: int) =
  for i in 0 ..< n: b[i] = Near(d: float32(Inf), id: high(int32))

# Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id, devant ses dix
# meilleurs. Si toutes dépassent celle du dixième, rien à faire ; sinon elles sont présentées dans l'ordre des
# identifiants, comme si les vecteurs étaient venus un par un.
proc vkOffer(dist {.noalias.}: Arr[float32], n: int, id: int32, b {.noalias.}: Arr[Near]) {.inline.} =
  when SPECIAL:
    var m = vkMask(dist, b[VK_K - 1].d)
    if n < 64: m = m and ((1'u64 shl n) - 1)
    while m != 0:
      let i = countTrailingZeroBits(m)
      if nearBefore(dist[i], id + int32(i), addr b[VK_K - 1]): nearInsert(b, dist[i], id + int32(i))
      m = m and (m - 1)
  else:
    if vkReach(dist, b[VK_K - 1].d) == 0: return
    for i in 0 ..< n:
      if nearBefore(dist[i], id + int32(i), addr b[VK_K - 1]): nearInsert(b, dist[i], id + int32(i))

proc vkTask(tid: int) {.nimcall, gcsafe.} =
  {.cast(gcsafe).}:
    let
      best = vk.best +! (tid * vk.nq * VK_K)
      norm = arena[tid].make(float32, VK_TILE)
      tr = arena[tid].make(float32, VK_DIM * VK_TILE)  # la tranche transposée : 32 Kio
      dist = arena[tid].make(float32, VK_FRONT * VK_TILE)
    nearClear(best, vk.nq * VK_K)
    while true:
      let m = vk.ctr.take()
      if m < 0: break
      let
        row = m * VEC
        n = min(vk.base.nrows - row, VEC)
      for t in countup(0, n - 1, VK_TILE):  # tranche de vecteurs qui tient dans le cache de premier niveau
        let
          cnt = min(n - t, VK_TILE)
          id = int32(row + t)
          v = vk.bv +! ((row + t) * VK_DIM)
        # les normes de la tranche juste avant sa transposition, qui la trouve dans le cache de premier niveau ; une
        # tranche incomplète est complétée par des normes nulles
        for i in 0 ..< VK_TILE:
          norm[i] = (if i < cnt: dot(v +! (i * VK_DIM), v +! (i * VK_DIM)) else: 0'f32)
        vkTranspose(v, cnt, tr)
        var q = 0
        while q + VK_FRONT <= vk.nq:
          vkFront(tr, vk.qv +! (q * VK_DIM), norm, vk.qn +! q, dist)
          for z in 0 ..< VK_FRONT: vkOffer(dist +! (z * VK_TILE), cnt, id, best +! ((q + z) * VK_K))
          q += VK_FRONT
        while q < vk.nq:
          vkOne(tr, vk.qv +! (q * VK_DIM), norm, vk.qn +! q, dist)
          vkOffer(dist, cnt, id, best +! (q * VK_K))
          inc q

proc vkOpen() =
  vk.base = colOpen("base", "vec")
  vk.query = colOpen("query", "vec")
  if vk.base.kind != 3 or vk.query.kind != 3 or vk.base.auxCount != VK_DIM or vk.query.auxCount != VK_DIM:
    die("vecteurs")
  vk.bv = cast[Arr[float32]](vk.base.data)
  vk.qv = cast[Arr[float32]](vk.query.data)
  vk.nq = vk.query.nrows
  vk.qn = cast[Arr[float32]](hugeAlloc(vk.nq * sizeof(float32)))
  vk.best = cast[Arr[Near]](hugeAlloc(NT * vk.nq * VK_K * sizeof(Near)))

proc vkRun() =
  for q in 0 ..< vk.nq: vk.qn[q] = dot(vk.qv +! (q * VK_DIM), vk.qv +! (q * VK_DIM))
  vk.ctr.start((vk.base.nrows + VEC - 1) div VEC)
  run(vkTask)
  for q in 0 ..< vk.nq:  # fusion des dix meilleurs de chaque fil
    var top: array[VK_K, Near]
    let t10 = cast[Arr[Near]](addr top[0])
    nearClear(t10, VK_K)
    for t in 0 ..< NT:
      let b = vk.best +! ((t * vk.nq + q) * VK_K)
      for j in 0 ..< VK_K:
        if nearBefore(b[j].d, b[j].id, addr top[VK_K - 1]): nearInsert(t10, b[j].d, b[j].id)
    for j in 0 ..< VK_K:
      if top[j].id != high(int32):
        outStr($q & "|" & $(j + 1) & "|" & $top[j].id & "|" & $int64(top[j].d) & "\n")

# ================================================================================================ principal
proc main() =
  if paramCount() < 4: die("usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]")
  let
    q = paramStr(1)
    reps = parseInt(paramStr(3))
    print = paramCount() > 4 and paramStr(5) == "--print"
  NT = parseInt(paramStr(2))
  dataDir = paramStr(4)
  if NT < 1 or NT > MAXT: die("nombre de fils")
  for y in 0 ..< 200: yearStart[y] = daysFromCivil(1970 + y, 1, 1)
  levelInit()
  for t in 0 ..< NT: scratch[t] = cast[ptr Scratch](hugeAlloc(sizeof(Scratch)))
  var runq: proc () {.nimcall.}
  case q
  of "t1": t1Open(); runq = t1Run
  of "t6": t6Open(); runq = t6Run
  of "t9": t9Open(); runq = t9Run
  of "t18": t18Open(); runq = t18Run
  of "ts": tsOpen(); runq = tsRun
  of "c4": c4Open(); runq = c4Run
  of "c12": csOpen(12); runq = csRun
  of "c16": csOpen(16); runq = csRun
  of "c33": csOpen(33); runq = csRun
  of "c36": csOpen(36); runq = csRun
  of "c20": c20Open(); runq = c20Run
  of "vk": vkOpen(); runq = vkRun
  else: die("requête inconnue")
  poolStart()
  for r in 0 ..< reps:
    for t in 0 ..< NT: rewind(arena[t])
    resLen = 0
    let t0 = getMonoTime()
    runq()
    let dt = float((getMonoTime() - t0).inNanoseconds) * 1e-9
    printf("RESULT;%s;%s;%d;%d;%.6f;%016llx\n", cstring(q), cstring(LEVEL), cint(NT), cint(r), cdouble(dt),
           culonglong(fnv1a(res, resLen)))
    if print and r == reps - 1 and resLen > 0: discard stdout.writeBuffer(res, resLen)
    flushFile(stdout)

main()
