# v7 (docs/V7.md ; olap/SPEC.md) : le banc OLAP en Julia, aux deux niveaux. Les primitives qui ont deux formes sont
# dans un fichier inclus : portable.jl (aucune vectorisation explicite, aucune construction propre à une famille de
# processeurs) ou special.jl (lanceur olap_s).
#
# Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]   (le lanceur passe -t <fils> à julia)
#   requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
#   sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
#              le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
#
# Toute la mémoire des données (colonnes chargées, arènes, vecteurs de travail) est hors du tas du ramasse-miettes :
# elle est lue et écrite par des pointeurs (unsafe_load, unsafe_store!). Les indices sont comptés à partir de zéro,
# comme dans la référence : at(p, i) et put!(p, i, v).
using Printf

const PBITS = 10                 # bits de partition
const VEC = 2048                 # lignes d'un vecteur
const CHUNK = 16384              # octets utiles d'un morceau de tampon de partition
const BLOCK = 65536              # lignes d'un bloc : un morceau
const STEP = 2048                # lignes entre deux jalons du format ; VEC en est un multiple
const ENC_FOR, ENC_DICT, ENC_RLE = 0x00000000, 0x00000001, 0x00000002  # encodages ; 3 : deltas
const VK_DIM = 128               # VK : composantes d'un vecteur
const VK_K = 10                  # VK : voisins gardés
const VK_TILE = 64               # VK : vecteurs d'une tranche
const NPART = 1 << PBITS         # partitions des grandes tables
const MAXT = 64                  # fils au plus
const ARENA_BLOCK = 32 << 20     # octets d'un bloc d'arène
const HUGE_PAGE = 1 << 21        # octets d'une page large
const K1 = 0x9E3779B97F4A7C15
const K2 = 0xC2B2AE3D27D4EB4F
const SPECIAL = get(ENV, "OLAP_LEVEL", "p") == "s"  # niveau spécialisé : demandé par le lanceur olap_s

die(msg) = (println(stderr, "olap : ", msg); exit(2))

@inline at(p::Ptr{T}, i) where {T} = unsafe_load(p, i + 1)
@inline put!(p::Ptr{T}, i, v) where {T} = unsafe_store!(p, v, i + 1)
@inline load64(p::Ptr{UInt8}) = unsafe_load(Ptr{UInt64}(p))

# ------------------------------------------------------------------------------------------------ mémoire, arènes
# Toute la mémoire du programme vient du système par zones alignées sur 2 Mio, signalées comme pages larges.
function huge_alloc(n::Int)
    n = (n + HUGE_PAGE - 1) & ~(HUGE_PAGE - 1)
    p = Ref{Ptr{Cvoid}}(C_NULL)
    ccall(:posix_memalign, Cint, (Ptr{Ptr{Cvoid}}, Csize_t, Csize_t), p, HUGE_PAGE, n) == 0 || die("mémoire")
    ccall(:madvise, Cint, (Ptr{Cvoid}, Csize_t, Cint), p[], n, 14)  # MADV_HUGEPAGE
    return Ptr{UInt8}(p[])
end

# Une arène par fil : allocation par déplacement d'un pointeur dans des blocs de 32 Mio, gardés d'une exécution à
# l'autre.
mutable struct Arena
    base::Vector{Ptr{UInt8}}
    cap::Vector{Int}
    cur::Int
    used::Int
end
Arena() = Arena(Ptr{UInt8}[], Int[], 0, 0)

function alloc(a::Arena, n0::Int)
    n = (n0 + 63) & ~63
    while true
        if a.cur > 0 && a.used + n <= @inbounds a.cap[a.cur]
            p = @inbounds(a.base[a.cur]) + a.used
            a.used += n
            return p
        end
        if a.cur > 0 && a.cur < length(a.base) && @inbounds(a.cap[a.cur + 1]) >= n
            a.cur += 1
            a.used = 0
            continue
        end
        cap = max(n, ARENA_BLOCK)
        insert!(a.base, a.cur + 1, huge_alloc(cap))  # le nouveau bloc prend place après le bloc en cours
        insert!(a.cap, a.cur + 1, cap)
        a.cur += 1
        a.used = 0
    end
end
@inline make(a::Arena, ::Type{T}, count) where {T} = Ptr{T}(alloc(a, Int(count) * sizeof(T)))

function reset!(a::Arena)
    a.cur = min(1, length(a.base))
    a.used = 0
end

# ------------------------------------------------------------------------------------------------ fils
# Les fils sont ceux de l'exécutif (julia -t <fils>) : créés au démarrage, ils attendent entre deux phases. Une phase
# lance la tâche tid sur le fil tid + 1 (répartition statique) ; le fil principal est le fil 0.
const NT = Ref(1)

function run_phase(task::F) where {F}
    nt = NT[]
    if nt > 1
        Threads.@threads :static for tid in 0:nt-1
            task(tid)
        end
    else
        task(0)
    end
    return nothing
end

# Compteur de morceaux partagé : la seule opération atomique.
const CTR_NEXT = Threads.Atomic{Int}(0)
const CTR_N = Ref(0)

function counter_set(n)
    CTR_NEXT[] = 0
    CTR_N[] = Int(n)
end

@inline function take()
    i = Threads.atomic_add!(CTR_NEXT, 1)
    return i < CTR_N[] ? i : -1
end

# ------------------------------------------------------------------------------------------------ colonnes
struct Entry  # une entrée du répertoire des blocs : 48 octets
    min::Int64
    max::Int64
    data_off::UInt64
    aux_off::UInt64
    width::UInt32
    count::UInt32
    enc::UInt32
    par::UInt32
end

struct Col
    base::Ptr{UInt8}
    size::Int
    kind::UInt32
    vtype::UInt32
    nrows::Int
    nblocks::Int
    aux_count::Int
    dir::Ptr{Entry}
    data::Ptr{UInt64}
    aux::Ptr{UInt8}
end
Col() = Col(C_NULL, 0, 0, 0, 0, 0, 0, C_NULL, C_NULL, C_NULL)

const DATA = Ref("")

function col_open(table::String, name::String)
    path = string(DATA[], "/", table, "/", name, ".msc")
    isfile(path) || die("ouverture de " * path)
    size = filesize(path)
    base = huge_alloc(size + 64)  # la colonne est lue en entier : données chaudes, en pages larges
    open(path) do f
        unsafe_read(f, base, size)
    end
    ccall(:memset, Ptr{Cvoid}, (Ptr{Cvoid}, Cint, Csize_t), base + size, 0, 64)
    (at(base, 0) == UInt8('M') && at(base, 1) == UInt8('S') && at(base, 2) == UInt8('C') && at(base, 3) == UInt8('2')) ||
        die("format")
    h32 = Ptr{UInt32}(base + 4)
    h64 = Ptr{UInt64}(base + 16)
    at(h32, 2) == BLOCK || die("taille de bloc")
    return Col(base, size, at(h32, 0), at(h32, 1), Int(at(h64, 0)), Int(at(h64, 1)), Int(at(h64, 5)),
               Ptr{Entry}(base + at(h64, 2)), Ptr{UInt64}(base + at(h64, 3)), base + at(h64, 4))
end

@inline entry(c::Col, b) = at(c.dir, b)
@inline block_words(c::Col, b) = c.data + entry(c, b).data_off

# Octets d'une entrée de dictionnaire : ils suivent la table des positions.
function dict_entry(c::Col, code)
    pos = Ptr{UInt32}(c.aux + 4 * code)
    return c.aux + 4 * (c.aux_count + 1) + at(pos, 0), Int(at(pos, 1) - at(pos, 0))
end

# ------------------------------------------------------------------------------------------------ hachage
@inline function hash64(k::UInt64)
    x = k * K1
    return x ⊻ (x >> 32)
end
@inline hash_key(k) = hash64(Int64(k) % UInt64)

# Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
@inline function hash_bytes(p::Ptr{UInt8}, n0::Int)
    n = n0
    h1 = K1 ⊻ (n % UInt64)
    h2 = K2
    while n >= 16
        h1 = (bitrotate(h1, 5) ⊻ load64(p)) * K1
        h2 = (bitrotate(h2, 5) ⊻ load64(p + 8)) * K2
        p += 16
        n -= 16
    end
    if n >= 8
        h1 = (bitrotate(h1, 5) ⊻ load64(p)) * K1
        p += 8
        n -= 8
    end
    if n > 0
        h2 = (bitrotate(h2, 5) ⊻ (load64(p) & ((UInt64(1) << ((8 * n) & 63)) - UInt64(1)))) * K2
    end
    h = (h1 ⊻ bitrotate(h2, 32)) * K1
    h ⊻= h >> 32
    return h == 0 ? UInt64(1) : h  # 0 marque une case vide
end

@inline part_of(h::UInt64) = Int(h >> (64 - PBITS))

# ------------------------------------------------------------------------------------------------ table de hachage
# Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case (16 octets : la
# clé au mot 2i, la valeur au mot 2i + 1) ; doublement quand la table est à moitié pleine. Clés entières positives ou
# nulles ; -1 marque une case vide. Les fonctions rendent le rang de la case, ou -1.
mutable struct Map
    cells::Ptr{Int64}
    mask::Int
    count::Int
    arena::Arena
    Map() = new(C_NULL, 0, 0)
end

@inline key_at(m::Map, i) = at(m.cells, 2i)
@inline val_at(m::Map, i) = at(m.cells, 2i + 1)
@inline set_val!(m::Map, i, v) = put!(m.cells, 2i + 1, v)
@inline add_val!(m::Map, i, v) = put!(m.cells, 2i + 1, at(m.cells, 2i + 1) + v)

function map_init!(m::Map, a::Arena, cap::Int)
    m.arena = a
    m.mask = cap - 1
    m.count = 0
    m.cells = make(a, Int64, 2 * cap)
    ccall(:memset, Ptr{Cvoid}, (Ptr{Cvoid}, Cint, Csize_t), m.cells, 0xFF, 16 * cap)
    return m
end

function pow2_for(n::Int)  # capacité pour n clés : au moins le double, 16 au moins
    cap = 16
    while cap < 2 * n
        cap *= 2
    end
    return cap
end

# Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés.
pow2_start(n::Int) = pow2_for(n ÷ 8)

@inline function map_find_h(m::Map, key::Int64, h::UInt64)  # h : hachage de la clé
    cells, mask = m.cells, m.mask
    i = (h % Int) & mask
    while true
        k = at(cells, 2i)
        k == key && return i
        k == -1 && return -1
        i = (i + 1) & mask
    end
end
@inline map_find(m::Map, key::Int64) = map_find_h(m, key, hash_key(key))

function map_grow!(m::Map)
    old_cells, old_mask, count = m.cells, m.mask, m.count
    map_init!(m, m.arena, 2 * (old_mask + 1))
    for j in 0:old_mask
        k = at(old_cells, 2j)
        if k != -1
            i = (hash_key(k) % Int) & m.mask
            while at(m.cells, 2i) != -1
                i = (i + 1) & m.mask
            end
            put!(m.cells, 2i, k)
            put!(m.cells, 2i + 1, at(old_cells, 2j + 1))
        end
    end
    m.count = count
    return nothing
end

# Rend le rang de la case de la clé, créée avec la valeur 0 si elle manquait, et dit si elle vient d'être créée.
@inline function map_upsert!(m::Map, key::Int64)
    (m.count + 1) * 2 > m.mask + 1 && map_grow!(m)
    cells, mask = m.cells, m.mask
    i = (hash_key(key) % Int) & mask
    while true
        k = at(cells, 2i)
        k == key && return i, false
        if k == -1
            put!(cells, 2i, key)
            put!(cells, 2i + 1, Int64(0))
            m.count += 1
            return i, true
        end
        i = (i + 1) & mask
    end
end

# Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
# 64 bits. Un refus est sûr ; une acceptation se confirme dans la table.
mutable struct Bloom
    bits::Ptr{UInt64}
    mask::UInt64
    Bloom() = new(C_NULL, 0)
end

function bloom_init!(f::Bloom, a::Arena, nkeys::Int)
    words = 64
    while words * 4 < nkeys
        words *= 2
    end
    f.bits = make(a, UInt64, words)
    ccall(:memset, Ptr{Cvoid}, (Ptr{Cvoid}, Cint, Csize_t), f.bits, 0, 8 * words)
    f.mask = UInt64(words - 1)
    return f
end

@inline bloom_bits(h::UInt64) = (UInt64(1) << (h & 63)) | (UInt64(1) << ((h >> 6) & 63))
@inline function bloom_add!(f::Bloom, h::UInt64)
    i = (h >> 12) & f.mask
    put!(f.bits, i, at(f.bits, i) | bloom_bits(h))
end
@inline function bloom_test(bits::Ptr{UInt64}, mask::UInt64, h::UInt64)
    m = bloom_bits(h)
    return (at(bits, (h >> 12) & mask) & m) == m
end

# Même table pour des clés faites d'un entier et d'une chaîne : la case (32 octets) garde le hachage, l'entier, la
# position et la longueur de la chaîne, et un compte. Hachage nul : case vide.
struct SCell
    hash::UInt64
    ikey::Int64
    ref::UInt64
    len::UInt32
    count::UInt32
end

mutable struct SMap
    cells::Ptr{SCell}
    mask::Int
    n::Int
    arena::Arena
    bytes::Ptr{UInt8}
    SMap() = new(C_NULL, 0, 0)
end

function smap_init!(m::SMap, a::Arena, cap::Int, bytes::Ptr{UInt8})
    m.arena = a
    m.mask = cap - 1
    m.n = 0
    m.bytes = bytes
    m.cells = make(a, SCell, cap)
    ccall(:memset, Ptr{Cvoid}, (Ptr{Cvoid}, Cint, Csize_t), m.cells, 0, 32 * cap)
    return m
end

function smap_grow!(m::SMap)
    old_cells, old_mask, n = m.cells, m.mask, m.n
    smap_init!(m, m.arena, 2 * (old_mask + 1), m.bytes)
    for j in 0:old_mask
        c = at(old_cells, j)
        if c.hash != 0
            i = (c.hash % Int) & m.mask
            while at(m.cells, i).hash != 0
                i = (i + 1) & m.mask
            end
            put!(m.cells, i, c)
        end
    end
    m.n = n
    return nothing
end

@inline same(a::Ptr{UInt8}, b::Ptr{UInt8}, n) =
    ccall(:memcmp, Cint, (Ptr{UInt8}, Ptr{UInt8}, Csize_t), a, b, n) == 0

@inline function smap_add!(m::SMap, hash::UInt64, ikey::Int64, ref::UInt64, len::UInt32)
    (m.n + 1) * 2 > m.mask + 1 && smap_grow!(m)
    cells, mask, bytes = m.cells, m.mask, m.bytes
    i = (hash % Int) & mask
    while true
        c = at(cells, i)
        if c.hash == hash && c.ikey == ikey && c.len == len && same(bytes + c.ref, bytes + ref, len)
            put!(Ptr{UInt32}(cells + 32i + 28), 0, c.count + UInt32(1))
            return nothing
        end
        if c.hash == 0
            put!(cells, i, SCell(hash, ikey, ref, len, UInt32(1)))
            m.n += 1
            return nothing
        end
        i = (i + 1) & mask
    end
end

# ------------------------------------------------------------------------------------------------ deux niveaux
# Le décodage de valeurs compactées (unpack_bits) et des positions retenues (sel_bits), la somme préfixe, le produit
# scalaire, la sélection (sel_between, keep_between), l'agrégation de T1 (t1_aggregate) et les tampons de partition
# (Parts) ont une forme portable et une forme spécialisée, chacune dans son fichier.
include(SPECIAL ? "special.jl" : "portable.jl")

# ------------------------------------------------------------------------------------------------ encodages
# Dictionnaire : chaque code devient sa valeur.
@inline function dict_map(dict::Ptr{Int32}, out::Ptr{Int32}, n::Int)
    for i in 0:n-1
        put!(out, i, at(dict, at(out, i) % UInt32))
    end
    return nothing
end

# Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon.
function fill_runs(marks::Ptr{UInt32}, val::Ptr{Int32}, fin::Ptr{UInt32}, start::Int, n::Int, out::Ptr{Int32})
    stop = start + n
    r = Int(at(marks, start ÷ STEP))
    row = start
    while row < stop
        e = min(Int(at(fin, r)), stop)
        v = at(val, r)
        for i in row:e-1
            put!(out, i - start, v)
        end
        row = e
        r += 1
    end
    return nothing
end

# Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de STEP si le bloc est en plages ou en
# deltas). Hors plages, écrit des groupes entiers (de 64 valeurs au niveau portable, de 16 au niveau spécialisé).
function unpack(c::Col, b, start::Int, n::Int, out::Ptr{Int32})
    e = entry(c, b)
    inp = block_words(c, b)
    w = Int(e.width)
    if e.enc == ENC_FOR
        unpack_bits(inp + 8 * ((start >> 6) * w), w, n, e.min % UInt32, out)
    elseif e.enc == ENC_DICT  # le dictionnaire, complété à un mot, puis les codes
        unpack_bits(inp + 8 * ((Int(e.par) + 1) ÷ 2 + (start >> 6) * w), w, n, UInt32(0), out)
        dict_map(Ptr{Int32}(inp), out, n)
    elseif e.enc == ENC_RLE   # jalons, valeurs, fins
        marks = Ptr{UInt32}(inp)
        fill_runs(marks, Ptr{Int32}(marks + 4 * (BLOCK ÷ STEP)), marks + 4 * (BLOCK ÷ STEP + Int(e.par)), start, n, out)
    else                      # deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts
        first = Ptr{Int32}(inp)
        dmin = at(first, BLOCK ÷ STEP) % UInt32
        deltas = inp + 8 * ((BLOCK ÷ STEP + 2) ÷ 2)
        o = 0
        while o < n  # vecteur par vecteur : chacun repart de son jalon
            m = min(n - o, STEP)
            unpack_bits(deltas + 8 * (((start + o) >> 6) * w), w, m, dmin, out + 4o)
            prefix_sum(out + 4o, m, at(first, (start + o) ÷ STEP))
            o += STEP
        end
    end
    return nothing
end

# Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : out[i] est celle de pos[i].
# Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp.
function unpack_sel(c::Col, b, pos::Ptr{Int32}, n::Int, out::Ptr{Int32}, tmp::Ptr{Int32})
    e = entry(c, b)
    inp = block_words(c, b)
    if e.enc == ENC_FOR
        sel_bits(inp, Int(e.width), e.min % UInt32, pos, n, out)
    elseif e.enc == ENC_DICT
        sel_bits(inp + 8 * ((Int(e.par) + 1) ÷ 2), Int(e.width), UInt32(0), pos, n, out)
        dict_map(Ptr{Int32}(inp), out, n)
    else
        count = Int(e.count)
        cur = -1
        for i in 0:n-1
            p = Int(at(pos, i))
            v = p ÷ STEP
            if v != cur
                cur = v
                unpack(c, b, v * STEP, min(count - v * STEP, STEP), tmp)
            end
            put!(out, i, at(tmp, p - v * STEP))
        end
    end
    return nothing
end

@inline chunk_next(c::Ptr{UInt8}) = unsafe_load(Ptr{Ptr{UInt8}}(c))
@inline chunk_used(c::Ptr{UInt8}) = Int(unsafe_load(Ptr{UInt32}(c + 8)))

# ------------------------------------------------------------------------------------------------ état des fils
struct Scratch
    a::Ptr{Int32}
    b::Ptr{Int32}
    c::Ptr{Int32}
    d::Ptr{Int32}
    e::Ptr{Int32}
    f::Ptr{Int32}
    g::Ptr{Int32}
    sel::Ptr{Int32}
    sel2::Ptr{Int32}
    sel3::Ptr{Int32}
    pos::Ptr{Int32}
    tmp::Ptr{Int32}
    x::Ptr{Int64}
    y::Ptr{Int64}
    h::Ptr{UInt64}
    len::Ptr{Int32}
    rows::Ptr{Int32}
end

function Scratch()
    v4, v8, b4 = 4 * (VEC + 16), 8 * (VEC + 16), 4 * (BLOCK + 64)
    p = huge_alloc(12 * v4 + 3 * v8 + 2 * b4)
    q(i) = Ptr{Int32}(p + i * v4)
    o = p + 12 * v4
    return Scratch(q(0), q(1), q(2), q(3), q(4), q(5), q(6), q(7), q(8), q(9), q(10), q(11), Ptr{Int64}(o), Ptr{Int64}(o + v8),
                   Ptr{UInt64}(o + 2 * v8), Ptr{Int32}(o + 3 * v8), Ptr{Int32}(o + 3 * v8 + b4))
end

const ARENA = [Arena() for _ in 1:MAXT]
const SCRATCH = Scratch[]
const PARTS = [Parts() for _ in 1:MAXT]
const PARTS2 = [Parts() for _ in 1:MAXT]

function parts_count(parts::Vector{Parts}, k::Int)  # tuples de la partition k dans les tampons de tous les fils
    n = 0
    for t in 1:NT[]
        p = parts[t]
        c = @inbounds p.head[k + 1]
        while c != C_NULL
            n += chunk_used(c) ÷ p.tsize
            c = chunk_next(c)
        end
    end
    return n
end

# Liste d'entiers de 64 bits dans une arène.
mutable struct List
    v::Ptr{Int64}
    n::Int
    cap::Int
    arena::Arena
    List() = new(C_NULL, 0, 0)
end

function list_init!(l::List, a::Arena)
    l.v = C_NULL
    l.n = 0
    l.cap = 0
    l.arena = a
    return l
end

@inline function list_push!(l::List, x::Int64)
    if l.n == l.cap
        cap = l.cap > 0 ? 2 * l.cap : 1024
        v = make(l.arena, Int64, cap)
        l.n > 0 && unsafe_copyto!(v, l.v, l.n)
        l.v = v
        l.cap = cap
    end
    put!(l.v, l.n, x)
    l.n += 1
    return nothing
end

const L1 = [List() for _ in 1:MAXT]
const L2 = [List() for _ in 1:MAXT]
const L3 = [List() for _ in 1:MAXT]
const L4 = [List() for _ in 1:MAXT]

# ------------------------------------------------------------------------------------------------ résultat, dates
const RES = IOBuffer()

function fnv1a(bytes::Vector{UInt8})
    h = 0xCBF29CE484222325
    for b in bytes
        h = (h ⊻ b) * 0x100000001B3
    end
    return h
end

function days_from_civil(y::Int, m::Int, d::Int)  # jours depuis le 1er janvier 1970
    y -= m <= 2
    era = (y >= 0 ? y : y - 399) ÷ 400
    yoe = y - era * 400
    doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) ÷ 5 + d - 1
    doe = yoe * 365 + yoe ÷ 4 - yoe ÷ 100 + doy
    return Int32(era * 146097 + doe - 719468)
end

const YEAR_START = [days_from_civil(1970 + y, 1, 1) for y in 0:199]  # premier jour de chaque année à partir de 1970

@inline function year_of(days::Int32)
    y = Int(days) ÷ 366
    @inbounds while YEAR_START[y + 2] <= days
        y += 1
    end
    return Int64(1970 + y)
end

# ------------------------------------------------------------------------------------------------ sous-chaînes
# Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
# d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
# l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans
# une ligne, et une ligne compte une fois.
const ONES = 0x0101010101010101
const HIGHS = 0x8080808080808080

@inline zero_bytes(x::UInt64) = ~(((x & ~HIGHS) + ~HIGHS) | x) & HIGHS  # bit de poids fort de chaque octet nul de x

function search_block(buf::Ptr{UInt8}, nbytes::Int, len::Ptr{Int32}, needle::Ptr{UInt8}, m::Int, rows::Ptr{Int32})
    r = 0
    k = 0
    row_end = nbytes > 0 ? Int(at(len, 0)) : 0
    c0, c1 = at(needle, 0), at(needle, m - 1)
    first, last = ONES * c0, ONES * c1
    stop = nbytes >= m ? nbytes - m + 1 : 0  # positions de départ possibles : [0, stop)
    i = 0
    while i < stop
        cand = UInt64(0)
        step, shift = 8, 3  # un bit candidat par octet du mot : rang du bit / 8
        if SPECIAL  # 64 positions d'un coup, un bit candidat par position ; la boucle ne s'arrête qu'à une candidate
            while i + SEARCH_STEP + m - 1 <= nbytes
                cand = search_candidates(buf + i, m, c0, c1)
                cand != 0 && break
                i += SEARCH_STEP
            end
            if cand != 0
                step, shift = SEARCH_STEP, 0
            end
        end
        if cand == 0
            while i + 8 <= stop  # boucle serrée sur les mots sans candidate
                cand = zero_bytes((load64(buf + i) ⊻ first) | (load64(buf + i + m - 1) ⊻ last))
                cand != 0 && break
                i += 8
            end
            if cand == 0  # fin du bloc : moins de 8 positions, octet par octet
                for j in i:stop-1
                    if at(buf, j) == c0 && at(buf, j + m - 1) == c1
                        cand |= UInt64(0x80) << (8 * (j - i))
                    end
                end
            end
        end
        next = i + step
        while cand != 0
            pos = i + (trailing_zeros(cand) >> shift)
            cand &= cand - 1
            same(buf + pos + 1, needle + 1, m - 2) || continue
            while row_end <= pos
                r += 1
                row_end += Int(at(len, r))
            end
            if pos + m <= row_end  # la suite de la ligne est sautée
                put!(rows, k, r % Int32)
                k += 1
                next = row_end
                break
            end
        end
        i = next
    end
    return k
end

# Longueurs d'un bloc de chaînes (dans len) ; rend le nombre de ses octets.
function block_lengths(c::Col, b, len::Ptr{Int32})
    n = Int(entry(c, b).count)
    unpack(c, b, 0, n, len)
    total = 0
    for i in 0:n-1
        total += Int(at(len, i))
    end
    return total
end

# ------------------------------------------------------------------------------------------------ dix premiers
struct Top
    count::UInt32
    len::UInt32
    ikey::Int64
    ref::UInt64
end

mutable struct Top10
    t::Vector{Top}
    n::Int
    Top10() = new(Vector{Top}(undef, 10), 0)
end

function top_before(bytes::Ptr{UInt8}, a::Top, b::Top)  # ordre : compte décroissant, entier croissant, chaîne croissante
    a.count != b.count && return a.count > b.count
    a.ikey != b.ikey && return a.ikey < b.ikey
    c = ccall(:memcmp, Cint, (Ptr{UInt8}, Ptr{UInt8}, Csize_t), bytes + a.ref, bytes + b.ref, min(a.len, b.len))
    return c != 0 ? c < 0 : a.len < b.len
end

function top_add!(t::Top10, bytes::Ptr{UInt8}, x::Top)
    @inbounds begin
        t.n == 10 && !top_before(bytes, x, t.t[10]) && return nothing
        i = t.n < 10 ? (t.n += 1) : 10
        while i > 1 && top_before(bytes, x, t.t[i - 1])
            t.t[i] = t.t[i - 1]
            i -= 1
        end
        t.t[i] = x
    end
    return nothing
end

# ================================================================================================ T1 (TPC-H Q1)
mutable struct T1State
    ship::Col
    rf::Col
    ls::Col
    qty::Col
    ext::Col
    disc::Col
    tax::Col
    cut::Int32
    agg::Ptr{Int64}  # 6 groupes de 8 mots par fil
    T1State() = new()
end
const t1 = T1State()

function t1_task(tid::Int)
    s = @inbounds SCRATCH[tid + 1]
    q = t1
    ship, rf, ls, qty, ext, disc, tax, cut = q.ship, q.rf, q.ls, q.qty, q.ext, q.disc, q.tax, q.cut
    agg = q.agg + 384 * tid
    for i in 0:47
        put!(agg, i, Int64(0))
    end
    while true
        b = take()
        b < 0 && break
        e = entry(ship, b)
        e.min > cut && continue  # bloc exclu par sa carte de zones
        all = e.max <= cut       # bloc retenu en entier : le filtre n'est pas évalué
        count = Int(e.count)
        st = 0
        while st < count
            n = min(count - st, VEC)
            unpack(rf, b, st, n, s.a)
            unpack(ls, b, st, n, s.b)
            unpack(qty, b, st, n, s.c)
            unpack(ext, b, st, n, s.d)
            unpack(disc, b, st, n, s.e)
            unpack(tax, b, st, n, s.f)
            @simd ivdep for i in 0:n-1
                put!(s.x, i, Int64(at(s.d, i)) * (100 - at(s.e, i)))
            end
            @simd ivdep for i in 0:n-1
                put!(s.y, i, at(s.x, i) * (100 + at(s.f, i)))
            end
            @simd ivdep for i in 0:n-1
                put!(s.g, i, at(s.a, i) * Int32(2) + at(s.b, i))
            end
            shipv = Ptr{Int32}(0)
            if !all
                unpack(ship, b, st, n, s.pos)
                shipv = s.pos
            end
            t1_aggregate(agg, s.g, s.c, s.d, s.e, s.x, s.y, shipv, cut, n, s.sel)
            st += VEC
        end
    end
    return nothing
end

function t1_open()
    t1.ship = col_open("lineitem", "l_shipdate")
    t1.rf = col_open("lineitem", "l_returnflag")
    t1.ls = col_open("lineitem", "l_linestatus")
    t1.qty = col_open("lineitem", "l_quantity")
    t1.ext = col_open("lineitem", "l_extendedprice")
    t1.disc = col_open("lineitem", "l_discount")
    t1.tax = col_open("lineitem", "l_tax")
    t1.cut = days_from_civil(1998, 9, 2)
    t1.agg = Ptr{Int64}(huge_alloc(384 * MAXT))
end

function t1_run()
    counter_set(t1.ship.nblocks)
    run_phase(t1_task)
    for g in 0:5
        a = zeros(Int64, 6)
        for t in 0:NT[]-1, j in 0:5
            a[j + 1] += at(t1.agg, 48t + 8g + j)
        end
        a[6] == 0 && continue
        rf, n1 = dict_entry(t1.rf, g ÷ 2)
        ls, n2 = dict_entry(t1.ls, g % 2)
        unsafe_write(RES, rf, n1)
        print(RES, '|')
        unsafe_write(RES, ls, n2)
        for j in 1:6
            print(RES, '|', a[j])
        end
        print(RES, '\n')
    end
end

# ================================================================================================ T6 (TPC-H Q6)
mutable struct T6State
    ship::Col
    disc::Col
    qty::Col
    ext::Col
    lo::Int32
    hi::Int32
    sum::Vector{Int64}
    T6State() = new()
end
const t6 = T6State()

function t6_task(tid::Int)
    s = @inbounds SCRATCH[tid + 1]
    ship, disc, qty, ext, lo, hi = t6.ship, t6.disc, t6.qty, t6.ext, t6.lo, t6.hi
    sum = Int64(0)
    while true
        b = take()
        b < 0 && break
        e = entry(ship, b)
        (e.max < lo || e.min >= hi) && continue
        count = Int(e.count)
        st = 0
        while st < count
            n = min(count - st, VEC)
            st0 = st
            st += VEC
            unpack(ship, b, st0, n, s.a)
            k = sel_between(s.a, n, lo, hi - Int32(1), st0, s.pos)
            k == 0 && continue
            unpack_sel(disc, b, s.pos, k, s.b, s.tmp)
            k2 = keep_between(s.b, s.pos, s.b, k, Int32(5), Int32(7), s.sel, s.c)
            k2 == 0 && continue
            unpack_sel(qty, b, s.sel, k2, s.d, s.tmp)
            k3 = keep_between(s.d, s.sel, s.c, k2, typemin(Int32), Int32(2399), s.sel2, s.e)
            k3 == 0 && continue
            unpack_sel(ext, b, s.sel2, k3, s.f, s.tmp)
            for i in 0:k3-1
                sum += Int64(at(s.f, i)) * at(s.e, i)
            end
        end
    end
    @inbounds t6.sum[8 * tid + 1] = sum
    return nothing
end

function t6_open()
    t6.ship = col_open("lineitem", "l_shipdate")
    t6.disc = col_open("lineitem", "l_discount")
    t6.qty = col_open("lineitem", "l_quantity")
    t6.ext = col_open("lineitem", "l_extendedprice")
    t6.lo = days_from_civil(1994, 1, 1)
    t6.hi = days_from_civil(1995, 1, 1)
    t6.sum = zeros(Int64, 8 * MAXT)
end

function t6_run()
    counter_set(t6.ship.nblocks)
    run_phase(t6_task)
    sum = Int64(0)
    for t in 0:NT[]-1
        sum += t6.sum[8t + 1]
    end
    print(RES, sum, '\n')
end

# ================================================================================================ T9 (TPC-H Q9)
# 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
# 2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
# 4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
# 5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
#    commandes ; agrégat par nation et année.
struct T9Tuple
    okey::Int32
    nation::Int32
    amount::Int64
end

struct Pair32  # (commande, date) de T9 ; (commande, quantité) de T18
    key::Int32
    val::Int32
end

mutable struct T9State
    p_partkey::Col
    p_name::Col
    ps_partkey::Col
    ps_suppkey::Col
    ps_cost::Col
    s_suppkey::Col
    s_nationkey::Col
    n_nationkey::Col
    n_name::Col
    l_partkey::Col
    l_suppkey::Col
    l_orderkey::Col
    l_qty::Col
    l_ext::Col
    l_disc::Col
    o_orderkey::Col
    o_orderdate::Col
    part::Map
    ps::Map
    supp::Map
    agg::Vector{Map}
    fpart::Bloom
    T9State() = new()
end
const t9 = T9State()
const GREEN = Vector{UInt8}("green")
const GOOGLE = Vector{UInt8}("google")

function t9_part_task(tid::Int)
    s = @inbounds SCRATCH[tid + 1]
    l1 = list_init!(@inbounds(L1[tid + 1]), @inbounds(ARENA[tid + 1]))
    p_name, p_partkey = t9.p_name, t9.p_partkey
    while true
        b = take()
        b < 0 && break
        nbytes = block_lengths(p_name, b, s.len)
        k = search_block(p_name.aux + entry(p_name, b).aux_off, nbytes, s.len, pointer(GREEN), 5, s.rows)
        i = 0
        while i < k
            n = min(k - i, VEC)
            unpack_sel(p_partkey, b, s.rows + 4i, n, s.a, s.tmp)
            for j in 0:n-1
                list_push!(l1, Int64(at(s.a, j)))
            end
            i += VEC
        end
    end
    return nothing
end

# Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans la table, derrière son filtre.
@inline function semi(f::Bloom, m::Map, key::Ptr{Int32}, n::Int, st::Int, pos::Ptr{Int32}, out::Ptr{Int32})
    bits, mask = f.bits, f.mask
    k = 0
    for i in 0:n-1
        x = at(key, i)
        h = hash_key(x)
        if bloom_test(bits, mask, h) && map_find_h(m, Int64(x), h) >= 0
            put!(pos, k, (st + i) % Int32)
            put!(out, k, x)
            k += 1
        end
    end
    return k
end

function t9_ps_task(tid::Int)
    s = @inbounds SCRATCH[tid + 1]
    l1 = list_init!(@inbounds(L1[tid + 1]), @inbounds(ARENA[tid + 1]))
    l2 = list_init!(@inbounds(L2[tid + 1]), @inbounds(ARENA[tid + 1]))
    ps_partkey, ps_suppkey, ps_cost, fpart, part = t9.ps_partkey, t9.ps_suppkey, t9.ps_cost, t9.fpart, t9.part
    while true
        b = take()
        b < 0 && break
        count = Int(entry(ps_partkey, b).count)
        st = 0
        while st < count
            n = min(count - st, VEC)
            st0 = st
            st += VEC
            unpack(ps_partkey, b, st0, n, s.a)
            k = semi(fpart, part, s.a, n, st0, s.pos, s.b)
            k == 0 && continue
            unpack_sel(ps_suppkey, b, s.pos, k, s.c, s.tmp)
            unpack_sel(ps_cost, b, s.pos, k, s.d, s.tmp)
            for i in 0:k-1
                list_push!(l1, (Int64(at(s.b, i)) << 32) | Int64(at(s.c, i)))
                list_push!(l2, Int64(at(s.d, i)))
            end
        end
    end
    return nothing
end

function t9_line_task(tid::Int)
    s = @inbounds SCRATCH[tid + 1]
    p = parts_init!(@inbounds(PARTS[tid + 1]), @inbounds(ARENA[tid + 1]), 16)
    q = t9
    l_partkey, l_suppkey, l_orderkey, l_qty, l_ext, l_disc = q.l_partkey, q.l_suppkey, q.l_orderkey, q.l_qty, q.l_ext, q.l_disc
    fpart, part, ps, supp = q.fpart, q.part, q.ps, q.supp
    while true
        b = take()
        b < 0 && break
        count = Int(entry(l_partkey, b).count)
        st = 0
        while st < count
            n = min(count - st, VEC)
            st0 = st
            st += VEC
            unpack(l_partkey, b, st0, n, s.a)
            k = semi(fpart, part, s.a, n, st0, s.pos, s.b)
            k == 0 && continue
            unpack_sel(l_suppkey, b, s.pos, k, s.c, s.tmp)
            unpack_sel(l_orderkey, b, s.pos, k, s.d, s.tmp)
            unpack_sel(l_qty, b, s.pos, k, s.e, s.tmp)
            unpack_sel(l_ext, b, s.pos, k, s.f, s.tmp)
            unpack_sel(l_disc, b, s.pos, k, s.g, s.tmp)
            if SPECIAL  # les cases des deux tables sont préchargées pour tout le vecteur
                for i in 0:k-1
                    sk = Int64(at(s.c, i))
                    prefetch(ps.cells + 16 * ((hash_key((Int64(at(s.b, i)) << 32) | sk) % Int) & ps.mask))
                    prefetch(supp.cells + 16 * ((hash_key(sk) % Int) & supp.mask))
                end
            end
            for i in 0:k-1
                sk = Int64(at(s.c, i))
                cost = val_at(ps, map_find(ps, (Int64(at(s.b, i)) << 32) | sk))
                nation = val_at(supp, map_find(supp, sk))
                okey = at(s.d, i)
                t = Ptr{T9Tuple}(parts_push!(p, part_of(hash_key(okey))))
                unsafe_store!(t, T9Tuple(okey, nation % Int32,
                                         Int64(at(s.f, i)) * (100 - at(s.g, i)) - cost * at(s.e, i)))
            end
        end
    end
    parts_close!(p)
    return nothing
end

function t9_orders_task(tid::Int)
    s = @inbounds SCRATCH[tid + 1]
    p = parts_init!(@inbounds(PARTS2[tid + 1]), @inbounds(ARENA[tid + 1]), 8)
    o_orderkey, o_orderdate = t9.o_orderkey, t9.o_orderdate
    while true
        b = take()
        b < 0 && break
        count = Int(entry(o_orderkey, b).count)
        st = 0
        while st < count
            n = min(count - st, VEC)
            unpack(o_orderkey, b, st, n, s.a)
            unpack(o_orderdate, b, st, n, s.b)
            @simd ivdep for i in 0:n-1
                put!(s.h, i, hash_key(at(s.a, i)))
            end
            for i in 0:n-1
                t = Ptr{Pair32}(parts_push!(p, part_of(at(s.h, i))))
                unsafe_store!(t, Pair32(at(s.a, i), at(s.b, i)))
            end
            st += VEC
        end
    end
    parts_close!(p)
    return nothing
end

function t9_join_task(tid::Int)
    a = @inbounds ARENA[tid + 1]
    agg = map_init!(@inbounds(t9.agg[tid + 1]), a, 1024)
    m = Map()  # commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande
    nt = NT[]
    while true
        k = take()
        k < 0 && break
        n = parts_count(PARTS, k)
        n == 0 && continue
        tu = make(a, T9Tuple, n)
        next = make(a, Int32, n)
        map_init!(m, a, pow2_for(n))
        i = 0
        for th in 1:nt
            c = @inbounds PARTS[th].head[k + 1]
            while c != C_NULL
                src = Ptr{T9Tuple}(c + 64)
                for q in 0:(chunk_used(c) >> 4)-1
                    t = at(src, q)
                    cell, fresh = map_upsert!(m, Int64(t.okey))
                    put!(tu, i, t)
                    put!(next, i, fresh ? Int32(-1) : val_at(m, cell) % Int32)
                    set_val!(m, cell, Int64(i))
                    i += 1
                end
                c = chunk_next(c)
            end
        end
        for th in 1:nt
            c = @inbounds PARTS2[th].head[k + 1]
            while c != C_NULL
                ord = Ptr{Pair32}(c + 64)
                count = chunk_used(c) >> 3
                for q in 0:count-1
                    if SPECIAL && q + AHEAD < count
                        prefetch(m.cells + 16 * ((hash_key(at(ord, q + AHEAD).key) % Int) & m.mask))
                    end
                    o = at(ord, q)
                    cell = map_find(m, Int64(o.key))
                    cell < 0 && continue
                    year = year_of(o.val)
                    j = Int(val_at(m, cell))
                    while j >= 0
                        t = at(tu, j)
                        acell, _ = map_upsert!(agg, (Int64(t.nation) << 16) | year)
                        add_val!(agg, acell, t.amount)
                        j = Int(at(next, j))
                    end
                end
                c = chunk_next(c)
            end
        end
    end
    return nothing
end

function t9_open()
    t9.p_partkey = col_open("part", "p_partkey")
    t9.p_name = col_open("part", "p_name")
    t9.ps_partkey = col_open("partsupp", "ps_partkey")
    t9.ps_suppkey = col_open("partsupp", "ps_suppkey")
    t9.ps_cost = col_open("partsupp", "ps_supplycost")
    t9.s_suppkey = col_open("supplier", "s_suppkey")
    t9.s_nationkey = col_open("supplier", "s_nationkey")
    t9.n_nationkey = col_open("nation", "n_nationkey")
    t9.n_name = col_open("nation", "n_name")
    t9.l_partkey = col_open("lineitem", "l_partkey")
    t9.l_suppkey = col_open("lineitem", "l_suppkey")
    t9.l_orderkey = col_open("lineitem", "l_orderkey")
    t9.l_qty = col_open("lineitem", "l_quantity")
    t9.l_ext = col_open("lineitem", "l_extendedprice")
    t9.l_disc = col_open("lineitem", "l_discount")
    t9.o_orderkey = col_open("orders", "o_orderkey")
    t9.o_orderdate = col_open("orders", "o_orderdate")
    t9.part, t9.ps, t9.supp, t9.fpart = Map(), Map(), Map(), Bloom()
    t9.agg = [Map() for _ in 1:MAXT]
end

struct T9Row
    name::Ptr{UInt8}
    len::Int
    year::Int64
    sum::Int64
end

function t9_before(a::T9Row, b::T9Row)  # nom de la nation, puis année décroissante
    c = ccall(:memcmp, Cint, (Ptr{UInt8}, Ptr{UInt8}, Csize_t), a.name, b.name, min(a.len, b.len))
    c != 0 && return c < 0
    a.len != b.len && return a.len < b.len
    return a.year > b.year
end

function t9_run()
    a0 = ARENA[1]
    s = SCRATCH[1]
    nt = NT[]
    counter_set(t9.p_name.nblocks)
    run_phase(t9_part_task)
    n = sum(L1[t].n for t in 1:nt)
    map_init!(t9.part, a0, pow2_for(n))
    bloom_init!(t9.fpart, a0, n)
    for t in 1:nt, i in 0:L1[t].n-1
        key = at(L1[t].v, i)
        map_upsert!(t9.part, key)
        bloom_add!(t9.fpart, hash_key(key))
    end
    counter_set(t9.ps_partkey.nblocks)
    run_phase(t9_ps_task)
    n = sum(L1[t].n for t in 1:nt)
    map_init!(t9.ps, a0, pow2_for(n))
    for t in 1:nt, i in 0:L1[t].n-1
        cell, _ = map_upsert!(t9.ps, at(L1[t].v, i))
        set_val!(t9.ps, cell, at(L2[t].v, i))
    end
    map_init!(t9.supp, a0, pow2_for(t9.s_suppkey.nrows))
    for b in 0:t9.s_suppkey.nblocks-1
        count = Int(entry(t9.s_suppkey, b).count)
        st = 0
        while st < count
            m = min(count - st, VEC)
            unpack(t9.s_suppkey, b, st, m, s.a)
            unpack(t9.s_nationkey, b, st, m, s.b)
            for i in 0:m-1
                cell, _ = map_upsert!(t9.supp, Int64(at(s.a, i)))
                set_val!(t9.supp, cell, Int64(at(s.b, i)))
            end
            st += VEC
        end
    end
    counter_set(t9.l_partkey.nblocks)
    run_phase(t9_line_task)
    counter_set(t9.o_orderkey.nblocks)
    run_phase(t9_orders_task)
    counter_set(NPART)
    run_phase(t9_join_task)
    # fusion ; nation -> nom ; tri par nom puis année décroissante
    total = map_init!(Map(), a0, 1024)
    for t in 1:nt
        agg = t9.agg[t]
        for j in 0:agg.mask
            key = key_at(agg, j)
            if key != -1
                cell, _ = map_upsert!(total, key)
                add_val!(total, cell, val_at(agg, j))
            end
        end
    end
    nat = map_init!(Map(), a0, 64)
    unpack(t9.n_nationkey, 0, 0, t9.n_nationkey.nrows, s.a)
    unpack(t9.n_name, 0, 0, t9.n_name.nrows, s.b)
    for i in 0:t9.n_nationkey.nrows-1
        cell, _ = map_upsert!(nat, Int64(at(s.a, i)))
        set_val!(nat, cell, Int64(at(s.b, i)))
    end
    rows = T9Row[]
    for j in 0:total.mask
        key = key_at(total, j)
        if key != -1
            name, len = dict_entry(t9.n_name, val_at(nat, map_find(nat, key >> 16)))
            push!(rows, T9Row(name, len, key & 0xFFFF, val_at(total, j)))
        end
    end
    sort!(rows, lt = t9_before)
    for r in rows
        unsafe_write(RES, r.name, r.len)
        print(RES, '|', r.year, '|', r.sum, '\n')
    end
end

# ================================================================================================ T18 (TPC-H Q18)
mutable struct T18Row
    okey::Int64
    cust::Int64
    date::Int64
    price::Int64
    sum::Int64
    name::Ptr{UInt8}
    len::Int
end

mutable struct T18State
    l_orderkey::Col
    l_qty::Col
    o_orderkey::Col
    o_custkey::Col
    o_orderdate::Col
    o_totalprice::Col
    c_custkey::Col
    c_name::Col
    big::Map
    cust::Map
    sums::Vector{Map}
    fbig::Bloom
    fcust::Bloom
    T18State() = new()
end
const t18 = T18State()

function t18_scatter_task(tid::Int)  # lineitem réparti par commande
    s = @inbounds SCRATCH[tid + 1]
    p = parts_init!(@inbounds(PARTS[tid + 1]), @inbounds(ARENA[tid + 1]), 8)
    l_orderkey, l_qty = t18.l_orderkey, t18.l_qty
    while true
        b = take()
        b < 0 && break
        count = Int(entry(l_orderkey, b).count)
        st = 0
        while st < count
            n = min(count - st, VEC)
            unpack(l_orderkey, b, st, n, s.a)
            unpack(l_qty, b, st, n, s.b)
            @simd ivdep for i in 0:n-1
                put!(s.h, i, hash_key(at(s.a, i)))
            end
            for i in 0:n-1
                t = Ptr{Pair32}(parts_push!(p, part_of(at(s.h, i))))
                unsafe_store!(t, Pair32(at(s.a, i), at(s.b, i)))
            end
            st += VEC
        end
    end
    parts_close!(p)
    return nothing
end

function t18_agg_task(tid::Int)  # une partition : somme par commande ; garde celles de plus de 300 unités
    a = @inbounds ARENA[tid + 1]
    l1 = list_init!(@inbounds(L1[tid + 1]), a)
    m = Map()
    nt = NT[]
    while true
        k = take()
        k < 0 && break
        map_init!(m, a, pow2_start(parts_count(PARTS, k)))
        for th in 1:nt
            c = @inbounds PARTS[th].head[k + 1]
            while c != C_NULL
                tu = Ptr{Pair32}(c + 64)
                count = chunk_used(c) >> 3
                for q in 0:count-1
                    if SPECIAL && q + AHEAD < count
                        prefetch(m.cells + 16 * ((hash_key(at(tu, q + AHEAD).key) % Int) & m.mask))
                    end
                    t = at(tu, q)
                    cell, _ = map_upsert!(m, Int64(t.key))
                    add_val!(m, cell, Int64(t.val))
                end
                c = chunk_next(c)
            end
        end
        for j in 0:m.mask
            key = key_at(m, j)
            key != -1 && val_at(m, j) > 30000 && list_push!(l1, key)
        end
    end
    return nothing
end

function t18_orders_task(tid::Int)  # commandes retenues : client, date, prix
    s = @inbounds SCRATCH[tid + 1]
    a = @inbounds ARENA[tid + 1]
    l1, l2 = list_init!(@inbounds(L1[tid + 1]), a), list_init!(@inbounds(L2[tid + 1]), a)
    l3, l4 = list_init!(@inbounds(L3[tid + 1]), a), list_init!(@inbounds(L4[tid + 1]), a)
    q = t18
    o_orderkey, o_custkey, o_orderdate, o_totalprice, fbig, big = q.o_orderkey, q.o_custkey, q.o_orderdate, q.o_totalprice, q.fbig, q.big
    while true
        b = take()
        b < 0 && break
        count = Int(entry(o_orderkey, b).count)
        st = 0
        while st < count
            n = min(count - st, VEC)
            st0 = st
            st += VEC
            unpack(o_orderkey, b, st0, n, s.a)
            k = semi(fbig, big, s.a, n, st0, s.pos, s.b)
            k == 0 && continue
            unpack_sel(o_custkey, b, s.pos, k, s.c, s.tmp)
            unpack_sel(o_orderdate, b, s.pos, k, s.d, s.tmp)
            unpack_sel(o_totalprice, b, s.pos, k, s.e, s.tmp)
            for i in 0:k-1
                list_push!(l1, Int64(at(s.b, i)))
                list_push!(l2, Int64(at(s.c, i)))
                list_push!(l3, Int64(at(s.d, i)))
                list_push!(l4, Int64(at(s.e, i)))
            end
        end
    end
    return nothing
end

function t18_cust_task(tid::Int)  # clients de ces commandes : position et longueur de leur nom
    s = @inbounds SCRATCH[tid + 1]
    a = @inbounds ARENA[tid + 1]
    l1, l2, l3 = list_init!(@inbounds(L1[tid + 1]), a), list_init!(@inbounds(L2[tid + 1]), a), list_init!(@inbounds(L3[tid + 1]), a)
    c_custkey, c_name, cust = t18.c_custkey, t18.c_name, t18.cust
    bits, mask = t18.fcust.bits, t18.fcust.mask
    while true
        b = take()
        b < 0 && break
        count = Int(entry(c_custkey, b).count)
        pos = Int(entry(c_name, b).aux_off)
        st = 0
        while st < count
            n = min(count - st, VEC)
            unpack(c_custkey, b, st, n, s.a)
            unpack(c_name, b, st, n, s.b)
            for i in 0:n-1
                x = at(s.a, i)
                h = hash_key(x)
                if bloom_test(bits, mask, h) && map_find_h(cust, Int64(x), h) >= 0
                    list_push!(l1, Int64(x))
                    list_push!(l2, Int64(pos))
                    list_push!(l3, Int64(at(s.b, i)))
                end
                pos += Int(at(s.b, i))
            end
            st += VEC
        end
    end
    return nothing
end

function t18_sum_task(tid::Int)  # lineitem des commandes retenues : somme des quantités
    s = @inbounds SCRATCH[tid + 1]
    m = map_init!(@inbounds(t18.sums[tid + 1]), @inbounds(ARENA[tid + 1]), 1024)
    l_orderkey, l_qty, fbig, big = t18.l_orderkey, t18.l_qty, t18.fbig, t18.big
    while true
        b = take()
        b < 0 && break
        count = Int(entry(l_orderkey, b).count)
        st = 0
        while st < count
            n = min(count - st, VEC)
            st0 = st
            st += VEC
            unpack(l_orderkey, b, st0, n, s.a)
            k = semi(fbig, big, s.a, n, st0, s.pos, s.b)
            k == 0 && continue
            unpack_sel(l_qty, b, s.pos, k, s.c, s.tmp)
            for i in 0:k-1
                cell, _ = map_upsert!(m, Int64(at(s.b, i)))
                add_val!(m, cell, Int64(at(s.c, i)))
            end
        end
    end
    return nothing
end

function t18_open()
    t18.l_orderkey = col_open("lineitem", "l_orderkey")
    t18.l_qty = col_open("lineitem", "l_quantity")
    t18.o_orderkey = col_open("orders", "o_orderkey")
    t18.o_custkey = col_open("orders", "o_custkey")
    t18.o_orderdate = col_open("orders", "o_orderdate")
    t18.o_totalprice = col_open("orders", "o_totalprice")
    t18.c_custkey = col_open("customer", "c_custkey")
    t18.c_name = col_open("customer", "c_name")
    t18.big, t18.cust, t18.fbig, t18.fcust = Map(), Map(), Bloom(), Bloom()
    t18.sums = [Map() for _ in 1:MAXT]
end

function t18_before(a::T18Row, b::T18Row)  # prix décroissant, date, commande
    a.price != b.price && return a.price > b.price
    a.date != b.date && return a.date < b.date
    return a.okey < b.okey
end

function t18_run()
    a0 = ARENA[1]
    nt = NT[]
    # 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
    counter_set(t18.l_orderkey.nblocks)
    run_phase(t18_scatter_task)
    counter_set(NPART)
    run_phase(t18_agg_task)
    n = sum(L1[t].n for t in 1:nt)
    map_init!(t18.big, a0, pow2_for(n))
    bloom_init!(t18.fbig, a0, n)
    for t in 1:nt, i in 0:L1[t].n-1
        key = at(L1[t].v, i)
        map_upsert!(t18.big, key)
        bloom_add!(t18.fbig, hash_key(key))
    end
    # 4. leurs lignes dans orders
    counter_set(t18.o_orderkey.nblocks)
    run_phase(t18_orders_task)
    rows = T18Row[]
    map_init!(t18.cust, a0, pow2_for(n))
    bloom_init!(t18.fcust, a0, n)
    for t in 1:nt, i in 0:L1[t].n-1
        push!(rows, T18Row(at(L1[t].v, i), at(L2[t].v, i), at(L3[t].v, i), at(L4[t].v, i), 0, C_NULL, 0))
        cust = at(L2[t].v, i)
        map_upsert!(t18.cust, cust)
        bloom_add!(t18.fcust, hash_key(cust))
    end
    # 5. leurs clients ; 6. leurs lignes dans lineitem
    counter_set(t18.c_custkey.nblocks)
    run_phase(t18_cust_task)
    name = map_init!(Map(), a0, pow2_for(n))  # client -> rang dans les listes des fils
    pos, len = Int64[], Int64[]
    for t in 1:nt, i in 0:L1[t].n-1
        cell, _ = map_upsert!(name, at(L1[t].v, i))
        set_val!(name, cell, Int64(length(pos)))
        push!(pos, at(L2[t].v, i))
        push!(len, at(L3[t].v, i))
    end
    counter_set(t18.l_orderkey.nblocks)
    run_phase(t18_sum_task)
    for r in rows
        for t in 1:nt
            cell = map_find(t18.sums[t], r.okey)
            cell >= 0 && (r.sum += val_at(t18.sums[t], cell))
        end
        j = val_at(name, map_find(name, r.cust)) + 1
        r.name = t18.c_name.aux + pos[j]
        r.len = len[j]
    end
    sort!(rows, lt = t18_before)
    for r in rows[1:min(length(rows), 100)]
        unsafe_write(RES, r.name, r.len)
        print(RES, '|', r.cust, '|', r.okey, '|', r.date, '|', r.price, '|', r.sum, '\n')
    end
end

# ================================================================================================ TS (tri de orders)
# Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
# bits hauts, date sur les 16 bits bas), puis clé de commande.
const TS_RANKS = 10_000  # rangs par ligne du résultat

struct TSTuple
    key::Int64
    okey::Int64
end
@inline ts_less(a::TSTuple, b::TSTuple) = a.key < b.key || (a.key == b.key && a.okey < b.okey)

mutable struct TSState
    price::Col
    date::Col
    okey::Col
    pmax::Int
    total::Int
    nblocks::Int
    shift::Int                  # partition : écart au prix maximal >> shift
    base::Vector{Int}           # rang de départ de chaque partition
    sum::Vector{Ptr{Int64}}     # par fil et par bloc de rangs : somme, dernière ligne
    lkey::Vector{Ptr{Int64}}
    lokey::Vector{Ptr{Int64}}
    TSState() = new()
end
const ts = TSState()

function ts_scatter_task(tid::Int)  # tuples répartis par plages de prix
    s = @inbounds SCRATCH[tid + 1]
    p = parts_init!(@inbounds(PARTS[tid + 1]), @inbounds(ARENA[tid + 1]), sizeof(TSTuple))
    price, date, okey, pmax, shift = ts.price, ts.date, ts.okey, ts.pmax, ts.shift
    while true
        b = take()
        b < 0 && break
        count = Int(entry(price, b).count)
        st = 0
        while st < count
            n = min(count - st, VEC)
            unpack(price, b, st, n, s.a)
            unpack(date, b, st, n, s.b)
            unpack(okey, b, st, n, s.c)
            @simd ivdep for i in 0:n-1
                put!(s.x, i, pmax - at(s.a, i))
            end
            for i in 0:n-1
                gap = at(s.x, i)
                t = Ptr{TSTuple}(parts_push!(p, gap >> shift))
                unsafe_store!(t, TSTuple(gap << 16 | at(s.b, i), at(s.c, i)))
            end
            st += VEC
        end
    end
    parts_close!(p)
    return nothing
end

# Tri d'une partition (SPEC 4.8), générique : le compilateur le spécialise par type d'élément et par comparaison.
function quick_sort!(a::Ptr{T}, n::Int, less::F) where {T, F}
    while n > 24
        m, l = n >> 1, n - 1
        if less(at(a, m), at(a, 0))
            x = at(a, 0); put!(a, 0, at(a, m)); put!(a, m, x)
        end
        if less(at(a, l), at(a, 0))
            x = at(a, 0); put!(a, 0, at(a, l)); put!(a, l, x)
        end
        if less(at(a, l), at(a, m))
            x = at(a, m); put!(a, m, at(a, l)); put!(a, l, x)
        end
        pivot = at(a, m)
        i, j = 0, n - 1
        while true
            i += 1
            while less(at(a, i), pivot)
                i += 1
            end
            j -= 1
            while less(pivot, at(a, j))
                j -= 1
            end
            i >= j && break
            x = at(a, i); put!(a, i, at(a, j)); put!(a, j, x)
        end
        left = j + 1  # a[0:left-1] <= pivot <= a[left:n-1]
        if left < n - left
            quick_sort!(a, left, less)
            a += left * sizeof(T)
            n -= left
        else
            quick_sort!(a + left * sizeof(T), n - left, less)
            n = left
        end
    end
    for i in 1:n-1
        x = at(a, i)
        j = i
        while j > 0 && less(x, at(a, j - 1))
            put!(a, j, at(a, j - 1))
            j -= 1
        end
        put!(a, j, x)
    end
    return nothing
end

function ts_sort_task(tid::Int)  # une partition : recopiée, triée, puis parcourue avec le rang de chaque ligne
    a = @inbounds ARENA[tid + 1]
    nblocks, total, nt = ts.nblocks, ts.total, NT[]
    sum, lkey, lokey = make(a, Int64, nblocks), make(a, Int64, nblocks), make(a, Int64, nblocks)
    @inbounds ts.sum[tid + 1], ts.lkey[tid + 1], ts.lokey[tid + 1] = sum, lkey, lokey
    for b in 0:nblocks-1
        put!(sum, b, 0)
        put!(lokey, b, -1)
    end
    while true
        k = take()
        k < 0 && break
        n = parts_count(PARTS, k)
        n == 0 && continue
        tu = make(a, TSTuple, n)
        i = 0
        for th in 1:nt
            c = @inbounds PARTS[th].head[k + 1]
            while c != C_NULL
                v = Ptr{TSTuple}(c + 64)
                for q in 0:(chunk_used(c) >> 4)-1
                    put!(tu, i, at(v, q))
                    i += 1
                end
                c = chunk_next(c)
            end
        end
        quick_sort!(tu, n, ts_less)
        r = @inbounds ts.base[k + 1]  # rang de la ligne qui précède la partition
        for q in 0:n-1
            r += 1
            t = at(tu, q)
            b = (r - 1) ÷ TS_RANKS
            put!(sum, b, at(sum, b) + r * (t.okey % 1000))
            if r % TS_RANKS == 0 || r == total
                put!(lkey, b, t.key)
                put!(lokey, b, t.okey)
            end
        end
    end
    return nothing
end

function ts_open()
    ts.price = col_open("orders", "o_totalprice")
    ts.date = col_open("orders", "o_orderdate")
    ts.okey = col_open("orders", "o_orderkey")
    pmin, pmax = typemax(Int), typemin(Int)
    for b in 0:ts.price.nblocks-1  # bornes du prix : cartes de zones
        e = entry(ts.price, b)
        pmin, pmax = min(pmin, e.min), max(pmax, e.max)
    end
    ts.pmax = pmax
    ts.total = ts.price.nrows
    ts.nblocks = (ts.total + TS_RANKS - 1) ÷ TS_RANKS
    ts.shift = 0
    while (pmax - pmin) >> ts.shift >= NPART
        ts.shift += 1
    end
    ts.base = zeros(Int, NPART)
    ts.sum = fill(Ptr{Int64}(C_NULL), MAXT)
    ts.lkey = fill(Ptr{Int64}(C_NULL), MAXT)
    ts.lokey = fill(Ptr{Int64}(C_NULL), MAXT)
end

function ts_run()
    counter_set(ts.price.nblocks)
    run_phase(ts_scatter_task)
    rank = 0
    for k in 0:NPART-1
        ts.base[k + 1] = rank
        rank += parts_count(PARTS, k)
    end
    counter_set(NPART)
    run_phase(ts_sort_task)
    for b in 0:ts.nblocks-1
        sum, key, okey = 0, 0, -1
        for t in 1:NT[]
            sum += at(ts.sum[t], b)
            if at(ts.lokey[t], b) >= 0
                key, okey = at(ts.lkey[t], b), at(ts.lokey[t], b)
            end
        end
        print(RES, min((b + 1) * TS_RANKS, ts.total), '|', okey, '|', ts.pmax - (key >> 16), '|', key & 0xFFFF, '|', sum, '\n')
    end
end

# ================================================================================================ C4
mutable struct C4State
    uid::Col
    count::Vector{Int}
    minus1::Vector{Int}
    C4State() = new()
end
const c4 = C4State()

function c4_scatter_task(tid::Int)
    s = @inbounds SCRATCH[tid + 1]
    p = parts_init!(@inbounds(PARTS[tid + 1]), @inbounds(ARENA[tid + 1]), 8)
    uid = c4.uid
    while true
        b = take()
        b < 0 && break
        count = Int(entry(uid, b).count)
        v = Ptr{Int64}(block_words(uid, b))  # 64 bits : valeurs telles quelles
        st = 0
        while st < count
            n = min(count - st, VEC)
            @simd ivdep for i in 0:n-1
                put!(s.h, i, hash_key(at(v, st + i)))
            end
            for i in 0:n-1
                unsafe_store!(Ptr{Int64}(parts_push!(p, part_of(at(s.h, i)))), at(v, st + i))
            end
            st += VEC
        end
    end
    parts_close!(p)
    return nothing
end

function c4_count_task(tid::Int)
    a = @inbounds ARENA[tid + 1]
    m = Map()
    count = 0
    minus1 = 0
    nt = NT[]
    while true
        k = take()
        k < 0 && break
        map_init!(m, a, pow2_start(parts_count(PARTS, k)))
        for th in 1:nt
            c = @inbounds PARTS[th].head[k + 1]
            while c != C_NULL
                v = Ptr{Int64}(c + 64)
                used = chunk_used(c) >> 3
                for q in 0:used-1
                    if SPECIAL && q + AHEAD < used
                        prefetch(m.cells + 16 * ((hash_key(at(v, q + AHEAD)) % Int) & m.mask))
                    end
                    x = at(v, q)
                    if x == -1
                        minus1 = 1  # la valeur qui marque les cases vides est comptée à part
                    else
                        map_upsert!(m, x)
                    end
                end
                c = chunk_next(c)
            end
        end
        count += m.count
    end
    @inbounds c4.count[8 * tid + 1] = count
    @inbounds c4.minus1[8 * tid + 1] = minus1
    return nothing
end

function c4_open()
    c4.uid = col_open("hits", "UserID")
    c4.count = zeros(Int, 8 * MAXT)
    c4.minus1 = zeros(Int, 8 * MAXT)
end

function c4_run()
    counter_set(c4.uid.nblocks)
    run_phase(c4_scatter_task)
    counter_set(NPART)
    run_phase(c4_count_task)
    count, minus1 = 0, 0
    for t in 0:NT[]-1
        count += c4.count[8t + 1]
        minus1 |= c4.minus1[8t + 1]
    end
    print(RES, count + minus1, '\n')
end

# ================================================================================================ agrégations par chaîne
# C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
# fil garde ses dix premiers groupes.
struct STuple
    hash::UInt64
    ikey::Int64
    ref::UInt64
    len::UInt32
    pad::UInt32
end

mutable struct CsState
    str::Col
    uid::Col
    counter::Col
    date::Col
    dch::Col
    refresh::Col
    mode::Int  # 12, 16, 33, 36
    lo::Int32
    hi::Int32
    top::Vector{Top10}
    CsState() = new()
end
const cs = CsState()

function cs_scatter_task(tid::Int)
    s = @inbounds SCRATCH[tid + 1]
    p = parts_init!(@inbounds(PARTS[tid + 1]), @inbounds(ARENA[tid + 1]), 32)
    q = cs
    str, mode, lo, hi = q.str, q.mode, q.lo, q.hi
    bytes = str.aux
    has_uid = mode == 16
    while true
        b = take()
        b < 0 && break
        count = Int(entry(str, b).count)
        if mode == 36  # cartes de zones : compteur et date
            ec, ed = entry(q.counter, b), entry(q.date, b)
            (ec.min > 62 || ec.max < 62 || ed.max < lo || ed.min > hi) && continue
        end
        uid = has_uid ? Ptr{Int64}(block_words(q.uid, b)) : Ptr{Int64}(0)
        pos = Int(entry(str, b).aux_off)
        st = 0
        while st < count
            n = min(count - st, VEC)
            st0 = st
            st += VEC
            unpack(str, b, st0, n, s.a)  # longueurs
            for i in 0:n-1
                put!(s.x, i, Int64(pos))
                pos += Int(at(s.a, i))
            end
            k = 0
            if mode == 36
                unpack(q.counter, b, st0, n, s.b)
                k = sel_between(s.b, n, Int32(62), Int32(62), st0, s.pos)
                k == 0 && continue
                unpack_sel(q.date, b, s.pos, k, s.c, s.tmp)
                unpack_sel(q.dch, b, s.pos, k, s.d, s.tmp)
                unpack_sel(q.refresh, b, s.pos, k, s.e, s.tmp)
                k2 = 0
                for i in 0:k-1
                    j = Int(at(s.pos, i)) - st0
                    put!(s.sel, k2, j % Int32)
                    c = at(s.c, i)
                    k2 += (c >= lo) & (c <= hi) & (at(s.d, i) == 0) & (at(s.e, i) == 0) & (at(s.a, j) > 0)
                end
                k = k2
            elseif mode == 12
                k = sel_between(s.a, n, Int32(1), typemax(Int32), 0, s.sel)
            else
                for i in 0:n-1
                    put!(s.sel, i, i % Int32)
                end
                k = n
            end
            for j in 0:k-1
                i = Int(at(s.sel, j))
                put!(s.h, j, hash_bytes(bytes + at(s.x, i), Int(at(s.a, i))))
            end
            if has_uid
                for j in 0:k-1
                    h = hash64(at(s.h, j) ⊻ ((at(uid, st0 + Int(at(s.sel, j))) % UInt64) * K2))
                    put!(s.h, j, h == 0 ? UInt64(1) : h)
                end
            end
            for j in 0:k-1
                i = Int(at(s.sel, j))
                h = at(s.h, j)
                t = Ptr{STuple}(parts_push!(p, part_of(h)))
                unsafe_store!(t, STuple(h, has_uid ? at(uid, st0 + i) : Int64(0), at(s.x, i) % UInt64,
                                        at(s.a, i) % UInt32, UInt32(0)))
            end
        end
    end
    parts_close!(p)
    return nothing
end

function cs_agg_task(tid::Int)
    a = @inbounds ARENA[tid + 1]
    top = @inbounds cs.top[tid + 1]
    top.n = 0
    bytes = cs.str.aux
    m = SMap()
    nt = NT[]
    while true
        k = take()
        k < 0 && break
        smap_init!(m, a, pow2_start(parts_count(PARTS, k)), bytes)
        for th in 1:nt
            c = @inbounds PARTS[th].head[k + 1]
            while c != C_NULL
                tu = Ptr{STuple}(c + 64)
                count = chunk_used(c) >> 5
                for q in 0:count-1
                    if SPECIAL && q + AHEAD < count
                        # à AHEAD tuples : la case et les octets du tuple ; à mi-distance : les octets de la case
                        far = at(tu, q + AHEAD)
                        prefetch(m.cells + 32 * ((far.hash % Int) & m.mask))
                        prefetch(bytes + far.ref)
                        hash = at(tu, q + AHEAD ÷ 2).hash
                        cell = at(m.cells, (hash % Int) & m.mask)
                        cell.hash == hash && prefetch(bytes + cell.ref)
                    end
                    t = at(tu, q)
                    smap_add!(m, t.hash, t.ikey, t.ref, t.len)
                end
                c = chunk_next(c)
            end
        end
        for j in 0:m.mask
            c = at(m.cells, j)
            c.hash != 0 && top_add!(top, bytes, Top(c.count, c.len, c.ikey, c.ref))
        end
    end
    return nothing
end

function cs_open(mode::Int)
    cs.mode = mode
    cs.str = col_open("hits", mode == 12 || mode == 16 ? "SearchPhrase" : "URL")
    cs.uid = mode == 16 ? col_open("hits", "UserID") : Col()
    cs.lo, cs.hi = 0, 0
    cs.counter = cs.date = cs.dch = cs.refresh = Col()
    if mode == 36
        cs.counter = col_open("hits", "CounterID")
        cs.date = col_open("hits", "EventDate")
        cs.dch = col_open("hits", "DontCountHits")
        cs.refresh = col_open("hits", "IsRefresh")
        cs.lo = days_from_civil(2013, 7, 1)
        cs.hi = days_from_civil(2013, 7, 31)
    end
    cs.top = [Top10() for _ in 1:MAXT]
end

function cs_run()
    counter_set(cs.str.nblocks)
    run_phase(cs_scatter_task)
    counter_set(NPART)
    run_phase(cs_agg_task)
    bytes = cs.str.aux
    all = Top10()
    for t in 1:NT[], i in 1:cs.top[t].n
        top_add!(all, bytes, cs.top[t].t[i])
    end
    for i in 1:all.n
        x = all.t[i]
        cs.mode == 16 && print(RES, x.ikey, '|')
        unsafe_write(RES, bytes + x.ref, x.len)
        print(RES, '|', x.count, '\n')
    end
end

# ================================================================================================ C20
mutable struct C20State
    url::Col
    count::Vector{Int}
    C20State() = new()
end
const c20 = C20State()

function c20_task(tid::Int)
    s = @inbounds SCRATCH[tid + 1]
    url = c20.url
    count = 0
    while true
        b = take()
        b < 0 && break
        nbytes = block_lengths(url, b, s.len)
        count += search_block(url.aux + entry(url, b).aux_off, nbytes, s.len, pointer(GOOGLE), 6, s.rows)
    end
    @inbounds c20.count[8 * tid + 1] = count
    return nothing
end

function c20_open()
    c20.url = col_open("hits", "URL")
    c20.count = zeros(Int, 8 * MAXT)
end

function c20_run()
    counter_set(c20.url.nblocks)
    run_phase(c20_task)
    print(RES, sum(c20.count[8t + 1] for t in 0:NT[]-1), '\n')
end

# ================================================================================================ VK
# Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
# de la base. Par tranche de VK_TILE vecteurs de base : leurs normes, la tranche transposée (SPEC, 4.9), puis, pour
# VK_FRONT requêtes à la fois, leurs distances aux vecteurs de la tranche (norme de la requête + norme du vecteur -
# 2 x produit). Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par (distance, identifiant).
# La transposition, les distances et leur filtre sont du niveau.
struct Near
    d::Float32
    id::Int32
end
const NO_NEAR = Near(Inf32, typemax(Int32))

mutable struct VKState
    base::Col
    query::Col
    qn::Ptr{Float32}
    best::Ptr{Near}  # dix couples par fil et par requête
    VKState() = new()
end
const vk = VKState()

@inline near_before(d::Float32, id::Int32, x::Near) = d < x.d || (d == x.d && id < x.id)

# Insère (d, id) à sa place parmi les dix couples de b.
@inline function near_insert(b::Ptr{Near}, d::Float32, id::Int32)
    j = VK_K - 1
    while j > 0 && near_before(d, id, at(b, j - 1))
        put!(b, j, at(b, j - 1))
        j -= 1
    end
    put!(b, j, Near(d, id))
    return nothing
end

# Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id0, devant ses dix
# meilleurs. Si toutes dépassent celle du dixième, rien à faire : un compte au niveau portable, le masque d'une
# comparaison au niveau spécialisé. Sinon elles sont présentées dans l'ordre des identifiants, comme si les vecteurs
# étaient venus un par un.
@inline function vk_offer(dist::Ptr{Float32}, n::Int, id0::Int32, b::Ptr{Near})
    w = at(b, VK_K - 1).d
    if SPECIAL
        m = vk_mask(dist, w)
        n < 64 && (m &= (UInt64(1) << n) - 1)
        while m != 0
            i = trailing_zeros(m)
            d, id = at(dist, i), id0 + i % Int32
            near_before(d, id, at(b, VK_K - 1)) && near_insert(b, d, id)
            m &= m - 1
        end
    else
        vk_reach(dist, w) == 0 && return nothing
        for i in 0:n-1
            d, id = at(dist, i), id0 + i % Int32
            near_before(d, id, at(b, VK_K - 1)) && near_insert(b, d, id)
        end
    end
    return nothing
end

function vk_task(tid::Int)
    base, nq, qn = vk.base, vk.query.nrows, vk.qn
    bv, qv = Ptr{Float32}(base.data), Ptr{Float32}(vk.query.data)  # les vecteurs sont lus en place
    mine = vk.best + 8 * VK_K * nq * tid
    for i in 0:VK_K*nq-1
        put!(mine, i, NO_NEAR)
    end
    a = ARENA[tid + 1]
    norm, dist = make(a, Float32, VK_TILE), make(a, Float32, VK_FRONT * VK_TILE)
    tile = make(a, Float32, VK_DIM * VK_TILE)  # la tranche transposée : 32 Kio
    while true
        m = take()
        m < 0 && break
        row = m * VEC
        n = min(base.nrows - row, VEC)
        t = 0
        while t < n  # tranche de vecteurs qui tient dans le cache de premier niveau
            tn = min(VK_TILE, n - t)
            v = bv + 4 * VK_DIM * (row + t)
            id = (row + t) % Int32
            for i in 0:VK_TILE-1  # normes : chaque vecteur avec lui-même ; une tranche incomplète : celles des zéros
                x = v + 4 * VK_DIM * i
                put!(norm, i, i < tn ? dot(x, x) : 0.0f0)
            end
            vk_transpose(v, tn, tile)
            q = 0
            while q + VK_FRONT <= nq
                vk_front(tile, qv + 4 * VK_DIM * q, norm, qn + 4 * q, dist)
                for z in 0:VK_FRONT-1
                    vk_offer(dist + 4 * VK_TILE * z, tn, id, mine + 8 * VK_K * (q + z))
                end
                q += VK_FRONT
            end
            while q < nq
                vk_one(tile, qv + 4 * VK_DIM * q, norm, qn + 4 * q, dist)
                vk_offer(dist, tn, id, mine + 8 * VK_K * q)
                q += 1
            end
            t += VK_TILE
        end
    end
    return nothing
end

function vk_open()
    vk.base = col_open("base", "vec")
    vk.query = col_open("query", "vec")
    (vk.base.kind == 3 && vk.query.kind == 3 && vk.base.aux_count == VK_DIM && vk.query.aux_count == VK_DIM) ||
        die("vecteurs")
    nq = vk.query.nrows
    vk.qn = Ptr{Float32}(huge_alloc(4 * nq))
    vk.best = Ptr{Near}(huge_alloc(8 * VK_K * nq * NT[]))
end

function vk_run()
    nq = vk.query.nrows
    qv = Ptr{Float32}(vk.query.data)
    for q in 0:nq-1
        x = qv + 4 * VK_DIM * q
        put!(vk.qn, q, dot(x, x))
    end
    counter_set((vk.base.nrows + VEC - 1) ÷ VEC)
    run_phase(vk_task)
    top = Vector{Near}(undef, VK_K)
    GC.@preserve top begin
        ptop = pointer(top)
        for q in 0:nq-1  # fusion des dix meilleurs de chaque fil
            fill!(top, NO_NEAR)
            for t in 0:NT[]-1, j in 0:VK_K-1
                c = at(vk.best, VK_K * (nq * t + q) + j)
                near_before(c.d, c.id, top[VK_K]) && near_insert(ptop, c.d, c.id)
            end
            for j in 1:VK_K
                top[j].id == typemax(Int32) && break
                print(RES, q, '|', j, '|', top[j].id, '|', trunc(Int, top[j].d), '\n')
            end
        end
    end
end

# ================================================================================================ principal
function main(args)
    length(args) < 4 && die("usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]")
    q = args[1]
    NT[] = parse(Int, args[2])
    reps = parse(Int, args[3])
    DATA[] = args[4]
    print_result = length(args) > 4 && args[5] == "--print"
    (NT[] < 1 || NT[] > MAXT) && die("nombre de fils")
    NT[] == Threads.nthreads() || die("julia doit être lancé avec -t <fils>")
    for _ in 1:NT[]
        push!(SCRATCH, Scratch())
    end
    queries = Dict("t1" => (t1_open, t1_run), "t6" => (t6_open, t6_run), "t9" => (t9_open, t9_run),
                   "t18" => (t18_open, t18_run), "ts" => (ts_open, ts_run), "c4" => (c4_open, c4_run),
                   "c12" => (() -> cs_open(12), cs_run), "c16" => (() -> cs_open(16), cs_run),
                   "c33" => (() -> cs_open(33), cs_run), "c36" => (() -> cs_open(36), cs_run),
                   "c20" => (c20_open, c20_run), "vk" => (vk_open, vk_run))
    haskey(queries, q) || die("requête inconnue")
    open_query, run_query = queries[q]
    open_query()
    for r in 0:reps-1
        for t in 1:NT[]
            reset!(ARENA[t])
        end
        truncate(RES, 0)
        t0 = time_ns()
        run_query()
        dt = (time_ns() - t0) * 1e-9
        bytes = take!(RES)
        @printf("RESULT;%s;%s;%d;%d;%.6f;%016x\n", q, LEVEL, NT[], r, dt, fnv1a(bytes))
        print_result && r == reps - 1 && write(stdout, bytes)
        flush(stdout)
    end
end

main(ARGS)
