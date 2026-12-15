// v7 (docs/V7.md ; olap/SPEC.md) : banc OLAP en Swift, porté de la référence C (olap/c/olap.c), même architecture.
// Bibliothèque standard, Synchronization (compteur atomique) et Foundation, livrée avec la chaîne : fils, verrous,
// fonctions du système. Les données passent par des pointeurs non vérifiés et les opérateurs à enveloppe (&+, &*).
// Les primitives qui ont deux formes sont dans portable.swift ou special.swift (-D SPECIAL) ; les routines de
// décodage du niveau portable, dans unpack_gen.swift.
//
// Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
//   requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
//   sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
//              le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
import Foundation
import Synchronization

let PBITS = 10               // bits de partition
let VEC = 2048               // lignes d'un vecteur
let CHUNK = 16384            // octets utiles d'un morceau de tampon de partition
let BLOCK = 65536            // lignes d'un bloc : un morceau
let STEP = 2048              // lignes entre deux jalons du format ; VEC en est un multiple
let ENC_FOR: UInt32 = 0, ENC_DICT: UInt32 = 1, ENC_RLE: UInt32 = 2  // encodages ; 3 : deltas
let VK_DIM = 128             // VK : composantes d'un vecteur
let VK_K = 10                // VK : voisins gardés
let VK_TILE = 64             // VK : vecteurs d'une tranche
let NPART = 1 << PBITS       // partitions des grandes tables
let MAXT = 64                // fils au plus
let ARENA_BLOCK = 32 << 20   // octets d'un bloc d'arène
let HUGE_PAGE = 1 << 21      // octets d'une page large
let K1: UInt64 = 0x9E37_79B9_7F4A_7C15
let K2: UInt64 = 0xC2B2_AE3D_27D4_EB4F

func die(_ msg: String) -> Never {
    FileHandle.standardError.write(Data("olap : \(msg)\n".utf8))
    exit(2)
}

@inline(__always) func bit(_ c: Bool) -> Int { c ? 1 : 0 }

// ------------------------------------------------------------------------------------------------ mémoire, arènes
// Toute la mémoire du programme (colonnes chargées, arènes, vecteurs de travail) vient du système par zones alignées
// sur 2 Mio et signalées comme pages larges : les accès dispersés (tampons de partition, tables, octets des chaînes)
// y coûtent moins de défauts de TLB.
func hugeAlloc(_ bytes: Int) -> UnsafeMutableRawPointer {
    let n = (bytes + HUGE_PAGE - 1) & ~(HUGE_PAGE - 1)
    var p: UnsafeMutableRawPointer? = nil
    if posix_memalign(&p, HUGE_PAGE, n) != 0 { die("mémoire") }
    madvise(p, n, 14)  // MADV_HUGEPAGE
    return p!
}

func zalloc<T>(_ count: Int, _: T.Type) -> UnsafeMutablePointer<T> {
    calloc(count, MemoryLayout<T>.stride)!.assumingMemoryBound(to: T.self)
}

// Une arène par fil : allocation par déplacement d'un pointeur, remise à zéro du pointeur à chaque exécution ; la
// mémoire est gardée d'une répétition à l'autre.
struct ArenaBlock {  // 64 octets
    var next: UnsafeMutablePointer<ArenaBlock>?
    var cap: Int, used: Int
    var p0 = 0, p1 = 0, p2 = 0, p3 = 0, p4 = 0
}
struct Arena {
    var first: UnsafeMutablePointer<ArenaBlock>?
    var cur: UnsafeMutablePointer<ArenaBlock>?
}

func arenaAlloc(_ a: UnsafeMutablePointer<Arena>, _ bytes: Int) -> UnsafeMutableRawPointer {
    let n = (bytes + 63) & ~63
    let header = MemoryLayout<ArenaBlock>.stride
    while true {
        let b = a.pointee.cur
        if let b, b.pointee.used + n <= b.pointee.cap {
            let p = UnsafeMutableRawPointer(b + 1) + b.pointee.used
            b.pointee.used += n
            return p
        }
        if let b, let next = b.pointee.next, next.pointee.cap >= n {
            a.pointee.cur = next
            next.pointee.used = 0
            continue
        }
        let cap = max(n, ARENA_BLOCK - header)
        let nb = hugeAlloc(header + cap).assumingMemoryBound(to: ArenaBlock.self)
        nb.pointee.cap = cap
        nb.pointee.used = 0
        if let b {
            nb.pointee.next = b.pointee.next
            b.pointee.next = nb
        } else {
            nb.pointee.next = nil
            a.pointee.first = nb
        }
        a.pointee.cur = nb
    }
}
func arenaNew<T>(_ a: UnsafeMutablePointer<Arena>, _ count: Int, _: T.Type) -> UnsafeMutablePointer<T> {
    arenaAlloc(a, count * MemoryLayout<T>.stride).assumingMemoryBound(to: T.self)
}
func arenaReset(_ a: UnsafeMutablePointer<Arena>) {
    a.pointee.cur = a.pointee.first
    if let c = a.pointee.cur { c.pointee.used = 0 }
}

// ------------------------------------------------------------------------------------------------ fils persistants
// Un verrou et sa condition pour le départ (génération, tâche), un autre pour la fin (fils qui n'ont pas fini).
let poolWork = NSCondition(), poolDone = NSCondition()
nonisolated(unsafe) var poolFn: (Int) -> Void = { _ in }
nonisolated(unsafe) var poolGen: UInt64 = 0, poolPending = 0, poolN = 1

func worker(_ tid: Int) {
    var seen: UInt64 = 0
    while true {
        poolWork.lock()
        while poolGen == seen { poolWork.wait() }
        seen = poolGen
        let fn = poolFn
        poolWork.unlock()
        fn(tid)
        poolDone.lock()
        poolPending -= 1
        if poolPending == 0 { poolDone.signal() }
        poolDone.unlock()
    }
}
func poolStart(_ n: Int) {
    poolN = n
    for i in 1..<max(n, 1) { Thread { worker(i) }.start() }
}
// Exécute fn sur tous les fils (le fil principal est le fil 0) et attend la fin de tous.
func run(_ fn: @escaping (Int) -> Void) {
    if poolN > 1 {
        poolDone.lock()
        poolPending = poolN - 1
        poolDone.unlock()
        poolWork.lock()
        poolFn = fn
        poolGen += 1
        poolWork.broadcast()
        poolWork.unlock()
    }
    fn(0)
    if poolN > 1 {
        poolDone.lock()
        while poolPending != 0 { poolDone.wait() }
        poolDone.unlock()
    }
}
// Compteur de morceaux partagé.
let counterNext = Atomic<UInt64>(0)
nonisolated(unsafe) var counterEnd: UInt64 = 0
func counterSet(_ n: Int) {
    counterNext.store(0, ordering: .relaxed)
    counterEnd = UInt64(n)
}
@inline(__always) func take() -> Int {
    let i = counterNext.wrappingAdd(1, ordering: .relaxed).oldValue
    return i < counterEnd ? Int(truncatingIfNeeded: i) : -1
}

// ------------------------------------------------------------------------------------------------ colonnes
struct Entry {
    var min: Int64, max: Int64
    var dataOff: UInt64, auxOff: UInt64
    var width: UInt32, count: UInt32
    var enc: UInt32, par: UInt32
}  // 48 octets
struct Col {
    var base: UnsafePointer<UInt8>! = nil
    var size = 0
    var kind: UInt32 = 0, vtype: UInt32 = 0
    var nrows = 0, nblocks = 0, auxCount = 0
    var dir: UnsafePointer<Entry>! = nil
    var data: UnsafePointer<UInt64>! = nil
    var aux: UnsafePointer<UInt8>! = nil
}

nonisolated(unsafe) var dataDir = ""  // répertoire des données

func colOpen(_ table: String, _ name: String) -> Col {
    let path = "\(dataDir)/\(table)/\(name).msc"
    let fd = open(path, O_RDONLY)
    if fd < 0 {
        perror(path)
        exit(2)
    }
    var st = stat()
    fstat(fd, &st)
    var c = Col()
    c.size = Int(st.st_size)
    let base = hugeAlloc(c.size)  // la colonne est lue en entier : données chaudes, en pages larges
    var off = 0
    while off < c.size {
        let r = pread(fd, base + off, c.size - off, off_t(off))
        if r <= 0 { die("lecture") }
        off += r
    }
    close(fd)
    if memcmp(base, "MSC2", 4) != 0 { die("format") }
    func h32(_ i: Int) -> UInt32 { base.loadUnaligned(fromByteOffset: 4 + 4 * i, as: UInt32.self) }
    func h64(_ i: Int) -> Int { Int(base.loadUnaligned(fromByteOffset: 16 + 8 * i, as: UInt64.self)) }
    c.kind = h32(0)
    c.vtype = h32(1)
    if h32(2) != UInt32(BLOCK) { die("taille de bloc") }
    c.nrows = h64(0)
    c.nblocks = h64(1)
    c.base = UnsafePointer(base.assumingMemoryBound(to: UInt8.self))
    c.dir = UnsafePointer((base + h64(2)).assumingMemoryBound(to: Entry.self))
    c.data = UnsafePointer((base + h64(3)).assumingMemoryBound(to: UInt64.self))
    c.aux = c.base + h64(4)
    c.auxCount = h64(5)
    return c
}
@inline(__always) func blockWords(_ c: Col, _ b: Int) -> UnsafePointer<UInt64> {
    c.data + Int(truncatingIfNeeded: c.dir[b].dataOff / 8)
}
// Octets des chaînes (genre 2) : la zone annexe ; ceux d'une colonne en dictionnaire suivent sa table de positions.
func dictEntry(_ c: Col, _ code: Int) -> (bytes: UnsafePointer<UInt8>, len: Int) {
    let table = UnsafeRawPointer(c.aux!)
    let p0 = Int(table.loadUnaligned(fromByteOffset: 4 * code, as: UInt32.self))
    let p1 = Int(table.loadUnaligned(fromByteOffset: 4 * code + 4, as: UInt32.self))
    return (c.aux + 4 * (c.auxCount + 1) + p0, p1 - p0)
}

// ------------------------------------------------------------------------------------------------ décodage
// Une routine par largeur (unpack_gen.swift). Largeurs de 8, 16 et 32 bits : le bloc est un tableau d'entiers de
// cette taille (l'ordre des octets est celui de la machine), et la boucle se vectorise seule. Intégrée dans chaque
// routine, où le type est connu.
@inline(__always) func unpackElements<T: FixedWidthInteger>(_: T.Type, _ inp: UnsafePointer<UInt64>,
                                                            _ out: UnsafeMutablePointer<Int32>, _ n: Int, _ base: Int32) {
    let v = UnsafeRawPointer(inp).assumingMemoryBound(to: T.self)
    for j in 0..<(n &+ 63) & ~63 { out[j] = Int32(truncatingIfNeeded: v[j]) &+ base }
}
// Largeurs de 2 et 4 bits : chaque octet porte 8 / largeur valeurs entières ; la boucle des octets se vectorise, ses
// écritures entrelacées.
@inline(__always) func unpackBits(_ width: Int, _ inp: UnsafePointer<UInt64>, _ out: UnsafeMutablePointer<Int32>,
                                  _ n: Int, _ base: Int32) {
    let v = UnsafeRawPointer(inp).assumingMemoryBound(to: UInt8.self)
    let per = 8 / width
    let mask = UInt8(truncatingIfNeeded: (1 << width) - 1)
    for i in 0..<((n &+ 63) & ~63) / per {
        let x = v[i]
        for t in 0..<per {
            out[i &* per &+ t] = Int32(truncatingIfNeeded: (x &>> UInt8(truncatingIfNeeded: t &* width)) & mask) &+ base
        }
    }
}
// Dictionnaire : chaque code devient sa valeur.
@inline(__always) func dictMap(_ dict: UnsafePointer<Int32>, _ out: UnsafeMutablePointer<Int32>, _ n: Int) {
    for i in 0..<n { out[i] = dict[Int(UInt32(bitPattern: out[i]))] }
}
// Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon.
func fillRuns(_ marks: UnsafePointer<UInt32>, _ val: UnsafePointer<Int32>, _ end: UnsafePointer<UInt32>, _ start: Int,
              _ n: Int, _ out: UnsafeMutablePointer<Int32>) {
    let stop = start + n
    var r = Int(marks[start / STEP]), row = start
    while row < stop {
        let e = min(Int(end[r]), stop), v = val[r]
        for i in row..<e { out[i &- start] = v }
        row = e
        r &+= 1
    }
}
// Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de STEP si le bloc est en plages ou en
// deltas). Hors plages, écrit des groupes entiers (de 64 valeurs au niveau portable, de 16 au niveau spécialisé).
func unpack(_ c: Col, _ b: Int, _ start: Int, _ n: Int, _ out: UnsafeMutablePointer<Int32>) {
    let e = c.dir + b
    let inp = blockWords(c, b)
    let w = Int(e.pointee.width), par = Int(e.pointee.par)
    switch e.pointee.enc {
    case ENC_FOR:
        unpackValues(inp + (start / 64) * w, w, n, Int32(truncatingIfNeeded: e.pointee.min), out)
    case ENC_DICT:  // le dictionnaire, complété à un mot, puis les codes
        unpackValues(inp + (par + 1) / 2 + (start / 64) * w, w, n, 0, out)
        dictMap(UnsafeRawPointer(inp).assumingMemoryBound(to: Int32.self), out, n)
    case ENC_RLE:  // jalons, valeurs, fins
        let marks = UnsafeRawPointer(inp).assumingMemoryBound(to: UInt32.self)
        fillRuns(marks, UnsafeRawPointer(marks + BLOCK / STEP).assumingMemoryBound(to: Int32.self),
                 marks + BLOCK / STEP + par, start, n, out)
    default:  // deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts
        let first = UnsafeRawPointer(inp).assumingMemoryBound(to: Int32.self)
        let dmin = first[BLOCK / STEP]
        let deltas = inp + (BLOCK / STEP + 2) / 2
        var o = 0
        while o < n {  // vecteur par vecteur : chacun repart de son jalon
            let m = min(n - o, STEP)
            unpackValues(deltas + ((start + o) / 64) * w, w, m, dmin, out + o)
            prefixSum(out + o, m, first[(start + o) / STEP])
            o += STEP
        }
    }
}
// Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : out[i] est celle de pos[i].
// Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp.
func unpackSel(_ c: Col, _ b: Int, _ pos: UnsafePointer<Int32>, _ n: Int, _ out: UnsafeMutablePointer<Int32>,
               _ tmp: UnsafeMutablePointer<Int32>) {
    let e = c.dir + b
    let inp = blockWords(c, b)
    let w = Int(e.pointee.width)
    if e.pointee.enc == ENC_FOR {
        selValues(inp, w, Int32(truncatingIfNeeded: e.pointee.min), pos, n, out)
    } else if e.pointee.enc == ENC_DICT {
        selValues(inp + (Int(e.pointee.par) + 1) / 2, w, 0, pos, n, out)
        dictMap(UnsafeRawPointer(inp).assumingMemoryBound(to: Int32.self), out, n)
    } else {
        let count = Int(e.pointee.count)
        var cur = -1
        for i in 0..<n {
            let p = Int(pos[i]), v = p / STEP
            if v != cur {
                cur = v
                unpack(c, b, v * STEP, min(count - v * STEP, STEP), tmp)
            }
            out[i] = tmp[p - v * STEP]
        }
    }
}

// ------------------------------------------------------------------------------------------------ hachage
@inline(__always) func rotl(_ x: UInt64, _ r: UInt64) -> UInt64 { (x &<< r) | (x &>> (64 &- r)) }
@inline(__always) func load64(_ p: UnsafePointer<UInt8>) -> UInt64 { UnsafeRawPointer(p).loadUnaligned(as: UInt64.self) }
@inline(__always) func hash64(_ k: UInt64) -> UInt64 {
    let m = k &* K1
    return m ^ (m &>> 32)
}
@inline(__always) func hashKey(_ k: Int) -> UInt64 { hash64(UInt64(bitPattern: Int64(k))) }
// Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
@inline(__always) func hashBytes(_ bytes: UnsafePointer<UInt8>, _ len: Int) -> UInt64 {
    var p = bytes, n = len
    var h1 = K1 ^ UInt64(truncatingIfNeeded: n), h2 = K2
    while n >= 16 {
        h1 = (rotl(h1, 5) ^ load64(p)) &* K1
        h2 = (rotl(h2, 5) ^ load64(p + 8)) &* K2
        p += 16
        n -= 16
    }
    if n >= 8 {
        h1 = (rotl(h1, 5) ^ load64(p)) &* K1
        p += 8
        n -= 8
    }
    if n != 0 { h2 = (rotl(h2, 5) ^ (load64(p) & (((1 as UInt64) &<< UInt64(truncatingIfNeeded: 8 * n)) &- 1))) &* K2 }
    var h = (h1 ^ rotl(h2, 32)) &* K1
    h ^= h &>> 32
    return h != 0 ? h : 1  // 0 marque une case vide
}
@inline(__always) func partOf(_ h: UInt64) -> Int { Int(truncatingIfNeeded: h &>> UInt64(64 - PBITS)) }

// ------------------------------------------------------------------------------------------------ table de hachage
// Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case ; doublement
// quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide.
struct Cell {
    var key: Int, val: Int
}
struct Map {
    var cells: UnsafeMutablePointer<Cell>! = nil
    var mask = 0, count = 0
    var arena: UnsafeMutablePointer<Arena>! = nil
}

func mapInit(_ m: inout Map, _ a: UnsafeMutablePointer<Arena>, _ cap: Int) {
    m.arena = a
    m.mask = cap - 1
    m.count = 0
    m.cells = arenaNew(a, cap, Cell.self)
    memset(m.cells, 0xFF, cap * MemoryLayout<Cell>.stride)
}
func pow2For(_ n: Int) -> Int {  // capacité pour n clés : au moins le double, 16 au moins
    var cap = 16
    while cap < 2 * n { cap *= 2 }
    return cap
}
// Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés ; elle double
// ensuite à la demande.
func pow2Start(_ n: Int) -> Int { pow2For(n / 8) }
@inline(__always) func mapFindH(_ m: Map, _ key: Int, _ h: UInt64) -> UnsafeMutablePointer<Cell>? {  // h : hachage de la clé
    var i = Int(truncatingIfNeeded: h) & m.mask
    while true {
        let c = m.cells + i
        if c.pointee.key == key { return c }
        if c.pointee.key == -1 { return nil }
        i = (i &+ 1) & m.mask
    }
}
@inline(__always) func mapFind(_ m: Map, _ key: Int) -> UnsafeMutablePointer<Cell>? { mapFindH(m, key, hashKey(key)) }
// Les doublements rendent une nouvelle table au lieu de modifier la leur : une structure dont l'adresse part dans
// une fonction non intégrée resterait en mémoire dans les boucles qui l'emploient.
@inline(never) func mapGrown(_ old: Map) -> Map {
    var m = Map()
    mapInit(&m, old.arena, 2 * (old.mask + 1))
    for j in 0...old.mask where old.cells[j].key != -1 {
        var i = Int(truncatingIfNeeded: hashKey(old.cells[j].key)) & m.mask
        while m.cells[i].key != -1 { i = (i &+ 1) & m.mask }
        m.cells[i] = old.cells[j]
    }
    m.count = old.count
    return m
}
// Rend la case de la clé, créée avec la valeur 0 si elle manquait (fresh le dit).
@inline(__always) func mapUpsert(_ m: inout Map, _ key: Int, _ fresh: inout Bool) -> UnsafeMutablePointer<Cell> {
    if (m.count &+ 1) &* 2 > m.mask &+ 1 { m = mapGrown(m) }
    var i = Int(truncatingIfNeeded: hashKey(key)) & m.mask
    while true {
        let c = m.cells + i
        if c.pointee.key == key {
            fresh = false
            return c
        }
        if c.pointee.key == -1 {
            c.pointee.key = key
            c.pointee.val = 0
            m.count &+= 1
            fresh = true
            return c
        }
        i = (i &+ 1) & m.mask
    }
}
@inline(__always) func mapUpsert(_ m: inout Map, _ key: Int) -> UnsafeMutablePointer<Cell> {
    var fresh = false
    return mapUpsert(&m, key, &fresh)
}

// Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
// 64 bits. Un refus est sûr ; une acceptation se confirme dans la table.
struct Bloom {
    var bits: UnsafeMutablePointer<UInt64>! = nil
    var mask = 0
}
func bloomInit(_ f: inout Bloom, _ a: UnsafeMutablePointer<Arena>, _ nkeys: Int) {
    var words = 64
    while words * 4 < nkeys { words *= 2 }
    f.bits = arenaNew(a, words, UInt64.self)
    memset(f.bits, 0, words * 8)
    f.mask = words - 1
}
@inline(__always) func bloomBits(_ h: UInt64) -> UInt64 { ((1 as UInt64) &<< (h & 63)) | ((1 as UInt64) &<< ((h &>> 6) & 63)) }
@inline(__always) func bloomAdd(_ f: Bloom, _ h: UInt64) { f.bits[Int(truncatingIfNeeded: h &>> 12) & f.mask] |= bloomBits(h) }
@inline(__always) func bloomTest(_ f: Bloom, _ h: UInt64) -> Bool {
    let m = bloomBits(h)
    return (f.bits[Int(truncatingIfNeeded: h &>> 12) & f.mask] & m) == m
}

// Même table pour des clés faites d'un entier et d'une chaîne : la case garde le hachage, l'entier, la position
// et la longueur de la chaîne, et un compte. Hachage nul : case vide.
struct SCell {
    var hash: UInt64
    var ikey: Int, ref: Int
    var len: UInt32, count: UInt32
}
struct SMap {
    var cells: UnsafeMutablePointer<SCell>! = nil
    var mask = 0, n = 0
    var arena: UnsafeMutablePointer<Arena>! = nil
    var bytes: UnsafePointer<UInt8>! = nil
}

func smapInit(_ m: inout SMap, _ a: UnsafeMutablePointer<Arena>, _ cap: Int, _ bytes: UnsafePointer<UInt8>) {
    m.arena = a
    m.mask = cap - 1
    m.n = 0
    m.bytes = bytes
    m.cells = arenaNew(a, cap, SCell.self)
    memset(m.cells, 0, cap * MemoryLayout<SCell>.stride)
}
@inline(never) func smapGrown(_ old: SMap) -> SMap {
    var m = SMap()
    smapInit(&m, old.arena, 2 * (old.mask + 1), old.bytes)
    for j in 0...old.mask where old.cells[j].hash != 0 {
        var i = Int(truncatingIfNeeded: old.cells[j].hash) & m.mask
        while m.cells[i].hash != 0 { i = (i &+ 1) & m.mask }
        m.cells[i] = old.cells[j]
    }
    m.n = old.n
    return m
}
@inline(__always) func smapAdd(_ m: inout SMap, _ hash: UInt64, _ ikey: Int, _ ref: Int, _ len: UInt32) {
    if (m.n &+ 1) &* 2 > m.mask &+ 1 { m = smapGrown(m) }
    var i = Int(truncatingIfNeeded: hash) & m.mask
    while true {
        let c = m.cells + i
        if c.pointee.hash == hash && c.pointee.ikey == ikey && c.pointee.len == len
            && memcmp(m.bytes + c.pointee.ref, m.bytes + ref, Int(len)) == 0 {
            c.pointee.count &+= 1
            return
        }
        if c.pointee.hash == 0 {
            c.pointee = SCell(hash: hash, ikey: ikey, ref: ref, len: len, count: 1)
            m.n &+= 1
            return
        }
        i = (i &+ 1) & m.mask
    }
}

// ------------------------------------------------------------------------------------------------ partitions
// Les tampons eux-mêmes (Parts) sont dans le fichier du niveau.
struct Agg1 {  // un groupe de T1
    var qty = 0, base = 0, discPrice = 0, charge = 0, disc = 0, count = 0, pad0 = 0, pad1 = 0
}
struct PChunk {  // 64 octets
    var next: UnsafeMutablePointer<PChunk>?
    var used: UInt32, pad: UInt32
    var f0: Int, f1: Int, f2: Int, f3: Int, f4: Int, f5: Int
}

func partsCount(_ p: UnsafePointer<Parts>, _ nt: Int, _ k: Int) -> Int {
    var n = 0
    for t in 0..<nt {
        var c = p[t].head[k]
        while let ch = c {
            n += Int(ch.pointee.used) / p[t].tsize
            c = ch.pointee.next
        }
    }
    return n
}
// Parcours des tuples (de type T) de la partition k dans les tampons de tous les fils ; end est la fin du morceau
// en cours, que le niveau spécialisé lit pour précharger les tuples à venir.
struct PartsIter<T> {
    var p: UnsafePointer<T>, end: UnsafePointer<T>
    var chunk: UnsafeMutablePointer<PChunk>? = nil
    var t = -1
    let parts: UnsafePointer<Parts>
    let nt: Int, k: Int

    init(_ parts: UnsafePointer<Parts>, _ nt: Int, _ k: Int) {
        self.parts = parts
        self.nt = nt
        self.k = k
        p = UnsafeRawPointer(parts).assumingMemoryBound(to: T.self)
        end = p
    }
    @inline(__always) mutating func next() -> UnsafePointer<T>? {
        if p == end {
            guard let it = advanced() else { return nil }
            self = it
        }
        let r = p
        p += 1
        return r
    }
    @inline(never) func advanced() -> PartsIter<T>? {  // au morceau suivant, ou au premier morceau du fil suivant
        var it = self
        var c = chunk?.pointee.next
        while true {
            if let ch = c {
                if ch.pointee.used != 0 {
                    it.chunk = ch
                    let first = UnsafeRawPointer(ch + 1)
                    it.p = first.assumingMemoryBound(to: T.self)
                    it.end = (first + Int(ch.pointee.used)).assumingMemoryBound(to: T.self)
                    return it
                }
                c = ch.pointee.next
            } else {
                it.t += 1
                if it.t >= nt { return nil }
                c = parts[it.t].head[k]
            }
        }
    }
}

// ------------------------------------------------------------------------------------------------ état des fils
struct Scratch {
    let a, b, c, d, e, f, g, sel, sel2, sel3, pos: UnsafeMutablePointer<Int32>
    let x, y: UnsafeMutablePointer<Int>
    let h: UnsafeMutablePointer<UInt64>
    let len, rows, tmp: UnsafeMutablePointer<Int32>

    init() {
        let m = hugeAlloc(11 * 4 * VEC + 3 * 8 * VEC + 2 * 4 * BLOCK + 4 * STEP)
        func ints(_ i: Int) -> UnsafeMutablePointer<Int32> { (m + 4 * VEC * i).assumingMemoryBound(to: Int32.self) }
        a = ints(0); b = ints(1); c = ints(2); d = ints(3); e = ints(4); f = ints(5); g = ints(6)
        sel = ints(7); sel2 = ints(8); sel3 = ints(9); pos = ints(10)
        x = (m + 4 * VEC * 11).assumingMemoryBound(to: Int.self)
        y = (m + 4 * VEC * 13).assumingMemoryBound(to: Int.self)
        h = (m + 4 * VEC * 15).assumingMemoryBound(to: UInt64.self)
        len = ints(17)
        rows = (m + 4 * VEC * 17 + 4 * BLOCK).assumingMemoryBound(to: Int32.self)
        tmp = (m + 4 * VEC * 17 + 8 * BLOCK).assumingMemoryBound(to: Int32.self)
    }
}
nonisolated(unsafe) var NT = 1
nonisolated(unsafe) let arena = zalloc(MAXT, Arena.self)
nonisolated(unsafe) let scratch = UnsafeMutablePointer<Scratch>.allocate(capacity: MAXT)
nonisolated(unsafe) let parts = zalloc(MAXT, Parts.self), parts2 = zalloc(MAXT, Parts.self)

// Liste d'entiers de 64 bits dans une arène.
struct List {
    var v: UnsafeMutablePointer<Int>! = nil
    var n = 0, cap = 0
    var a: UnsafeMutablePointer<Arena>! = nil
    init(_ a: UnsafeMutablePointer<Arena>) { self.a = a }
}
@inline(never) func listGrown(_ old: List) -> List {
    var l = old
    l.cap = old.cap != 0 ? 2 * old.cap : 1024
    l.v = arenaNew(old.a, l.cap, Int.self)
    if old.n != 0 { memcpy(l.v, old.v, old.n * 8) }
    return l
}
@inline(__always) func listPush(_ l: inout List, _ x: Int) {
    if l.n == l.cap { l = listGrown(l) }
    l.v[l.n] = x
    l.n &+= 1
}

// ------------------------------------------------------------------------------------------------ résultat
nonisolated(unsafe) var res: UnsafeMutablePointer<UInt8>? = nil
nonisolated(unsafe) var resLen = 0, resCap = 0
func outBytes(_ p: UnsafeRawPointer, _ n: Int) {
    if resLen + n > resCap {
        resCap = 2 * (resLen + n) + 4096
        res = realloc(res, resCap)!.assumingMemoryBound(to: UInt8.self)
    }
    memcpy(res! + resLen, p, n)
    resLen += n
}
func out(_ text: String) {
    var s = text
    s.withUTF8 { if $0.count > 0 { outBytes($0.baseAddress!, $0.count) } }
}
func fnv1a(_ p: UnsafePointer<UInt8>?, _ n: Int) -> UInt64 {
    var h: UInt64 = 0xCBF2_9CE4_8422_2325
    for i in 0..<n { h = (h ^ UInt64(p![i])) &* 0x100_0000_01B3 }
    return h
}
func writeAll(_ p: UnsafeRawPointer?, _ n: Int) {  // sortie standard, sans tampon
    var off = 0
    while off < n {
        let r = write(1, p! + off, n - off)
        if r <= 0 { exit(1) }
        off += r
    }
}

// ------------------------------------------------------------------------------------------------ dates
func daysFromCivil(_ year: Int, _ m: Int, _ d: Int) -> Int32 {  // jours depuis le 1er janvier 1970
    let y = m <= 2 ? year - 1 : year
    let era = (y >= 0 ? y : y - 399) / 400
    let yoe = y - era * 400
    let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
    return Int32(era * 146097 + doe - 719468)
}
nonisolated(unsafe) let yearStart = zalloc(200, Int32.self)  // premier jour de chaque année à partir de 1970
@inline(__always) func yearOf(_ starts: UnsafePointer<Int32>, _ days: Int32) -> Int {
    var y = Int(days) / 366
    while starts[y + 1] <= days { y += 1 }
    return 1970 + y
}

// ------------------------------------------------------------------------------------------------ sous-chaînes
// Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
// d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
// l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans
// une ligne, et une ligne compte une fois.
let ONES: UInt64 = 0x0101_0101_0101_0101
let HIGHS: UInt64 = 0x8080_8080_8080_8080
@inline(__always) func zeroBytes(_ x: UInt64) -> UInt64 {  // bit de poids fort de chaque octet nul de x, exactement
    ~(((x & ~HIGHS) &+ ~HIGHS) | x) & HIGHS
}
func searchBlock(_ buf: UnsafePointer<UInt8>, _ nbytes: Int, _ len: UnsafePointer<Int32>, _ needle: UnsafePointer<UInt8>,
                 _ m: Int, _ rows: UnsafeMutablePointer<Int32>) -> Int {
    var r = 0, k = 0
    var rowEnd = nbytes != 0 ? Int(len[0]) : 0
    let first = ONES &* UInt64(needle[0]), last = ONES &* UInt64(needle[m - 1])
    let stop = nbytes >= m ? nbytes - m + 1 : 0  // positions de départ possibles : [0, stop)
    var i = 0
    while i < stop {
        var cand: UInt64 = 0
        var step = 8, shift = 3  // un bit candidat par octet du mot : rang du bit / 8
#if SPECIAL
        // 64 positions d'un coup, un bit candidat par position ; la boucle ne s'arrête qu'à une candidate
        while i + SEARCH_STEP + m - 1 <= nbytes {
            cand = searchCandidates(buf + i, m, needle[0], needle[m - 1])
            if cand != 0 { break }
            i &+= SEARCH_STEP
        }
        if cand != 0 {
            step = SEARCH_STEP
            shift = 0
        }
#endif
        if cand == 0 {
            // boucle serrée sur les mots sans candidate
            while i &+ 8 <= stop {
                cand = zeroBytes((load64(buf + i) ^ first) | (load64(buf + i + m - 1) ^ last))
                if cand != 0 { break }
                i &+= 8
            }
            if cand == 0 {  // fin du bloc : moins de 8 positions, octet par octet
                for j in i..<stop where buf[j] == needle[0] && buf[j + m - 1] == needle[m - 1] {
                    cand |= (0x80 as UInt64) &<< UInt64(truncatingIfNeeded: 8 * (j - i))
                }
            }
        }
        var next = i + step
        while cand != 0 {
            let at = i + (cand.trailingZeroBitCount >> shift)
            cand &= cand &- 1
            if memcmp(buf + at + 1, needle + 1, m - 2) != 0 { continue }
            while rowEnd <= at {
                r += 1
                rowEnd += Int(len[r])
            }
            if at + m <= rowEnd {  // la suite de la ligne est sautée
                rows[k] = Int32(truncatingIfNeeded: r)
                k += 1
                next = rowEnd
                break
            }
        }
        i = next
    }
    return k
}
// Longueurs d'un bloc de chaînes (dans len) ; rend le nombre de ses octets.
func blockLengths(_ c: Col, _ b: Int, _ len: UnsafeMutablePointer<Int32>) -> Int {
    let n = Int(c.dir[b].count)
    unpack(c, b, 0, n, len)
    var total = 0
    for i in 0..<n { total &+= Int(len[i]) }
    return total
}

// ------------------------------------------------------------------------------------------------ dix premiers
struct Top {
    var count: UInt32, len: UInt32
    var ikey: Int, ref: Int
}
// Ordre : compte décroissant, entier croissant, chaîne croissante.
@inline(__always) func topBefore(_ a: Top, _ b: Top, _ bytes: UnsafePointer<UInt8>) -> Bool {
    if a.count != b.count { return a.count > b.count }
    if a.ikey != b.ikey { return a.ikey < b.ikey }
    let c = memcmp(bytes + a.ref, bytes + b.ref, Int(min(a.len, b.len)))
    return c != 0 ? c < 0 : a.len < b.len
}
func topAdd(_ t: UnsafeMutablePointer<Top>, _ n: inout Int, _ x: Top, _ bytes: UnsafePointer<UInt8>) {
    if n == 10 && !topBefore(x, t[9], bytes) { return }
    var i = 9
    if n < 10 {
        i = n
        n += 1
    }
    while i > 0 && topBefore(x, t[i - 1], bytes) {
        t[i] = t[i - 1]
        i -= 1
    }
    t[i] = x
}

// ================================================================================================ T1 (TPC-H Q1)
struct T1State {
    var ship = Col(), rf = Col(), ls = Col(), qty = Col(), ext = Col(), disc = Col(), tax = Col()
    var cut: Int32 = 0
    var agg = zalloc(MAXT * 6, Agg1.self)
}
nonisolated(unsafe) var t1 = T1State()

func t1Task(_ tid: Int) {
    let q = t1, s = scratch[tid]
    withUnsafeTemporaryAllocation(of: Agg1.self, capacity: 6) { groups in
        let agg = groups.baseAddress!
        agg.initialize(repeating: Agg1(), count: 6)
        while true {
            let b = take()
            if b < 0 { break }
            let e = q.ship.dir + b
            if e.pointee.min > Int64(q.cut) { continue }   // bloc exclu par sa carte de zones
            let all = e.pointee.max <= Int64(q.cut)        // bloc retenu en entier : le filtre n'est pas évalué
            let count = Int(e.pointee.count)
            for st in stride(from: 0, to: count, by: VEC) {
                let n = min(count - st, VEC)
                unpack(q.rf, b, st, n, s.a)
                unpack(q.ls, b, st, n, s.b)
                unpack(q.qty, b, st, n, s.c)
                unpack(q.ext, b, st, n, s.d)
                unpack(q.disc, b, st, n, s.e)
                unpack(q.tax, b, st, n, s.f)
                for i in 0..<n { s.x[i] = Int(s.d[i]) &* Int(100 &- s.e[i]) }
                for i in 0..<n { s.y[i] = s.x[i] &* Int(100 &+ s.f[i]) }
                for i in 0..<n { s.g[i] = s.a[i] &* 2 &+ s.b[i] }
                var ship: UnsafePointer<Int32>? = nil
                if !all {
                    unpack(q.ship, b, st, n, s.pos)
                    ship = UnsafePointer(s.pos)
                }
                t1Aggregate(agg, s.g, s.c, s.d, s.e, s.x, s.y, ship, q.cut, n, s.sel)
            }
        }
        (q.agg + 6 * tid).update(from: agg, count: 6)
    }
}
func t1Open() {
    t1.ship = colOpen("lineitem", "l_shipdate"); t1.rf = colOpen("lineitem", "l_returnflag")
    t1.ls = colOpen("lineitem", "l_linestatus"); t1.qty = colOpen("lineitem", "l_quantity")
    t1.ext = colOpen("lineitem", "l_extendedprice"); t1.disc = colOpen("lineitem", "l_discount")
    t1.tax = colOpen("lineitem", "l_tax")
    t1.cut = daysFromCivil(1998, 9, 2)
}
func t1Run() {
    counterSet(t1.ship.nblocks)
    run(t1Task)
    for g in 0..<6 {
        var a = Agg1()
        for t in 0..<NT {
            let x = t1.agg[6 * t + g]
            a.qty += x.qty; a.base += x.base; a.discPrice += x.discPrice; a.charge += x.charge; a.disc += x.disc
            a.count += x.count
        }
        if a.count == 0 { continue }
        let rf = dictEntry(t1.rf, g / 2), ls = dictEntry(t1.ls, g % 2)
        outBytes(rf.bytes, rf.len); out("|"); outBytes(ls.bytes, ls.len)
        out("|\(a.qty)|\(a.base)|\(a.discPrice)|\(a.charge)|\(a.disc)|\(a.count)\n")
    }
}

// ================================================================================================ T6 (TPC-H Q6)
struct T6State {
    var ship = Col(), disc = Col(), qty = Col(), ext = Col()
    var lo: Int32 = 0, hi: Int32 = 0
    var sum = zalloc(MAXT * 8, Int.self)
}
nonisolated(unsafe) var t6 = T6State()

func t6Task(_ tid: Int) {
    let q = t6, s = scratch[tid]
    var sum = 0
    while true {
        let b = take()
        if b < 0 { break }
        let e = q.ship.dir + b
        if e.pointee.max < Int64(q.lo) || e.pointee.min >= Int64(q.hi) { continue }
        let count = Int(e.pointee.count)
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            unpack(q.ship, b, st, n, s.a)
            let k = selBetween(s.a, n, q.lo, q.hi - 1, st, s.pos)
            if k == 0 { continue }
            unpackSel(q.disc, b, s.pos, k, s.b, s.tmp)
            let k2 = keepBetween(s.b, s.pos, s.b, k, 5, 7, s.sel, s.c)
            if k2 == 0 { continue }
            unpackSel(q.qty, b, s.sel, k2, s.d, s.tmp)
            let k3 = keepBetween(s.d, s.sel, s.c, k2, Int32.min, 2399, s.sel2, s.e)
            if k3 == 0 { continue }
            unpackSel(q.ext, b, s.sel2, k3, s.f, s.tmp)
            for i in 0..<k3 { sum &+= Int(s.f[i]) &* Int(s.e[i]) }
        }
    }
    q.sum[8 * tid] = sum
}
func t6Open() {
    t6.ship = colOpen("lineitem", "l_shipdate"); t6.disc = colOpen("lineitem", "l_discount")
    t6.qty = colOpen("lineitem", "l_quantity"); t6.ext = colOpen("lineitem", "l_extendedprice")
    t6.lo = daysFromCivil(1994, 1, 1); t6.hi = daysFromCivil(1995, 1, 1)
}
func t6Run() {
    counterSet(t6.ship.nblocks)
    run(t6Task)
    var sum = 0
    for t in 0..<NT { sum += t6.sum[8 * t] }
    out("\(sum)\n")
}

// ================================================================================================ T9 (TPC-H Q9)
// 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
// 2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
// 4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
// 5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
//    commandes ; agrégat par nation et année.
struct T9Tuple {
    var okey: Int32, nation: Int32
    var amount: Int
}
struct T9Order {
    var okey: Int32, date: Int32
}
struct T9State {
    var pPartkey = Col(), pName = Col(), psPartkey = Col(), psSuppkey = Col(), psCost = Col(), sSuppkey = Col()
    var sNationkey = Col(), nNationkey = Col(), nName = Col(), lPartkey = Col(), lSuppkey = Col(), lOrderkey = Col()
    var lQty = Col(), lExt = Col(), lDisc = Col(), oOrderkey = Col(), oOrderdate = Col()
    var l1 = zalloc(MAXT, List.self), l2 = zalloc(MAXT, List.self)  // listes des fils
    var part = Map(), ps = Map(), supp = Map()
    var agg = zalloc(MAXT, Map.self)
    var fpart = Bloom()
}
nonisolated(unsafe) var t9 = T9State()
let GREEN: StaticString = "green"

func t9PartTask(_ tid: Int) {
    let q = t9, s = scratch[tid]
    var l1 = List(arena + tid)
    while true {
        let b = take()
        if b < 0 { break }
        let nbytes = blockLengths(q.pName, b, s.len)
        let k = searchBlock(q.pName.aux + Int(q.pName.dir[b].auxOff), nbytes, s.len, GREEN.utf8Start, 5, s.rows)
        for i in stride(from: 0, to: k, by: VEC) {
            let n = min(k - i, VEC)
            unpackSel(q.pPartkey, b, s.rows + i, n, s.a, s.tmp)
            for j in 0..<n { listPush(&l1, Int(s.a[j])) }
        }
    }
    q.l1[tid] = l1
}
// Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans l'ensemble des pièces.
@inline(__always) func t9Semi(_ part: Map, _ filter: Bloom, _ key: UnsafePointer<Int32>, _ n: Int, _ st: Int,
                              _ pos: UnsafeMutablePointer<Int32>, _ out: UnsafeMutablePointer<Int32>) -> Int {
    var k = 0
    for i in 0..<n {
        let h = hashKey(Int(key[i]))
        if bloomTest(filter, h) && mapFindH(part, Int(key[i]), h) != nil {
            pos[k] = Int32(truncatingIfNeeded: st &+ i)
            out[k] = key[i]
            k &+= 1
        }
    }
    return k
}
func t9PsTask(_ tid: Int) {
    let q = t9, s = scratch[tid]
    var l1 = List(arena + tid), l2 = List(arena + tid)
    while true {
        let b = take()
        if b < 0 { break }
        let count = Int(q.psPartkey.dir[b].count)
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            unpack(q.psPartkey, b, st, n, s.a)
            let k = t9Semi(q.part, q.fpart, s.a, n, st, s.pos, s.b)
            if k == 0 { continue }
            unpackSel(q.psSuppkey, b, s.pos, k, s.c, s.tmp)
            unpackSel(q.psCost, b, s.pos, k, s.d, s.tmp)
            for i in 0..<k {
                listPush(&l1, Int(s.b[i]) << 32 | Int(s.c[i]))
                listPush(&l2, Int(s.d[i]))
            }
        }
    }
    q.l1[tid] = l1
    q.l2[tid] = l2
}
func t9LineTask(_ tid: Int) {
    let q = t9, s = scratch[tid]
    let p = partsInit(parts, tid, MemoryLayout<T9Tuple>.stride)
    while true {
        let b = take()
        if b < 0 { break }
        let count = Int(q.lPartkey.dir[b].count)
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            unpack(q.lPartkey, b, st, n, s.a)
            let k = t9Semi(q.part, q.fpart, s.a, n, st, s.pos, s.b)
            if k == 0 { continue }
            unpackSel(q.lSuppkey, b, s.pos, k, s.c, s.tmp)
            unpackSel(q.lOrderkey, b, s.pos, k, s.d, s.tmp)
            unpackSel(q.lQty, b, s.pos, k, s.e, s.tmp)
            unpackSel(q.lExt, b, s.pos, k, s.f, s.tmp)
            unpackSel(q.lDisc, b, s.pos, k, s.g, s.tmp)
#if SPECIAL
            for i in 0..<k {  // les cases des deux tables sont préchargées pour tout le vecteur
                prefetch(q.ps.cells + Int(truncatingIfNeeded: hashKey(Int(s.b[i]) << 32 | Int(s.c[i]))) & q.ps.mask)
                prefetch(q.supp.cells + Int(truncatingIfNeeded: hashKey(Int(s.c[i]))) & q.supp.mask)
            }
#endif
            for i in 0..<k {
                let cost = mapFind(q.ps, Int(s.b[i]) << 32 | Int(s.c[i]))!.pointee.val
                let nation = mapFind(q.supp, Int(s.c[i]))!.pointee.val
                let t = partsPush(p, partOf(hashKey(Int(s.d[i])))).assumingMemoryBound(to: T9Tuple.self)
                t.pointee = T9Tuple(okey: s.d[i], nation: Int32(truncatingIfNeeded: nation),
                                    amount: Int(s.f[i]) &* Int(100 &- s.g[i]) &- cost &* Int(s.e[i]))
            }
        }
    }
    partsClose(p)
}
func t9OrdersTask(_ tid: Int) {
    let q = t9, s = scratch[tid]
    let p = partsInit(parts2, tid, MemoryLayout<T9Order>.stride)
    while true {
        let b = take()
        if b < 0 { break }
        let count = Int(q.oOrderkey.dir[b].count)
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            unpack(q.oOrderkey, b, st, n, s.a)
            unpack(q.oOrderdate, b, st, n, s.b)
            for i in 0..<n { s.h[i] = hashKey(Int(s.a[i])) }
            for i in 0..<n {
                let t = partsPush(p, partOf(s.h[i])).assumingMemoryBound(to: T9Order.self)
                t.pointee = T9Order(okey: s.a[i], date: s.b[i])
            }
        }
    }
    partsClose(p)
}
func t9JoinTask(_ tid: Int) {
    let a = arena + tid, nt = NT, starts = UnsafePointer(yearStart)
    var agg = Map()
    mapInit(&agg, a, 1024)
    while true {
        let k = take()
        if k < 0 { break }
        let n = partsCount(parts, nt, k)
        if n == 0 { continue }
        let tu = arenaNew(a, n, T9Tuple.self)
        let next = arenaNew(a, n, Int32.self)
        var m = Map()  // commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande
        mapInit(&m, a, pow2For(n))
        var i = 0
        var tuples = PartsIter<T9Tuple>(parts, nt, k)
        while let t = tuples.next() {
            var fresh = false
            let c = mapUpsert(&m, Int(t.pointee.okey), &fresh)
            tu[i] = t.pointee
            next[i] = fresh ? -1 : Int32(truncatingIfNeeded: c.pointee.val)
            c.pointee.val = i
            i &+= 1
        }
        var orders = PartsIter<T9Order>(parts2, nt, k)
        while let o = orders.next() {
#if SPECIAL
            if o + AHEAD < orders.end { prefetch(m.cells + Int(truncatingIfNeeded: hashKey(Int(o[AHEAD].okey))) & m.mask) }
#endif
            guard let c = mapFind(m, Int(o.pointee.okey)) else { continue }
            let year = yearOf(starts, o.pointee.date)
            var j = Int(Int32(truncatingIfNeeded: c.pointee.val))
            while j >= 0 {
                mapUpsert(&agg, Int(tu[j].nation) << 16 | year).pointee.val &+= tu[j].amount
                j = Int(next[j])
            }
        }
    }
    t9.agg[tid] = agg
}
func t9Open() {
    t9.pPartkey = colOpen("part", "p_partkey"); t9.pName = colOpen("part", "p_name")
    t9.psPartkey = colOpen("partsupp", "ps_partkey"); t9.psSuppkey = colOpen("partsupp", "ps_suppkey")
    t9.psCost = colOpen("partsupp", "ps_supplycost"); t9.sSuppkey = colOpen("supplier", "s_suppkey")
    t9.sNationkey = colOpen("supplier", "s_nationkey"); t9.nNationkey = colOpen("nation", "n_nationkey")
    t9.nName = colOpen("nation", "n_name"); t9.lPartkey = colOpen("lineitem", "l_partkey")
    t9.lSuppkey = colOpen("lineitem", "l_suppkey"); t9.lOrderkey = colOpen("lineitem", "l_orderkey")
    t9.lQty = colOpen("lineitem", "l_quantity"); t9.lExt = colOpen("lineitem", "l_extendedprice")
    t9.lDisc = colOpen("lineitem", "l_discount"); t9.oOrderkey = colOpen("orders", "o_orderkey")
    t9.oOrderdate = colOpen("orders", "o_orderdate")
}
struct T9Row {
    var name: UnsafePointer<UInt8>
    var len: Int, year: Int, sum: Int
}
func t9Run() {
    let a0 = arena, s = scratch[0]
    counterSet(t9.pName.nblocks)
    run(t9PartTask)
    var n = 0
    for t in 0..<NT { n += t9.l1[t].n }
    mapInit(&t9.part, a0, pow2For(n))
    bloomInit(&t9.fpart, a0, n)
    for t in 0..<NT {
        let l = t9.l1[t]
        for i in 0..<l.n {
            _ = mapUpsert(&t9.part, l.v[i])
            bloomAdd(t9.fpart, hashKey(l.v[i]))
        }
    }
    counterSet(t9.psPartkey.nblocks)
    run(t9PsTask)
    n = 0
    for t in 0..<NT { n += t9.l1[t].n }
    mapInit(&t9.ps, a0, pow2For(n))
    for t in 0..<NT {
        let l1 = t9.l1[t], l2 = t9.l2[t]
        for i in 0..<l1.n { mapUpsert(&t9.ps, l1.v[i]).pointee.val = l2.v[i] }
    }
    mapInit(&t9.supp, a0, pow2For(t9.sSuppkey.nrows))
    for b in 0..<t9.sSuppkey.nblocks {
        let count = Int(t9.sSuppkey.dir[b].count)
        for st in stride(from: 0, to: count, by: VEC) {
            let m = min(count - st, VEC)
            unpack(t9.sSuppkey, b, st, m, s.a)
            unpack(t9.sNationkey, b, st, m, s.b)
            for i in 0..<m { mapUpsert(&t9.supp, Int(s.a[i])).pointee.val = Int(s.b[i]) }
        }
    }
    counterSet(t9.lPartkey.nblocks)
    run(t9LineTask)
    counterSet(t9.oOrderkey.nblocks)
    run(t9OrdersTask)
    counterSet(NPART)
    run(t9JoinTask)
    // fusion ; nation -> nom ; tri par nom puis année décroissante
    var total = Map()
    mapInit(&total, a0, 1024)
    for t in 0..<NT {
        let m = t9.agg[t]
        for j in 0...m.mask where m.cells[j].key != -1 { mapUpsert(&total, m.cells[j].key).pointee.val += m.cells[j].val }
    }
    var nat = Map()
    mapInit(&nat, a0, 64)
    unpack(t9.nNationkey, 0, 0, t9.nNationkey.nrows, s.a)
    unpack(t9.nName, 0, 0, t9.nName.nrows, s.b)
    for i in 0..<t9.nNationkey.nrows { mapUpsert(&nat, Int(s.a[i])).pointee.val = Int(s.b[i]) }
    var rows: [T9Row] = []
    for j in 0...total.mask where total.cells[j].key != -1 {
        let c = total.cells[j]
        let name = dictEntry(t9.nName, mapFind(nat, c.key >> 16)!.pointee.val)
        rows.append(T9Row(name: name.bytes, len: name.len, year: c.key & 0xFFFF, sum: c.val))
    }
    rows.sort { x, y in
        let c = memcmp(x.name, y.name, min(x.len, y.len))
        if c != 0 { return c < 0 }
        if x.len != y.len { return x.len < y.len }
        return x.year > y.year
    }
    for r in rows {
        outBytes(r.name, r.len)
        out("|\(r.year)|\(r.sum)\n")
    }
}

// ================================================================================================ T18 (TPC-H Q18)
struct KeyQty {
    var key: Int32, qty: Int32
}
struct T18Row {
    var okey: Int, cust: Int, date: Int, price: Int
    var sum = 0
    var name: UnsafePointer<UInt8>? = nil
    var len = 0
}
struct T18State {
    var lOrderkey = Col(), lQty = Col(), oOrderkey = Col(), oCustkey = Col(), oOrderdate = Col(), oTotalprice = Col()
    var cCustkey = Col(), cName = Col()
    var l1 = zalloc(MAXT, List.self), l2 = zalloc(MAXT, List.self), l3 = zalloc(MAXT, List.self), l4 = zalloc(MAXT, List.self)
    var big = Map(), cust = Map()
    var sums = zalloc(MAXT, Map.self)
    var fbig = Bloom(), fcust = Bloom()
}
nonisolated(unsafe) var t18 = T18State()

func t18ScatterTask(_ tid: Int) {  // lineitem réparti par commande
    let q = t18, s = scratch[tid]
    let p = partsInit(parts, tid, MemoryLayout<KeyQty>.stride)
    while true {
        let b = take()
        if b < 0 { break }
        let count = Int(q.lOrderkey.dir[b].count)
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            unpack(q.lOrderkey, b, st, n, s.a)
            unpack(q.lQty, b, st, n, s.b)
            for i in 0..<n { s.h[i] = hashKey(Int(s.a[i])) }
            for i in 0..<n {
                let t = partsPush(p, partOf(s.h[i])).assumingMemoryBound(to: KeyQty.self)
                t.pointee = KeyQty(key: s.a[i], qty: s.b[i])
            }
        }
    }
    partsClose(p)
}
func t18AggTask(_ tid: Int) {  // une partition : somme par commande ; garde celles de plus de 300 unités
    let a = arena + tid, nt = NT
    var l1 = List(a)
    while true {
        let k = take()
        if k < 0 { break }
        var m = Map()
        mapInit(&m, a, pow2Start(partsCount(parts, nt, k)))
        var tuples = PartsIter<KeyQty>(parts, nt, k)
        while let t = tuples.next() {
#if SPECIAL
            if t + AHEAD < tuples.end { prefetch(m.cells + Int(truncatingIfNeeded: hashKey(Int(t[AHEAD].key))) & m.mask) }
#endif
            mapUpsert(&m, Int(t.pointee.key)).pointee.val &+= Int(t.pointee.qty)
        }
        for j in 0...m.mask where m.cells[j].key != -1 && m.cells[j].val > 30000 { listPush(&l1, m.cells[j].key) }
    }
    t18.l1[tid] = l1
}
func t18OrdersTask(_ tid: Int) {  // commandes retenues : client, date, prix
    let q = t18, s = scratch[tid], a = arena + tid
    var l1 = List(a), l2 = List(a), l3 = List(a), l4 = List(a)
    while true {
        let b = take()
        if b < 0 { break }
        let count = Int(q.oOrderkey.dir[b].count)
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            unpack(q.oOrderkey, b, st, n, s.a)
            let k = t9Semi(q.big, q.fbig, s.a, n, st, s.pos, s.b)
            if k == 0 { continue }
            unpackSel(q.oCustkey, b, s.pos, k, s.c, s.tmp)
            unpackSel(q.oOrderdate, b, s.pos, k, s.d, s.tmp)
            unpackSel(q.oTotalprice, b, s.pos, k, s.e, s.tmp)
            for i in 0..<k {
                listPush(&l1, Int(s.b[i])); listPush(&l2, Int(s.c[i]))
                listPush(&l3, Int(s.d[i])); listPush(&l4, Int(s.e[i]))
            }
        }
    }
    q.l1[tid] = l1; q.l2[tid] = l2; q.l3[tid] = l3; q.l4[tid] = l4
}
func t18CustTask(_ tid: Int) {  // clients de ces commandes : position et longueur de leur nom
    let q = t18, s = scratch[tid], a = arena + tid
    var l1 = List(a), l2 = List(a), l3 = List(a)
    while true {
        let b = take()
        if b < 0 { break }
        let count = Int(q.cCustkey.dir[b].count)
        var pos = Int(q.cName.dir[b].auxOff)
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            unpack(q.cCustkey, b, st, n, s.a)
            unpack(q.cName, b, st, n, s.b)
            for i in 0..<n {
                let h = hashKey(Int(s.a[i]))
                if bloomTest(q.fcust, h) && mapFindH(q.cust, Int(s.a[i]), h) != nil {
                    listPush(&l1, Int(s.a[i])); listPush(&l2, pos); listPush(&l3, Int(s.b[i]))
                }
                pos &+= Int(s.b[i])
            }
        }
    }
    q.l1[tid] = l1; q.l2[tid] = l2; q.l3[tid] = l3
}
func t18SumTask(_ tid: Int) {  // lineitem des commandes retenues : somme des quantités
    let q = t18, s = scratch[tid]
    var m = Map()
    mapInit(&m, arena + tid, 1024)
    while true {
        let b = take()
        if b < 0 { break }
        let count = Int(q.lOrderkey.dir[b].count)
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            unpack(q.lOrderkey, b, st, n, s.a)
            let k = t9Semi(q.big, q.fbig, s.a, n, st, s.pos, s.b)
            if k == 0 { continue }
            unpackSel(q.lQty, b, s.pos, k, s.c, s.tmp)
            for i in 0..<k { mapUpsert(&m, Int(s.b[i])).pointee.val &+= Int(s.c[i]) }
        }
    }
    q.sums[tid] = m
}
func t18Open() {
    t18.lOrderkey = colOpen("lineitem", "l_orderkey"); t18.lQty = colOpen("lineitem", "l_quantity")
    t18.oOrderkey = colOpen("orders", "o_orderkey"); t18.oCustkey = colOpen("orders", "o_custkey")
    t18.oOrderdate = colOpen("orders", "o_orderdate"); t18.oTotalprice = colOpen("orders", "o_totalprice")
    t18.cCustkey = colOpen("customer", "c_custkey"); t18.cName = colOpen("customer", "c_name")
}
func t18Run() {
    let a0 = arena
    // 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
    counterSet(t18.lOrderkey.nblocks)
    run(t18ScatterTask)
    counterSet(NPART)
    run(t18AggTask)
    var n = 0
    for t in 0..<NT { n += t18.l1[t].n }
    mapInit(&t18.big, a0, pow2For(n))
    bloomInit(&t18.fbig, a0, n)
    for t in 0..<NT {
        let l = t18.l1[t]
        for i in 0..<l.n {
            _ = mapUpsert(&t18.big, l.v[i])
            bloomAdd(t18.fbig, hashKey(l.v[i]))
        }
    }
    // 4. leurs lignes dans orders
    counterSet(t18.oOrderkey.nblocks)
    run(t18OrdersTask)
    var rows: [T18Row] = []
    mapInit(&t18.cust, a0, pow2For(n))
    bloomInit(&t18.fcust, a0, n)
    for t in 0..<NT {
        let l1 = t18.l1[t], l2 = t18.l2[t], l3 = t18.l3[t], l4 = t18.l4[t]
        for i in 0..<l1.n {
            rows.append(T18Row(okey: l1.v[i], cust: l2.v[i], date: l3.v[i], price: l4.v[i]))
            _ = mapUpsert(&t18.cust, l2.v[i])
            bloomAdd(t18.fcust, hashKey(l2.v[i]))
        }
    }
    // 5. leurs clients ; 6. leurs lignes dans lineitem
    counterSet(t18.cCustkey.nblocks)
    run(t18CustTask)
    var name = Map()  // client -> rang dans les listes des fils
    mapInit(&name, a0, pow2For(n))
    var pos = List(a0), len = List(a0)
    for t in 0..<NT {
        let l1 = t18.l1[t], l2 = t18.l2[t], l3 = t18.l3[t]
        for i in 0..<l1.n {
            mapUpsert(&name, l1.v[i]).pointee.val = pos.n
            listPush(&pos, l2.v[i]); listPush(&len, l3.v[i])
        }
    }
    counterSet(t18.lOrderkey.nblocks)
    run(t18SumTask)
    for i in 0..<rows.count {
        for t in 0..<NT {
            if let c = mapFind(t18.sums[t], rows[i].okey) { rows[i].sum += c.pointee.val }
        }
        let j = mapFind(name, rows[i].cust)!.pointee.val
        rows[i].name = t18.cName.aux + pos.v[j]
        rows[i].len = len.v[j]
    }
    rows.sort { x, y in  // prix décroissant, date, commande
        if x.price != y.price { return x.price > y.price }
        if x.date != y.date { return x.date < y.date }
        return x.okey < y.okey
    }
    for r in rows.prefix(100) {
        outBytes(r.name!, r.len)
        out("|\(r.cust)|\(r.okey)|\(r.date)|\(r.price)|\(r.sum)\n")
    }
}

// ================================================================================================ TS (tri de orders)
// Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
// bits hauts, date sur les 16 bits bas), puis clé de commande.
let TS_RANKS = 10_000  // rangs par ligne du résultat
struct TSTuple: Comparable {
    var key: Int, okey: Int
    @inline(__always) static func < (a: TSTuple, b: TSTuple) -> Bool { a.key < b.key || (a.key == b.key && a.okey < b.okey) }
}
struct TSState {
    var price = Col(), date = Col(), okey = Col()
    var pmax = 0, total = 0, nblocks = 0
    var shift = 0                         // partition : écart au prix maximal >> shift
    var base = zalloc(NPART, Int.self)    // rang de départ de chaque partition
    // par fil et par bloc de rangs : somme, dernière ligne
    var sum = zalloc(MAXT, UnsafeMutablePointer<Int>?.self), lkey = zalloc(MAXT, UnsafeMutablePointer<Int>?.self),
        lokey = zalloc(MAXT, UnsafeMutablePointer<Int>?.self)
}
nonisolated(unsafe) var ts = TSState()

func tsScatterTask(_ tid: Int) {  // tuples répartis par plages de prix
    let q = ts, s = scratch[tid]
    let p = partsInit(parts, tid, MemoryLayout<TSTuple>.stride)
    while true {
        let b = take()
        if b < 0 { break }
        let count = Int(q.price.dir[b].count)
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            unpack(q.price, b, st, n, s.a)
            unpack(q.date, b, st, n, s.b)
            unpack(q.okey, b, st, n, s.c)
            for i in 0..<n { s.x[i] = q.pmax &- Int(s.a[i]) }
            for i in 0..<n {
                let t = partsPush(p, s.x[i] &>> q.shift).assumingMemoryBound(to: TSTuple.self)
                t.pointee = TSTuple(key: s.x[i] &<< 16 | Int(s.b[i]), okey: Int(s.c[i]))
            }
        }
    }
    partsClose(p)
}
/// Tri d'une partition (SPEC 4.8), générique : la comparaison est celle du type (`Comparable`), que le compilateur
/// spécialise et intègre en ligne.
func quickSort<T: Comparable>(_ first: UnsafeMutablePointer<T>, _ count: Int) {
    var a = first, n = count
    while n > 24 {
        let m = n / 2, l = n - 1
        if a[m] < a[0] { let x = a[0]; a[0] = a[m]; a[m] = x }
        if a[l] < a[0] { let x = a[0]; a[0] = a[l]; a[l] = x }
        if a[l] < a[m] { let x = a[m]; a[m] = a[l]; a[l] = x }
        let pivot = a[m]
        var i = 0, j = n - 1
        while true {
            repeat { i &+= 1 } while a[i] < pivot
            repeat { j &-= 1 } while pivot < a[j]
            if i >= j { break }
            let x = a[i]; a[i] = a[j]; a[j] = x
        }
        let left = j + 1  // a[0..<left] <= pivot <= a[left..<n]
        if left < n - left {
            quickSort(a, left)
            a += left
            n -= left
        } else {
            quickSort(a + left, n - left)
            n = left
        }
    }
    var i = 1
    while i < n {
        let x = a[i]
        var j = i
        while j > 0 && x < a[j - 1] {
            a[j] = a[j - 1]
            j &-= 1
        }
        a[j] = x
        i &+= 1
    }
}
func tsSortTask(_ tid: Int) {  // une partition : recopiée, triée, puis parcourue avec le rang de chaque ligne
    let q = ts, a = arena + tid, nt = NT
    let sum = arenaNew(a, q.nblocks, Int.self), lkey = arenaNew(a, q.nblocks, Int.self), lokey = arenaNew(a, q.nblocks, Int.self)
    q.sum[tid] = sum
    q.lkey[tid] = lkey
    q.lokey[tid] = lokey
    for b in 0..<q.nblocks {
        sum[b] = 0
        lokey[b] = -1
    }
    while true {
        let k = take()
        if k < 0 { break }
        let n = partsCount(parts, nt, k)
        if n == 0 { continue }
        let tu = arenaNew(a, n, TSTuple.self)
        var i = 0
        var tuples = PartsIter<TSTuple>(parts, nt, k)
        while let t = tuples.next() {
            tu[i] = t.pointee
            i &+= 1
        }
        quickSort(tu, n)
        var r = q.base[k]  // rang de la ligne qui précède la partition
        for i in 0..<n {
            r &+= 1
            let b = (r - 1) / TS_RANKS
            sum[b] &+= r &* (tu[i].okey % 1000)
            if r % TS_RANKS == 0 || r == q.total {
                lkey[b] = tu[i].key
                lokey[b] = tu[i].okey
            }
        }
    }
}
func tsOpen() {
    ts.price = colOpen("orders", "o_totalprice"); ts.date = colOpen("orders", "o_orderdate")
    ts.okey = colOpen("orders", "o_orderkey")
    var pmin = Int.max
    ts.pmax = Int.min
    for b in 0..<ts.price.nblocks {  // bornes du prix : cartes de zones
        pmin = min(pmin, Int(ts.price.dir[b].min))
        ts.pmax = max(ts.pmax, Int(ts.price.dir[b].max))
    }
    ts.total = ts.price.nrows
    ts.nblocks = (ts.total + TS_RANKS - 1) / TS_RANKS
    ts.shift = 0
    while (ts.pmax - pmin) >> ts.shift >= NPART { ts.shift += 1 }
}
func tsRun() {
    counterSet(ts.price.nblocks)
    run(tsScatterTask)
    var rank = 0
    for k in 0..<NPART {
        ts.base[k] = rank
        rank += partsCount(parts, NT, k)
    }
    counterSet(NPART)
    run(tsSortTask)
    for b in 0..<ts.nblocks {
        var sum = 0, key = 0, okey = -1
        for t in 0..<NT {
            sum &+= ts.sum[t]![b]
            if ts.lokey[t]![b] >= 0 {
                key = ts.lkey[t]![b]
                okey = ts.lokey[t]![b]
            }
        }
        out("\(min((b + 1) * TS_RANKS, ts.total))|\(okey)|\(ts.pmax - (key >> 16))|\(key & 0xFFFF)|\(sum)\n")
    }
}

// ================================================================================================ C4
struct C4State {
    var uid = Col()
    var count = zalloc(MAXT * 8, Int.self), minus1 = zalloc(MAXT * 8, Int.self)
}
nonisolated(unsafe) var c4 = C4State()

func c4ScatterTask(_ tid: Int) {
    let q = c4, s = scratch[tid]
    let p = partsInit(parts, tid, 8)
    while true {
        let b = take()
        if b < 0 { break }
        let count = Int(q.uid.dir[b].count)
        let v = UnsafeRawPointer(blockWords(q.uid, b)).assumingMemoryBound(to: Int.self)  // 64 bits : valeurs telles quelles
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            for i in 0..<n { s.h[i] = hashKey(v[st + i]) }
            for i in 0..<n { partsPush(p, partOf(s.h[i])).assumingMemoryBound(to: Int.self).pointee = v[st + i] }
        }
    }
    partsClose(p)
}
func c4CountTask(_ tid: Int) {
    let q = c4, a = arena + tid, nt = NT
    var count = 0, minus1 = 0
    while true {
        let k = take()
        if k < 0 { break }
        var m = Map()
        mapInit(&m, a, pow2Start(partsCount(parts, nt, k)))
        var tuples = PartsIter<Int>(parts, nt, k)
        while let t = tuples.next() {
#if SPECIAL
            if t + AHEAD < tuples.end { prefetch(m.cells + Int(truncatingIfNeeded: hashKey(t[AHEAD])) & m.mask) }
#endif
            if t.pointee == -1 { minus1 = 1 }  // la valeur qui marque les cases vides est comptée à part
            else { _ = mapUpsert(&m, t.pointee) }
        }
        count += m.count
    }
    q.count[8 * tid] = count
    q.minus1[8 * tid] = minus1
}
func c4Open() { c4.uid = colOpen("hits", "UserID") }
func c4Run() {
    counterSet(c4.uid.nblocks)
    run(c4ScatterTask)
    counterSet(NPART)
    run(c4CountTask)
    var count = 0, minus1 = 0
    for t in 0..<NT {
        count += c4.count[8 * t]
        minus1 |= c4.minus1[8 * t]
    }
    out("\(count + minus1)\n")
}

// ================================================================================================ agrégations par chaîne
// C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
// fil garde ses dix premiers groupes.
struct STuple {
    var hash: UInt64
    var ikey: Int, ref: Int
    var len: UInt32, pad: UInt32
}
struct CSState {
    var str = Col(), uid = Col(), counter = Col(), date = Col(), dch = Col(), refresh = Col()
    var mode = 0  // 12, 16, 33, 36
    var lo: Int32 = 0, hi: Int32 = 0
    var top = zalloc(MAXT * 10, Top.self), topN = zalloc(MAXT * 8, Int.self)
}
nonisolated(unsafe) var cs = CSState()

func csScatterTask(_ tid: Int) {
    let q = cs, s = scratch[tid]
    let p = partsInit(parts, tid, MemoryLayout<STuple>.stride)
    let bytes = q.str.aux!, mode = q.mode
    while true {
        let b = take()
        if b < 0 { break }
        let count = Int(q.str.dir[b].count)
        if mode == 36 {  // cartes de zones : compteur et date
            let ec = q.counter.dir + b, ed = q.date.dir + b
            if ec.pointee.min > 62 || ec.pointee.max < 62 { continue }
            if ed.pointee.max < Int64(q.lo) || ed.pointee.min > Int64(q.hi) { continue }
        }
        let uid = mode == 16 ? UnsafeRawPointer(blockWords(q.uid, b)).assumingMemoryBound(to: Int.self) : nil
        var pos = Int(q.str.dir[b].auxOff)
        for st in stride(from: 0, to: count, by: VEC) {
            let n = min(count - st, VEC)
            unpack(q.str, b, st, n, s.a)  // longueurs
            for i in 0..<n {
                s.x[i] = pos
                pos &+= Int(s.a[i])
            }
            var k = 0
            if mode == 36 {
                unpack(q.counter, b, st, n, s.b)
                k = selBetween(s.b, n, 62, 62, st, s.pos)
                if k == 0 { continue }
                unpackSel(q.date, b, s.pos, k, s.c, s.tmp)
                unpackSel(q.dch, b, s.pos, k, s.d, s.tmp)
                unpackSel(q.refresh, b, s.pos, k, s.e, s.tmp)
                var k2 = 0
                for i in 0..<k {
                    let j = Int(s.pos[i]) &- st
                    s.sel[k2] = Int32(truncatingIfNeeded: j)
                    k2 &+= bit(s.c[i] >= q.lo) & bit(s.c[i] <= q.hi) & bit(s.d[i] == 0) & bit(s.e[i] == 0) & bit(s.a[j] > 0)
                }
                k = k2
            } else if mode == 12 {
                k = selBetween(s.a, n, 1, Int32.max, 0, s.sel)
            } else {
                for i in 0..<n { s.sel[i] = Int32(truncatingIfNeeded: i) }
                k = n
            }
            for j in 0..<k {
                let i = Int(s.sel[j])
                s.h[j] = hashBytes(bytes + s.x[i], Int(s.a[i]))
            }
            if let uid {
                for j in 0..<k {
                    let h = hash64(s.h[j] ^ (UInt64(bitPattern: Int64(uid[st + Int(s.sel[j])])) &* K2))
                    s.h[j] = h != 0 ? h : 1
                }
            }
            for j in 0..<k {
                let i = Int(s.sel[j])
                let t = partsPush(p, partOf(s.h[j])).assumingMemoryBound(to: STuple.self)
                t.pointee = STuple(hash: s.h[j], ikey: uid.map { $0[st + i] } ?? 0, ref: s.x[i],
                                   len: UInt32(truncatingIfNeeded: s.a[i]), pad: 0)
            }
        }
    }
    partsClose(p)
}
func csAggTask(_ tid: Int) {
    let q = cs, a = arena + tid, nt = NT
    let top = q.top + 10 * tid, bytes = q.str.aux!
    var topN = 0
    while true {
        let k = take()
        if k < 0 { break }
        var m = SMap()
        smapInit(&m, a, pow2Start(partsCount(parts, nt, k)), bytes)
        var tuples = PartsIter<STuple>(parts, nt, k)
        while let t = tuples.next() {
#if SPECIAL
            if t + AHEAD < tuples.end {  // à AHEAD tuples : la case et les octets du tuple ; à mi-distance : les octets de la case
                prefetch(m.cells + Int(truncatingIfNeeded: t[AHEAD].hash) & m.mask)
                prefetch(bytes + t[AHEAD].ref)
                let c = m.cells + Int(truncatingIfNeeded: t[AHEAD / 2].hash) & m.mask
                if c.pointee.hash == t[AHEAD / 2].hash { prefetch(bytes + c.pointee.ref) }
            }
#endif
            smapAdd(&m, t.pointee.hash, t.pointee.ikey, t.pointee.ref, t.pointee.len)
        }
        for j in 0...m.mask where m.cells[j].hash != 0 {
            let c = m.cells[j]
            topAdd(top, &topN, Top(count: c.count, len: c.len, ikey: c.ikey, ref: c.ref), bytes)
        }
    }
    q.topN[8 * tid] = topN
}
func csOpen(_ mode: Int) {
    cs.mode = mode
    cs.str = colOpen("hits", mode == 12 || mode == 16 ? "SearchPhrase" : "URL")
    if mode == 16 { cs.uid = colOpen("hits", "UserID") }
    if mode == 36 {
        cs.counter = colOpen("hits", "CounterID"); cs.date = colOpen("hits", "EventDate")
        cs.dch = colOpen("hits", "DontCountHits"); cs.refresh = colOpen("hits", "IsRefresh")
        cs.lo = daysFromCivil(2013, 7, 1); cs.hi = daysFromCivil(2013, 7, 31)
    }
}
func csRun() {
    counterSet(cs.str.nblocks)
    run(csScatterTask)
    counterSet(NPART)
    run(csAggTask)
    let bytes = cs.str.aux!
    withUnsafeTemporaryAllocation(of: Top.self, capacity: 10) { all in
        var n = 0
        for t in 0..<NT {
            for i in 0..<cs.topN[8 * t] { topAdd(all.baseAddress!, &n, cs.top[10 * t + i], bytes) }
        }
        for i in 0..<n {
            if cs.mode == 16 { out("\(all[i].ikey)|") }
            outBytes(bytes + all[i].ref, Int(all[i].len))
            out("|\(all[i].count)\n")
        }
    }
}

// ================================================================================================ C20
struct C20State {
    var url = Col()
    var count = zalloc(MAXT * 8, Int.self)
}
nonisolated(unsafe) var c20 = C20State()
let GOOGLE: StaticString = "google"

func c20Task(_ tid: Int) {
    let q = c20, s = scratch[tid]
    var count = 0
    while true {
        let b = take()
        if b < 0 { break }
        let nbytes = blockLengths(q.url, b, s.len)
        count += searchBlock(q.url.aux + Int(q.url.dir[b].auxOff), nbytes, s.len, GOOGLE.utf8Start, 6, s.rows)
    }
    q.count[8 * tid] = count
}
func c20Open() { c20.url = colOpen("hits", "URL") }
func c20Run() {
    counterSet(c20.url.nblocks)
    run(c20Task)
    var count = 0
    for t in 0..<NT { count += c20.count[8 * t] }
    out("\(count)\n")
}

// ================================================================================================ VK
// Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
// de la base. Par tranche de VK_TILE vecteurs de base : leurs normes, la tranche transposée (SPEC, 4.9), puis, pour
// VK_FRONT requêtes à la fois, leurs distances aux vecteurs de la tranche (norme de la requête + norme du vecteur -
// 2 x produit). Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par (distance, identifiant).
// La transposition, les distances et leur filtre sont du niveau.
struct Near {
    var d: Float, id: Int32
}
let NO_NEAR = Near(d: .infinity, id: .max)
@inline(__always) func nearBefore(_ d: Float, _ id: Int32, _ x: Near) -> Bool { d < x.d || (d == x.d && id < x.id) }
// Insère (d, id) à sa place parmi les dix couples de b.
@inline(__always) func nearInsert(_ b: UnsafeMutablePointer<Near>, _ d: Float, _ id: Int32) {
    var j = VK_K - 1
    while j > 0 && nearBefore(d, id, b[j - 1]) {
        b[j] = b[j - 1]
        j &-= 1
    }
    b[j] = Near(d: d, id: id)
}
struct VKState {
    var base = Col(), query = Col()
    var bv: UnsafePointer<Float>! = nil, qv: UnsafePointer<Float>! = nil  // les vecteurs, lus en place
    var qn: UnsafeMutablePointer<Float>! = nil
    var best: UnsafeMutablePointer<Near>! = nil
    var nq = 0
}
nonisolated(unsafe) var vk = VKState()

// Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id0, devant ses dix
// meilleurs. Si toutes dépassent celle du dixième, rien à faire : un compte au niveau portable, le masque d'une
// comparaison au niveau spécialisé. Sinon elles sont présentées dans l'ordre des identifiants, comme si les vecteurs
// étaient venus un par un.
@inline(__always) func vkOffer(_ dist: UnsafePointer<Float>, _ n: Int, _ id0: Int32, _ b: UnsafeMutablePointer<Near>) {
#if SPECIAL
    var m = vkMask(dist, b[VK_K - 1].d)
    if n < 64 { m &= (1 &<< UInt64(truncatingIfNeeded: n)) &- 1 }
    while m != 0 {
        let i = m.trailingZeroBitCount
        let id = id0 &+ Int32(truncatingIfNeeded: i)
        if nearBefore(dist[i], id, b[VK_K - 1]) { nearInsert(b, dist[i], id) }
        m &= m &- 1
    }
#else
    if vkReach(dist, b[VK_K - 1].d) == 0 { return }
    for i in 0..<n {
        let id = id0 &+ Int32(truncatingIfNeeded: i)
        if nearBefore(dist[i], id, b[VK_K - 1]) { nearInsert(b, dist[i], id) }
    }
#endif
}
func vkTask(_ tid: Int) {
    let q = vk
    let mine = q.best + tid * q.nq * VK_K
    for i in 0..<q.nq * VK_K { mine[i] = NO_NEAR }
    let norm = arenaNew(arena + tid, VK_TILE, Float.self)
    let tile = arenaNew(arena + tid, VK_DIM * VK_TILE, Float.self)  // la tranche transposée : 32 Kio
    let dist = arenaNew(arena + tid, VK_FRONT * VK_TILE, Float.self)
    while true {
        let m = take()
        if m < 0 { break }
        let row = m * VEC
        let n = min(q.base.nrows - row, VEC)
        var t = 0
        while t < n {  // tranche de vecteurs qui tient dans le cache de premier niveau
            let tn = min(VK_TILE, n - t)
            let v = q.bv + (row + t) * VK_DIM
            let id = Int32(truncatingIfNeeded: row &+ t)
            // normes : chaque vecteur avec lui-même ; une tranche incomplète : celles des zéros
            for i in 0..<VK_TILE { norm[i] = i < tn ? dot(v + i * VK_DIM, v + i * VK_DIM) : 0 }
            vkTranspose(v, tn, tile)
            var qi = 0
            while qi + VK_FRONT <= q.nq {
                vkFront(tile, q.qv + qi * VK_DIM, norm, q.qn + qi, dist)
                for z in 0..<VK_FRONT { vkOffer(dist + z * VK_TILE, tn, id, mine + (qi + z) * VK_K) }
                qi += VK_FRONT
            }
            while qi < q.nq {
                vkOne(tile, q.qv + qi * VK_DIM, norm, q.qn + qi, dist)
                vkOffer(dist, tn, id, mine + qi * VK_K)
                qi += 1
            }
            t += VK_TILE
        }
    }
}
func vkOpen() {
    vk.base = colOpen("base", "vec")
    vk.query = colOpen("query", "vec")
    if vk.base.kind != 3 || vk.query.kind != 3 || vk.base.auxCount != VK_DIM || vk.query.auxCount != VK_DIM { die("vecteurs") }
    vk.bv = UnsafeRawPointer(vk.base.data).assumingMemoryBound(to: Float.self)
    vk.qv = UnsafeRawPointer(vk.query.data).assumingMemoryBound(to: Float.self)
    vk.nq = vk.query.nrows
    vk.qn = hugeAlloc(4 * vk.nq).assumingMemoryBound(to: Float.self)
    vk.best = hugeAlloc(8 * VK_K * vk.nq * NT).assumingMemoryBound(to: Near.self)
}
func vkRun() {
    let q = vk
    for i in 0..<q.nq { q.qn[i] = dot(q.qv + i * VK_DIM, q.qv + i * VK_DIM) }
    counterSet((q.base.nrows + VEC - 1) / VEC)
    run(vkTask)
    let top = UnsafeMutablePointer<Near>.allocate(capacity: VK_K)
    for qi in 0..<q.nq {  // fusion des dix meilleurs de chaque fil
        for j in 0..<VK_K { top[j] = NO_NEAR }
        for t in 0..<NT {
            let b = q.best + (t * q.nq + qi) * VK_K
            for j in 0..<VK_K where nearBefore(b[j].d, b[j].id, top[VK_K - 1]) { nearInsert(top, b[j].d, b[j].id) }
        }
        for j in 0..<VK_K where top[j].id != .max { out("\(qi)|\(j + 1)|\(top[j].id)|\(Int(top[j].d))\n") }
    }
    top.deallocate()
}

// ================================================================================================ principal
func now() -> Double {
    var t = timespec()
    clock_gettime(CLOCK_MONOTONIC, &t)
    return Double(t.tv_sec) + 1e-9 * Double(t.tv_nsec)
}

@main struct Olap {
    static func main() {
        let args = CommandLine.arguments
        if args.count < 5 { die("usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]") }
        let query = args[1]
        NT = Int(args[2]) ?? 0
        let reps = Int(args[3]) ?? 0
        dataDir = args[4]
        let printResult = args.count > 5 && args[5] == "--print"
        if NT < 1 || NT > MAXT { die("nombre de fils") }
        for y in 0..<200 { yearStart[y] = daysFromCivil(1970 + y, 1, 1) }
        for t in 0..<NT { (scratch + t).initialize(to: Scratch()) }
        let runQuery: () -> Void
        switch query {
        case "t1": t1Open(); runQuery = t1Run
        case "t6": t6Open(); runQuery = t6Run
        case "t9": t9Open(); runQuery = t9Run
        case "t18": t18Open(); runQuery = t18Run
        case "ts": tsOpen(); runQuery = tsRun
        case "c4": c4Open(); runQuery = c4Run
        case "c12": csOpen(12); runQuery = csRun
        case "c16": csOpen(16); runQuery = csRun
        case "c33": csOpen(33); runQuery = csRun
        case "c36": csOpen(36); runQuery = csRun
        case "c20": c20Open(); runQuery = c20Run
        case "vk": vkOpen(); runQuery = vkRun
        default: die("requête inconnue")
        }
        poolStart(NT)
        for r in 0..<reps {
            for t in 0..<NT { arenaReset(arena + t) }
            resLen = 0
            let t0 = now()
            runQuery()
            let dt = now() - t0
            var line = "RESULT;\(query);\(LEVEL);\(NT);\(r);" + String(format: "%.6f;%016llx\n", dt, fnv1a(res, resLen))
            line.withUTF8 { writeAll($0.baseAddress, $0.count) }
            if printResult && r == reps - 1 { writeAll(res, resLen) }
        }
        exit(0)
    }
}
