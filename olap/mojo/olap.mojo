# v7 (docs/V7.md ; olap/SPEC.md) : banc OLAP en Mojo, porté de la référence C (olap/c/olap.c), même architecture.
# Bibliothèque standard seulement (std). Deux niveaux dans ce fichier (olap/SPEC.md, 7), choisis à la compilation :
# portable (aucune vectorisation explicite, aucune construction propre à une famille de processeurs) ; spécialisé,
# sous -D SPECIAL=true (AVX-512 : F, BW, DQ, VL, VBMI), dans les branches « comptime if SPECIAL ».
#
# Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
#   requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
#   sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
#              le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
#
# Le langage n'a pas de variables globales : l'état commun (colonnes, arènes, vecteurs de travail, tampons) est une
# structure de pointeurs, Ctx, passée à chaque tâche. Toute la mémoire des données est allouée hors de toute
# collection et lue par des pointeurs non vérifiés ; les structures de la référence (table, liste, tampons de
# partition) gardent leur forme : des mots à des positions fixes.
from std.time import perf_counter_ns
from std.sys import argv, get_defined_bool, inlined_assembly
from std.sys.intrinsics import compressed_store, llvm_intrinsic, prefetch, PrefetchOptions
from std.ffi import external_call
from std.bit import count_trailing_zeros, pop_count
from std.memory.alloc import unsafe_alloc
from std.memory import bitcast, pack_bits, unsafe_memcpy, unsafe_memset_zero
from std.simd import SIMD
from std.atomic import Atomic, Ordering
from std.collections import List, Array
from std.runtime._asyncrt import create_task

comptime PBITS = 10               # bits de partition
comptime VEC = 2048               # lignes d'un vecteur
comptime CHUNK = 16384            # octets utiles d'un morceau de tampon de partition
comptime BLOCK = 65536            # lignes d'un bloc : un morceau
comptime STEP = 2048              # lignes entre deux jalons du format ; VEC en est un multiple
comptime ENC_FOR = 0              # encodages : autour du minimum,
comptime ENC_DICT = 1             # dictionnaire,
comptime ENC_RLE = 2              # plages ; 3 : deltas
comptime VK_DIM = 128             # VK : composantes d'un vecteur
comptime VK_K = 10                # VK : voisins gardés
comptime VK_TILE = 64             # VK : vecteurs d'une tranche
comptime NPART = 1 << PBITS       # partitions des grandes tables
comptime MAXT = 64                # fils au plus
comptime ARENA_BLOCK = 32 << 20   # octets d'un bloc d'arène
comptime HUGE_PAGE = 1 << 21      # octets d'une page large
comptime K1: UInt64 = 0x9E3779B97F4A7C15
comptime K2: UInt64 = 0xC2B2AE3D27D4EB4F

# Niveau spécialisé : types vectoriels du langage ; compression et préchargement par ses intrinsèques ; permutation
# d'octets par une intrinsèque de LLVM appelée par son nom ; écriture non temporelle par l'assembleur en ligne.
comptime SPECIAL = get_defined_bool["SPECIAL", False]()
comptime LEVEL = "s" if SPECIAL else "p"
comptime AHEAD = 16               # tuples d'avance pour le préchargement
comptime I16 = SIMD[DType.int32, 16]
comptime U16 = SIMD[DType.uint32, 16]
comptime I8 = SIMD[DType.int32, 8]
comptime L8 = SIMD[DType.int64, 8]
comptime W8 = SIMD[DType.uint64, 8]
comptime B64 = SIMD[DType.uint8, 64]
comptime F16 = SIMD[DType.float32, 16]

comptime P = Pointer[UInt8, MutUntrackedOrigin]
comptime P32 = Pointer[Int32, MutUntrackedOrigin]
comptime P64 = Pointer[Int64, MutUntrackedOrigin]
comptime PU64 = Pointer[UInt64, MutUntrackedOrigin]
comptime PF = Pointer[Float32, MutUntrackedOrigin]

# ------------------------------------------------------------------------------------------------ mémoire
# Un pointeur du langage n'est jamais nul. Une adresse qui peut manquer (bloc suivant, premier morceau, case absente)
# est rangée et comparée comme un entier ; elle ne redevient un pointeur que pour être suivie.
@inline(.always)
def at(p: P, o: Int) -> P:  # l'adresse p + o octets
    return p.unsafe_offset(o)

@inline(.always)
def to_ptr(a: Int) -> P:
    return P(unsafe_from_address=a)

@inline(.always)
def p32(p: P, o: Int) -> P32:
    return p.unsafe_offset(o).unsafe_bitcast[Int32]()

@inline(.always)
def p64(p: P, o: Int) -> P64:
    return p.unsafe_offset(o).unsafe_bitcast[Int64]()

@inline(.always)
def pu64(p: P, o: Int) -> PU64:
    return p.unsafe_offset(o).unsafe_bitcast[UInt64]()

@inline(.always)
def pf(p: P, o: Int) -> PF:
    return p.unsafe_offset(o).unsafe_bitcast[Float32]()

@inline(.always)
def r64(p: P, o: Int) -> UInt64:
    return pu64(p, o).unsafe_load[alignment=1](0)

@inline(.always)
def w64(p: P, o: Int, v: UInt64):
    pu64(p, o)[unsafe_offset=0] = v

@inline(.always)
def ri(p: P, o: Int) -> Int:  # un mot de 64 bits
    return Int(p64(p, o).unsafe_load[alignment=1](0))

@inline(.always)
def wi(p: P, o: Int, v: Int):
    p64(p, o)[unsafe_offset=0] = Int64(v)

@inline(.always)
def r32(p: P, o: Int) -> Int:  # un mot de 32 bits, signé
    return Int(p32(p, o).unsafe_load[alignment=1](0))

@inline(.always)
def w32(p: P, o: Int, v: Int):
    p32(p, o)[unsafe_offset=0] = Int32(v)

@inline(.always)
def r8(p: P, o: Int) -> Int:
    return Int(p[unsafe_offset=o])

@inline(.always)
def rp(p: P, o: Int) -> P:  # une adresse qui ne manque pas
    return to_ptr(ri(p, o))

@inline(.always)
def wp(p: P, o: Int, v: P):
    wi(p, o, Int(v))

@inline(.always)
def fetch(p: P):  # préchargement de la ligne de cache, au niveau spécialisé seulement
    comptime if SPECIAL:
        prefetch[PrefetchOptions().for_read().high_locality().to_data_cache()](p)

# Petites structures, alignées sur une ligne de cache et mises à zéro.
def structs(n: Int) -> P:
    var p = unsafe_alloc[UInt8](n, alignment=64)
    unsafe_memset_zero(p, n)
    return p

# Toute la mémoire des données (colonnes chargées, arènes, vecteurs de travail) vient du système par zones alignées
# sur 2 Mio et signalées comme pages larges : les accès dispersés (tampons de partition, tables, octets des chaînes)
# y coûtent moins de défauts de TLB.
def huge_alloc(size: Int) -> P:
    var n = (size + HUGE_PAGE - 1) & ~(HUGE_PAGE - 1)
    var p = unsafe_alloc[UInt8](n, alignment=HUGE_PAGE)
    _ = external_call["madvise", Int32](p, n, Int32(14))  # MADV_HUGEPAGE
    return p

# Une arène par fil (16 octets : premier bloc, bloc en cours) : allocation par déplacement d'un pointeur, remise à
# zéro du pointeur à chaque exécution ; la mémoire est gardée d'une répétition à l'autre. Un bloc commence par
# 64 octets : suivant, capacité, octets pris.
def arena_alloc(a: P, size: Int) -> P:
    var n = (size + 63) & ~63
    while True:
        var b = ri(a, 8)
        if b != 0:
            var blk = to_ptr(b)
            var used = ri(blk, 16)
            if used + n <= ri(blk, 8):
                wi(blk, 16, used + n)
                return at(blk, 64 + used)
            var next = ri(blk, 0)
            if next != 0 and ri(to_ptr(next), 8) >= n:
                wi(a, 8, next)
                wi(to_ptr(next), 16, 0)
                continue
        var cap = max(n, ARENA_BLOCK - 64)
        var nb = huge_alloc(64 + cap)
        wi(nb, 8, cap)
        wi(nb, 16, 0)
        if b != 0:
            wi(nb, 0, ri(to_ptr(b), 0))
            wp(to_ptr(b), 0, nb)
        else:
            wi(nb, 0, 0)
            wp(a, 0, nb)
        wp(a, 8, nb)

def arena_reset(a: P):
    var first = ri(a, 0)
    wi(a, 8, first)
    if first != 0:
        wi(to_ptr(first), 16, 0)

# ------------------------------------------------------------------------------------------------ état commun
# Une colonne : une entrée de son répertoire des blocs occupe 48 octets (minimum, maximum, position des données,
# position dans la zone annexe, puis largeur, compte, encodage et paramètre de l'encodage sur 32 bits).
@fieldwise_init
struct Col(ImplicitlyCopyable):
    var kind: Int
    var nrows: Int
    var nblocks: Int
    var aux_count: Int
    var dir: P
    var data: P
    var aux: P

# Vecteurs de travail d'un fil.
@fieldwise_init
struct Scratch(ImplicitlyCopyable):
    var a: P32
    var b: P32
    var c: P32
    var d: P32
    var e: P32
    var f: P32
    var g: P32
    var sel: P32
    var sel2: P32
    var pos: P32
    var tmp: P32
    var x: P64
    var y: P64
    var h: PU64
    var len: P32
    var rows: P32

comptime SCRATCH_SIZE = HUGE_PAGE

@fieldwise_init
struct Ctx(ImplicitlyCopyable):
    var nt: Int
    var arenas: P      # 64 octets par fil
    var scratch: P
    var parts: P
    var parts2: P
    var ctr: PU64      # compteur de morceaux : prochain morceau, puis leur nombre
    var years: P32     # premier jour de chaque année à partir de 1970
    var cols: Pointer[Col, MutUntrackedOrigin]
    var shared: P      # tables et filtres communs, 64 octets chacun
    var l1: P          # listes, tables et résultats des fils, 64 octets par fil
    var l2: P
    var l3: P
    var l4: P
    var maps: P
    var res: P
    var agg: P         # groupes de T1 : 384 octets par fil
    var tops: P        # dix premiers : 384 octets par fil, puis ceux de la fusion
    var needle: P      # octets cherchés (T9, C20)
    var mode: Int      # 12, 16, 33, 36
    var lo: Int
    var hi: Int

@inline(.always)
def arena_of(c: Ctx, tid: Int) -> P:
    return at(c.arenas, 64 * tid)

@inline(.always)
def per_thread(base: P, tid: Int) -> P:
    return at(base, 64 * tid)

@inline(.always)
def scratch_of(c: Ctx, tid: Int) -> Scratch:
    var m = at(c.scratch, SCRATCH_SIZE * tid)
    comptime V = 4 * VEC
    return Scratch(
        p32(m, 0), p32(m, V), p32(m, 2 * V), p32(m, 3 * V), p32(m, 4 * V), p32(m, 5 * V), p32(m, 6 * V), p32(m, 7 * V),
        p32(m, 8 * V), p32(m, 10 * V), p32(m, 9 * V), p64(m, 11 * V), p64(m, 13 * V), pu64(m, 15 * V), p32(m, 17 * V),
        p32(m, 17 * V + 4 * BLOCK),
    )

def counter_set(c: Ctx, n: Int):
    c.ctr[unsafe_offset=0] = 0
    c.ctr[unsafe_offset=1] = UInt64(n)

@inline(.always)
def take(c: Ctx) -> Int:
    var i = Atomic[UInt64].fetch_add[ordering=Ordering.RELAXED](c.ctr, 1)
    return Int(i) if i < c.ctr[unsafe_offset=1] else -1

# ------------------------------------------------------------------------------------------------ colonnes
# Octets d'un texte, suivis d'octets nuls (8 octets lisibles après la fin), dans une zone à part, gardée jusqu'à la
# fin du programme.
def bytes_of(s: String) -> P:
    var p = structs(s.byte_length() + 9)
    var i = 0
    for b in s.as_bytes():
        p[unsafe_offset=i] = b
        i += 1
    return p

# La colonne est lue en entier par les fonctions du système, droit dans sa zone : données chaudes, en pages larges.
def col_open(data_dir: String, table: String, name: String) raises -> Col:
    var path = data_dir + "/" + table + "/" + name + ".msc"
    var fd = external_call["open", Int32](bytes_of(path), Int32(0))
    if fd < 0:
        raise Error("ouverture de " + path)
    var size = external_call["lseek", Int](fd, 0, Int32(2))  # SEEK_END
    _ = external_call["lseek", Int](fd, 0, Int32(0))
    var base = huge_alloc(size + 64)  # 64 octets de marge : le décodage spécialisé lit 64 octets d'un coup
    var got = 0
    while got < size:
        var n = external_call["read", Int](fd, at(base, got), size - got)
        if n <= 0:
            raise Error("lecture de " + path)
        got += n
    _ = external_call["close", Int32](fd)
    if r32(base, 0) != 0x3243534D:  # « MSC2 »
        raise Error("format")
    if r32(base, 12) != BLOCK:
        raise Error("taille de bloc")
    return Col(
        r32(base, 4), ri(base, 16), ri(base, 24), ri(base, 56), at(base, ri(base, 32)), at(base, ri(base, 40)), at(base, ri(base, 48)),
    )

@inline(.always)
def e_min(c: Col, b: Int) -> Int:
    return ri(c.dir, 48 * b)

@inline(.always)
def e_max(c: Col, b: Int) -> Int:
    return ri(c.dir, 48 * b + 8)

@inline(.always)
def e_data_off(c: Col, b: Int) -> Int:
    return ri(c.dir, 48 * b + 16)

@inline(.always)
def e_aux_off(c: Col, b: Int) -> Int:
    return ri(c.dir, 48 * b + 24)

@inline(.always)
def e_width(c: Col, b: Int) -> Int:
    return r32(c.dir, 48 * b + 32)

@inline(.always)
def e_count(c: Col, b: Int) -> Int:
    return r32(c.dir, 48 * b + 36)

@inline(.always)
def e_enc(c: Col, b: Int) -> Int:
    return r32(c.dir, 48 * b + 40)

@inline(.always)
def e_par(c: Col, b: Int) -> Int:
    return r32(c.dir, 48 * b + 44)

# Octets des chaînes (genre 2) : la zone annexe ; ceux d'une colonne en dictionnaire suivent sa table de positions.
def dict_pos(c: Col, code: Int) -> P:
    return at(c.aux, 4 * (c.aux_count + 1) + r32(c.aux, 4 * code))

def dict_len(c: Col, code: Int) -> Int:
    return r32(c.aux, 4 * code + 4) - r32(c.aux, 4 * code)

# ------------------------------------------------------------------------------------------------ décodage
# Une routine par largeur, instance d'une fonction à paramètre de compilation : un groupe de 64 valeurs occupe
# « largeur » mots ; les positions sont des constantes, et le groupe est déroulé à la compilation (comptime for).
# Deux formes, comme la référence : quand la largeur divise 64, chaque valeur tient dans un mot ; sinon, deux mots
# voisins sont toujours combinés, sans test (un mot lisible après le groupe). Les mots du groupe sont lus avant que
# ses valeurs soient écrites : rien ne dit au compilateur que les deux pointeurs ne se recouvrent pas.
@inline(.never)
def unpack_w[W: Int](inp: PU64, dst: P32, n: Int, base: Int32):
    comptime MASK = UInt64((1 << W) - 1)
    comptime WORDS = W + Int(64 % W != 0)
    var i = inp
    var o = dst
    var g = 0
    while g < n:
        var w = Array[UInt64, WORDS](fill=0)
        comptime for k in range(WORDS):
            w[k] = i[unsafe_offset=k]
        comptime for j in range(64):
            comptime idx = (j * W) >> 6
            comptime sh = (j * W) & 63
            comptime if 64 % W == 0:
                o[unsafe_offset=j] = ((w[idx] >> UInt64(sh)) & MASK).cast[DType.int32]() + base
            else:
                var v = (w[idx] >> UInt64(sh)) | ((w[idx + 1] << 1) << UInt64(63 - sh))
                o[unsafe_offset=j] = (v & MASK).cast[DType.int32]() + base
        i = i.unsafe_offset(W)
        o = o.unsafe_offset(64)
        g += 64

# Appel de la routine de la largeur w.
@inline(.never)
def unpack_width(w: Int, inp: PU64, dst: P32, n: Int, base: Int32):
    comptime for k in range(1, 33):
        if w == k:
            unpack_w[k](inp, dst, n, base)
            return

# Niveau spécialisé. Seize valeurs à la fois (largeur de 25 bits au plus) : elles occupent 2 x largeur octets ; une
# permutation d'octets (vpermb) amène dans chaque voie de 32 bits les 4 octets où commence sa valeur, un décalage
# variable la cale, un masque la borne. Au-delà de 25 bits : huit valeurs à la fois dans des voies de 64 bits. Les
# indices et les décalages sont des constantes de l'instance ; les 64 octets sont lus en entier (marge de col_open).
@inline(.always)
def permute_bytes(x: B64, idx: B64) -> B64:
    return llvm_intrinsic["llvm.x86.avx512.permvar.qi.512", B64, has_side_effect=False](x, idx)

@inline(.never)
def unpack_s[W: Int](inp: P, dst: P32, n: Int, base: Int32):
    var idx = B64(0)
    var p = inp
    var i = 0
    comptime if W <= 25:
        var sh = U16(0)
        comptime for j in range(16):
            comptime for k in range(4):
                idx[4 * j + k] = UInt8(((j * W) >> 3) + k)
            sh[j] = UInt32((j * W) & 7)
        var mask = U16(UInt32((1 << W) - 1))
        var vbase = I16(base)
        while i < n:
            var x = bitcast[DType.uint32, 16](permute_bytes(p.unsafe_load[width=64, alignment=1](0), idx))
            dst.unsafe_offset(i).unsafe_store[alignment=4](0, bitcast[DType.int32, 16]((x >> sh) & mask) + vbase)
            p = p.unsafe_offset(2 * W)
            i += 16
    else:
        var sh = W8(0)
        comptime for j in range(8):
            comptime for k in range(8):
                idx[8 * j + k] = UInt8(((j * W) >> 3) + k)
            sh[j] = UInt64((j * W) & 7)
        var mask = W8(UInt64((1 << W) - 1))
        var vbase = I8(base)
        while i < n:
            var x = bitcast[DType.uint64, 8](permute_bytes(p.unsafe_load[width=64, alignment=1](0), idx))
            dst.unsafe_offset(i).unsafe_store[alignment=4](0, ((x >> sh) & mask).cast[DType.int32]() + vbase)
            p = p.unsafe_offset(W)
            i += 8

@inline(.never)
def unpack_width_s(w: Int, inp: P, dst: P32, n: Int, base: Int32):
    comptime for k in range(1, 33):
        if w == k:
            unpack_s[k](inp, dst, n, base)
            return

# Décode n valeurs de w bits, compactées à partir de l'adresse inp, et leur ajoute base ; écrit des groupes entiers de
# 64 (de 16 au niveau spécialisé).
def unpack_bits(inp: P, w: Int, n: Int, base: Int32, dst: P32):
    comptime if SPECIAL:
        if w == 0:
            var i = 0
            while i < n:
                dst.unsafe_offset(i).unsafe_store[alignment=4](0, I16(base))
                i += 16
            return
        unpack_width_s(w, inp, dst, n, base)
    else:
        if w == 0:
            for i in range(n):
                dst[unsafe_offset=i] = base
            return
        unpack_width(w, pu64(inp, 0), dst, n, base)

# Les mêmes valeurs aux positions pos (rangs à partir de l'adresse inp), dans l'ordre : dst[i] est celle de pos[i].
@inline(.always)
def sel_bits(inp: P, w: Int, base: Int32, pos: P32, n: Int, dst: P32):
    if w == 0:
        for i in range(n):
            dst[unsafe_offset=i] = base
        return
    var mask = (UInt64(1) << UInt64(w)) - 1
    for i in range(n):
        var bit = Int(pos[unsafe_offset=i]) * w
        var a = 8 * (bit >> 6)
        var sh = UInt64(bit & 63)
        var v = (r64(inp, a) >> sh) | ((r64(inp, a + 8) << 1) << (63 - sh))
        dst[unsafe_offset=i] = (v & mask).cast[DType.int32]() + base

# Dictionnaire : chaque code devient sa valeur. La boucle est déroulée par quatre à la main : le compilateur ne la
# déroule pas.
@inline(.always)
def dict_map(dict: P, dst: P32, n: Int):
    var i = 0
    while i + 4 <= n:
        comptime for j in range(4):
            dst[unsafe_offset=i + j] = Int32(r32(dict, 4 * Int(dst[unsafe_offset=i + j])))
        i += 4
    while i < n:
        dst[unsafe_offset=i] = Int32(r32(dict, 4 * Int(dst[unsafe_offset=i])))
        i += 1

# Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon. Le bloc porte
# ses jalons, puis ses par valeurs, puis leurs fins.
def fill_runs(marks: P, par: Int, start: Int, n: Int, dst: P32):
    var vals = at(marks, 4 * (BLOCK // STEP))
    var ends = at(vals, 4 * par)
    var stop = start + n
    var r = r32(marks, 4 * (start // STEP))
    var row = start
    while row < stop:
        var e = min(r32(ends, 4 * r), stop)
        var v = Int32(r32(vals, 4 * r))
        for i in range(row, e):
            dst[unsafe_offset=i - start] = v
        row = e
        r += 1

# Deltas : dst porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
# Niveau spécialisé : seize valeurs à la fois, par quatre additions du registre décalé de 1, 2, 4 puis 8 voies, plus
# la dernière valeur du registre d'avant ; écrit des groupes entiers de 16.
def prefix_sum(dst: P32, n: Int, first: Int32):
    dst[unsafe_offset=0] = first
    comptime if SPECIAL:
        var carry = I16(0)
        var i = 0
        while i < n:
            var x = dst.unsafe_offset(i).unsafe_load[width=16, alignment=4](0)
            x += x.shift_right[1]()
            x += x.shift_right[2]()
            x += x.shift_right[4]()
            x += x.shift_right[8]()
            x += carry
            dst.unsafe_offset(i).unsafe_store[alignment=4](0, x)
            carry = I16(x[15])
            i += 16
    else:
        var v = first
        for i in range(1, n):
            v += dst[unsafe_offset=i]
            dst[unsafe_offset=i] = v

# Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de STEP si le bloc est en plages ou en
# deltas). Hors plages, écrit des groupes entiers.
def unpack(c: Col, b: Int, start: Int, n: Int, dst: P32):
    var inp = at(c.data, e_data_off(c, b))
    var w = e_width(c, b)
    var enc = e_enc(c, b)
    if enc == ENC_FOR:
        unpack_bits(at(inp, 8 * ((start >> 6) * w)), w, n, Int32(e_min(c, b)), dst)
    elif enc == ENC_DICT:  # le dictionnaire, complété à un mot, puis les codes
        unpack_bits(at(inp, 8 * ((e_par(c, b) + 1) // 2 + (start >> 6) * w)), w, n, Int32(0), dst)
        dict_map(inp, dst, n)
    elif enc == ENC_RLE:  # jalons, valeurs, fins
        fill_runs(inp, e_par(c, b), start, n, dst)
    else:  # deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts
        var dmin = Int32(r32(inp, 4 * (BLOCK // STEP)))
        var deltas = at(inp, 8 * ((BLOCK // STEP + 2) // 2))
        var o = 0
        while o < n:  # vecteur par vecteur : chacun repart de son jalon
            var m = min(n - o, STEP)
            unpack_bits(at(deltas, 8 * (((start + o) >> 6) * w)), w, m, dmin, dst.unsafe_offset(o))
            prefix_sum(dst.unsafe_offset(o), m, Int32(r32(inp, 4 * ((start + o) // STEP))))
            o += STEP

# Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : dst[i] est celle de pos[i].
# Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp.
def unpack_sel(c: Col, b: Int, pos: P32, n: Int, dst: P32, tmp: P32):
    var inp = at(c.data, e_data_off(c, b))
    var enc = e_enc(c, b)
    if enc == ENC_FOR:
        sel_bits(inp, e_width(c, b), Int32(e_min(c, b)), pos, n, dst)
    elif enc == ENC_DICT:
        sel_bits(at(inp, 8 * ((e_par(c, b) + 1) // 2)), e_width(c, b), Int32(0), pos, n, dst)
        dict_map(inp, dst, n)
    else:
        var count = e_count(c, b)
        var cur = -1
        for i in range(n):
            var p = Int(pos[unsafe_offset=i])
            var v = p // STEP
            if v != cur:
                cur = v
                unpack(c, b, v * STEP, min(count - v * STEP, STEP), tmp)
            dst[unsafe_offset=i] = tmp[unsafe_offset=p - v * STEP]

# ------------------------------------------------------------------------------------------------ hachage
@inline(.always)
def rotl(x: UInt64, r: UInt64) -> UInt64:
    return (x << r) | (x >> (64 - r))

@inline(.always)
def hash64(k: UInt64) -> UInt64:
    var m = k * K1
    return m ^ (m >> 32)

@inline(.always)
def hash_int(k: Int) -> UInt64:
    return hash64(UInt64(k))

# Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
# Les mots entiers vont tour à tour à la première voie et à la seconde ; le mot incomplet va toujours à la seconde.
# La boucle prend un mot par tour et échange les deux voies : écrite avec ses deux voies côte à côte, comme la
# référence, elle est vectorisée par le compilateur, et la multiplication vectorielle de 64 bits allonge sa chaîne de
# dépendances (voir CHECKLIST.md).
@inline(.always)
def hash_bytes(bytes: P, len: Int) -> UInt64:
    var o = 0
    var n = len
    var a = K1 ^ UInt64(len)  # la voie du prochain mot, et son multiplicateur
    var ka = K1
    var b = K2                # l'autre voie
    while n >= 8:
        var t = (rotl(a, 5) ^ r64(bytes, o)) * ka
        a = b
        b = t
        ka ^= K1 ^ K2
        o += 8
        n -= 8
    var h1 = a
    var h2 = b
    if ka != K1:  # nombre impair de mots entiers : les voies sont échangées
        h1 = b
        h2 = a
    if n != 0:
        h2 = (rotl(h2, 5) ^ (r64(bytes, o) & ((UInt64(1) << UInt64(8 * n)) - 1))) * K2
    var h = (h1 ^ rotl(h2, 32)) * K1
    h ^= h >> 32
    return h if h != 0 else UInt64(1)  # 0 marque une case vide

@inline(.always)
def part_of(h: UInt64) -> Int:
    return Int(h >> (64 - PBITS))

@inline(.always)
def slot(h: UInt64, mask: Int) -> Int:
    return Int(h & UInt64(mask))

# ------------------------------------------------------------------------------------------------ table de hachage
# Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case de 16 octets ;
# doublement quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide.
# La table est une structure de 32 octets : cases, masque, compte, arène. Une case est désignée par son adresse ;
# la valeur est à 8 octets de la clé.
def map_init(m: P, a: P, cap: Int):
    var cells = arena_alloc(a, cap * 16)
    for i in range(2 * cap):
        wi(cells, 8 * i, -1)
    wp(m, 0, cells)
    wi(m, 8, cap - 1)
    wi(m, 16, 0)
    wp(m, 24, a)

def pow2_for(n: Int) -> Int:  # capacité pour n clés : au moins le double, 16 au moins
    var cap = 16
    while cap < 2 * n:
        cap *= 2
    return cap

# Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés ; elle double
# ensuite à la demande.
def pow2_start(n: Int) -> Int:
    return pow2_for(n // 8)

# Rend l'adresse de la case de la clé, ou 0 ; h est le hachage de la clé.
@inline(.always)
def map_find_h(m: P, key: Int, h: UInt64) -> Int:
    var cells = rp(m, 0)
    var mask = ri(m, 8)
    var i = slot(h, mask)
    while True:
        var k = ri(cells, 16 * i)
        if k == key:
            return Int(cells) + 16 * i
        if k == -1:
            return 0
        i = (i + 1) & mask

@inline(.always)
def map_find(m: P, key: Int) -> Int:
    return map_find_h(m, key, hash_int(key))

@inline(.always)
def map_fetch(m: P, key: Int):  # précharge la case où tombe la clé (niveau spécialisé)
    fetch(at(rp(m, 0), 16 * slot(hash_int(key), ri(m, 8))))

@inline(.always)
def map_get(m: P, key: Int) -> Int:  # valeur d'une clé présente
    return ri(to_ptr(map_find(m, key)), 8)

@inline(.never)
def map_grow(m: P):
    var old = rp(m, 0)
    var old_mask = ri(m, 8)
    var count = ri(m, 16)
    map_init(m, rp(m, 24), 2 * (old_mask + 1))
    var cells = rp(m, 0)
    var mask = ri(m, 8)
    for j in range(old_mask + 1):
        var k = ri(old, 16 * j)
        if k != -1:
            var i = slot(hash_int(k), mask)
            while ri(cells, 16 * i) != -1:
                i = (i + 1) & mask
            wi(cells, 16 * i, k)
            wi(cells, 16 * i + 8, ri(old, 16 * j + 8))
    wi(m, 16, count)

# Rend l'adresse de la case de la clé, créée avec la valeur 0 si elle manquait (le compte de la table le dit).
@inline(.always)
def map_upsert(m: P, key: Int) -> P:
    var count = ri(m, 16)
    if (count + 1) * 2 > ri(m, 8) + 1:
        map_grow(m)
    var cells = rp(m, 0)
    var mask = ri(m, 8)
    var i = slot(hash_int(key), mask)
    while True:
        var k = ri(cells, 16 * i)
        if k == key:
            return at(cells, 16 * i)
        if k == -1:
            wi(cells, 16 * i, key)
            wi(cells, 16 * i + 8, 0)
            wi(m, 16, count + 1)
            return at(cells, 16 * i)
        i = (i + 1) & mask

@inline(.always)
def add_to(p: P, o: Int, v: Int):  # cumul dans le mot à o octets de p
    wi(p, o, ri(p, o) + v)

# Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
# 64 bits. Un refus est sûr ; une acceptation se confirme dans la table. Structure de 16 octets : mots, masque.
def bloom_init(f: P, a: P, nkeys: Int):
    var words = 64
    while words * 4 < nkeys:
        words *= 2
    var bits = arena_alloc(a, words * 8)
    unsafe_memset_zero(bits, words * 8)
    wp(f, 0, bits)
    wi(f, 8, words - 1)

@inline(.always)
def bloom_bits(h: UInt64) -> UInt64:
    return (UInt64(1) << (h & 63)) | (UInt64(1) << ((h >> 6) & 63))

@inline(.always)
def bloom_add(f: P, h: UInt64):
    var o = 8 * Int((h >> 12) & UInt64(ri(f, 8)))
    var bits = rp(f, 0)
    w64(bits, o, r64(bits, o) | bloom_bits(h))

@inline(.always)
def bloom_test(f: P, h: UInt64) -> Bool:
    var m = bloom_bits(h)
    return (r64(rp(f, 0), 8 * Int((h >> 12) & UInt64(ri(f, 8)))) & m) == m

# Octets égaux : par la fonction de la bibliothèque C, comme la référence.
@inline(.always)
def same(a: P, b: P, n: Int) -> Bool:
    return external_call["memcmp", Int32](a, b, n) == 0

# Octets égaux, pour quelques octets : par mots de 8 octets, le dernier masqué (8 octets lisibles après la fin).
@inline(.always)
def same_short(a: P, b: P, n: Int) -> Bool:
    var i = 0
    while i + 8 <= n:
        if r64(a, i) != r64(b, i):
            return False
        i += 8
    if i == n:
        return True
    return ((r64(a, i) ^ r64(b, i)) & ((UInt64(1) << UInt64(8 * (n - i))) - 1)) == 0

# Ordre des octets : négatif, nul ou positif.
def compare_bytes(a: P, b: P, n: Int) -> Int:
    for i in range(n):
        var d = r8(a, i) - r8(b, i)
        if d != 0:
            return d
    return 0

# Même table pour des clés faites d'un entier et d'une chaîne : la case de 32 octets garde le hachage, l'entier, la
# position et la longueur de la chaîne, et un compte (32 bits chacun). Hachage nul : case vide. Structure de
# 40 octets : cases, masque, nombre de clés, arène, octets des chaînes.
def smap_init(m: P, a: P, cap: Int, bytes: P):
    var cells = arena_alloc(a, cap * 32)
    unsafe_memset_zero(cells, cap * 32)
    wp(m, 0, cells)
    wi(m, 8, cap - 1)
    wi(m, 16, 0)
    wp(m, 24, a)
    wp(m, 32, bytes)

@inline(.never)
def smap_grow(m: P):
    var old = rp(m, 0)
    var old_mask = ri(m, 8)
    var n = ri(m, 16)
    smap_init(m, rp(m, 24), 2 * (old_mask + 1), rp(m, 32))
    var cells = rp(m, 0)
    var mask = ri(m, 8)
    for j in range(old_mask + 1):
        var h = r64(old, 32 * j)
        if h != 0:
            var i = slot(h, mask)
            while r64(cells, 32 * i) != 0:
                i = (i + 1) & mask
            unsafe_memcpy(dest=at(cells, 32 * i), src=at(old, 32 * j), count=32)
    wi(m, 16, n)

@inline(.always)
def smap_add(m: P, hash: UInt64, ikey: Int, off: Int, len: Int):
    var n = ri(m, 16)
    if (n + 1) * 2 > ri(m, 8) + 1:
        smap_grow(m)
    var cells = rp(m, 0)
    var mask = ri(m, 8)
    var bytes = rp(m, 32)
    var i = slot(hash, mask)
    while True:
        var c = at(cells, 32 * i)
        var h = r64(c, 0)
        if h == hash and ri(c, 8) == ikey and r32(c, 24) == len and same(at(bytes, ri(c, 16)), at(bytes, off), len):
            w32(c, 28, r32(c, 28) + 1)
            return
        if h == 0:
            w64(c, 0, hash)
            wi(c, 8, ikey)
            wi(c, 16, off)
            w32(c, 24, len)
            w32(c, 28, 1)
            wi(m, 16, n + 1)
            return
        i = (i + 1) & mask

# ------------------------------------------------------------------------------------------------ calcul par blocs
# Le compilateur ne déroule ni ne vectorise les boucles ; il vectorise le code en ligne droite. Les boucles de calcul
# d'un vecteur sont donc écrites par blocs de BLK valeurs, déroulés à la compilation (comptime for) : les résultats
# d'un bloc sont calculés dans un tableau local, puis écrits (rien ne dit au compilateur que les vecteurs ne se
# recouvrent pas). Les vecteurs de travail ont VEC cases, multiple de BLK : le dernier bloc peut dépasser n.
comptime BLK = 16

# Hachage de n clés.
@inline(.always)
def hash_keys(a: P32, n: Int, h: PU64):
    var i = 0
    while i < n:
        var r = Array[UInt64, BLK](fill=0)
        comptime for j in range(BLK):
            r[j] = hash_int(Int(a[unsafe_offset=i + j]))
        comptime for j in range(BLK):
            h[unsafe_offset=i + j] = r[j]
        i += BLK

# Hachage de n mots de 64 bits lus en place dans leur colonne : blocs entiers, puis le reste.
@inline(.always)
def hash_words(v: P, n: Int, h: PU64):
    var i = 0
    while i + BLK <= n:
        var r = Array[UInt64, BLK](fill=0)
        comptime for j in range(BLK):
            r[j] = hash64(r64(v, 8 * (i + j)))
        comptime for j in range(BLK):
            h[unsafe_offset=i + j] = r[j]
        i += BLK
    while i < n:
        h[unsafe_offset=i] = hash64(r64(v, 8 * i))
        i += 1

# Expressions de T1 sur un vecteur : prix remisé (x), prix taxé (y), groupe (g).
@inline(.always)
def t1_exprs(s: Scratch, n: Int):
    var i = 0
    while i < n:
        var r = Array[Int64, BLK](fill=0)
        comptime for j in range(BLK):
            r[j] = Int64(s.d[unsafe_offset=i + j]) * Int64(100 - s.e[unsafe_offset=i + j])
        comptime for j in range(BLK):
            s.x[unsafe_offset=i + j] = r[j]
        i += BLK
    i = 0
    while i < n:
        var r = Array[Int64, BLK](fill=0)
        comptime for j in range(BLK):
            r[j] = s.x[unsafe_offset=i + j] * Int64(100 + s.f[unsafe_offset=i + j])
        comptime for j in range(BLK):
            s.y[unsafe_offset=i + j] = r[j]
        i += BLK
    i = 0
    while i < n:
        var r = Array[Int32, BLK](fill=0)
        comptime for j in range(BLK):
            r[j] = s.a[unsafe_offset=i + j] * 2 + s.b[unsafe_offset=i + j]
        comptime for j in range(BLK):
            s.g[unsafe_offset=i + j] = r[j]
        i += BLK

# ------------------------------------------------------------------------------------------------ sélection, T1
# Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises ; sans branchement. La boucle est
# déroulée quatre fois à la main.
@inline(.always)
def ramp16() -> I16:  # 0, 1, ..., 15
    var r = I16(0)
    comptime for j in range(16):
        r[j] = Int32(j)
    return r

# Niveau spécialisé : masque des valeurs de v[i .. i + 16) comprises entre lo et hi ; ce qui dépasse n est écarté.
@inline(.always)
def between16(v: P32, i: Int, n: Int, lo: I16, hi: I16) -> SIMD[DType.bool, 16]:
    var x = v.unsafe_offset(i).unsafe_load[width=16, alignment=4](0)
    return x.ge(lo) & x.le(hi) & ramp16().lt(I16(Int32(n - i)))

@inline(.always)
def sel_between(v: P32, n: Int, lo: Int32, hi: Int32, base: Int, pos: P32) -> Int:
    var k = 0
    var i = 0
    comptime if SPECIAL:  # comparaison de 16 valeurs et compression des positions retenues
        var idx = ramp16() + I16(Int32(base))
        while i < n:
            var m = between16(v, i, n, I16(lo), I16(hi))
            compressed_store(idx, pos.unsafe_offset(k), m)
            k += Int(pop_count(pack_bits(m)))
            idx += I16(16)
            i += 16
        return k
    while i + 4 <= n:
        comptime for j in range(4):
            var x = v[unsafe_offset=i + j]
            pos[unsafe_offset=k] = Int32(base + i + j)
            k += Int(x >= lo) & Int(x <= hi)
        i += 4
    while i < n:
        var x = v[unsafe_offset=i]
        pos[unsafe_offset=k] = Int32(base + i)
        k += Int(x >= lo) & Int(x <= hi)
        i += 1
    return k

# Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
@inline(.always)
def keep_between(v: P32, pos_in: P32, pay_in: P32, n: Int, lo: Int32, hi: Int32, pos_out: P32, pay_out: P32) -> Int:
    var k = 0
    var i = 0
    comptime if SPECIAL:
        while i < n:
            var m = between16(v, i, n, I16(lo), I16(hi))
            compressed_store(pos_in.unsafe_offset(i).unsafe_load[width=16, alignment=4](0), pos_out.unsafe_offset(k), m)
            compressed_store(pay_in.unsafe_offset(i).unsafe_load[width=16, alignment=4](0), pay_out.unsafe_offset(k), m)
            k += Int(pop_count(pack_bits(m)))
            i += 16
        return k
    while i + 4 <= n:
        comptime for j in range(4):
            var x = v[unsafe_offset=i + j]
            pos_out[unsafe_offset=k] = pos_in[unsafe_offset=i + j]
            pay_out[unsafe_offset=k] = pay_in[unsafe_offset=i + j]
            k += Int(x >= lo) & Int(x <= hi)
        i += 4
    while i < n:
        var x = v[unsafe_offset=i]
        pos_out[unsafe_offset=k] = pos_in[unsafe_offset=i]
        pay_out[unsafe_offset=k] = pay_in[unsafe_offset=i]
        k += Int(x >= lo) & Int(x <= hi)
        i += 1
    return k

# Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes (8 mots par groupe : quantité, prix,
# prix remisé, prix taxé, remise, compte) ; filter : seules comptent les lignes dont la date (ship) ne dépasse pas
# cut (vecteur de sélection dans sel).
@inline(.always)
def t1_add(agg: P, grp: P32, qty: P32, ext: P32, disc: P32, dp: P64, ch: P64, i: Int):
    var o = 64 * Int(grp[unsafe_offset=i])
    add_to(agg, o, Int(qty[unsafe_offset=i]))
    add_to(agg, o + 8, Int(ext[unsafe_offset=i]))
    add_to(agg, o + 16, Int(dp[unsafe_offset=i]))
    add_to(agg, o + 24, Int(ch[unsafe_offset=i]))
    add_to(agg, o + 32, Int(disc[unsafe_offset=i]))
    add_to(agg, o + 40, 1)

@inline(.always)
def load8(p: P32, i: Int) -> I8:
    return p.unsafe_offset(i).unsafe_load[width=8, alignment=4](0)

@inline(.always)
def t1_aggregate(agg: P, grp: P32, qty: P32, ext: P32, disc: P32, dp: P64, ch: P64, filter: Bool, ship: P32, cut: Int32,
                 n: Int, sel: P32):
    comptime if SPECIAL:  # huit lignes à la fois : pour chacun des six groupes, un masque et cinq additions masquées
        var acc = Array[L8, 30](fill=L8(0))
        var cnt = Array[Int, 6](fill=0)
        var ramp = I8(0)
        comptime for j in range(8):
            ramp[j] = Int32(j)
        var i = 0
        while i < n:
            var live = ramp.lt(I8(Int32(n - i)))
            if filter:
                live = live & load8(ship, i).le(I8(cut))
            var g8 = load8(grp, i)
            var q = load8(qty, i).cast[DType.int64]()
            var e = load8(ext, i).cast[DType.int64]()
            var d = load8(disc, i).cast[DType.int64]()
            var x = dp.unsafe_offset(i).unsafe_load[width=8, alignment=8](0)
            var y = ch.unsafe_offset(i).unsafe_load[width=8, alignment=8](0)
            comptime for g in range(6):
                var m = g8.eq(I8(Int32(g))) & live
                acc[5 * g] = m.select(acc[5 * g] + q, acc[5 * g])
                acc[5 * g + 1] = m.select(acc[5 * g + 1] + e, acc[5 * g + 1])
                acc[5 * g + 2] = m.select(acc[5 * g + 2] + x, acc[5 * g + 2])
                acc[5 * g + 3] = m.select(acc[5 * g + 3] + y, acc[5 * g + 3])
                acc[5 * g + 4] = m.select(acc[5 * g + 4] + d, acc[5 * g + 4])
                cnt[g] += Int(pop_count(pack_bits(m)))
            i += 8
        comptime for g in range(6):
            comptime for j in range(5):
                add_to(agg, 64 * g + 8 * j, Int(acc[5 * g + j].reduce_add()))
            add_to(agg, 64 * g + 40, cnt[g])
        return
    if not filter:
        for i in range(n):
            t1_add(agg, grp, qty, ext, disc, dp, ch, i)
    else:
        var k = sel_between(ship, n, Int32.MIN, cut, 0, sel)
        for j in range(k):
            t1_add(agg, grp, qty, ext, disc, dp, ch, Int(sel[unsafe_offset=j]))

# ------------------------------------------------------------------------------------------------ partitions
# Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène. Structure :
# quatre tableaux de NPART adresses (place du prochain tuple, fin du morceau en cours, premier et dernier
# morceau), la taille d'un tuple, l'arène. Un morceau commence par 64 octets : suivant, octets pris (32 bits).
# Niveau spécialisé : chaque partition a un tampon de 64 octets ; plein, il part d'un trait dans le morceau, sans
# passer par le cache. La structure a deux champs de plus : l'adresse des NPART tampons, et l'occupation de chacun
# (un octet) ; P_CUR désigne alors la place du prochain tampon dans le morceau.
comptime PARTS_SIZE = 33 * NPART + 64
comptime P_CUR = 0
comptime P_END = 8 * NPART
comptime P_HEAD = 16 * NPART
comptime P_TAIL = 24 * NPART
comptime P_TSIZE = 32 * NPART
comptime P_ARENA = 32 * NPART + 8
comptime P_WC = 32 * NPART + 16
comptime P_FILL = 32 * NPART + 64

@inline(.always)
def stream_store(dst: P, src: P):  # 64 octets alignés, écrits sans passer par le cache
    var v = src.unsafe_load[width=64, alignment=64](0)
    inlined_assembly["vmovntdq $0, ($1)", NoneType, constraints="v,r,~{memory}", has_side_effect=True](v, dst)

@inline(.always)
def parts_of(base: P, tid: Int) -> P:
    return at(base, PARTS_SIZE * tid)

def parts_init(p: P, a: P, tsize: Int):
    unsafe_memset_zero(p, 32 * NPART)
    comptime if SPECIAL:
        unsafe_memset_zero(at(p, P_FILL), NPART)
        if ri(p, P_WC) == 0:
            wp(p, P_WC, huge_alloc(64 * NPART))
    wi(p, P_TSIZE, tsize)
    wp(p, P_ARENA, a)

@inline(.never)
def parts_chunk(p: P, k: Int) -> Int:
    var tsize = ri(p, P_TSIZE)
    var c = Int(arena_alloc(rp(p, P_ARENA), 64 + CHUNK))
    wi(to_ptr(c), 0, 0)
    w32(to_ptr(c), 8, 0)
    var t = ri(p, P_TAIL + 8 * k)
    if t != 0:
        w32(to_ptr(t), 8, ri(p, P_CUR + 8 * k) - (t + 64))
        wi(to_ptr(t), 0, c)
    else:
        wi(p, P_HEAD + 8 * k, c)
    wi(p, P_TAIL + 8 * k, c)
    wi(p, P_CUR + 8 * k, c + 64)
    wi(p, P_END + 8 * k, c + 64 + CHUNK // tsize * tsize)
    return c + 64

# Rend l'adresse du prochain tuple (de tsize octets) de la partition k.
@inline(.always)
def parts_push(p: P, tsize: Int, k: Int) -> P:
    comptime if SPECIAL:
        var f = r8(p, P_FILL + k)
        var buf = ri(p, P_WC) + 64 * k
        if f == 64:  # tampon plein : il est vidé avant de resservir
            var dst = ri(p, P_CUR + 8 * k)
            if dst == ri(p, P_END + 8 * k):
                dst = parts_chunk(p, k)
            stream_store(to_ptr(dst), to_ptr(buf))
            wi(p, P_CUR + 8 * k, dst + 64)
            f = 0
        p[unsafe_offset=P_FILL + k] = UInt8(f + tsize)
        return to_ptr(buf + f)
    else:
        var t = ri(p, P_CUR + 8 * k)
        if t == ri(p, P_END + 8 * k):
            t = parts_chunk(p, k)
        wi(p, P_CUR + 8 * k, t + tsize)
        return to_ptr(t)

def parts_close(p: P):
    for k in range(NPART):
        comptime if SPECIAL:
            var f = r8(p, P_FILL + k)
            if f != 0:
                var dst = ri(p, P_CUR + 8 * k)
                if dst == ri(p, P_END + 8 * k):
                    dst = parts_chunk(p, k)
                unsafe_memcpy(dest=to_ptr(dst), src=to_ptr(ri(p, P_WC) + 64 * k), count=f)
                wi(p, P_CUR + 8 * k, dst + f)
                p[unsafe_offset=P_FILL + k] = 0
        var t = ri(p, P_TAIL + 8 * k)
        if t != 0:
            w32(to_ptr(t), 8, ri(p, P_CUR + 8 * k) - (t + 64))
    comptime if SPECIAL:
        inlined_assembly["sfence", NoneType, constraints="~{memory}", has_side_effect=True]()

def parts_count(base: P, nt: Int, k: Int) -> Int:
    var n = 0
    for t in range(nt):
        var p = parts_of(base, t)
        var tsize = ri(p, P_TSIZE)
        var c = ri(p, P_HEAD + 8 * k)
        while c != 0:
            n += r32(to_ptr(c), 8) // tsize
            c = ri(to_ptr(c), 0)
    return n

# Liste d'entiers de 64 bits dans une arène. Structure de 32 octets : valeurs, nombre, capacité, arène.
def list_init(l: P, a: P):
    wi(l, 0, 0)
    wi(l, 8, 0)
    wi(l, 16, 0)
    wp(l, 24, a)

@inline(.never)
def list_grow(l: P):
    var n = ri(l, 8)
    var grown = 2 * n if n != 0 else 1024
    var v = arena_alloc(rp(l, 24), grown * 8)
    if n != 0:
        unsafe_memcpy(dest=v, src=rp(l, 0), count=n * 8)
    wp(l, 0, v)
    wi(l, 16, grown)

@inline(.always)
def list_push(l: P, x: Int):
    var n = ri(l, 8)
    if n == ri(l, 16):
        list_grow(l)
    wi(rp(l, 0), 8 * n, x)
    wi(l, 8, n + 1)

@inline(.always)
def list_len(l: P) -> Int:
    return ri(l, 8)

@inline(.always)
def list_get(l: P, i: Int) -> Int:
    return ri(rp(l, 0), 8 * i)

# ------------------------------------------------------------------------------------------------ résultat
def out_bytes(mut res: List[UInt8], p: P, n: Int):
    for i in range(n):
        res.append(p[unsafe_offset=i])

def out_text(mut res: List[UInt8], s: String):
    for b in s.as_bytes():
        res.append(b)

def out_int(mut res: List[UInt8], v: Int):
    out_text(res, String(v))

def fnv1a(res: List[UInt8]) -> UInt64:
    var h: UInt64 = 0xCBF29CE484222325
    for i in range(len(res)):
        h = (h ^ UInt64(res[i])) * 0x100000001B3
    return h

def hex16(v: UInt64) -> String:
    var s = String("")
    for i in range(16):
        var d = Int((v >> UInt64(60 - 4 * i)) & 15)
        s += chr(48 + d if d < 10 else 87 + d)
    return s

def seconds(ns: Int) -> String:  # secondes, six décimales
    var us = (ns + 500) // 1000
    var frac = String(us % 1000000)
    while frac.byte_length() < 6:
        frac = "0" + frac
    return String(us // 1000000) + "." + frac

# ------------------------------------------------------------------------------------------------ dates
def days_from_civil(year: Int, m: Int, d: Int) -> Int:  # jours depuis le 1er janvier 1970
    var y = year - 1 if m <= 2 else year
    var era = (y if y >= 0 else y - 399) // 400
    var yoe = y - era * 400
    var doy = (153 * (m + (-3 if m > 2 else 9)) + 2) // 5 + d - 1
    var doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
    return era * 146097 + doe - 719468

@inline(.always)
def year_of(years: P32, days: Int) -> Int:
    var y = days // 366
    while Int(years[unsafe_offset=y + 1]) <= days:
        y += 1
    return 1970 + y

# ------------------------------------------------------------------------------------------------ sous-chaînes
# Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
# d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
# l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans
# une ligne, et une ligne compte une fois.
comptime ONES: UInt64 = 0x0101010101010101
comptime HIGHS: UInt64 = 0x8080808080808080

@inline(.always)
def zero_bytes(x: UInt64) -> UInt64:  # bit de poids fort de chaque octet nul de x, exactement
    return ~(((x & ~HIGHS) + ~HIGHS) | x) & HIGHS

# Niveau spécialisé : candidates parmi les 64 positions qui partent de p ; premier octet de l'aiguille en p + i,
# dernier en p + i + m - 1.
@inline(.always)
def search_candidates(p: P, m: Int, c0: Int, c1: Int) -> UInt64:
    var a = p.unsafe_load[width=64, alignment=1](0)
    var b = p.unsafe_offset(m - 1).unsafe_load[width=64, alignment=1](0)
    return UInt64(pack_bits(a.eq(B64(UInt8(c0))) & b.eq(B64(UInt8(c1)))))

def search_block(buf: P, nbytes: Int, len: P32, needle: P, m: Int, rows: P32) -> Int:
    var r = 0
    var k = 0
    var row_end = Int(len[unsafe_offset=0]) if nbytes != 0 else 0
    var n0 = r8(needle, 0)
    var n1 = r8(needle, m - 1)
    var first = ONES * UInt64(n0)
    var last = ONES * UInt64(n1)
    var stop = nbytes - m + 1 if nbytes >= m else 0  # positions de départ possibles : [0, stop)
    var i = 0
    while i < stop:
        var cand: UInt64 = 0
        var step = 8
        var shift = 3  # un bit candidat par octet du mot : rang du bit / 8
        comptime if SPECIAL:
            # 64 positions d'un coup, un bit candidat par position ; la boucle ne s'arrête qu'à une candidate
            while i + 64 + m - 1 <= nbytes:
                cand = search_candidates(at(buf, i), m, n0, n1)
                if cand != 0:
                    break
                i += 64
            if cand != 0:
                step = 64
                shift = 0
        if cand == 0:
            # boucle serrée sur les mots sans candidate
            while i + 8 <= stop:
                cand = zero_bytes((r64(buf, i) ^ first) | (r64(buf, i + m - 1) ^ last))
                if cand != 0:
                    break
                i += 8
            if cand == 0:  # fin du bloc : moins de 8 positions, octet par octet
                for j in range(i, stop):
                    if r8(buf, j) == n0 and r8(buf, j + m - 1) == n1:
                        cand |= UInt64(0x80) << UInt64(8 * (j - i))
        var next = i + step
        while cand != 0:
            var hit = i + (Int(count_trailing_zeros(cand)) >> shift)
            cand &= cand - 1
            if not same_short(at(buf, hit + 1), at(needle, 1), m - 2):
                continue
            while row_end <= hit:
                r += 1
                row_end += Int(len[unsafe_offset=r])
            if hit + m <= row_end:  # la suite de la ligne est sautée
                rows[unsafe_offset=k] = Int32(r)
                k += 1
                next = row_end
                break
        i = next
    return k

# Longueurs d'un bloc de chaînes (dans len) ; rend le nombre de ses octets.
def block_lengths(c: Col, b: Int, len: P32) -> Int:
    var n = e_count(c, b)
    unpack(c, b, 0, n, len)
    var total = 0
    for i in range(n):
        total += Int(len[unsafe_offset=i])
    return total

# ------------------------------------------------------------------------------------------------ dix premiers
# Structure d'un fil : dix entrées de 32 octets (compte et longueur sur 32 bits, entier, position), puis leur nombre.
comptime TOP_SIZE = 384

# Ordre : compte décroissant, entier croissant, chaîne croissante. Le groupe vient-il avant l'entrée i ?
def top_before(bytes: P, t: P, count: Int, len: Int, ikey: Int, off: Int, i: Int) -> Bool:
    var e = at(t, 32 * i)
    var c = r32(e, 0)
    if count != c:
        return count > c
    var ik = ri(e, 8)
    if ikey != ik:
        return ikey < ik
    var l = r32(e, 4)
    var d = compare_bytes(at(bytes, off), at(bytes, ri(e, 16)), min(len, l))
    return d < 0 if d != 0 else len < l

def top_add(bytes: P, t: P, count: Int, len: Int, ikey: Int, off: Int):
    var n = ri(t, 320)
    if n == 10 and not top_before(bytes, t, count, len, ikey, off, 9):
        return
    var i = 9
    if n < 10:
        i = n
        wi(t, 320, n + 1)
    while i > 0 and top_before(bytes, t, count, len, ikey, off, i - 1):
        unsafe_memcpy(dest=at(t, 32 * i), src=at(t, 32 * (i - 1)), count=32)
        i -= 1
    var e = at(t, 32 * i)
    w32(e, 0, count)
    w32(e, 4, len)
    wi(e, 8, ikey)
    wi(e, 16, off)

# ================================================================================================ T1 (TPC-H Q1)
# Colonnes : 0 l_shipdate, 1 l_returnflag, 2 l_linestatus, 3 l_quantity, 4 l_extendedprice, 5 l_discount, 6 l_tax.
def t1_task(c: Ctx, tid: Int):
    var s = scratch_of(c, tid)
    var ship = c.cols[unsafe_offset=0]
    var rf = c.cols[unsafe_offset=1]
    var ls = c.cols[unsafe_offset=2]
    var qty = c.cols[unsafe_offset=3]
    var ext = c.cols[unsafe_offset=4]
    var disc = c.cols[unsafe_offset=5]
    var tax = c.cols[unsafe_offset=6]
    var cut = c.hi
    var agg = at(c.agg, 384 * tid)
    unsafe_memset_zero(agg, 384)
    while True:
        var b = take(c)
        if b < 0:
            break
        if e_min(ship, b) > cut:  # bloc exclu par sa carte de zones
            continue
        var all = e_max(ship, b) <= cut  # bloc retenu en entier : le filtre n'est pas évalué
        var count = e_count(ship, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            unpack(rf, b, st, n, s.a)
            unpack(ls, b, st, n, s.b)
            unpack(qty, b, st, n, s.c)
            unpack(ext, b, st, n, s.d)
            unpack(disc, b, st, n, s.e)
            unpack(tax, b, st, n, s.f)
            t1_exprs(s, n)
            if not all:
                unpack(ship, b, st, n, s.pos)
            t1_aggregate(agg, s.g, s.c, s.d, s.e, s.x, s.y, not all, s.pos, Int32(cut), n, s.sel)
            st += VEC

def t1_open(mut c: Ctx, data: String) raises:
    c.cols[unsafe_offset=0] = col_open(data, "lineitem", "l_shipdate")
    c.cols[unsafe_offset=1] = col_open(data, "lineitem", "l_returnflag")
    c.cols[unsafe_offset=2] = col_open(data, "lineitem", "l_linestatus")
    c.cols[unsafe_offset=3] = col_open(data, "lineitem", "l_quantity")
    c.cols[unsafe_offset=4] = col_open(data, "lineitem", "l_extendedprice")
    c.cols[unsafe_offset=5] = col_open(data, "lineitem", "l_discount")
    c.cols[unsafe_offset=6] = col_open(data, "lineitem", "l_tax")
    c.hi = days_from_civil(1998, 9, 2)

def t1_run(c: Ctx, mut res: List[UInt8]):
    var rf = c.cols[unsafe_offset=1]
    var ls = c.cols[unsafe_offset=2]
    counter_set(c, c.cols[unsafe_offset=0].nblocks)
    run(c, 1)
    for g in range(6):
        var sums = Array[Int, 6](fill=0)
        for t in range(c.nt):
            comptime for j in range(6):
                sums[j] += ri(c.agg, 384 * t + 64 * g + 8 * j)
        if sums[5] == 0:
            continue
        out_bytes(res, dict_pos(rf, g // 2), dict_len(rf, g // 2))
        out_text(res, "|")
        out_bytes(res, dict_pos(ls, g % 2), dict_len(ls, g % 2))
        comptime for j in range(6):
            out_text(res, "|")
            out_int(res, sums[j])
        out_text(res, "\n")

# ================================================================================================ T6 (TPC-H Q6)
# Colonnes : 0 l_shipdate, 1 l_discount, 2 l_quantity, 3 l_extendedprice.
def t6_task(c: Ctx, tid: Int):
    var s = scratch_of(c, tid)
    var ship = c.cols[unsafe_offset=0]
    var disc = c.cols[unsafe_offset=1]
    var qty = c.cols[unsafe_offset=2]
    var ext = c.cols[unsafe_offset=3]
    var lo = c.lo
    var hi = c.hi
    var sum = 0
    while True:
        var b = take(c)
        if b < 0:
            break
        if e_max(ship, b) < lo or e_min(ship, b) >= hi:
            continue
        var count = e_count(ship, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            var base = st
            st += VEC
            unpack(ship, b, base, n, s.a)
            var k = sel_between(s.a, n, Int32(lo), Int32(hi - 1), base, s.pos)
            if k == 0:
                continue
            unpack_sel(disc, b, s.pos, k, s.b, s.tmp)
            var k2 = keep_between(s.b, s.pos, s.b, k, 5, 7, s.sel, s.c)
            if k2 == 0:
                continue
            unpack_sel(qty, b, s.sel, k2, s.d, s.tmp)
            var k3 = keep_between(s.d, s.sel, s.c, k2, Int32.MIN, 2399, s.sel2, s.e)
            if k3 == 0:
                continue
            unpack_sel(ext, b, s.sel2, k3, s.f, s.tmp)
            for i in range(k3):
                sum += Int(s.f[unsafe_offset=i]) * Int(s.e[unsafe_offset=i])
    wi(per_thread(c.res, tid), 0, sum)

def t6_open(mut c: Ctx, data: String) raises:
    c.cols[unsafe_offset=0] = col_open(data, "lineitem", "l_shipdate")
    c.cols[unsafe_offset=1] = col_open(data, "lineitem", "l_discount")
    c.cols[unsafe_offset=2] = col_open(data, "lineitem", "l_quantity")
    c.cols[unsafe_offset=3] = col_open(data, "lineitem", "l_extendedprice")
    c.lo = days_from_civil(1994, 1, 1)
    c.hi = days_from_civil(1995, 1, 1)

def t6_run(c: Ctx, mut res: List[UInt8]):
    counter_set(c, c.cols[unsafe_offset=0].nblocks)
    run(c, 2)
    var sum = 0
    for t in range(c.nt):
        sum += ri(per_thread(c.res, t), 0)
    out_int(res, sum)
    out_text(res, "\n")

# ================================================================================================ T9 (TPC-H Q9)
# 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
# 2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
# 4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
# 5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
#    commandes ; agrégat par nation et année.
# Tuple de lineitem, 16 octets : commande, nation (32 bits chacune), montant. Tuple de orders, 8 octets : commande,
# date. Colonnes : 0 p_partkey, 1 p_name, 2 ps_partkey, 3 ps_suppkey, 4 ps_supplycost, 5 s_suppkey, 6 s_nationkey,
# 7 n_nationkey, 8 n_name, 9 l_partkey, 10 l_suppkey, 11 l_orderkey, 12 l_quantity, 13 l_extendedprice,
# 14 l_discount, 15 o_orderkey, 16 o_orderdate. Tables communes : 0 pièces, 1 coûts, 2 fournisseurs, 3 filtre.
def t9_part_task(c: Ctx, tid: Int):
    var s = scratch_of(c, tid)
    var partkey = c.cols[unsafe_offset=0]
    var name = c.cols[unsafe_offset=1]
    var l1 = per_thread(c.l1, tid)
    list_init(l1, arena_of(c, tid))
    while True:
        var b = take(c)
        if b < 0:
            break
        var nbytes = block_lengths(name, b, s.len)
        var k = search_block(at(name.aux, e_aux_off(name, b)), nbytes, s.len, c.needle, 5, s.rows)
        var i = 0
        while i < k:
            var n = min(k - i, VEC)
            unpack_sel(partkey, b, s.rows.unsafe_offset(i), n, s.a, s.tmp)
            for j in range(n):
                list_push(l1, Int(s.a[unsafe_offset=j]))
            i += VEC

# Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans un ensemble (table et filtre).
@inline(.always)
def semi(set: P, filter: P, key: P32, n: Int, st: Int, pos: P32, keys: P32) -> Int:
    var k = 0
    for i in range(n):
        var x = key[unsafe_offset=i]
        var h = hash_int(Int(x))
        if bloom_test(filter, h) and map_find_h(set, Int(x), h) != 0:
            pos[unsafe_offset=k] = Int32(st + i)
            keys[unsafe_offset=k] = x
            k += 1
    return k

def t9_ps_task(c: Ctx, tid: Int):
    var s = scratch_of(c, tid)
    var ps_partkey = c.cols[unsafe_offset=2]
    var ps_suppkey = c.cols[unsafe_offset=3]
    var ps_cost = c.cols[unsafe_offset=4]
    var l1 = per_thread(c.l1, tid)
    var l2 = per_thread(c.l2, tid)
    list_init(l1, arena_of(c, tid))
    list_init(l2, arena_of(c, tid))
    while True:
        var b = take(c)
        if b < 0:
            break
        var count = e_count(ps_partkey, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            unpack(ps_partkey, b, st, n, s.a)
            var k = semi(c.shared, at(c.shared, 192), s.a, n, st, s.pos, s.b)
            if k != 0:
                unpack_sel(ps_suppkey, b, s.pos, k, s.c, s.tmp)
                unpack_sel(ps_cost, b, s.pos, k, s.d, s.tmp)
                for i in range(k):
                    list_push(l1, (Int(s.b[unsafe_offset=i]) << 32) | Int(s.c[unsafe_offset=i]))
                    list_push(l2, Int(s.d[unsafe_offset=i]))
            st += VEC

def t9_line_task(c: Ctx, tid: Int):
    var s = scratch_of(c, tid)
    var l_partkey = c.cols[unsafe_offset=9]
    var l_suppkey = c.cols[unsafe_offset=10]
    var l_orderkey = c.cols[unsafe_offset=11]
    var l_qty = c.cols[unsafe_offset=12]
    var l_ext = c.cols[unsafe_offset=13]
    var l_disc = c.cols[unsafe_offset=14]
    var ps = at(c.shared, 64)
    var supp = at(c.shared, 128)
    var p = parts_of(c.parts, tid)
    parts_init(p, arena_of(c, tid), 16)
    while True:
        var b = take(c)
        if b < 0:
            break
        var count = e_count(l_partkey, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            unpack(l_partkey, b, st, n, s.a)
            var k = semi(c.shared, at(c.shared, 192), s.a, n, st, s.pos, s.b)
            if k != 0:
                unpack_sel(l_suppkey, b, s.pos, k, s.c, s.tmp)
                unpack_sel(l_orderkey, b, s.pos, k, s.d, s.tmp)
                unpack_sel(l_qty, b, s.pos, k, s.e, s.tmp)
                unpack_sel(l_ext, b, s.pos, k, s.f, s.tmp)
                unpack_sel(l_disc, b, s.pos, k, s.g, s.tmp)
                comptime if SPECIAL:
                    for i in range(k):  # les cases des deux tables sont préchargées pour tout le vecteur
                        map_fetch(ps, (Int(s.b[unsafe_offset=i]) << 32) | Int(s.c[unsafe_offset=i]))
                        map_fetch(supp, Int(s.c[unsafe_offset=i]))
                for i in range(k):
                    var sk = Int(s.c[unsafe_offset=i])
                    var okey = Int(s.d[unsafe_offset=i])
                    var cost = map_get(ps, (Int(s.b[unsafe_offset=i]) << 32) | sk)
                    var nation = map_get(supp, sk)
                    var t = parts_push(p, 16, part_of(hash_int(okey)))
                    w32(t, 0, okey)
                    w32(t, 4, nation)
                    var amount = Int(s.f[unsafe_offset=i]) * (100 - Int(s.g[unsafe_offset=i]))
                    wi(t, 8, amount - cost * Int(s.e[unsafe_offset=i]))
            st += VEC
    parts_close(p)

def t9_orders_task(c: Ctx, tid: Int):
    var s = scratch_of(c, tid)
    var o_orderkey = c.cols[unsafe_offset=15]
    var o_orderdate = c.cols[unsafe_offset=16]
    var p = parts_of(c.parts2, tid)
    parts_init(p, arena_of(c, tid), 8)
    while True:
        var b = take(c)
        if b < 0:
            break
        var count = e_count(o_orderkey, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            unpack(o_orderkey, b, st, n, s.a)
            unpack(o_orderdate, b, st, n, s.b)
            hash_keys(s.a, n, s.h)
            for i in range(n):
                var t = parts_push(p, 8, part_of(s.h[unsafe_offset=i]))
                w32(t, 0, Int(s.a[unsafe_offset=i]))
                w32(t, 4, Int(s.b[unsafe_offset=i]))
            st += VEC
    parts_close(p)

def t9_join_task(c: Ctx, tid: Int):
    var a = arena_of(c, tid)
    var nt = c.nt
    var agg = per_thread(c.maps, tid)
    var m = per_thread(c.l4, tid)  # table de la partition en cours
    map_init(agg, a, 1024)
    while True:
        var k = take(c)
        if k < 0:
            break
        var n = parts_count(c.parts, nt, k)
        if n == 0:
            continue
        var tu = arena_alloc(a, n * 16)
        var next = arena_alloc(a, n * 4)
        # commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande
        map_init(m, a, pow2_for(n))
        var i = 0
        for t in range(nt):
            var ch = ri(parts_of(c.parts, t), P_HEAD + 8 * k)
            while ch != 0:
                var chunk = to_ptr(ch)
                var p = at(chunk, 64)
                var e = at(chunk, 64 + r32(chunk, 8))
                while p != e:
                    var before = ri(m, 16)
                    var cell = map_upsert(m, r32(p, 0))
                    w64(tu, 16 * i, r64(p, 0))
                    w64(tu, 16 * i + 8, r64(p, 8))
                    w32(next, 4 * i, ri(cell, 8) if ri(m, 16) == before else -1)
                    wi(cell, 8, i)
                    i += 1
                    p = at(p, 16)
                ch = ri(chunk, 0)
        for t in range(nt):
            var ch = ri(parts_of(c.parts2, t), P_HEAD + 8 * k)
            while ch != 0:
                var chunk = to_ptr(ch)
                var p = at(chunk, 64)
                var e = at(chunk, 64 + r32(chunk, 8))
                while p != e:
                    comptime if SPECIAL:
                        if Int(p) + 8 * AHEAD < Int(e):
                            map_fetch(m, r32(p, 8 * AHEAD))
                    var cell = map_find(m, r32(p, 0))
                    if cell != 0:
                        var year = year_of(c.years, r32(p, 4))
                        var j = ri(to_ptr(cell), 8)
                        while j >= 0:
                            add_to(map_upsert(agg, (r32(tu, 16 * j + 4) << 16) | year), 8, ri(tu, 16 * j + 8))
                            j = r32(next, 4 * j)
                    p = at(p, 8)
                ch = ri(chunk, 0)

def t9_open(mut c: Ctx, data: String) raises:
    c.cols[unsafe_offset=0] = col_open(data, "part", "p_partkey")
    c.cols[unsafe_offset=1] = col_open(data, "part", "p_name")
    c.cols[unsafe_offset=2] = col_open(data, "partsupp", "ps_partkey")
    c.cols[unsafe_offset=3] = col_open(data, "partsupp", "ps_suppkey")
    c.cols[unsafe_offset=4] = col_open(data, "partsupp", "ps_supplycost")
    c.cols[unsafe_offset=5] = col_open(data, "supplier", "s_suppkey")
    c.cols[unsafe_offset=6] = col_open(data, "supplier", "s_nationkey")
    c.cols[unsafe_offset=7] = col_open(data, "nation", "n_nationkey")
    c.cols[unsafe_offset=8] = col_open(data, "nation", "n_name")
    c.cols[unsafe_offset=9] = col_open(data, "lineitem", "l_partkey")
    c.cols[unsafe_offset=10] = col_open(data, "lineitem", "l_suppkey")
    c.cols[unsafe_offset=11] = col_open(data, "lineitem", "l_orderkey")
    c.cols[unsafe_offset=12] = col_open(data, "lineitem", "l_quantity")
    c.cols[unsafe_offset=13] = col_open(data, "lineitem", "l_extendedprice")
    c.cols[unsafe_offset=14] = col_open(data, "lineitem", "l_discount")
    c.cols[unsafe_offset=15] = col_open(data, "orders", "o_orderkey")
    c.cols[unsafe_offset=16] = col_open(data, "orders", "o_orderdate")
    c.needle = bytes_of("green")

def t9_run(c: Ctx, mut res: List[UInt8]):
    var s = scratch_of(c, 0)
    var a0 = arena_of(c, 0)
    var nt = c.nt
    var part = c.shared
    var ps = at(c.shared, 64)
    var supp = at(c.shared, 128)
    var fpart = at(c.shared, 192)
    counter_set(c, c.cols[unsafe_offset=1].nblocks)
    run(c, 3)
    var n = 0
    for t in range(nt):
        n += list_len(per_thread(c.l1, t))
    map_init(part, a0, pow2_for(n))
    bloom_init(fpart, a0, n)
    for t in range(nt):
        var l = per_thread(c.l1, t)
        for i in range(list_len(l)):
            var key = list_get(l, i)
            _ = map_upsert(part, key)
            bloom_add(fpart, hash_int(key))
    counter_set(c, c.cols[unsafe_offset=2].nblocks)
    run(c, 4)
    n = 0
    for t in range(nt):
        n += list_len(per_thread(c.l1, t))
    map_init(ps, a0, pow2_for(n))
    for t in range(nt):
        var l1 = per_thread(c.l1, t)
        var l2 = per_thread(c.l2, t)
        for i in range(list_len(l1)):
            wi(map_upsert(ps, list_get(l1, i)), 8, list_get(l2, i))
    var s_suppkey = c.cols[unsafe_offset=5]
    var s_nationkey = c.cols[unsafe_offset=6]
    map_init(supp, a0, pow2_for(s_suppkey.nrows))
    for b in range(s_suppkey.nblocks):
        var count = e_count(s_suppkey, b)
        var st = 0
        while st < count:
            var m = min(count - st, VEC)
            unpack(s_suppkey, b, st, m, s.a)
            unpack(s_nationkey, b, st, m, s.b)
            for i in range(m):
                wi(map_upsert(supp, Int(s.a[unsafe_offset=i])), 8, Int(s.b[unsafe_offset=i]))
            st += VEC
    counter_set(c, c.cols[unsafe_offset=9].nblocks)
    run(c, 5)
    counter_set(c, c.cols[unsafe_offset=15].nblocks)
    run(c, 6)
    counter_set(c, NPART)
    run(c, 7)
    # fusion ; nation -> nom ; tri par nom puis année décroissante
    var total = at(c.shared, 256)
    map_init(total, a0, 1024)
    for t in range(nt):
        var m = per_thread(c.maps, t)
        var cells = rp(m, 0)
        for j in range(ri(m, 8) + 1):
            var key = ri(cells, 16 * j)
            if key != -1:
                add_to(map_upsert(total, key), 8, ri(cells, 16 * j + 8))
    var n_nationkey = c.cols[unsafe_offset=7]
    var n_name = c.cols[unsafe_offset=8]
    var nat = at(c.shared, 320)
    map_init(nat, a0, 64)
    unpack(n_nationkey, 0, 0, n_nationkey.nrows, s.a)
    unpack(n_name, 0, 0, n_name.nrows, s.b)
    for i in range(n_nationkey.nrows):
        wi(map_upsert(nat, Int(s.a[unsafe_offset=i])), 8, Int(s.b[unsafe_offset=i]))
    # lignes du résultat : rang de la case dans la table, triées par insertion
    var cells = rp(total, 0)
    var rows = List[Int]()
    for j in range(ri(total, 8) + 1):
        if ri(cells, 16 * j) != -1:
            var q = len(rows)
            rows.append(j)
            while q > 0 and t9_before(n_name, nat, cells, j, rows[q - 1]):
                rows[q] = rows[q - 1]
                q -= 1
            rows[q] = j
    for i in range(len(rows)):
        var key = ri(cells, 16 * rows[i])
        var code = map_get(nat, key >> 16)
        out_bytes(res, dict_pos(n_name, code), dict_len(n_name, code))
        out_text(res, "|")
        out_int(res, key & 0xFFFF)
        out_text(res, "|")
        out_int(res, ri(cells, 16 * rows[i] + 8))
        out_text(res, "\n")

# La case x vient-elle avant la case y ? Nom de la nation, puis année décroissante.
def t9_before(n_name: Col, nat: P, cells: P, x: Int, y: Int) -> Bool:
    var kx = ri(cells, 16 * x)
    var ky = ri(cells, 16 * y)
    var cx = map_get(nat, kx >> 16)
    var cy = map_get(nat, ky >> 16)
    var lx = dict_len(n_name, cx)
    var ly = dict_len(n_name, cy)
    var d = compare_bytes(dict_pos(n_name, cx), dict_pos(n_name, cy), min(lx, ly))
    if d != 0:
        return d < 0
    if lx != ly:
        return lx < ly
    return (kx & 0xFFFF) > (ky & 0xFFFF)

# ================================================================================================ T18 (TPC-H Q18)
# Tuple de lineitem, 8 octets : commande, quantité (32 bits chacune). Colonnes : 0 l_orderkey, 1 l_quantity,
# 2 o_orderkey, 3 o_custkey, 4 o_orderdate, 5 o_totalprice, 6 c_custkey, 7 c_name. Tables communes : 0 commandes
# retenues, 1 clients, 2 et 3 leurs filtres.
def t18_scatter_task(c: Ctx, tid: Int):  # lineitem réparti par commande
    var s = scratch_of(c, tid)
    var l_orderkey = c.cols[unsafe_offset=0]
    var l_qty = c.cols[unsafe_offset=1]
    var p = parts_of(c.parts, tid)
    parts_init(p, arena_of(c, tid), 8)
    while True:
        var b = take(c)
        if b < 0:
            break
        var count = e_count(l_orderkey, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            unpack(l_orderkey, b, st, n, s.a)
            unpack(l_qty, b, st, n, s.b)
            hash_keys(s.a, n, s.h)
            for i in range(n):
                var t = parts_push(p, 8, part_of(s.h[unsafe_offset=i]))
                w32(t, 0, Int(s.a[unsafe_offset=i]))
                w32(t, 4, Int(s.b[unsafe_offset=i]))
            st += VEC
    parts_close(p)

def t18_agg_task(c: Ctx, tid: Int):  # une partition : somme par commande ; garde celles de plus de 300 unités
    var a = arena_of(c, tid)
    var nt = c.nt
    var l1 = per_thread(c.l1, tid)
    var m = per_thread(c.maps, tid)
    list_init(l1, a)
    while True:
        var k = take(c)
        if k < 0:
            break
        map_init(m, a, pow2_start(parts_count(c.parts, nt, k)))
        for t in range(nt):
            var ch = ri(parts_of(c.parts, t), P_HEAD + 8 * k)
            while ch != 0:
                var chunk = to_ptr(ch)
                var p = at(chunk, 64)
                var e = at(chunk, 64 + r32(chunk, 8))
                while p != e:
                    comptime if SPECIAL:
                        if Int(p) + 8 * AHEAD < Int(e):
                            map_fetch(m, r32(p, 8 * AHEAD))
                    add_to(map_upsert(m, r32(p, 0)), 8, r32(p, 4))
                    p = at(p, 8)
                ch = ri(chunk, 0)
        var cells = rp(m, 0)
        for j in range(ri(m, 8) + 1):
            var key = ri(cells, 16 * j)
            if key != -1 and ri(cells, 16 * j + 8) > 30000:
                list_push(l1, key)

def t18_orders_task(c: Ctx, tid: Int):  # commandes retenues : client, date, prix
    var s = scratch_of(c, tid)
    var a = arena_of(c, tid)
    var o_orderkey = c.cols[unsafe_offset=2]
    var o_custkey = c.cols[unsafe_offset=3]
    var o_orderdate = c.cols[unsafe_offset=4]
    var o_totalprice = c.cols[unsafe_offset=5]
    var l1 = per_thread(c.l1, tid)
    var l2 = per_thread(c.l2, tid)
    var l3 = per_thread(c.l3, tid)
    var l4 = per_thread(c.l4, tid)
    list_init(l1, a)
    list_init(l2, a)
    list_init(l3, a)
    list_init(l4, a)
    while True:
        var b = take(c)
        if b < 0:
            break
        var count = e_count(o_orderkey, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            unpack(o_orderkey, b, st, n, s.a)
            var k = semi(c.shared, at(c.shared, 128), s.a, n, st, s.pos, s.b)
            if k != 0:
                unpack_sel(o_custkey, b, s.pos, k, s.c, s.tmp)
                unpack_sel(o_orderdate, b, s.pos, k, s.d, s.tmp)
                unpack_sel(o_totalprice, b, s.pos, k, s.e, s.tmp)
                for i in range(k):
                    list_push(l1, Int(s.b[unsafe_offset=i]))
                    list_push(l2, Int(s.c[unsafe_offset=i]))
                    list_push(l3, Int(s.d[unsafe_offset=i]))
                    list_push(l4, Int(s.e[unsafe_offset=i]))
            st += VEC

def t18_cust_task(c: Ctx, tid: Int):  # clients de ces commandes : position et longueur de leur nom
    var s = scratch_of(c, tid)
    var a = arena_of(c, tid)
    var c_custkey = c.cols[unsafe_offset=6]
    var c_name = c.cols[unsafe_offset=7]
    var cust = at(c.shared, 64)
    var fcust = at(c.shared, 192)
    var l1 = per_thread(c.l1, tid)
    var l2 = per_thread(c.l2, tid)
    var l3 = per_thread(c.l3, tid)
    list_init(l1, a)
    list_init(l2, a)
    list_init(l3, a)
    while True:
        var b = take(c)
        if b < 0:
            break
        var count = e_count(c_custkey, b)
        var pos = e_aux_off(c_name, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            unpack(c_custkey, b, st, n, s.a)
            unpack(c_name, b, st, n, s.b)
            for i in range(n):
                var key = Int(s.a[unsafe_offset=i])
                var len = Int(s.b[unsafe_offset=i])
                var h = hash_int(key)
                if bloom_test(fcust, h) and map_find_h(cust, key, h) != 0:
                    list_push(l1, key)
                    list_push(l2, pos)
                    list_push(l3, len)
                pos += len
            st += VEC

def t18_sum_task(c: Ctx, tid: Int):  # lineitem des commandes retenues : somme des quantités
    var s = scratch_of(c, tid)
    var l_orderkey = c.cols[unsafe_offset=0]
    var l_qty = c.cols[unsafe_offset=1]
    var m = per_thread(c.maps, tid)
    map_init(m, arena_of(c, tid), 1024)
    while True:
        var b = take(c)
        if b < 0:
            break
        var count = e_count(l_orderkey, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            unpack(l_orderkey, b, st, n, s.a)
            var k = semi(c.shared, at(c.shared, 128), s.a, n, st, s.pos, s.b)
            if k != 0:
                unpack_sel(l_qty, b, s.pos, k, s.c, s.tmp)
                for i in range(k):
                    add_to(map_upsert(m, Int(s.b[unsafe_offset=i])), 8, Int(s.c[unsafe_offset=i]))
            st += VEC

def t18_open(mut c: Ctx, data: String) raises:
    c.cols[unsafe_offset=0] = col_open(data, "lineitem", "l_orderkey")
    c.cols[unsafe_offset=1] = col_open(data, "lineitem", "l_quantity")
    c.cols[unsafe_offset=2] = col_open(data, "orders", "o_orderkey")
    c.cols[unsafe_offset=3] = col_open(data, "orders", "o_custkey")
    c.cols[unsafe_offset=4] = col_open(data, "orders", "o_orderdate")
    c.cols[unsafe_offset=5] = col_open(data, "orders", "o_totalprice")
    c.cols[unsafe_offset=6] = col_open(data, "customer", "c_custkey")
    c.cols[unsafe_offset=7] = col_open(data, "customer", "c_name")

# La ligne x (48 octets : commande, client, date, prix, somme, rang du nom) vient-elle avant la ligne y ? Prix
# décroissant, date, commande.
def t18_before(x: P, y: P) -> Bool:
    if ri(x, 24) != ri(y, 24):
        return ri(x, 24) > ri(y, 24)
    if ri(x, 16) != ri(y, 16):
        return ri(x, 16) < ri(y, 16)
    return ri(x, 0) < ri(y, 0)

def t18_run(c: Ctx, mut res: List[UInt8]):
    var a0 = arena_of(c, 0)
    var nt = c.nt
    var big = c.shared
    var cust = at(c.shared, 64)
    var fbig = at(c.shared, 128)
    var fcust = at(c.shared, 192)
    # 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
    counter_set(c, c.cols[unsafe_offset=0].nblocks)
    run(c, 8)
    counter_set(c, NPART)
    run(c, 9)
    var n = 0
    for t in range(nt):
        n += list_len(per_thread(c.l1, t))
    map_init(big, a0, pow2_for(n))
    bloom_init(fbig, a0, n)
    for t in range(nt):
        var l = per_thread(c.l1, t)
        for i in range(list_len(l)):
            var key = list_get(l, i)
            _ = map_upsert(big, key)
            bloom_add(fbig, hash_int(key))
    # 4. leurs lignes dans orders
    counter_set(c, c.cols[unsafe_offset=2].nblocks)
    run(c, 10)
    var rows = arena_alloc(a0, (n + 1) * 48)
    var nr = 0
    map_init(cust, a0, pow2_for(n))
    bloom_init(fcust, a0, n)
    for t in range(nt):
        var l1 = per_thread(c.l1, t)
        for i in range(list_len(l1)):
            var r = at(rows, 48 * nr)
            var ck = list_get(per_thread(c.l2, t), i)
            wi(r, 0, list_get(l1, i))
            wi(r, 8, ck)
            wi(r, 16, list_get(per_thread(c.l3, t), i))
            wi(r, 24, list_get(per_thread(c.l4, t), i))
            wi(r, 32, 0)
            nr += 1
            _ = map_upsert(cust, ck)
            bloom_add(fcust, hash_int(ck))
    # 5. leurs clients ; 6. leurs lignes dans lineitem
    counter_set(c, c.cols[unsafe_offset=6].nblocks)
    run(c, 11)
    var name_pos = at(c.shared, 256)  # client -> position de son nom ; sa longueur est dans une seconde table
    var name_len = at(c.shared, 320)
    map_init(name_pos, a0, pow2_for(n))
    map_init(name_len, a0, pow2_for(n))
    for t in range(nt):
        var l1 = per_thread(c.l1, t)
        for i in range(list_len(l1)):
            wi(map_upsert(name_pos, list_get(l1, i)), 8, list_get(per_thread(c.l2, t), i))
            wi(map_upsert(name_len, list_get(l1, i)), 8, list_get(per_thread(c.l3, t), i))
    counter_set(c, c.cols[unsafe_offset=0].nblocks)
    run(c, 12)
    for i in range(nr):
        var r = at(rows, 48 * i)
        for t in range(nt):
            var cell = map_find(per_thread(c.maps, t), ri(r, 0))
            if cell != 0:
                add_to(r, 32, ri(to_ptr(cell), 8))
    # tri par insertion des rangs des lignes
    var order = List[Int]()
    for i in range(nr):
        var q = len(order)
        order.append(i)
        while q > 0 and t18_before(at(rows, 48 * i), at(rows, 48 * order[q - 1])):
            order[q] = order[q - 1]
            q -= 1
        order[q] = i
    var aux = c.cols[unsafe_offset=7].aux
    for i in range(min(nr, 100)):
        var r = at(rows, 48 * order[i])
        out_bytes(res, at(aux, map_get(name_pos, ri(r, 8))), map_get(name_len, ri(r, 8)))
        out_text(res, "|")
        out_int(res, ri(r, 8))
        out_text(res, "|")
        out_int(res, ri(r, 0))
        out_text(res, "|")
        out_int(res, ri(r, 16))
        out_text(res, "|")
        out_int(res, ri(r, 24))
        out_text(res, "|")
        out_int(res, ri(r, 32))
        out_text(res, "\n")

# ================================================================================================ TS (tri de orders)
# Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
# bits hauts, date sur les 16 bits bas), puis clé de commande. Colonnes : 0 o_totalprice, 1 o_orderdate, 2 o_orderkey.
# Mots communs (c.shared) : 0 prix maximal, 8 décalage de partition, 16 lignes, 24 blocs de rangs, 32 adresse des
# rangs de départ des partitions. Par fil (c.res), les adresses de trois tableaux par bloc de rangs : 0 sommes,
# 8 clé de tri de la dernière ligne, 16 sa commande.
comptime TS_RANKS = 10000  # rangs par ligne du résultat

@inline(.always)
def ts_less(ka: Int, oa: Int, kb: Int, ob: Int) -> Bool:  # ordre de deux tuples donnés par leurs champs
    return ka < kb or (ka == kb and oa < ob)

@inline(.always)
def ts_before(a: P, i: Int, j: Int) -> Bool:  # tuples aux positions i et j, en octets
    return ts_less(ri(a, i), ri(a, i + 8), ri(a, j), ri(a, j + 8))

@inline(.always)
def ts_swap(a: P, i: Int, j: Int):
    var k = ri(a, i)
    var o = ri(a, i + 8)
    wi(a, i, ri(a, j))
    wi(a, i + 8, ri(a, j + 8))
    wi(a, j, k)
    wi(a, j + 8, o)

# Tri d'une partition (SPEC 4.8) : count tuples à l'adresse first ; les positions sont en octets.
def ts_sort(first: P, count: Int):
    var a = first
    var n = count
    while n > 24:
        var m = 16 * (n >> 1)
        var l = 16 * (n - 1)
        if ts_before(a, m, 0):
            ts_swap(a, 0, m)
        if ts_before(a, l, 0):
            ts_swap(a, 0, l)
        if ts_before(a, l, m):
            ts_swap(a, m, l)
        var pk = ri(a, m)
        var po = ri(a, m + 8)
        var i = 0
        var j = l
        while True:
            i += 16
            while ts_less(ri(a, i), ri(a, i + 8), pk, po):
                i += 16
            j -= 16
            while ts_less(pk, po, ri(a, j), ri(a, j + 8)):
                j -= 16
            if i >= j:
                break
            ts_swap(a, i, j)
        var left = (j >> 4) + 1  # les left premiers tuples sont avant le pivot ou égaux, les autres après ou égaux
        if left < n - left:
            ts_sort(a, left)
            a = at(a, 16 * left)
            n -= left
        else:
            ts_sort(at(a, 16 * left), n - left)
            n = left
    var q = 16
    var end = 16 * n
    while q < end:
        var xk = ri(a, q)
        var xo = ri(a, q + 8)
        var r = q
        while r > 0 and ts_less(xk, xo, ri(a, r - 16), ri(a, r - 8)):
            wi(a, r, ri(a, r - 16))
            wi(a, r + 8, ri(a, r - 8))
            r -= 16
        wi(a, r, xk)
        wi(a, r + 8, xo)
        q += 16

def ts_scatter_task(c: Ctx, tid: Int):  # tuples répartis par plages de prix
    var s = scratch_of(c, tid)
    var price = c.cols[unsafe_offset=0]
    var date = c.cols[unsafe_offset=1]
    var okey = c.cols[unsafe_offset=2]
    var pmax = ri(c.shared, 0)
    var shift = ri(c.shared, 8)
    var p = parts_of(c.parts, tid)
    parts_init(p, arena_of(c, tid), 16)
    while True:
        var b = take(c)
        if b < 0:
            break
        var count = e_count(price, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            unpack(price, b, st, n, s.a)
            unpack(date, b, st, n, s.b)
            unpack(okey, b, st, n, s.c)
            for i in range(n):
                var gap = pmax - Int(s.a[unsafe_offset=i])
                var t = parts_push(p, 16, gap >> shift)
                wi(t, 0, gap << 16 | Int(s.b[unsafe_offset=i]))
                wi(t, 8, Int(s.c[unsafe_offset=i]))
            st += VEC
    parts_close(p)

def ts_sort_task(c: Ctx, tid: Int):  # une partition : recopiée, triée, puis parcourue avec le rang de chaque ligne
    var a = arena_of(c, tid)
    var nt = c.nt
    var total = ri(c.shared, 16)
    var nblocks = ri(c.shared, 24)
    var base = rp(c.shared, 32)
    var sums = arena_alloc(a, 8 * nblocks)
    var lkey = arena_alloc(a, 8 * nblocks)
    var lokey = arena_alloc(a, 8 * nblocks)
    var mine = per_thread(c.res, tid)
    wp(mine, 0, sums)
    wp(mine, 8, lkey)
    wp(mine, 16, lokey)
    for b in range(nblocks):
        wi(sums, 8 * b, 0)
        wi(lokey, 8 * b, -1)
    while True:
        var k = take(c)
        if k < 0:
            break
        var n = parts_count(c.parts, nt, k)
        if n == 0:
            continue
        var tu = arena_alloc(a, 16 * n)
        var w = 0
        for t in range(nt):
            var ch = ri(parts_of(c.parts, t), P_HEAD + 8 * k)
            while ch != 0:
                var chunk = to_ptr(ch)
                var used = r32(chunk, 8)
                unsafe_memcpy(dest=at(tu, w), src=at(chunk, 64), count=used)
                w += used
                ch = ri(chunk, 0)
        ts_sort(tu, n)
        var r = ri(base, 8 * k)  # rang de la ligne qui précède la partition
        var o = 0
        while o < w:
            r += 1
            var b = (r - 1) // TS_RANKS
            var ok = ri(tu, o + 8)
            wi(sums, 8 * b, ri(sums, 8 * b) + r * (ok % 1000))
            if r % TS_RANKS == 0 or r == total:
                wi(lkey, 8 * b, ri(tu, o))
                wi(lokey, 8 * b, ok)
            o += 16

def ts_open(mut c: Ctx, data: String) raises:
    c.cols[unsafe_offset=0] = col_open(data, "orders", "o_totalprice")
    c.cols[unsafe_offset=1] = col_open(data, "orders", "o_orderdate")
    c.cols[unsafe_offset=2] = col_open(data, "orders", "o_orderkey")
    var price = c.cols[unsafe_offset=0]
    var pmin = e_min(price, 0)
    var pmax = e_max(price, 0)
    for b in range(price.nblocks):  # bornes du prix : cartes de zones
        pmin = min(pmin, e_min(price, b))
        pmax = max(pmax, e_max(price, b))
    var shift = 0
    while (pmax - pmin) >> shift >= NPART:
        shift += 1
    wi(c.shared, 0, pmax)
    wi(c.shared, 8, shift)
    wi(c.shared, 16, price.nrows)
    wi(c.shared, 24, (price.nrows + TS_RANKS - 1) // TS_RANKS)
    wp(c.shared, 32, structs(8 * NPART))

def ts_run(c: Ctx, mut res: List[UInt8]):
    var nt = c.nt
    var pmax = ri(c.shared, 0)
    var total = ri(c.shared, 16)
    var nblocks = ri(c.shared, 24)
    var base = rp(c.shared, 32)
    counter_set(c, c.cols[unsafe_offset=0].nblocks)
    run(c, 18)
    var rank = 0
    for k in range(NPART):
        wi(base, 8 * k, rank)
        rank += parts_count(c.parts, nt, k)
    counter_set(c, NPART)
    run(c, 19)
    for b in range(nblocks):
        var sum = 0
        var key = 0
        var okey = -1
        for t in range(nt):
            var mine = per_thread(c.res, t)
            sum += ri(rp(mine, 0), 8 * b)
            if ri(rp(mine, 16), 8 * b) >= 0:
                key = ri(rp(mine, 8), 8 * b)
                okey = ri(rp(mine, 16), 8 * b)
        out_int(res, min((b + 1) * TS_RANKS, total))
        out_text(res, "|")
        out_int(res, okey)
        out_text(res, "|")
        out_int(res, pmax - (key >> 16))
        out_text(res, "|")
        out_int(res, key & 0xFFFF)
        out_text(res, "|")
        out_int(res, sum)
        out_text(res, "\n")

# ================================================================================================ C4
# Colonne : 0 UserID. Résultat d'un fil : clés distinctes, puis présence de la valeur -1.
def c4_scatter_task(c: Ctx, tid: Int):
    var s = scratch_of(c, tid)
    var uid = c.cols[unsafe_offset=0]
    var p = parts_of(c.parts, tid)
    parts_init(p, arena_of(c, tid), 8)
    while True:
        var b = take(c)
        if b < 0:
            break
        var count = e_count(uid, b)
        var v = at(uid.data, e_data_off(uid, b))  # 64 bits : valeurs telles quelles
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            hash_words(at(v, 8 * st), n, s.h)
            for i in range(n):
                w64(parts_push(p, 8, part_of(s.h[unsafe_offset=i])), 0, r64(v, 8 * (st + i)))
            st += VEC
    parts_close(p)

def c4_count_task(c: Ctx, tid: Int):
    var a = arena_of(c, tid)
    var nt = c.nt
    var m = per_thread(c.maps, tid)
    var count = 0
    var minus1 = 0
    while True:
        var k = take(c)
        if k < 0:
            break
        map_init(m, a, pow2_start(parts_count(c.parts, nt, k)))
        for t in range(nt):
            var ch = ri(parts_of(c.parts, t), P_HEAD + 8 * k)
            while ch != 0:
                var chunk = to_ptr(ch)
                var p = at(chunk, 64)
                var e = at(chunk, 64 + r32(chunk, 8))
                while p != e:
                    comptime if SPECIAL:
                        if Int(p) + 8 * AHEAD < Int(e):
                            map_fetch(m, ri(p, 8 * AHEAD))
                    var key = ri(p, 0)
                    if key == -1:  # la valeur qui marque les cases vides est comptée à part
                        minus1 = 1
                    else:
                        _ = map_upsert(m, key)
                    p = at(p, 8)
                ch = ri(chunk, 0)
        count += ri(m, 16)
    wi(per_thread(c.res, tid), 0, count)
    wi(per_thread(c.res, tid), 8, minus1)

def c4_open(mut c: Ctx, data: String) raises:
    c.cols[unsafe_offset=0] = col_open(data, "hits", "UserID")

def c4_run(c: Ctx, mut res: List[UInt8]):
    counter_set(c, c.cols[unsafe_offset=0].nblocks)
    run(c, 13)
    counter_set(c, NPART)
    run(c, 14)
    var count = 0
    var minus1 = 0
    for t in range(c.nt):
        count += ri(per_thread(c.res, t), 0)
        minus1 |= ri(per_thread(c.res, t), 8)
    out_int(res, count + minus1)
    out_text(res, "\n")

# ================================================================================================ agrégations par chaîne
# C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
# fil garde ses dix premiers groupes. Tuple de 32 octets : hachage, entier, position, longueur (32 bits).
# Colonnes : 0 la chaîne, 1 UserID, 2 CounterID, 3 EventDate, 4 DontCountHits, 5 IsRefresh.
def cs_scatter_task(c: Ctx, tid: Int):
    var s = scratch_of(c, tid)
    var str = c.cols[unsafe_offset=0]
    var uid_col = c.cols[unsafe_offset=1]
    var counter = c.cols[unsafe_offset=2]
    var date = c.cols[unsafe_offset=3]
    var dch = c.cols[unsafe_offset=4]
    var refresh = c.cols[unsafe_offset=5]
    var mode = c.mode
    var has_uid = mode == 16
    var lo = c.lo
    var hi = c.hi
    var bytes = str.aux
    var p = parts_of(c.parts, tid)
    parts_init(p, arena_of(c, tid), 32)
    while True:
        var b = take(c)
        if b < 0:
            break
        var count = e_count(str, b)
        if mode == 36:  # cartes de zones : compteur et date
            if e_min(counter, b) > 62 or e_max(counter, b) < 62 or e_max(date, b) < lo or e_min(date, b) > hi:
                continue
        var uid = at(uid_col.data, e_data_off(uid_col, b))  # lu seulement pour C16
        var pos = e_aux_off(str, b)
        var st = 0
        while st < count:
            var n = min(count - st, VEC)
            var base = st
            st += VEC
            unpack(str, b, base, n, s.a)  # longueurs
            for i in range(n):
                s.x[unsafe_offset=i] = Int64(pos)
                pos += Int(s.a[unsafe_offset=i])
            var k: Int
            if mode == 36:
                unpack(counter, b, base, n, s.b)
                k = sel_between(s.b, n, 62, 62, base, s.pos)
                if k == 0:
                    continue
                unpack_sel(date, b, s.pos, k, s.c, s.tmp)
                unpack_sel(dch, b, s.pos, k, s.d, s.tmp)
                unpack_sel(refresh, b, s.pos, k, s.e, s.tmp)
                var k2 = 0
                for i in range(k):
                    var j = Int(s.pos[unsafe_offset=i]) - base
                    var dt = Int(s.c[unsafe_offset=i])
                    s.sel[unsafe_offset=k2] = Int32(j)
                    var keep = Int(dt >= lo) & Int(dt <= hi) & Int(s.d[unsafe_offset=i] == 0)
                    k2 += keep & Int(s.e[unsafe_offset=i] == 0) & Int(s.a[unsafe_offset=j] > 0)
                k = k2
            elif mode == 12:
                k = sel_between(s.a, n, 1, Int32.MAX, 0, s.sel)
            else:
                for i in range(n):
                    s.sel[unsafe_offset=i] = Int32(i)
                k = n
            for j in range(k):
                var i = Int(s.sel[unsafe_offset=j])
                s.h[unsafe_offset=j] = hash_bytes(at(bytes, Int(s.x[unsafe_offset=i])), Int(s.a[unsafe_offset=i]))
            if has_uid:
                for j in range(k):
                    var h = hash64(s.h[unsafe_offset=j] ^ (r64(uid, 8 * (base + Int(s.sel[unsafe_offset=j]))) * K2))
                    s.h[unsafe_offset=j] = h if h != 0 else UInt64(1)
            for j in range(k):
                var i = Int(s.sel[unsafe_offset=j])
                var h = s.h[unsafe_offset=j]
                var t = parts_push(p, 32, part_of(h))
                w64(t, 0, h)
                w64(t, 8, r64(uid, 8 * (base + i)) if has_uid else UInt64(0))
                wi(t, 16, Int(s.x[unsafe_offset=i]))
                w32(t, 24, Int(s.a[unsafe_offset=i]))
    parts_close(p)

def cs_agg_task(c: Ctx, tid: Int):
    var a = arena_of(c, tid)
    var nt = c.nt
    var m = per_thread(c.maps, tid)
    var top = at(c.tops, TOP_SIZE * tid)
    var bytes = c.cols[unsafe_offset=0].aux
    wi(top, 320, 0)
    while True:
        var k = take(c)
        if k < 0:
            break
        smap_init(m, a, pow2_start(parts_count(c.parts, nt, k)), bytes)
        for t in range(nt):
            var ch = ri(parts_of(c.parts, t), P_HEAD + 8 * k)
            while ch != 0:
                var chunk = to_ptr(ch)
                var p = at(chunk, 64)
                var e = at(chunk, 64 + r32(chunk, 8))
                while p != e:
                    comptime if SPECIAL:
                        # à AHEAD tuples : la case et les octets du tuple ; à mi-distance : les octets de la case
                        if Int(p) + 32 * AHEAD < Int(e):
                            var cells = rp(m, 0)
                            var mask = ri(m, 8)
                            fetch(at(cells, 32 * slot(r64(p, 32 * AHEAD), mask)))
                            fetch(at(bytes, ri(p, 32 * AHEAD + 16)))
                            var near = at(cells, 32 * slot(r64(p, 16 * AHEAD), mask))
                            if r64(near, 0) == r64(p, 16 * AHEAD):
                                fetch(at(bytes, ri(near, 16)))
                    smap_add(m, r64(p, 0), ri(p, 8), ri(p, 16), r32(p, 24))
                    p = at(p, 32)
                ch = ri(chunk, 0)
        var cells = rp(m, 0)
        for j in range(ri(m, 8) + 1):
            var cell = at(cells, 32 * j)
            if r64(cell, 0) != 0:
                top_add(bytes, top, r32(cell, 28), r32(cell, 24), ri(cell, 8), ri(cell, 16))

def cs_open(mut c: Ctx, data: String, mode: Int) raises:
    c.mode = mode
    c.cols[unsafe_offset=0] = col_open(data, "hits", "SearchPhrase" if mode == 12 or mode == 16 else "URL")
    for i in range(1, 6):  # colonnes que la requête ne lit pas : celle des chaînes, jamais suivie
        c.cols[unsafe_offset=i] = c.cols[unsafe_offset=0]
    if mode == 16:
        c.cols[unsafe_offset=1] = col_open(data, "hits", "UserID")
    if mode == 36:
        c.cols[unsafe_offset=2] = col_open(data, "hits", "CounterID")
        c.cols[unsafe_offset=3] = col_open(data, "hits", "EventDate")
        c.cols[unsafe_offset=4] = col_open(data, "hits", "DontCountHits")
        c.cols[unsafe_offset=5] = col_open(data, "hits", "IsRefresh")
        c.lo = days_from_civil(2013, 7, 1)
        c.hi = days_from_civil(2013, 7, 31)

def cs_run(c: Ctx, mut res: List[UInt8]):
    var bytes = c.cols[unsafe_offset=0].aux
    counter_set(c, c.cols[unsafe_offset=0].nblocks)
    run(c, 15)
    counter_set(c, NPART)
    run(c, 16)
    var best = at(c.tops, TOP_SIZE * MAXT)
    wi(best, 320, 0)
    for t in range(c.nt):
        var top = at(c.tops, TOP_SIZE * t)
        for i in range(ri(top, 320)):
            var e = at(top, 32 * i)
            top_add(bytes, best, r32(e, 0), r32(e, 4), ri(e, 8), ri(e, 16))
    for i in range(ri(best, 320)):
        var e = at(best, 32 * i)
        if c.mode == 16:
            out_int(res, ri(e, 8))
            out_text(res, "|")
        out_bytes(res, at(bytes, ri(e, 16)), r32(e, 4))
        out_text(res, "|")
        out_int(res, r32(e, 0))
        out_text(res, "\n")

# ================================================================================================ C20
# Colonne : 0 URL.
def c20_task(c: Ctx, tid: Int):
    var s = scratch_of(c, tid)
    var url = c.cols[unsafe_offset=0]
    var count = 0
    while True:
        var b = take(c)
        if b < 0:
            break
        var nbytes = block_lengths(url, b, s.len)
        count += search_block(at(url.aux, e_aux_off(url, b)), nbytes, s.len, c.needle, 6, s.rows)
    wi(per_thread(c.res, tid), 0, count)

def c20_open(mut c: Ctx, data: String) raises:
    c.cols[unsafe_offset=0] = col_open(data, "hits", "URL")
    c.needle = bytes_of("google")

def c20_run(c: Ctx, mut res: List[UInt8]):
    counter_set(c, c.cols[unsafe_offset=0].nblocks)
    run(c, 17)
    var count = 0
    for t in range(c.nt):
        count += ri(per_thread(c.res, t), 0)
    out_int(res, count)
    out_text(res, "\n")

# ================================================================================================ VK
# Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
# de la base. Par tranche de VK_TILE vecteurs de base : leurs normes, la tranche transposée (SPEC, 4.9), puis, pour
# VK_FRONT requêtes à la fois, leurs distances aux vecteurs de la tranche (norme de la requête + norme du vecteur -
# 2 x produit). Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par (distance, identifiant) :
# dix couples de 8 octets, un flottant puis un entier de 32 bits. Colonnes : 0 base, 1 query ; c.shared porte
# l'adresse des normes des requêtes, puis celle des dix meilleurs.
comptime VK_FRONT = 4 if SPECIAL else 2  # requêtes menées de front devant une tranche

# Produit scalaire de deux vecteurs de VK, en simple précision ; il ne sert qu'aux normes. Niveau portable, huit
# voies : la composante k va à l'accumulateur k mod 8 ; puis réduction par moitiés. Huit et non seize : à seize, le
# compilateur prend un registre de 512 bits, et le noyau de VK, en registres de 256 bits, ralentit après lui
# (docs/V7.md, 52). Niveau spécialisé : seize voies dans un registre, multiplication et addition fusionnées.
@inline(.always)
def dot(a: PF, b: PF) -> Float32:
    comptime if SPECIAL:
        var acc = F16(0)
        comptime for k in range(8):
            acc = a.unsafe_load[width=16, alignment=4](16 * k).fma(b.unsafe_load[width=16, alignment=4](16 * k), acc)
        return acc.reduce_add()
    else:
        var s = Array[Float32, 8](fill=0)
        var k = 0
        while k < VK_DIM:
            comptime for j in range(8):
                s[j] += a[unsafe_offset=k + j] * b[unsafe_offset=k + j]
            k += 8
        comptime for j in range(4):
            s[j] += s[j + 4]
        return (s[0] + s[2]) + (s[1] + s[3])

# Le couple (d, id) précède-t-il le couple de rang j du tableau b ?
@inline(.always)
def near_before(d: Float32, id: Int, b: P, j: Int) -> Bool:
    var x = pf(b, 8 * j)[unsafe_offset=0]
    return d < x or (d == x and id < r32(b, 8 * j + 4))

# Insère (d, id) à sa place parmi les dix couples de b.
def near_insert(b: P, d: Float32, id: Int):
    var j = VK_K - 1
    while j > 0 and near_before(d, id, b, j - 1):
        w64(b, 8 * j, r64(b, 8 * (j - 1)))
        j -= 1
    pf(b, 8 * j)[unsafe_offset=0] = d
    w32(b, 8 * j + 4, id)

def near_clear(b: P, n: Int):
    for i in range(n):
        pf(b, 8 * i)[unsafe_offset=0] = Float32.MAX
        w32(b, 8 * i + 4, 0x7FFFFFFF)

# Tranche transposée : t porte les VK_TILE vecteurs d'une tranche composante par composante (t[k * VK_TILE + j] =
# composante k du vecteur j), une tranche incomplète complétée par des zéros. Niveau portable : la copie va rangée
# par rangée, chaque rangée déroulée à la compilation. Niveau spécialisé : seize vecteurs sur seize composantes se
# transposent dans les registres, voies entrelacées par paires, puis par quatre, puis quarts de registre échangés.
@inline(.always)
def transpose16(mut r: Array[F16, 16]):
    var t = Array[F16, 16](fill=F16(0))
    var u = Array[F16, 16](fill=F16(0))
    comptime for i in range(0, 16, 2):
        t[i] = r[i].shuffle[0, 16, 1, 17, 4, 20, 5, 21, 8, 24, 9, 25, 12, 28, 13, 29](r[i + 1])
        t[i + 1] = r[i].shuffle[2, 18, 3, 19, 6, 22, 7, 23, 10, 26, 11, 27, 14, 30, 15, 31](r[i + 1])
    comptime for i in range(0, 16, 4):
        u[i] = t[i].shuffle[0, 1, 16, 17, 4, 5, 20, 21, 8, 9, 24, 25, 12, 13, 28, 29](t[i + 2])
        u[i + 1] = t[i].shuffle[2, 3, 18, 19, 6, 7, 22, 23, 10, 11, 26, 27, 14, 15, 30, 31](t[i + 2])
        u[i + 2] = t[i + 1].shuffle[0, 1, 16, 17, 4, 5, 20, 21, 8, 9, 24, 25, 12, 13, 28, 29](t[i + 3])
        u[i + 3] = t[i + 1].shuffle[2, 3, 18, 19, 6, 7, 22, 23, 10, 11, 26, 27, 14, 15, 30, 31](t[i + 3])
    comptime for e in range(4):
        var ab_lo = u[e].shuffle[0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27](u[4 + e])
        var ab_hi = u[e].shuffle[4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31](u[4 + e])
        var cd_lo = u[8 + e].shuffle[0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27](u[12 + e])
        var cd_hi = u[8 + e].shuffle[4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31](u[12 + e])
        r[e] = ab_lo.shuffle[0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27](cd_lo)
        r[4 + e] = ab_hi.shuffle[0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27](cd_hi)
        r[8 + e] = ab_lo.shuffle[4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31](cd_lo)
        r[12 + e] = ab_hi.shuffle[4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31](cd_hi)

def vk_transpose(v: PF, n: Int, t: PF):
    comptime if SPECIAL:
        if n == VK_TILE:  # sinon, tranche incomplète, la dernière d'une table : la copie qui suit
            var r = Array[F16, 16](fill=F16(0))
            for jb in range(0, VK_TILE, 16):
                for kb in range(0, VK_DIM, 16):
                    comptime for i in range(16):
                        r[i] = v.unsafe_load[width=16, alignment=4]((jb + i) * VK_DIM + kb)
                    transpose16(r)
                    comptime for d in range(16):
                        t.unsafe_store[alignment=4]((kb + d) * VK_TILE + jb, r[d])
            return
    else:
        if n == VK_TILE:
            for k in range(VK_DIM):
                comptime for j in range(VK_TILE):
                    t[unsafe_offset=k * VK_TILE + j] = v[unsafe_offset=j * VK_DIM + k]
            return
    for k in range(VK_DIM):
        for j in range(VK_TILE):
            if j < n:
                t[unsafe_offset=k * VK_TILE + j] = v[unsafe_offset=j * VK_DIM + k]
            else:
                t[unsafe_offset=k * VK_TILE + j] = 0

# Distances d'une requête, puis de VK_FRONT menées de front, aux VK_TILE vecteurs de la tranche : la composante k de
# la requête multiplie la rangée k, et VK_TILE accumulateurs portent les produits scalaires, sans voies ni réduction.
# À plusieurs requêtes, chaque rangée, lue une fois, les sert toutes. Niveau portable : les accumulateurs sont des
# tableaux locaux, et chaque rangée est déroulée à la compilation, sans réordonner un seul calcul : c'est le code
# déroulé que le compilateur vectorise (écrite en boucle, la rangée reste scalaire, et VK prend huit fois plus de
# temps) ; les distances sont calculées dans ces tableaux avant d'être écrites, le langage n'ayant pas de quoi dire
# que deux pointeurs ne se recouvrent pas. Niveau spécialisé : chaque composante, diffusée dans un registre,
# multiplie les quatre registres de la rangée.
def vk_one(t: PF, q: PF, norm: PF, qn: PF, dist: PF):
    comptime if SPECIAL:
        var s = Array[F16, 4](fill=F16(0))
        for k in range(VK_DIM):
            var x = F16(q[unsafe_offset=k])
            comptime for i in range(4):
                s[i] = x.fma(t.unsafe_load[width=16, alignment=4](k * VK_TILE + 16 * i), s[i])
        var n = F16(qn[unsafe_offset=0])
        comptime for i in range(4):
            var d = n + norm.unsafe_load[width=16, alignment=4](16 * i) - F16(2.0) * s[i]
            dist.unsafe_store[alignment=4](16 * i, d)
    else:
        var a = Array[Float32, VK_TILE](fill=0)
        for k in range(VK_DIM):
            var x = q[unsafe_offset=k]
            comptime for j in range(VK_TILE):
                a[j] += x * t[unsafe_offset=k * VK_TILE + j]
        var n = qn[unsafe_offset=0]
        comptime for j in range(VK_TILE):
            a[j] = n + norm[unsafe_offset=j] - 2.0 * a[j]
        comptime for j in range(VK_TILE):
            dist[unsafe_offset=j] = a[j]

def vk_front(t: PF, q: PF, norm: PF, qn: PF, dist: PF):
    comptime if SPECIAL:
        var s = Array[F16, 16](fill=F16(0))
        for k in range(VK_DIM):
            var t0 = t.unsafe_load[width=16, alignment=4](k * VK_TILE)
            var t1 = t.unsafe_load[width=16, alignment=4](k * VK_TILE + 16)
            var t2 = t.unsafe_load[width=16, alignment=4](k * VK_TILE + 32)
            var t3 = t.unsafe_load[width=16, alignment=4](k * VK_TILE + 48)
            comptime for z in range(4):
                var x = F16(q[unsafe_offset=z * VK_DIM + k])
                s[4 * z] = x.fma(t0, s[4 * z])
                s[4 * z + 1] = x.fma(t1, s[4 * z + 1])
                s[4 * z + 2] = x.fma(t2, s[4 * z + 2])
                s[4 * z + 3] = x.fma(t3, s[4 * z + 3])
        comptime for z in range(4):
            var n = F16(qn[unsafe_offset=z])
            comptime for i in range(4):
                var d = n + norm.unsafe_load[width=16, alignment=4](16 * i) - F16(2.0) * s[4 * z + i]
                dist.unsafe_store[alignment=4](z * VK_TILE + 16 * i, d)
    else:
        var a = Array[Float32, VK_TILE](fill=0)
        var b = Array[Float32, VK_TILE](fill=0)
        for k in range(VK_DIM):
            var x = q[unsafe_offset=k]
            var y = q[unsafe_offset=VK_DIM + k]
            comptime for j in range(VK_TILE):
                a[j] += x * t[unsafe_offset=k * VK_TILE + j]
            comptime for j in range(VK_TILE):
                b[j] += y * t[unsafe_offset=k * VK_TILE + j]
        var n0 = qn[unsafe_offset=0]
        var n1 = qn[unsafe_offset=1]
        comptime for j in range(VK_TILE):
            a[j] = n0 + norm[unsafe_offset=j] - 2.0 * a[j]
        comptime for j in range(VK_TILE):
            b[j] = n1 + norm[unsafe_offset=j] - 2.0 * b[j]
        comptime for j in range(VK_TILE):
            dist[unsafe_offset=j] = a[j]
        comptime for j in range(VK_TILE):
            dist[unsafe_offset=VK_TILE + j] = b[j]

# Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id0, devant ses dix
# meilleurs. Si toutes dépassent celle du dixième, rien à faire : un compte au niveau portable, le masque d'une
# comparaison au niveau spécialisé. Sinon elles sont présentées dans l'ordre des identifiants, comme si les vecteurs
# étaient venus un par un.
def vk_offer(dist: PF, n: Int, id0: Int, b: P):
    var w = pf(b, 8 * (VK_K - 1))[unsafe_offset=0]
    comptime if SPECIAL:
        var m = UInt64(0)
        comptime for i in range(4):
            m |= UInt64(pack_bits(dist.unsafe_load[width=16, alignment=4](16 * i).le(F16(w)))) << UInt64(16 * i)
        if n < 64:
            m &= (UInt64(1) << UInt64(n)) - 1
        while m != 0:
            var i = Int(count_trailing_zeros(m))
            var d = dist[unsafe_offset=i]
            if near_before(d, id0 + i, b, VK_K - 1):
                near_insert(b, d, id0 + i)
            m &= m - 1
    else:
        var c = 0
        comptime for j in range(VK_TILE):
            c += Int(dist[unsafe_offset=j] <= w)
        if c == 0:
            return
        for i in range(n):
            var d = dist[unsafe_offset=i]
            if near_before(d, id0 + i, b, VK_K - 1):
                near_insert(b, d, id0 + i)

def vk_task(c: Ctx, tid: Int):
    var base = c.cols[unsafe_offset=0]
    var nq = c.cols[unsafe_offset=1].nrows
    var bv = pf(base.data, 0)  # les vecteurs sont lus en place
    var qv = pf(c.cols[unsafe_offset=1].data, 0)
    var qn = pf(rp(c.shared, 0), 0)
    var mine = at(rp(c.shared, 8), 8 * VK_K * nq * tid)
    near_clear(mine, nq * VK_K)
    var norm = pf(arena_alloc(arena_of(c, tid), 4 * VK_TILE), 0)
    var tile = pf(arena_alloc(arena_of(c, tid), 4 * VK_DIM * VK_TILE), 0)  # la tranche transposée : 32 Kio
    var dist = pf(arena_alloc(arena_of(c, tid), 4 * VK_FRONT * VK_TILE), 0)
    while True:
        var m = take(c)
        if m < 0:
            break
        var row = m * VEC
        var n = min(base.nrows - row, VEC)
        var t = 0
        while t < n:  # tranche de vecteurs qui tient dans le cache de premier niveau
            var tn = min(VK_TILE, n - t)
            var v = bv.unsafe_offset((row + t) * VK_DIM)
            for i in range(VK_TILE):  # normes : chaque vecteur avec lui-même ; tranche incomplète : celles des zéros
                if i < tn:
                    norm[unsafe_offset=i] = dot(v.unsafe_offset(i * VK_DIM), v.unsafe_offset(i * VK_DIM))
                else:
                    norm[unsafe_offset=i] = 0
            vk_transpose(v, tn, tile)
            var q = 0
            while q + VK_FRONT <= nq:
                vk_front(tile, qv.unsafe_offset(q * VK_DIM), norm, qn.unsafe_offset(q), dist)
                for z in range(VK_FRONT):
                    vk_offer(dist.unsafe_offset(z * VK_TILE), tn, row + t, at(mine, 8 * VK_K * (q + z)))
                q += VK_FRONT
            while q < nq:
                vk_one(tile, qv.unsafe_offset(q * VK_DIM), norm, qn.unsafe_offset(q), dist)
                vk_offer(dist, tn, row + t, at(mine, 8 * VK_K * q))
                q += 1
            t += VK_TILE

def vk_open(mut c: Ctx, data: String) raises:
    c.cols[unsafe_offset=0] = col_open(data, "base", "vec")
    c.cols[unsafe_offset=1] = col_open(data, "query", "vec")
    var base = c.cols[unsafe_offset=0]
    var query = c.cols[unsafe_offset=1]
    if base.kind != 3 or query.kind != 3 or base.aux_count != VK_DIM or query.aux_count != VK_DIM:
        raise Error("vecteurs")
    wp(c.shared, 0, huge_alloc(4 * query.nrows))
    wp(c.shared, 8, huge_alloc(8 * VK_K * (query.nrows * c.nt + 1)))  # les dix de la fusion suivent ceux des fils

def vk_run(c: Ctx, mut res: List[UInt8]):
    var base = c.cols[unsafe_offset=0]
    var nq = c.cols[unsafe_offset=1].nrows
    var qv = pf(c.cols[unsafe_offset=1].data, 0)
    var qn = pf(rp(c.shared, 0), 0)
    var best = rp(c.shared, 8)
    for q in range(nq):
        qn[unsafe_offset=q] = dot(qv.unsafe_offset(q * VK_DIM), qv.unsafe_offset(q * VK_DIM))
    counter_set(c, (base.nrows + VEC - 1) // VEC)
    run(c, 20)
    var top = at(best, 8 * VK_K * nq * c.nt)
    for q in range(nq):  # fusion des dix meilleurs de chaque fil
        near_clear(top, VK_K)
        for t in range(c.nt):
            var b = at(best, 8 * VK_K * (nq * t + q))
            for j in range(VK_K):
                var d = pf(b, 8 * j)[unsafe_offset=0]
                var id = r32(b, 8 * j + 4)
                if near_before(d, id, top, VK_K - 1):
                    near_insert(top, d, id)
        for j in range(VK_K):
            var id = r32(top, 8 * j + 4)
            if id == 0x7FFFFFFF:
                break
            out_int(res, q)
            out_text(res, "|")
            out_int(res, j + 1)
            out_text(res, "|")
            out_int(res, id)
            out_text(res, "|")
            out_int(res, Int(pf(top, 8 * j)[unsafe_offset=0]))
            out_text(res, "\n")

# ------------------------------------------------------------------------------------------------ fils
# Le langage n'a pas d'interface publique de fils : les tâches partent sur les fils de l'exécutif asynchrone
# (std.runtime._asyncrt, livré avec la bibliothèque standard), créés une fois et gardés d'une phase à l'autre.
# Le fil principal est le fil 0.
def run_task(c: Ctx, phase: Int, tid: Int):
    if phase == 1:
        t1_task(c, tid)
    elif phase == 2:
        t6_task(c, tid)
    elif phase == 3:
        t9_part_task(c, tid)
    elif phase == 4:
        t9_ps_task(c, tid)
    elif phase == 5:
        t9_line_task(c, tid)
    elif phase == 6:
        t9_orders_task(c, tid)
    elif phase == 7:
        t9_join_task(c, tid)
    elif phase == 8:
        t18_scatter_task(c, tid)
    elif phase == 9:
        t18_agg_task(c, tid)
    elif phase == 10:
        t18_orders_task(c, tid)
    elif phase == 11:
        t18_cust_task(c, tid)
    elif phase == 12:
        t18_sum_task(c, tid)
    elif phase == 13:
        c4_scatter_task(c, tid)
    elif phase == 14:
        c4_count_task(c, tid)
    elif phase == 15:
        cs_scatter_task(c, tid)
    elif phase == 16:
        cs_agg_task(c, tid)
    elif phase == 17:
        c20_task(c, tid)
    elif phase == 18:
        ts_scatter_task(c, tid)
    elif phase == 19:
        ts_sort_task(c, tid)
    else:
        vk_task(c, tid)

__async def worker(c: Ctx, phase: Int, tid: Int) -> Int:
    run_task(c, phase, tid)
    return 0

# Lance les tâches tid à nt - 1, exécute celle du fil 0, puis attend les autres.
def fan_out(c: Ctx, phase: Int, tid: Int):
    if tid >= c.nt:
        run_task(c, phase, 0)
        return
    var t = create_task(worker(c, phase, tid))
    fan_out(c, phase, tid + 1)
    _ = t.wait()

def run(c: Ctx, phase: Int):
    fan_out(c, phase, 1)

# ================================================================================================ principal
def main() raises:
    var args = argv()
    if len(args) < 5:
        raise Error("usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]")
    var query = String(args[1])
    var nt = Int(String(args[2]))
    var reps = Int(String(args[3]))
    var data = String(args[4])
    var print_result = len(args) > 5 and String(args[5]) == "--print"
    if nt < 1 or nt > MAXT:
        raise Error("nombre de fils")
    var years = unsafe_alloc[Int32](200, alignment=64)
    for y in range(200):
        years[unsafe_offset=y] = Int32(days_from_civil(1970 + y, 1, 1))
    var c = Ctx(
        nt, structs(64 * MAXT), huge_alloc(SCRATCH_SIZE * nt), huge_alloc(PARTS_SIZE * nt), huge_alloc(PARTS_SIZE * nt),
        unsafe_alloc[UInt64](16, alignment=128), years, unsafe_alloc[Col](24, alignment=64), structs(64 * 8),
        structs(64 * MAXT), structs(64 * MAXT), structs(64 * MAXT), structs(64 * MAXT), structs(64 * MAXT),
        structs(64 * MAXT), structs(384 * MAXT), structs(TOP_SIZE * (MAXT + 1)), structs(64), 0, 0, 0,
    )
    if query == "t1":
        t1_open(c, data)
    elif query == "t6":
        t6_open(c, data)
    elif query == "t9":
        t9_open(c, data)
    elif query == "t18":
        t18_open(c, data)
    elif query == "ts":
        ts_open(c, data)
    elif query == "c4":
        c4_open(c, data)
    elif query == "c12":
        cs_open(c, data, 12)
    elif query == "c16":
        cs_open(c, data, 16)
    elif query == "c33":
        cs_open(c, data, 33)
    elif query == "c36":
        cs_open(c, data, 36)
    elif query == "c20":
        c20_open(c, data)
    elif query == "vk":
        vk_open(c, data)
    else:
        raise Error("requête inconnue")
    var res = List[UInt8]()
    for r in range(reps):
        for t in range(nt):
            arena_reset(arena_of(c, t))
        res.clear()
        var t0 = perf_counter_ns()
        if query == "t1":
            t1_run(c, res)
        elif query == "t6":
            t6_run(c, res)
        elif query == "t9":
            t9_run(c, res)
        elif query == "t18":
            t18_run(c, res)
        elif query == "ts":
            ts_run(c, res)
        elif query == "c4":
            c4_run(c, res)
        elif query == "c20":
            c20_run(c, res)
        elif query == "vk":
            vk_run(c, res)
        else:
            cs_run(c, res)
        var dt = Int(perf_counter_ns() - t0)
        var line = "RESULT;" + query + ";" + LEVEL + ";" + String(nt) + ";" + String(r) + ";" + seconds(dt) + ";"
        line += hex16(fnv1a(res)) + "\n"
        _ = external_call["write", Int](Int32(1), line.unsafe_ptr(), line.byte_length())
        if print_result and r == reps - 1:
            _ = external_call["write", Int](Int32(1), res.unsafe_ptr(), len(res))
