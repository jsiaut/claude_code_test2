# v7 : niveau portable des primitives du banc OLAP en Nim (olap/SPEC.md, 7) : aucune vectorisation explicite, aucune
# construction propre à une famille de processeurs. Inclus par olap.nim.
const
  LEVEL = "p"
  SPECIAL = false
  SEARCH_STEP = 0'u64

proc levelInit() = discard

template prefetch(p: pointer) = discard

proc searchCandidates(p: pointer, m: uint64, c0, c1: uint8): uint64 {.used.} = 0

template unpackBits(inp: Arr[uint64], w, n, base: uint32, outp: Arr[int32]) =
  unpackBitsPortable(inp, w, n, base, outp)

# Deltas : outp porte les écarts d'un vecteur ; il reçoit ses valeurs, la première étant celle du jalon.
proc prefixSum(outp: Arr[int32], n: uint32, first: int32) {.inline.} =
  var v = cast[uint32](first)
  outp[0] = first
  for i in 1 ..< int(n):
    v += cast[uint32](outp[i])
    outp[i] = cast[int32](v)

# Produit scalaire de deux vecteurs de VK, en simple précision. Seize voies : la composante k va à l'accumulateur
# k mod 16. C'est la forme qu'un compilateur vectorise sans avoir le droit de réordonner des additions flottantes.
# L'addition est écrite « s = s + a * b » et non « s += a * b » : la seconde forme passe par une fonction du langage,
# et le compilateur C, qui ne voit plus la multiplication et l'addition dans la même expression, ne les fusionne pas.
proc dot(a {.noalias.}: Arr[float32], b {.noalias.}: Arr[float32]): float32 {.inline.} =
  var s: array[16, float32]
  for k in countup(0, VK_DIM - 1, 16):
    for j in 0 ..< 16: s[j] = s[j] + a[k + j] * b[k + j]
  var h = 8
  while h >= 1:  # réduction par moitiés : les voies j et j + h s'additionnent
    for j in 0 ..< h: s[j] = s[j] + s[j + h]
    h = h shr 1
  s[0]

# Tranche transposée de VK (SPEC, 4.9) : t porte les VK_TILE vecteurs d'une tranche composante par composante, la
# ligne k étant la composante k des vecteurs. Une tranche de n vecteurs seulement est complétée par des zéros. La
# copie va ligne par ligne, écritures à la suite, comme dans la référence.
const VK_FRONT = 2  # requêtes menées de front devant une tranche

proc vkTranspose(v {.noalias.}: Arr[float32], n: int, t {.noalias.}: Arr[float32]) {.inline.} =
  for k in 0 ..< VK_DIM:
    for j in 0 ..< VK_TILE: t[k * VK_TILE + j] = (if j < n: v[j * VK_DIM + k] else: 0'f32)

# Distances d'une requête, puis de deux menées de front, aux vecteurs de la tranche. Chaque composante de la requête
# multiplie une ligne de t ; les accumulateurs sont les produits scalaires : ni voies ni réduction, et la boucle sur j
# se vectorise sans réordonner d'additions. À deux requêtes, chaque ligne, lue une fois, sert les deux. Comme dans le
# produit scalaire, l'addition s'écrit « a = a + x * y » pour que le compilateur C la fusionne.
proc vkOne(t {.noalias.}: Arr[float32], q {.noalias.}: Arr[float32], norm {.noalias.}: Arr[float32],
           qn {.noalias.}: Arr[float32], dist {.noalias.}: Arr[float32]) {.inline.} =
  var a: array[VK_TILE, float32]
  for k in 0 ..< VK_DIM:
    let x = q[k]
    for j in 0 ..< VK_TILE: a[j] = a[j] + x * t[k * VK_TILE + j]
  for j in 0 ..< VK_TILE: dist[j] = qn[0] + norm[j] - 2'f32 * a[j]

proc vkFront(t {.noalias.}: Arr[float32], q {.noalias.}: Arr[float32], norm {.noalias.}: Arr[float32],
             qn {.noalias.}: Arr[float32], dist {.noalias.}: Arr[float32]) {.inline.} =
  var a, b: array[VK_TILE, float32]
  for k in 0 ..< VK_DIM:
    let
      x = q[k]
      y = q[VK_DIM + k]
    for j in 0 ..< VK_TILE:
      a[j] = a[j] + x * t[k * VK_TILE + j]
      b[j] = b[j] + y * t[k * VK_TILE + j]
  for j in 0 ..< VK_TILE:
    dist[j] = qn[0] + norm[j] - 2'f32 * a[j]
    dist[VK_TILE + j] = qn[1] + norm[j] - 2'f32 * b[j]

# Nombre de distances de la tranche qui ne dépassent pas w : nul presque toujours, et la boucle se vectorise.
proc vkReach(dist {.noalias.}: Arr[float32], w: float32): int {.inline.} =
  for j in 0 ..< VK_TILE: result += ord(dist[j] <= w)

# Sélection. Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises ; sans branchement.
proc selBetween(v: Arr[int32], n: uint32, lo, hi: int32, base: uint32, pos: Arr[int32]): uint32 {.inline.} =
  var k = 0
  for i in 0 ..< int(n):
    pos[k] = cast[int32](base + uint32(i))
    k += int(v[i] >= lo) and int(v[i] <= hi)
  uint32(k)

# Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
proc keepBetween(v, posIn, payIn: Arr[int32], n: uint32, lo, hi: int32, posOut, payOut: Arr[int32]): uint32 {.inline.} =
  var k = 0
  for i in 0 ..< int(n):
    posOut[k] = posIn[i]
    payOut[k] = payIn[i]
    k += int(v[i] >= lo) and int(v[i] <= hi)
  uint32(k)

# Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes ; ship non nul : seules comptent les
# lignes dont la date ne dépasse pas cut (vecteur de sélection dans sel).
proc t1Aggregate(agg: ptr Agg1, grp, qty, ext, disc: Arr[int32], dp, ch: Arr[int64], ship: Arr[int32], cut: int32,
                 n: uint32, sel: Arr[int32]) {.inline.} =
  let groups = cast[Arr[Agg1]](agg)
  template add(i: int) =
    let g = addr groups[grp[i]]
    g.qty += qty[i]
    g.base += ext[i]
    g.discPrice += dp[i]
    g.charge += ch[i]
    g.disc += disc[i]
    inc g.count
  if ship == nil:
    for i in 0 ..< int(n): add(i)
  else:
    let k = selBetween(ship, n, low(int32), cut, 0, sel)
    for j in 0 ..< int(k): add(int(sel[j]))

# Partitions. Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène.
type Parts = object
  cur, lim: array[NPART, Arr[uint8]]
  head, tail: array[NPART, ptr PChunk]
  tsize: uint32
  arena: ptr Arena

proc init(p: var Parts, a: ptr Arena, tsize: uint32) =
  zeroMem(addr p, sizeof(Parts))
  p.tsize = tsize
  p.arena = a

proc chunk(p: var Parts, k: int): Arr[uint8] =
  let c = cast[ptr PChunk](alloc(p.arena[], sizeof(PChunk) + CHUNK))
  c.next = nil
  c.used = 0
  if p.tail[k] != nil:
    p.tail[k].used = uint32(cast[uint](p.cur[k]) - cast[uint](p.tail[k]) - uint(sizeof(PChunk)))
    p.tail[k].next = c
  else:
    p.head[k] = c
  p.tail[k] = c
  p.cur[k] = cast[Arr[uint8]](at(c, sizeof(PChunk)))
  p.lim[k] = p.cur[k] +! (CHUNK div int(p.tsize) * int(p.tsize))
  p.cur[k]

proc push(p: var Parts, k: int): pointer {.inline.} =
  var t = p.cur[k]
  if t == p.lim[k]: t = chunk(p, k)
  p.cur[k] = t +! p.tsize
  t

proc close(p: var Parts) =
  for k in 0 ..< NPART:
    if p.tail[k] != nil:
      p.tail[k].used = uint32(cast[uint](p.cur[k]) - cast[uint](p.tail[k]) - uint(sizeof(PChunk)))
