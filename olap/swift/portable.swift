// v7 : niveau portable des primitives du banc OLAP en Swift (olap/SPEC.md, 7) : aucune vectorisation explicite,
// aucune construction propre à une famille de processeurs.
let LEVEL = "p"

// Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute base ; écrit des groupes entiers de 64.
@inline(__always) func unpackValues(_ inp: UnsafePointer<UInt64>, _ w: Int, _ n: Int, _ base: Int32,
                                    _ out: UnsafeMutablePointer<Int32>) {
    if w == 0 {
        for i in 0..<n { out[i] = base }
        return
    }
    unpackWidth(w, inp, out, n, base)
}

// Les mêmes valeurs aux positions pos (rangs à partir du mot inp), dans l'ordre : out[i] est celle de pos[i].
@inline(__always) func selValues(_ inp: UnsafePointer<UInt64>, _ width: Int, _ base: Int32, _ pos: UnsafePointer<Int32>,
                                 _ n: Int, _ out: UnsafeMutablePointer<Int32>) {
    let w = UInt64(truncatingIfNeeded: width)
    if w == 0 {
        for i in 0..<n { out[i] = base }
        return
    }
    let mask = ((1 as UInt64) &<< w) &- 1
    for i in 0..<n {
        let at = UInt64(truncatingIfNeeded: pos[i]) &* w
        let idx = Int(truncatingIfNeeded: at &>> 6), sh = at & 63
        let v = (inp[idx] &>> sh) | ((inp[idx + 1] &<< 1) &<< (63 &- sh))
        out[i] = Int32(truncatingIfNeeded: v & mask) &+ base
    }
}

// Deltas : out porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
@inline(__always) func prefixSum(_ out: UnsafeMutablePointer<Int32>, _ n: Int, _ first: Int32) {
    var v = first
    out[0] = first
    for i in 1..<n {
        v &+= out[i]
        out[i] = v
    }
}

// Produit scalaire de deux vecteurs de VK, en simple précision. Seize voies : la composante k va à l'accumulateur
// k mod 16 ; puis réduction par moitiés. addingProduct demande la multiplication et l'addition fusionnées, que le
// langage ne fait pas de lui-même. Écrit ainsi, d'un seul tenant, le compilateur n'en tire que des registres de 128
// bits à deux voies : cette fonction ne sert qu'aux normes.
@inline(__always) func dot(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>) -> Float {
    var s = InlineArray<16, Float>(repeating: 0)
    var k = 0
    while k < VK_DIM {
        for j in 0..<16 { s[j] = s[j].addingProduct(a[k &+ j], b[k &+ j]) }
        k &+= 16
    }
    var h = 8
    while h >= 1 {
        for j in 0..<h { s[j] += s[j &+ h] }
        h /= 2
    }
    return s[0]
}

// Tranche transposée de VK (SPEC, 4.9) : t porte les VK_TILE vecteurs d'une tranche composante par composante
// (t[k * VK_TILE + j] = composante k du vecteur j), une tranche incomplète complétée par des zéros. La copie va
// rangée par rangée.
let VK_FRONT = 2  // requêtes menées de front devant une tranche
@inline(__always) func vkTranspose(_ v: UnsafePointer<Float>, _ n: Int, _ t: UnsafeMutablePointer<Float>) {
    for k in 0..<VK_DIM {
        for j in 0..<VK_TILE { t[k &* VK_TILE &+ j] = j < n ? v[j &* VK_DIM &+ k] : 0 }
    }
}

// Distances d'une requête, puis de deux menées de front, aux VK_TILE vecteurs de la tranche : la composante k de la
// requête multiplie la rangée k, et VK_TILE accumulateurs portent les produits scalaires, sans voies ni réduction.
// À deux requêtes, chaque rangée, lue une fois, sert les deux. Les accumulateurs vont par groupes de seize, dans des
// tableaux locaux : c'est la forme dont le compilateur tire des registres, gardés d'une rangée à l'autre (une boucle
// de VK_TILE tours sur un seul tableau laisse les accumulateurs en mémoire : VK y perd un tiers au lieu d'y gagner).
// Le langage n'a pas de quoi dire que deux pointeurs ne se recouvrent pas : les distances sont calculées dans ces
// tableaux (vkDist), puis écrites (vkPut).
typealias Lanes = InlineArray<16, Float>
@inline(__always) func vkRow(_ a: inout Lanes, _ x: Float, _ r: UnsafePointer<Float>) {
    for j in 0..<16 { a[j] = a[j].addingProduct(x, r[j]) }
}
@inline(__always) func vkDist(_ a: inout Lanes, _ n: Float, _ norm: UnsafePointer<Float>) {
    for j in 0..<16 { a[j] = n + norm[j] - 2 * a[j] }
}
@inline(__always) func vkPut(_ a: inout Lanes, _ dist: UnsafeMutablePointer<Float>) {
    for j in 0..<16 { dist[j] = a[j] }
}
@inline(__always) func vkOne(_ t: UnsafePointer<Float>, _ q: UnsafePointer<Float>, _ norm: UnsafePointer<Float>,
                             _ qn: UnsafePointer<Float>, _ dist: UnsafeMutablePointer<Float>) {
    var a0 = Lanes(repeating: 0), a1 = a0, a2 = a0, a3 = a0
    for k in 0..<VK_DIM {
        let x = q[k], r = t + k &* VK_TILE
        vkRow(&a0, x, r); vkRow(&a1, x, r + 16); vkRow(&a2, x, r + 32); vkRow(&a3, x, r + 48)
    }
    let n = qn[0]
    vkDist(&a0, n, norm); vkDist(&a1, n, norm + 16); vkDist(&a2, n, norm + 32); vkDist(&a3, n, norm + 48)
    vkPut(&a0, dist); vkPut(&a1, dist + 16); vkPut(&a2, dist + 32); vkPut(&a3, dist + 48)
}
@inline(__always) func vkFront(_ t: UnsafePointer<Float>, _ q: UnsafePointer<Float>, _ norm: UnsafePointer<Float>,
                               _ qn: UnsafePointer<Float>, _ dist: UnsafeMutablePointer<Float>) {
    var a0 = Lanes(repeating: 0), a1 = a0, a2 = a0, a3 = a0
    var b0 = a0, b1 = a0, b2 = a0, b3 = a0
    for k in 0..<VK_DIM {
        let x = q[k], y = q[VK_DIM &+ k], r = t + k &* VK_TILE
        vkRow(&a0, x, r); vkRow(&a1, x, r + 16); vkRow(&a2, x, r + 32); vkRow(&a3, x, r + 48)
        vkRow(&b0, y, r); vkRow(&b1, y, r + 16); vkRow(&b2, y, r + 32); vkRow(&b3, y, r + 48)
    }
    let n0 = qn[0], n1 = qn[1]
    vkDist(&a0, n0, norm); vkDist(&a1, n0, norm + 16); vkDist(&a2, n0, norm + 32); vkDist(&a3, n0, norm + 48)
    vkDist(&b0, n1, norm); vkDist(&b1, n1, norm + 16); vkDist(&b2, n1, norm + 32); vkDist(&b3, n1, norm + 48)
    vkPut(&a0, dist); vkPut(&a1, dist + 16); vkPut(&a2, dist + 32); vkPut(&a3, dist + 48)
    vkPut(&b0, dist + 64); vkPut(&b1, dist + 80); vkPut(&b2, dist + 96); vkPut(&b3, dist + 112)
}
// 1 si une distance de la tranche ne dépasse pas w, 0 sinon : par le minimum des distances, pris par seize voies
// puis réduit par moitiés. C'est la forme que le compilateur vectorise : un compteur unique donne une boucle scalaire
// à un branchement par distance, et un compte par seize voies seize lectures groupées de quatre valeurs
// (docs/V7.md, 52).
@inline(__always) func vkReach(_ dist: UnsafePointer<Float>, _ w: Float) -> Int {
    var m = InlineArray<16, Float>(repeating: .infinity)
    for g in 0..<4 {
        let d = dist + 16 &* g
        for j in 0..<16 { m[j] = d[j] < m[j] ? d[j] : m[j] }
    }
    for j in 0..<8 { m[j] = m[j + 8] < m[j] ? m[j + 8] : m[j] }
    for j in 0..<4 { m[j] = m[j + 4] < m[j] ? m[j + 4] : m[j] }
    let x = m[0] < m[2] ? m[0] : m[2], y = m[1] < m[3] ? m[1] : m[3]
    return (x < y ? x : y) <= w ? 1 : 0
}

// Sélection. Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises ; sans branchement.
@inline(__always) func selBetween(_ v: UnsafePointer<Int32>, _ n: Int, _ lo: Int32, _ hi: Int32, _ base: Int,
                                  _ pos: UnsafeMutablePointer<Int32>) -> Int {
    var k = 0
    for i in 0..<n {
        pos[k] = Int32(truncatingIfNeeded: base &+ i)
        k &+= bit(v[i] >= lo) & bit(v[i] <= hi)
    }
    return k
}

// Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
@inline(__always) func keepBetween(_ v: UnsafePointer<Int32>, _ posIn: UnsafePointer<Int32>, _ payIn: UnsafePointer<Int32>,
                                   _ n: Int, _ lo: Int32, _ hi: Int32, _ posOut: UnsafeMutablePointer<Int32>,
                                   _ payOut: UnsafeMutablePointer<Int32>) -> Int {
    var k = 0
    for i in 0..<n {
        posOut[k] = posIn[i]
        payOut[k] = payIn[i]
        k &+= bit(v[i] >= lo) & bit(v[i] <= hi)
    }
    return k
}

// Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes ; ship non nul : seules comptent les
// lignes dont la date ne dépasse pas cut (vecteur de sélection dans sel).
@inline(__always) func t1Aggregate(_ agg: UnsafeMutablePointer<Agg1>, _ grp: UnsafePointer<Int32>, _ qty: UnsafePointer<Int32>,
                                   _ ext: UnsafePointer<Int32>, _ disc: UnsafePointer<Int32>, _ dp: UnsafePointer<Int>,
                                   _ ch: UnsafePointer<Int>, _ ship: UnsafePointer<Int32>?, _ cut: Int32, _ n: Int,
                                   _ sel: UnsafeMutablePointer<Int32>) {
    @inline(__always) func add(_ i: Int) {
        let g = agg + Int(grp[i])
        g.pointee.qty &+= Int(qty[i])
        g.pointee.base &+= Int(ext[i])
        g.pointee.discPrice &+= dp[i]
        g.pointee.charge &+= ch[i]
        g.pointee.disc &+= Int(disc[i])
        g.pointee.count &+= 1
    }
    if let ship {
        let k = selBetween(ship, n, Int32.min, cut, 0, sel)
        for j in 0..<k { add(Int(sel[j])) }
    } else {
        for i in 0..<n { add(i) }
    }
}

// Partitions. Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène.
// La structure ne porte que des pointeurs : elle se copie, et son état vit dans les quatre tableaux qu'elle désigne.
struct Parts {
    var cur: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>>! = nil   // place du prochain tuple
    var end: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>>! = nil   // fin du morceau en cours
    var head: UnsafeMutablePointer<UnsafeMutablePointer<PChunk>?>! = nil
    var tail: UnsafeMutablePointer<UnsafeMutablePointer<PChunk>?>! = nil
    var tsize = 0
    var arena: UnsafeMutablePointer<Arena>! = nil
}

// Prépare les tampons du fil tid pour des tuples de tsize octets. Une partition vide a ses deux pointeurs égaux.
func partsInit(_ slot: UnsafeMutablePointer<Parts>, _ tid: Int, _ tsize: Int) -> Parts {
    if slot[tid].cur == nil {
        let m = zalloc(4 * NPART, Int.self)
        slot[tid].cur = UnsafeMutableRawPointer(m).assumingMemoryBound(to: UnsafeMutablePointer<UInt8>.self)
        slot[tid].end = UnsafeMutableRawPointer(m + NPART).assumingMemoryBound(to: UnsafeMutablePointer<UInt8>.self)
        slot[tid].head = UnsafeMutableRawPointer(m + 2 * NPART).assumingMemoryBound(to: UnsafeMutablePointer<PChunk>?.self)
        slot[tid].tail = UnsafeMutableRawPointer(m + 3 * NPART).assumingMemoryBound(to: UnsafeMutablePointer<PChunk>?.self)
    }
    slot[tid].tsize = tsize
    slot[tid].arena = arena + tid
    let p = slot[tid]
    let none = UnsafeMutableRawPointer(p.cur).assumingMemoryBound(to: UInt8.self)
    for k in 0..<NPART {
        p.cur[k] = none
        p.end[k] = none
        p.head[k] = nil
        p.tail[k] = nil
    }
    return p
}

@inline(__always) func chunkBytes(_ c: UnsafeMutablePointer<PChunk>) -> UnsafeMutablePointer<UInt8> {
    UnsafeMutableRawPointer(c + 1).assumingMemoryBound(to: UInt8.self)
}

@inline(never) func partsChunk(_ p: Parts, _ k: Int) -> UnsafeMutablePointer<UInt8> {
    let c = arenaAlloc(p.arena, MemoryLayout<PChunk>.stride + CHUNK).assumingMemoryBound(to: PChunk.self)
    c.pointee.next = nil
    c.pointee.used = 0
    if let t = p.tail[k] {
        t.pointee.used = UInt32(truncatingIfNeeded: p.cur[k] - chunkBytes(t))
        t.pointee.next = c
    } else {
        p.head[k] = c
    }
    p.tail[k] = c
    p.cur[k] = chunkBytes(c)
    p.end[k] = chunkBytes(c) + CHUNK / p.tsize * p.tsize
    return chunkBytes(c)
}

@inline(__always) func partsPush(_ p: Parts, _ k: Int) -> UnsafeMutableRawPointer {
    var t = p.cur[k]
    if t == p.end[k] { t = partsChunk(p, k) }
    p.cur[k] = t + p.tsize
    return UnsafeMutableRawPointer(t)
}

func partsClose(_ p: Parts) {
    for k in 0..<NPART {
        if let t = p.tail[k] { t.pointee.used = UInt32(truncatingIfNeeded: p.cur[k] - chunkBytes(t)) }
    }
}
