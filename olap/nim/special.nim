# v7 : niveau spécialisé des primitives du banc OLAP en Nim (olap/SPEC.md, 7), inclus par olap.nim sous -d:special à
# la place de portable.nim. Même plan, mêmes structures, mêmes fonctions de hachage ; AVX-512 (F, BW, DQ, VL, VBMI).
#
#   0. décodage : seize valeurs à la fois, par permutation d'octets et décalages variables ;
#   1. sélection : comparaison de 16 valeurs et compression des positions retenues ;
#   2. agrégation de T1 : sommes masquées par groupe, huit lignes à la fois ;
#   3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois ;
#   4. répartition : un tampon de 64 octets par partition, vidé par une écriture non temporelle ;
#   5. préchargement des cases et des octets à venir (dans olap.nim, sous SPECIAL) ;
#   6. VK : produit scalaire à seize voies dans un registre, multiplication et addition fusionnées (les normes) ;
#      tranche transposée dans les registres, quatre requêtes de front, candidates par le masque d'une comparaison ;
#   7. somme préfixe des deltas : seize valeurs à la fois, par additions du registre décalé.
#
# Le langage n'a pas de types vectoriels : il passe par le compilateur C, dont il importe les types et les
# intrinsèques (<immintrin.h>) un par un. Les masques sont des entiers.
const
  LEVEL = "s"
  SPECIAL = true
  SEARCH_STEP = 64'u64

type
  M512 {.importc: "__m512i", header: "<immintrin.h>".} = object
  M256 {.importc: "__m256i", header: "<immintrin.h>".} = object
  M512F {.importc: "__m512", header: "<immintrin.h>".} = object
  M512D {.importc: "__m512d", header: "<immintrin.h>".} = object

{.push header: "<immintrin.h>".}
proc set1x32(a: int32): M512 {.importc: "_mm512_set1_epi32".}
proc set1x64(a: int64): M512 {.importc: "_mm512_set1_epi64".}
proc set1x8(a: int8): M512 {.importc: "_mm512_set1_epi8".}
proc set1y32(a: int32): M256 {.importc: "_mm256_set1_epi32".}
proc zero512(): M512 {.importc: "_mm512_setzero_si512".}
proc loadu512(p: pointer): M512 {.importc: "_mm512_loadu_si512".}
proc storeu512(p: pointer, a: M512) {.importc: "_mm512_storeu_si512".}
proc loadu256(p: ptr M256): M256 {.importc: "_mm256_loadu_si256".}
proc storeu256(p: ptr M256, a: M256) {.importc: "_mm256_storeu_si256".}
proc maskzLoadu8(m: uint64, p: pointer): M512 {.importc: "_mm512_maskz_loadu_epi8".}
proc maskzLoadu32(m: uint16, p: pointer): M512 {.importc: "_mm512_maskz_loadu_epi32".}
proc permuteBytes(idx, a: M512): M512 {.importc: "_mm512_permutexvar_epi8".}
proc srlv32(a, count: M512): M512 {.importc: "_mm512_srlv_epi32".}
proc srlv64(a, count: M512): M512 {.importc: "_mm512_srlv_epi64".}
proc and512(a, b: M512): M512 {.importc: "_mm512_and_si512".}
proc add32(a, b: M512): M512 {.importc: "_mm512_add_epi32".}
proc add32y(a, b: M256): M256 {.importc: "_mm256_add_epi32".}
proc narrow(a: M512): M256 {.importc: "_mm512_cvtepi64_epi32".}
proc widen(a: M256): M512 {.importc: "_mm512_cvtepi32_epi64".}
proc low256(a: M512): M256 {.importc: "_mm512_castsi512_si256".}
proc maskGe32(live: uint16, a, b: M512): uint16 {.importc: "_mm512_mask_cmpge_epi32_mask".}
proc cmpLe32(a, b: M512): uint16 {.importc: "_mm512_cmple_epi32_mask".}
proc cmpLe32y(a, b: M256): uint8 {.importc: "_mm256_cmple_epi32_mask".}
proc maskEq32y(live: uint8, a, b: M256): uint8 {.importc: "_mm256_mask_cmpeq_epi32_mask".}
proc cmpEq8(a, b: M512): uint64 {.importc: "_mm512_cmpeq_epi8_mask".}
proc compressStore32(p: pointer, m: uint16, a: M512) {.importc: "_mm512_mask_compressstoreu_epi32".}
proc maskAdd64(src: M512, m: uint8, a, b: M512): M512 {.importc: "_mm512_mask_add_epi64".}
proc reduceAdd64(a: M512): int64 {.importc: "_mm512_reduce_add_epi64".}
proc stream512(p: pointer, a: M512) {.importc: "_mm512_stream_si512".}
proc sfence() {.importc: "_mm_sfence".}
proc alignr32(a, b: M512, n: cint): M512 {.importc: "_mm512_alignr_epi32".}
proc permute32(idx, a: M512): M512 {.importc: "_mm512_permutexvar_epi32".}
proc zeroF(): M512F {.importc: "_mm512_setzero_ps".}
proc loaduF(p: pointer): M512F {.importc: "_mm512_loadu_ps".}
proc fmadd(a, b, c: M512F): M512F {.importc: "_mm512_fmadd_ps".}
proc reduceAddF(a: M512F): float32 {.importc: "_mm512_reduce_add_ps".}
proc set1F(a: float32): M512F {.importc: "_mm512_set1_ps".}
proc loadF(p: pointer): M512F {.importc: "_mm512_load_ps".}
proc storeF(p: pointer, a: M512F) {.importc: "_mm512_store_ps".}
proc addF(a, b: M512F): M512F {.importc: "_mm512_add_ps".}
proc fnmadd(a, b, c: M512F): M512F {.importc: "_mm512_fnmadd_ps".}
proc cmpLeF(a, b: M512F): uint16 {.importc: "_mm512_cmple_ps_mask".}
proc unpackLoF(a, b: M512F): M512F {.importc: "_mm512_unpacklo_ps".}
proc unpackHiF(a, b: M512F): M512F {.importc: "_mm512_unpackhi_ps".}
proc unpackLoD(a, b: M512D): M512D {.importc: "_mm512_unpacklo_pd".}
proc unpackHiD(a, b: M512D): M512D {.importc: "_mm512_unpackhi_pd".}
proc asD(a: M512F): M512D {.importc: "_mm512_castps_pd".}
proc asF(a: M512D): M512F {.importc: "_mm512_castpd_ps".}
proc shuffleQuarters(a, b: M512F, imm: cint): M512F {.importc: "_mm512_shuffle_f32x4".}
{.pop.}
proc builtinPrefetch(p: pointer) {.importc: "__builtin_prefetch", nodecl.}

template prefetch(p: pointer) = builtinPrefetch(p)

# ------------------------------------------------------------------------------------------------ 0. décodage
# Seize valeurs à la fois (largeur de 25 bits au plus) : elles occupent 2 x largeur octets ; une permutation
# d'octets (vpermb) amène dans chaque voie de 32 bits les 4 octets où commence sa valeur, un décalage variable la
# cale, un masque la borne. Au-delà de 25 bits : huit valeurs à la fois dans des voies de 64 bits.
type UnpackEntry = object
  idx: array[64, uint8]
  sh32: array[16, uint32]
  sh64: array[8, uint64]

var unpackTable: array[33, UnpackEntry]

proc levelInit() =
  for w in 1'u32 .. 32'u32:
    if w <= 25:
      for j in 0'u32 ..< 16'u32:
        for k in 0'u32 ..< 4'u32: unpackTable[w].idx[4 * j + k] = uint8((j * w shr 3) + k)
        unpackTable[w].sh32[j] = j * w and 7
    else:
      for j in 0'u32 ..< 8'u32:
        for k in 0'u32 ..< 8'u32: unpackTable[w].idx[8 * j + k] = uint8((j * w shr 3) + k)
        unpackTable[w].sh64[j] = uint64(j * w and 7)

# Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute min ; écrit des groupes entiers de 16.
proc unpackBitsSpecial(inp: Arr[uint64], w, n, min: uint32, outp: Arr[int32]) {.inline.} =
  let base = set1x32(cast[int32](min))
  if w == 0:
    for i in countup(0, int(n) - 1, 16): storeu512(addr outp[i], base)
    return
  var p = cast[uint](inp)
  let idx = loadu512(addr unpackTable[w].idx)
  if w <= 25:
    let
      sh = loadu512(addr unpackTable[w].sh32)
      mask = set1x32(cast[int32]((1'u32 shl w) - 1))
      need = (1'u64 shl (2 * w + 4)) - 1  # octets lus : pas au-delà de ce que le format garantit
    for i in countup(0, int(n) - 1, 16):
      let x = permuteBytes(idx, maskzLoadu8(need, cast[pointer](p)))
      storeu512(addr outp[i], add32(and512(srlv32(x, sh), mask), base))
      p += uint(2 * w)
  else:
    let
      sh = loadu512(addr unpackTable[w].sh64)
      mask = set1x64(cast[int64]((1'u64 shl w) - 1))
      need = (1'u64 shl (w + 8)) - 1
    for i in countup(0, int(n) - 1, 8):
      let x = permuteBytes(idx, maskzLoadu8(need, cast[pointer](p)))
      storeu256(cast[ptr M256](addr outp[i]), add32y(narrow(and512(srlv64(x, sh), mask)), low256(base)))
      p += uint(w)

template unpackBits(inp: Arr[uint64], w, n, base: uint32, outp: Arr[int32]) =
  unpackBitsSpecial(inp, w, n, base, outp)

# ------------------------------------------------------------------------------------------------ 7. somme préfixe
# Deltas : outp porte les écarts d'un vecteur ; il reçoit ses valeurs, la première étant celle du jalon. Seize valeurs
# à la fois : quatre additions du registre décalé de 1, 2, 4 puis 8 voies, plus la dernière valeur du registre
# d'avant. Écrit des groupes entiers de 16.
proc prefixSum(outp: Arr[int32], n: uint32, first: int32) {.inline.} =
  outp[0] = first
  let
    zero = zero512()
    last = set1x32(15)
  var carry = zero
  for i in countup(0, int(n) - 1, 16):
    var x = loadu512(addr outp[i])
    x = add32(x, alignr32(x, zero, 15))
    x = add32(x, alignr32(x, zero, 14))
    x = add32(x, alignr32(x, zero, 12))
    x = add32(x, alignr32(x, zero, 8))
    x = add32(x, carry)
    storeu512(addr outp[i], x)
    carry = permute32(last, x)

# ------------------------------------------------------------------------------------------------ 6. VK
proc dot(a, b: Arr[float32]): float32 {.inline.} =
  var s = zeroF()
  for k in countup(0, VK_DIM - 1, 16): s = fmadd(loaduF(addr a[k]), loaduF(addr b[k]), s)
  reduceAddF(s)

# Tranche transposée (SPEC, 4.9) : t porte les 64 vecteurs d'une tranche composante par composante, quatre registres
# par ligne. Seize vecteurs sur seize composantes se transposent dans les registres : voies entrelacées par paires,
# puis par quatre, puis quarts de registre échangés.
const VK_FRONT = 4  # requêtes menées de front devant une tranche

proc transpose16(r: var array[16, M512F]) {.inline.} =
  var t, u: array[16, M512F]
  for i in countup(0, 14, 2):
    t[i] = unpackLoF(r[i], r[i + 1])
    t[i + 1] = unpackHiF(r[i], r[i + 1])
  for i in countup(0, 12, 4):
    u[i] = asF(unpackLoD(asD(t[i]), asD(t[i + 2])))
    u[i + 1] = asF(unpackHiD(asD(t[i]), asD(t[i + 2])))
    u[i + 2] = asF(unpackLoD(asD(t[i + 1]), asD(t[i + 3])))
    u[i + 3] = asF(unpackHiD(asD(t[i + 1]), asD(t[i + 3])))
  for e in 0 ..< 4:
    let
      abLo = shuffleQuarters(u[e], u[4 + e], 0x88)
      abHi = shuffleQuarters(u[e], u[4 + e], 0xDD)
      cdLo = shuffleQuarters(u[8 + e], u[12 + e], 0x88)
      cdHi = shuffleQuarters(u[8 + e], u[12 + e], 0xDD)
    r[e] = shuffleQuarters(abLo, cdLo, 0x88)
    r[4 + e] = shuffleQuarters(abHi, cdHi, 0x88)
    r[8 + e] = shuffleQuarters(abLo, cdLo, 0xDD)
    r[12 + e] = shuffleQuarters(abHi, cdHi, 0xDD)

proc vkTranspose(v: Arr[float32], n: int, t: Arr[float32]) {.inline.} =
  if n < VK_TILE:  # tranche incomplète, la dernière d'une table : copie, complétée par des zéros
    for k in 0 ..< VK_DIM:
      for j in 0 ..< VK_TILE: t[k * VK_TILE + j] = (if j < n: v[j * VK_DIM + k] else: 0'f32)
    return
  for jb in countup(0, VK_TILE - 1, 16):
    for kb in countup(0, VK_DIM - 1, 16):
      var r: array[16, M512F]
      for i in 0 ..< 16: r[i] = loaduF(addr v[(jb + i) * VK_DIM + kb])
      transpose16(r)
      for d in 0 ..< 16: storeF(addr t[(kb + d) * VK_TILE + jb], r[d])

# Distances d'une requête, puis de quatre menées de front, aux 64 vecteurs de la tranche. Chaque composante d'une
# requête, diffusée dans un registre, multiplie une ligne de t ; quatre registres d'accumulateurs par requête sont ses
# 64 produits scalaires, sans réduction. À quatre requêtes, chaque ligne, lue une fois, sert les quatre.
proc vkOne(t, q, norm, qn, dist: Arr[float32]) {.inline.} =
  var s: array[4, M512F]
  for i in 0 ..< 4: s[i] = zeroF()
  for k in 0 ..< VK_DIM:
    let x = set1F(q[k])
    for i in 0 ..< 4: s[i] = fmadd(x, loadF(addr t[k * VK_TILE + 16 * i]), s[i])
  let
    two = set1F(2'f32)
    n = set1F(qn[0])
  for i in 0 ..< 4: storeF(addr dist[16 * i], fnmadd(two, s[i], addF(n, loaduF(addr norm[16 * i]))))

proc vkFront(t, q, norm, qn, dist: Arr[float32]) {.inline.} =
  var s: array[16, M512F]
  for i in 0 ..< 16: s[i] = zeroF()
  for k in 0 ..< VK_DIM:
    let
      t0 = loadF(addr t[k * VK_TILE])
      t1 = loadF(addr t[k * VK_TILE + 16])
      t2 = loadF(addr t[k * VK_TILE + 32])
      t3 = loadF(addr t[k * VK_TILE + 48])
    for z in 0 ..< 4:
      let x = set1F(q[z * VK_DIM + k])
      s[4 * z] = fmadd(x, t0, s[4 * z])
      s[4 * z + 1] = fmadd(x, t1, s[4 * z + 1])
      s[4 * z + 2] = fmadd(x, t2, s[4 * z + 2])
      s[4 * z + 3] = fmadd(x, t3, s[4 * z + 3])
  let two = set1F(2'f32)
  for z in 0 ..< 4:
    let n = set1F(qn[z])
    for i in 0 ..< 4:
      storeF(addr dist[z * VK_TILE + 16 * i], fnmadd(two, s[4 * z + i], addF(n, loaduF(addr norm[16 * i]))))

# Masque des distances de la tranche qui ne dépassent pas w : un bit par vecteur.
proc vkMask(dist: Arr[float32], w: float32): uint64 {.inline.} =
  let x = set1F(w)
  for i in 0 ..< 4: result = result or (uint64(cmpLeF(loadF(addr dist[16 * i]), x)) shl (16 * i))

# ------------------------------------------------------------------------------------------------ 1. sélection
template live16(left: uint32): uint16 = (if left >= 16: 0xFFFF'u16 else: uint16((1'u32 shl left) - 1))

# Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises.
proc selBetween(v: Arr[int32], n: uint32, lo, hi: int32, base: uint32, pos: Arr[int32]): uint32 {.inline.} =
  var ramp = [0'i32, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
  let (vlo, vhi, step) = (set1x32(lo), set1x32(hi), set1x32(16))
  var
    idx = add32(set1x32(cast[int32](base)), loadu512(addr ramp))
    k = 0'u32
  for i in countup(0'u32, n - 1, 16):
    let
      live = live16(n - i)
      x = maskzLoadu32(live, addr v[i])
      m = maskGe32(live, x, vlo) and cmpLe32(x, vhi)
    compressStore32(addr pos[k], m, idx)
    k += uint32(countSetBits(m))
    idx = add32(idx, step)
  k

# Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
proc keepBetween(v, posIn, payIn: Arr[int32], n: uint32, lo, hi: int32, posOut, payOut: Arr[int32]): uint32 {.inline.} =
  let (vlo, vhi) = (set1x32(lo), set1x32(hi))
  var k = 0'u32
  for i in countup(0'u32, n - 1, 16):
    let
      live = live16(n - i)
      x = maskzLoadu32(live, addr v[i])
      m = maskGe32(live, x, vlo) and cmpLe32(x, vhi)
    compressStore32(addr posOut[k], m, maskzLoadu32(live, addr posIn[i]))
    compressStore32(addr payOut[k], m, maskzLoadu32(live, addr payIn[i]))
    k += uint32(countSetBits(m))
  k

# ------------------------------------------------------------------------------------------------ 2. agrégation de T1
# Huit lignes à la fois : pour chacun des six groupes, un masque et cinq additions masquées.
proc t1Aggregate(agg: ptr Agg1, grp, qty, ext, disc: Arr[int32], dp, ch: Arr[int64], ship: Arr[int32], cut: int32,
                 n: uint32, sel: Arr[int32]) {.inline.} =
  let groups = cast[Arr[Agg1]](agg)
  var
    acc: array[6, array[5, M512]]
    cnt: array[6, int]
  for g in 0 ..< 6:
    for j in 0 ..< 5: acc[g][j] = zero512()
  let vcut = set1y32(cut)
  template y(a: Arr[int32], i: uint32): M256 = loadu256(cast[ptr M256](addr a[i]))
  for i in countup(0'u32, n - 1, 8):
    var live = if n - i >= 8: 0xFF'u8 else: uint8((1'u32 shl (n - i)) - 1)
    if ship != nil: live = live and cmpLe32y(y(ship, i), vcut)
    let
      g8 = y(grp, i)
      q = widen(y(qty, i))
      e = widen(y(ext, i))
      d = widen(y(disc, i))
      x = loadu512(addr dp[i])
      z = loadu512(addr ch[i])
    for g in 0 ..< 6:
      let m = maskEq32y(live, g8, set1y32(int32(g)))
      acc[g][0] = maskAdd64(acc[g][0], m, acc[g][0], q)
      acc[g][1] = maskAdd64(acc[g][1], m, acc[g][1], e)
      acc[g][2] = maskAdd64(acc[g][2], m, acc[g][2], x)
      acc[g][3] = maskAdd64(acc[g][3], m, acc[g][3], z)
      acc[g][4] = maskAdd64(acc[g][4], m, acc[g][4], d)
      cnt[g] += countSetBits(m)
  for g in 0 ..< 6:
    groups[g].qty += reduceAdd64(acc[g][0])
    groups[g].base += reduceAdd64(acc[g][1])
    groups[g].discPrice += reduceAdd64(acc[g][2])
    groups[g].charge += reduceAdd64(acc[g][3])
    groups[g].disc += reduceAdd64(acc[g][4])
    groups[g].count += cnt[g]

# ------------------------------------------------------------------------------------------------ 3. sous-chaînes
# Candidates parmi les 64 positions qui partent de p : premier octet de l'aiguille en p + i, dernier en p + i + m - 1.
proc searchCandidates(p: pointer, m: uint64, c0, c1: uint8): uint64 {.inline.} =
  cmpEq8(loadu512(p), set1x8(cast[int8](c0))) and cmpEq8(loadu512(at(p, m - 1)), set1x8(cast[int8](c1)))

# ------------------------------------------------------------------------------------------------ 4. répartition
# Chaque partition a un tampon de 64 octets ; plein, il part d'un trait dans le morceau, sans passer par le cache.
type Parts = object
  dst, lim: array[NPART, Arr[uint8]]
  head, tail: array[NPART, ptr PChunk]
  fill: array[NPART, uint8]
  tsize: uint32
  arena: ptr Arena
  wc: Arr[uint8]  # NPART tampons de 64 octets

proc init(p: var Parts, a: ptr Arena, tsize: uint32) =
  var wc = p.wc
  if wc == nil: wc = cast[Arr[uint8]](hugeAlloc(NPART * 64))
  zeroMem(addr p, sizeof(Parts))
  p.tsize = tsize
  p.arena = a
  p.wc = wc

proc chunk(p: var Parts, k: int) =
  let c = cast[ptr PChunk](alloc(p.arena[], sizeof(PChunk) + CHUNK))
  c.next = nil
  c.used = 0
  if p.tail[k] != nil:
    p.tail[k].used = uint32(cast[uint](p.dst[k]) - cast[uint](p.tail[k]) - uint(sizeof(PChunk)))
    p.tail[k].next = c
  else:
    p.head[k] = c
  p.tail[k] = c
  p.dst[k] = cast[Arr[uint8]](at(c, sizeof(PChunk)))
  p.lim[k] = p.dst[k] +! CHUNK

proc push(p: var Parts, k: int): pointer {.inline.} =
  var f = int(p.fill[k])
  let buf = p.wc +! (64 * k)
  if f == 64:  # tampon plein : il est vidé avant de resservir
    if p.dst[k] == p.lim[k]: chunk(p, k)
    stream512(p.dst[k], loadu512(buf))
    p.dst[k] = p.dst[k] +! 64
    f = 0
  p.fill[k] = uint8(f + int(p.tsize))
  buf +! f

proc close(p: var Parts) =
  for k in 0 ..< NPART:
    if p.fill[k] != 0:
      if p.dst[k] == p.lim[k]: chunk(p, k)
      copyMem(p.dst[k], p.wc +! (64 * k), int(p.fill[k]))
      p.dst[k] = p.dst[k] +! p.fill[k]
      p.fill[k] = 0
    if p.tail[k] != nil:
      p.tail[k].used = uint32(cast[uint](p.dst[k]) - cast[uint](p.tail[k]) - uint(sizeof(PChunk)))
  sfence()
