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
// bits à deux voies : cette fonction ne sert plus qu'aux normes ; devant une tranche, vkTile écrit les voies en
// mémoire et les réduit à part (VK : 1,70 s -> 0,63 s).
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

// Une requête devant une tranche de n vecteurs, dont le premier a l'identifiant id0. Le langage n'a pas de quoi dire
// que deux pointeurs ne se recouvrent pas : la requête est copiée dans un tableau local, que le compilateur garde dans
// des registres d'un vecteur à l'autre. En deux temps : les seize voies de chaque produit sont écrites dans lanes,
// puis réduites par moitiés au moment de la comparaison ; d'un seul tenant, le compilateur part de la dernière
// addition et n'assemble que des registres de deux voies.
@inline(__always) func vkTile(_ x: UnsafePointer<Float>, _ xn: Float, _ v: UnsafePointer<Float>,
                              _ norm: UnsafePointer<Float>, _ n: Int, _ id0: Int32, _ b: UnsafeMutablePointer<Near>,
                              _ lanes: UnsafeMutablePointer<Float>) {
    var q = InlineArray<128, Float>(repeating: 0)  // VK_DIM composantes
    for k in 0..<VK_DIM { q[k] = x[k] }
    for i in 0..<n {
        let y = v + i * VK_DIM, o = lanes + 16 * i
        var s = InlineArray<16, Float>(repeating: 0)
        var k = 0
        while k < VK_DIM {
            for j in 0..<16 { s[j] = s[j].addingProduct(q[k &+ j], y[k &+ j]) }
            k &+= 16
        }
        for j in 0..<16 { o[j] = s[j] }
    }
    for i in 0..<n {
        let l = lanes + 16 * i
        var s = InlineArray<16, Float>(repeating: 0)
        for j in 0..<16 { s[j] = l[j] }
        var h = 8
        while h >= 1 {
            for j in 0..<h { s[j] += s[j &+ h] }
            h /= 2
        }
        let d = xn + norm[i] - 2 * s[0]
        let id = id0 &+ Int32(truncatingIfNeeded: i)
        if nearBefore(d, id, b[VK_K - 1]) { nearInsert(b, d, id) }
    }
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
