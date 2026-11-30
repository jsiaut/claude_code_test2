// v7 : niveau portable des primitives du banc OLAP en Swift (olap/SPEC.md, 7) : aucune vectorisation explicite,
// aucune construction propre à une famille de processeurs.
let LEVEL = "p"

@inline(__always) func unpack(_ c: Col, _ b: Int, _ start: Int, _ n: Int, _ out: UnsafeMutablePointer<Int32>) {
    unpackPortable(c, b, start, n, out)
}

// Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : out[i] est celle de pos[i].
@inline(__always) func unpackSel(_ c: Col, _ b: Int, _ pos: UnsafePointer<Int32>, _ n: Int, _ out: UnsafeMutablePointer<Int32>) {
    let e = c.dir + b
    let inp = blockWords(c, b)
    let w = UInt64(e.pointee.width)
    let base = Int32(truncatingIfNeeded: e.pointee.min)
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
