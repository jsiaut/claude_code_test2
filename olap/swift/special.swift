// v7 : niveau spécialisé des primitives du banc OLAP en Swift (olap/SPEC.md, 7), compilé à la place de
// portable.swift (-D SPECIAL). Même plan, mêmes structures, mêmes fonctions de hachage ; AVX-512 (F, BW, DQ, VL, VBMI).
//
//   0. décodage : seize valeurs à la fois, par permutation d'octets et décalages variables ; aux positions retenues,
//      huit valeurs à la fois (la référence laisse cette boucle à son compilateur, qui la vectorise ; celui de Swift
//      ne le fait pas) ;
//   1. sélection : comparaison de 16 valeurs et compression des positions retenues (vpcompressd) ;
//   2. agrégation de T1 : sommes masquées par groupe, huit lignes à la fois ;
//   3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois ;
//   4. répartition : un tampon de 64 octets par partition, vidé par une écriture non temporelle ;
//   5. préchargement des cases et des octets à venir dans les agrégations et les sondes (dans olap.swift, sous SPECIAL) ;
//   6. VK : la tranche transposée par registres, quatre requêtes de front, le masque d'une comparaison ; pour les
//      normes, le produit scalaire à seize voies dans un registre, multiplication et addition fusionnées ;
//   7. somme préfixe des blocs en deltas : seize valeurs à la fois, par décalages de voies.
//
// Les types vectoriels de la bibliothèque standard (SIMD16<Int32>, SIMD8<Int>, SIMD64<UInt8>) donnent l'arithmétique,
// les décalages par voie et les comparaisons, entre deux vecteurs : avec un opérande scalaire, ses opérateurs passent
// par une boucle voie par voie, qui n'est pas toujours revectorisée. Ce que ces types n'ont pas vient de deux modules
// livrés avec la chaîne :
//   * _Builtin_intrinsics.intel, les intrinsèques de clang, pour celles qui y sont des fonctions : masque d'un bit par
//     voie, chargement masqué, permutation d'octets, compression, élargissement, écriture non temporelle ;
//   * Builtin (-enable-experimental-feature BuiltinModule), pour la barrière d'écriture et le préchargement, que le
//     premier module déclare sans les définir.
import Builtin
import _Builtin_intrinsics.intel

let LEVEL = "s"
let AHEAD = 16  // tuples d'avance pour le préchargement
let SEARCH_STEP = 64

@inline(__always) func load<V: SIMD>(_ p: UnsafeRawPointer, _: V.Type) -> V { p.loadUnaligned(as: V.self) }
// Un bit par voie : celui des voies que retient le masque.
@inline(__always) func bits(_ m: SIMDMask<SIMD16<Int32>>) -> UInt16 { _mm512_movepi32_mask(unsafeBitCast(m, to: __m512i.self)) }
@inline(__always) func bits(_ m: SIMDMask<SIMD8<Int>>) -> UInt8 { _mm512_movepi64_mask(unsafeBitCast(m, to: __m512i.self)) }
@inline(__always) func bits(_ m: SIMDMask<SIMD64<Int8>>) -> UInt64 { _mm512_movepi8_mask(unsafeBitCast(m, to: __m512i.self)) }
// Huit entiers de 32 bits étendus à 64, avec leur signe ; et l'inverse.
@inline(__always) func wide(_ p: UnsafePointer<Int32>) -> SIMD8<Int> {
    unsafeBitCast(_mm512_cvtepi32_epi64(load(p, __m256i.self)), to: SIMD8<Int>.self)
}
@inline(__always) func narrow(_ x: SIMD8<UInt64>) -> SIMD8<Int32> {
    unsafeBitCast(_mm512_cvtepi64_epi32(unsafeBitCast(x, to: __m512i.self)), to: SIMD8<Int32>.self)
}
// acc + x dans les voies de m.
@inline(__always) func maskedAdd(_ acc: SIMD8<Int>, _ m: UInt8, _ x: SIMD8<Int>) -> SIMD8<Int> {
    unsafeBitCast(_mm512_mask_add_epi64(unsafeBitCast(acc, to: __m512i.self), m, unsafeBitCast(acc, to: __m512i.self),
                                        unsafeBitCast(x, to: __m512i.self)), to: SIMD8<Int>.self)
}
@inline(__always) func prefetch(_ p: UnsafeRawPointer) {
    Builtin.int_prefetch_RawPointer(p._rawValue, Int32(0)._value, Int32(3)._value, Int32(1)._value)
}

// ------------------------------------------------------------------------------------------------ 0. décodage
// Seize valeurs à la fois (largeur de 25 bits au plus) : elles occupent 2 x largeur octets ; une permutation
// d'octets (vpermb) amène dans chaque voie de 32 bits les 4 octets où commence sa valeur, un décalage variable la
// cale, un masque la borne. Au-delà de 25 bits : huit valeurs à la fois dans des voies de 64 bits.
struct UnpackEntry {
    var idx = SIMD64<UInt8>(), sh32 = SIMD16<UInt32>(), sh64 = SIMD8<UInt64>()
}
nonisolated(unsafe) let unpackTab: UnsafeMutablePointer<UnpackEntry> = {  // bâtie au premier emploi
    let t = UnsafeMutablePointer<UnpackEntry>.allocate(capacity: 33)
    for w in 1...32 {
        var e = UnpackEntry()
        if w <= 25 {
            for j in 0..<16 {
                for k in 0..<4 { e.idx[4 * j + k] = UInt8(((j * w) >> 3) + k) }
                e.sh32[j] = UInt32((j * w) & 7)
            }
        } else {
            for j in 0..<8 {
                for k in 0..<8 { e.idx[8 * j + k] = UInt8(((j * w) >> 3) + k) }
                e.sh64[j] = UInt64((j * w) & 7)
            }
        }
        (t + w).initialize(to: e)
    }
    return t
}()

// Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute min ; écrit des groupes entiers de 16.
@inline(__always) func unpackValues(_ inp: UnsafePointer<UInt64>, _ w: Int, _ n: Int, _ min: Int32,
                                    _ out: UnsafeMutablePointer<Int32>) {
    let base = SIMD16<Int32>(repeating: min)
    let o = UnsafeMutableRawPointer(out)
    if w == 0 {
        for i in stride(from: 0, to: n, by: 16) { o.storeBytes(of: base, toByteOffset: 4 * i, as: SIMD16<Int32>.self) }
        return
    }
    var p = UnsafeRawPointer(inp)
    let t = unpackTab + w
    let idx = unsafeBitCast(t.pointee.idx, to: __m512i.self)
    if w <= 25 {
        let sh = t.pointee.sh32, mask = SIMD16<UInt32>(repeating: (1 << UInt32(w)) - 1)
        let need: UInt64 = (1 << UInt64(2 * w + 4)) - 1  // octets lus : pas au-delà de ce que le format garantit
        for i in stride(from: 0, to: n, by: 16) {
            let x = unsafeBitCast(_mm512_permutexvar_epi8(idx, _mm512_maskz_loadu_epi8(need, p)), to: SIMD16<UInt32>.self)
            o.storeBytes(of: unsafeBitCast((x &>> sh) & mask, to: SIMD16<Int32>.self) &+ base, toByteOffset: 4 * i, as: SIMD16<Int32>.self)
            p += 2 * w
        }
    } else {
        let sh = t.pointee.sh64, mask = SIMD8<UInt64>(repeating: (1 << UInt64(w)) - 1)
        let need: UInt64 = (1 << UInt64(w + 8)) - 1
        let base8 = base.lowHalf
        for i in stride(from: 0, to: n, by: 8) {
            let x = unsafeBitCast(_mm512_permutexvar_epi8(idx, _mm512_maskz_loadu_epi8(need, p)), to: SIMD8<UInt64>.self)
            o.storeBytes(of: narrow((x &>> sh) & mask) &+ base8, toByteOffset: 4 * i, as: SIMD8<Int32>.self)
            p += w
        }
    }
}

// Les mêmes valeurs aux positions pos (rangs à partir du mot inp), dans l'ordre : out[i] est celle de pos[i]. Huit
// positions à la fois : rangs, décalages et masques sont calculés par vecteur ; les deux mots où tient chaque valeur
// sont lus un rang après l'autre, la bibliothèque n'ayant pas de lecture par rassemblement.
@inline(__always) func selValues(_ inp: UnsafePointer<UInt64>, _ width: Int, _ base: Int32, _ pos: UnsafePointer<Int32>,
                                 _ n: Int, _ out: UnsafeMutablePointer<Int32>) {
    let w = UInt64(truncatingIfNeeded: width)
    if w == 0 {
        for i in 0..<n { out[i] = base }
        return
    }
    let mask = ((1 as UInt64) &<< w) &- 1
    let vw = SIMD8<UInt64>(repeating: w), vmask = SIMD8<UInt64>(repeating: mask), vbase = SIMD8<Int32>(repeating: base)
    let c1 = SIMD8<UInt64>(repeating: 1), c6 = SIMD8<UInt64>(repeating: 6), c63 = SIMD8<UInt64>(repeating: 63)
    var i = 0
    while i &+ 8 <= n {
        let at = unsafeBitCast(wide(pos + i), to: SIMD8<UInt64>.self) &* vw
        let idx = at &>> c6, sh = at & c63
        var lo = SIMD8<UInt64>(), hi = SIMD8<UInt64>()
        for j in 0..<8 {
            let word = inp + Int(truncatingIfNeeded: idx[j])
            lo[j] = word[0]
            hi[j] = word[1]
        }
        let v = (lo &>> sh) | ((hi &<< c1) &<< (c63 &- sh))
        UnsafeMutableRawPointer(out + i).storeBytes(of: narrow(v & vmask) &+ vbase, as: SIMD8<Int32>.self)
        i &+= 8
    }
    while i < n {
        let at = UInt64(truncatingIfNeeded: pos[i]) &* w
        let idx = Int(truncatingIfNeeded: at &>> 6), sh = at & 63
        let v = (inp[idx] &>> sh) | ((inp[idx + 1] &<< 1) &<< (63 &- sh))
        out[i] = Int32(truncatingIfNeeded: v & mask) &+ base
        i &+= 1
    }
}

// ------------------------------------------------------------------------------------------------ 7. somme préfixe
// Deltas : out porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
// Seize valeurs à la fois : quatre additions du registre décalé de 1, 2, 4 puis 8 voies (une permutation dont le
// masque met à zéro les premières voies), plus la dernière valeur du registre d'avant. Écrit des groupes entiers de 16.
@inline(__always) func prefixSum(_ out: UnsafeMutablePointer<Int32>, _ n: Int, _ first: Int32) {
    out[0] = first
    let iota = SIMD16<Int32>(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15)
    func up(_ k: Int32) -> __m512i { unsafeBitCast(iota &- SIMD16<Int32>(repeating: k), to: __m512i.self) }
    let up1 = up(1), up2 = up(2), up4 = up(4), up8 = up(8), last = unsafeBitCast(SIMD16<Int32>(repeating: 15), to: __m512i.self)
    var carry = _mm512_setzero_si512()
    let o = UnsafeMutableRawPointer(out)
    for i in stride(from: 0, to: n, by: 16) {
        var x = _mm512_loadu_si512(o + 4 * i)
        x = _mm512_add_epi32(x, _mm512_maskz_permutexvar_epi32(0xFFFE, up1, x))
        x = _mm512_add_epi32(x, _mm512_maskz_permutexvar_epi32(0xFFFC, up2, x))
        x = _mm512_add_epi32(x, _mm512_maskz_permutexvar_epi32(0xFFF0, up4, x))
        x = _mm512_add_epi32(x, _mm512_maskz_permutexvar_epi32(0xFF00, up8, x))
        x = _mm512_add_epi32(x, carry)
        _mm512_storeu_si512(o + 4 * i, x)
        carry = _mm512_permutexvar_epi32(last, x)
    }
}

// ------------------------------------------------------------------------------------------------ 6. VK
// Produit scalaire de deux vecteurs de VK : seize voies dans un registre, multiplication et addition fusionnées. Il
// ne sert qu'aux normes.
@inline(__always) func dot(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>) -> Float {
    var s = _mm512_setzero_ps()
    for k in stride(from: 0, to: VK_DIM, by: 16) { s = _mm512_fmadd_ps(_mm512_loadu_ps(a + k), _mm512_loadu_ps(b + k), s) }
    return _mm512_reduce_add_ps(s)
}

// Tranche transposée (SPEC, 4.9) : t porte les 64 vecteurs d'une tranche composante par composante, quatre registres
// par rangée. Seize vecteurs sur seize composantes se transposent dans les registres : voies entrelacées par paires,
// puis par quatre, puis quarts de registre échangés (l'intrinsèque de cet échange est une macro, que le langage ne
// voit pas : une permutation à deux sources et indices constants la remplace, et le compilateur rend la même
// instruction).
let VK_FRONT = 4  // requêtes menées de front devant une tranche
@inline(__always) func fours(_ a: __m512, _ b: __m512, high: Bool) -> __m512 {
    let x = _mm512_castps_pd(a), y = _mm512_castps_pd(b)
    return _mm512_castpd_ps(high ? _mm512_unpackhi_pd(x, y) : _mm512_unpacklo_pd(x, y))
}
@inline(__always) func transpose16(_ r: inout InlineArray<16, __m512>) {
    let even = unsafeBitCast(SIMD16<Int32>(0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27), to: __m512i.self)
    let odd = unsafeBitCast(SIMD16<Int32>(4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31), to: __m512i.self)
    var t = r, u = r
    for i in stride(from: 0, to: 16, by: 2) {
        t[i] = _mm512_unpacklo_ps(r[i], r[i + 1])
        t[i + 1] = _mm512_unpackhi_ps(r[i], r[i + 1])
    }
    for i in stride(from: 0, to: 16, by: 4) {
        u[i] = fours(t[i], t[i + 2], high: false)
        u[i + 1] = fours(t[i], t[i + 2], high: true)
        u[i + 2] = fours(t[i + 1], t[i + 3], high: false)
        u[i + 3] = fours(t[i + 1], t[i + 3], high: true)
    }
    for e in 0..<4 {
        let abLo = _mm512_permutex2var_ps(u[e], even, u[4 + e]), abHi = _mm512_permutex2var_ps(u[e], odd, u[4 + e])
        let cdLo = _mm512_permutex2var_ps(u[8 + e], even, u[12 + e]), cdHi = _mm512_permutex2var_ps(u[8 + e], odd, u[12 + e])
        r[e] = _mm512_permutex2var_ps(abLo, even, cdLo)
        r[4 + e] = _mm512_permutex2var_ps(abHi, even, cdHi)
        r[8 + e] = _mm512_permutex2var_ps(abLo, odd, cdLo)
        r[12 + e] = _mm512_permutex2var_ps(abHi, odd, cdHi)
    }
}
@inline(__always) func vkTranspose(_ v: UnsafePointer<Float>, _ n: Int, _ t: UnsafeMutablePointer<Float>) {
    if n < VK_TILE {  // tranche incomplète, la dernière d'une table : copie, complétée par des zéros
        for k in 0..<VK_DIM {
            for j in 0..<VK_TILE { t[k &* VK_TILE &+ j] = j < n ? v[j &* VK_DIM &+ k] : 0 }
        }
        return
    }
    var r = InlineArray<16, __m512>(repeating: _mm512_setzero_ps())
    for jb in stride(from: 0, to: VK_TILE, by: 16) {
        for kb in stride(from: 0, to: VK_DIM, by: 16) {
            for i in 0..<16 { r[i] = _mm512_loadu_ps(v + ((jb &+ i) &* VK_DIM &+ kb)) }
            transpose16(&r)
            for d in 0..<16 { _mm512_storeu_ps(t + ((kb &+ d) &* VK_TILE &+ jb), r[d]) }
        }
    }
}

// Distances d'une requête, puis de quatre menées de front, aux 64 vecteurs de la tranche. Chaque composante d'une
// requête, diffusée dans un registre, multiplie une rangée de t ; quatre registres d'accumulateurs par requête sont
// ses 64 produits scalaires, sans réduction. À quatre requêtes, chaque rangée, lue une fois, sert les quatre.
@inline(__always) func vkOne(_ t: UnsafePointer<Float>, _ q: UnsafePointer<Float>, _ norm: UnsafePointer<Float>,
                             _ qn: UnsafePointer<Float>, _ dist: UnsafeMutablePointer<Float>) {
    var s = InlineArray<4, __m512>(repeating: _mm512_setzero_ps())
    for k in 0..<VK_DIM {
        let x = _mm512_set1_ps(q[k])
        for i in 0..<4 { s[i] = _mm512_fmadd_ps(x, _mm512_loadu_ps(t + (k &* VK_TILE &+ 16 &* i)), s[i]) }
    }
    let two = _mm512_set1_ps(2), n = _mm512_set1_ps(qn[0])
    for i in 0..<4 {
        _mm512_storeu_ps(dist + 16 * i, _mm512_fnmadd_ps(two, s[i], _mm512_add_ps(n, _mm512_loadu_ps(norm + 16 * i))))
    }
}
@inline(__always) func vkFront(_ t: UnsafePointer<Float>, _ q: UnsafePointer<Float>, _ norm: UnsafePointer<Float>,
                               _ qn: UnsafePointer<Float>, _ dist: UnsafeMutablePointer<Float>) {
    var s = InlineArray<16, __m512>(repeating: _mm512_setzero_ps())
    for k in 0..<VK_DIM {
        let row = t + k &* VK_TILE
        let t0 = _mm512_loadu_ps(row), t1 = _mm512_loadu_ps(row + 16)
        let t2 = _mm512_loadu_ps(row + 32), t3 = _mm512_loadu_ps(row + 48)
        for z in 0..<4 {
            let x = _mm512_set1_ps(q[z &* VK_DIM &+ k])
            s[4 &* z] = _mm512_fmadd_ps(x, t0, s[4 &* z])
            s[4 &* z &+ 1] = _mm512_fmadd_ps(x, t1, s[4 &* z &+ 1])
            s[4 &* z &+ 2] = _mm512_fmadd_ps(x, t2, s[4 &* z &+ 2])
            s[4 &* z &+ 3] = _mm512_fmadd_ps(x, t3, s[4 &* z &+ 3])
        }
    }
    let two = _mm512_set1_ps(2)
    for z in 0..<4 {
        let n = _mm512_set1_ps(qn[z])
        for i in 0..<4 {
            let d = _mm512_fnmadd_ps(two, s[4 * z + i], _mm512_add_ps(n, _mm512_loadu_ps(norm + 16 * i)))
            _mm512_storeu_ps(dist + z * VK_TILE + 16 * i, d)
        }
    }
}
// Masque des distances de la tranche qui ne dépassent pas w : un bit par vecteur.
@inline(__always) func vkMask(_ dist: UnsafePointer<Float>, _ w: Float) -> UInt64 {
    let x = SIMD16<Float>(repeating: w)
    var m: UInt64 = 0
    for i in 0..<4 { m |= UInt64(bits(load(dist + 16 * i, SIMD16<Float>.self) .<= x)) &<< UInt64(16 * i) }
    return m
}

// ------------------------------------------------------------------------------------------------ 1. sélection
// Voies qui portent encore une ligne, quand il en reste left.
@inline(__always) func live16(_ left: Int) -> UInt16 { left >= 16 ? 0xFFFF : UInt16(truncatingIfNeeded: (1 << left) - 1) }
@inline(__always) func between(_ p: UnsafePointer<Int32>, _ lo: SIMD16<Int32>, _ hi: SIMD16<Int32>, _ left: Int) -> UInt16 {
    let x = load(p, SIMD16<Int32>.self)
    return bits(x .>= lo) & bits(x .<= hi) & live16(left)
}

// Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises.
@inline(__always) func selBetween(_ v: UnsafePointer<Int32>, _ n: Int, _ lo: Int32, _ hi: Int32, _ base: Int,
                                  _ pos: UnsafeMutablePointer<Int32>) -> Int {
    let vlo = SIMD16<Int32>(repeating: lo), vhi = SIMD16<Int32>(repeating: hi)
    var idx = SIMD16<Int32>(repeating: Int32(truncatingIfNeeded: base))
        &+ SIMD16<Int32>(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15)
    let step = SIMD16<Int32>(repeating: 16)
    var k = 0
    for i in stride(from: 0, to: n, by: 16) {
        let m = between(v + i, vlo, vhi, n - i)
        _mm512_mask_compressstoreu_epi32(pos + k, m, unsafeBitCast(idx, to: __m512i.self))
        k &+= m.nonzeroBitCount
        idx &+= step
    }
    return k
}

// Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
@inline(__always) func keepBetween(_ v: UnsafePointer<Int32>, _ posIn: UnsafePointer<Int32>, _ payIn: UnsafePointer<Int32>,
                                   _ n: Int, _ lo: Int32, _ hi: Int32, _ posOut: UnsafeMutablePointer<Int32>,
                                   _ payOut: UnsafeMutablePointer<Int32>) -> Int {
    let vlo = SIMD16<Int32>(repeating: lo), vhi = SIMD16<Int32>(repeating: hi)
    var k = 0
    for i in stride(from: 0, to: n, by: 16) {
        let m = between(v + i, vlo, vhi, n - i)
        _mm512_mask_compressstoreu_epi32(posOut + k, m, load(posIn + i, __m512i.self))
        _mm512_mask_compressstoreu_epi32(payOut + k, m, load(payIn + i, __m512i.self))
        k &+= m.nonzeroBitCount
    }
    return k
}

// ------------------------------------------------------------------------------------------------ 2. agrégation de T1
// Huit lignes à la fois : pour chacun des six groupes, un masque et cinq additions masquées.
struct Sums {  // les accumulateurs d'un groupe
    var qty = SIMD8<Int>(), base = SIMD8<Int>(), discPrice = SIMD8<Int>(), charge = SIMD8<Int>(), disc = SIMD8<Int>()
    var count = 0
}
@inline(__always) func t1Aggregate(_ agg: UnsafeMutablePointer<Agg1>, _ grp: UnsafePointer<Int32>, _ qty: UnsafePointer<Int32>,
                                   _ ext: UnsafePointer<Int32>, _ disc: UnsafePointer<Int32>, _ dp: UnsafePointer<Int>,
                                   _ ch: UnsafePointer<Int>, _ ship: UnsafePointer<Int32>?, _ cut: Int32, _ n: Int,
                                   _ sel: UnsafeMutablePointer<Int32>) {
    var s0 = Sums(), s1 = Sums(), s2 = Sums(), s3 = Sums(), s4 = Sums(), s5 = Sums()
    let vcut = SIMD8<Int>(repeating: Int(cut))
    for i in stride(from: 0, to: n, by: 8) {
        var live: UInt8 = n - i >= 8 ? 0xFF : UInt8(truncatingIfNeeded: (1 << (n - i)) - 1)
        if let ship { live &= bits(wide(ship + i) .<= vcut) }
        let g = wide(grp + i), q = wide(qty + i), e = wide(ext + i), d = wide(disc + i)
        let x = load(dp + i, SIMD8<Int>.self), y = load(ch + i, SIMD8<Int>.self)
        @inline(__always) func add(_ s: inout Sums, _ group: Int) {
            let m = bits(g .== SIMD8<Int>(repeating: group)) & live
            s.qty = maskedAdd(s.qty, m, q)
            s.base = maskedAdd(s.base, m, e)
            s.discPrice = maskedAdd(s.discPrice, m, x)
            s.charge = maskedAdd(s.charge, m, y)
            s.disc = maskedAdd(s.disc, m, d)
            s.count &+= m.nonzeroBitCount
        }
        add(&s0, 0); add(&s1, 1); add(&s2, 2); add(&s3, 3); add(&s4, 4); add(&s5, 5)
    }
    @inline(__always) func flush(_ a: UnsafeMutablePointer<Agg1>, _ s: Sums) {
        a.pointee.qty &+= s.qty.wrappedSum()
        a.pointee.base &+= s.base.wrappedSum()
        a.pointee.discPrice &+= s.discPrice.wrappedSum()
        a.pointee.charge &+= s.charge.wrappedSum()
        a.pointee.disc &+= s.disc.wrappedSum()
        a.pointee.count &+= s.count
    }
    flush(agg, s0); flush(agg + 1, s1); flush(agg + 2, s2); flush(agg + 3, s3); flush(agg + 4, s4); flush(agg + 5, s5)
}

// ------------------------------------------------------------------------------------------------ 3. sous-chaînes
// Candidates parmi les 64 positions qui partent de p : premier octet de l'aiguille en p + i, dernier en p + i + m - 1.
@inline(__always) func searchCandidates(_ p: UnsafePointer<UInt8>, _ m: Int, _ c0: UInt8, _ c1: UInt8) -> UInt64 {
    bits(load(p, SIMD64<UInt8>.self) .== SIMD64<UInt8>(repeating: c0))
        & bits(load(p + m - 1, SIMD64<UInt8>.self) .== SIMD64<UInt8>(repeating: c1))
}

// ------------------------------------------------------------------------------------------------ 4. répartition
// Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène, et un tampon
// de 64 octets ; plein, il part d'un trait dans le morceau, sans passer par le cache. La taille d'un tuple divise 64.
// La structure ne porte que des pointeurs : elle se copie, et son état vit dans les tableaux qu'elle désigne.
struct Parts {
    var cur: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>>! = nil   // place du prochain tampon plein
    var end: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>>! = nil   // fin du morceau en cours
    var head: UnsafeMutablePointer<UnsafeMutablePointer<PChunk>?>! = nil
    var tail: UnsafeMutablePointer<UnsafeMutablePointer<PChunk>?>! = nil
    var fill: UnsafeMutablePointer<UInt8>! = nil                        // octets occupés de chaque tampon
    var wc: UnsafeMutablePointer<UInt8>! = nil                          // les NPART tampons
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
        slot[tid].fill = zalloc(NPART, UInt8.self)
        slot[tid].wc = hugeAlloc(64 * NPART).assumingMemoryBound(to: UInt8.self)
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
        p.fill[k] = 0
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
    p.end[k] = chunkBytes(c) + CHUNK
    return chunkBytes(c)
}

// Place du prochain tuple de la partition k : dans son tampon.
@inline(__always) func partsPush(_ p: Parts, _ k: Int) -> UnsafeMutableRawPointer {
    let w = p.wc + 64 * k
    var f = Int(p.fill[k])
    if f == 64 {  // tampon plein : il est vidé avant de resservir
        var t = p.cur[k]
        if t == p.end[k] { t = partsChunk(p, k) }
        _mm512_stream_si512(t, UnsafeRawPointer(w).load(as: __m512i.self))
        p.cur[k] = t + 64
        f = 0
    }
    p.fill[k] = UInt8(truncatingIfNeeded: f + p.tsize)
    return UnsafeMutableRawPointer(w + f)
}

func partsClose(_ p: Parts) {
    for k in 0..<NPART {
        let f = Int(p.fill[k])
        if f != 0 {
            var t = p.cur[k]
            if t == p.end[k] { t = partsChunk(p, k) }
            UnsafeMutableRawPointer(t).copyMemory(from: p.wc + 64 * k, byteCount: f)
            p.cur[k] = t + f
            p.fill[k] = 0
        }
        if let t = p.tail[k] { t.pointee.used = UInt32(truncatingIfNeeded: p.cur[k] - chunkBytes(t)) }
    }
    Builtin.int_x86_sse_sfence()
}
