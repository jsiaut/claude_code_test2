// v7 (docs/V7.md ; olap/SPEC.md) : le banc OLAP en D (LDC). Les primitives qui dépendent du niveau sont dans le
// module « level » : portable.d (aucune vectorisation explicite) ou special.d.
//
// Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
//   requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
//   sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
//              le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
module olap;

import core.atomic : atomicFetchAdd, atomicStore;
import core.bitop : bsf, rol;
import core.stdc.stdio : fflush, fprintf, fwrite, perror, printf, snprintf, stderr, stdout;
import core.stdc.stdlib : atoi, exit, realloc;
import core.stdc.string : memcmp, memcpy, memset, strcmp;
import core.sync.condition : Condition;
import core.sync.mutex : Mutex;
import core.sys.posix.fcntl : O_RDONLY, open;
import core.sys.posix.stdlib : posix_memalign;
import core.sys.posix.sys.stat : fstat, stat_t;
import core.sys.posix.unistd : close, pread;
import core.thread : Thread;
import core.time : MonoTime;
import ldc.attributes : restrict;
import std.algorithm.sorting : sort;

import level;

extern (C) int madvise(void* addr, size_t len, int advice) nothrow @nogc;

enum PBITS = 10;                 // bits de partition
enum VEC = 2048;                 // lignes d'un vecteur
enum CHUNK = 16384;              // octets utiles d'un morceau de tampon de partition
enum BLOCK = 65536;              // lignes d'un bloc : un morceau
enum STEP = 2048;                // lignes entre deux jalons du format ; VEC en est un multiple
enum VK_DIM = 128;               // composantes d'un vecteur de VK
enum VK_TILE = 64;               // vecteurs de base d'une tranche de VK : 32 Kio
enum NPART = 1 << PBITS;         // partitions des grandes tables
enum MAXT = 64;                  // fils au plus
enum ARENA_BLOCK = 32 << 20;     // octets d'un bloc d'arène
enum HUGE_PAGE = 1 << 21;        // octets d'une page large
enum AHEAD = 16;                 // tuples d'avance pour le préchargement (niveau spécialisé)
enum ulong K1 = 0x9E3779B97F4A7C15;
enum ulong K2 = 0xC2B2AE3D27D4EB4F;

void die(const(char)* msg) {
    fprintf(stderr, "olap : %s\n", msg);
    exit(2);
}

// ------------------------------------------------------------------------------------------------ mémoire, arènes
// Toute la mémoire du programme (colonnes chargées, arènes, vecteurs de travail) vient du système par zones alignées
// sur 2 Mio et signalées comme pages larges.
void* hugeAlloc(size_t n) {
    n = (n + HUGE_PAGE - 1) & ~cast(size_t)(HUGE_PAGE - 1);
    void* p;
    if (posix_memalign(&p, HUGE_PAGE, n))
        die("mémoire");
    madvise(p, n, 14);  // MADV_HUGEPAGE
    return p;
}

// Une arène par fil : allocation par déplacement d'un pointeur, remise à zéro du pointeur à chaque exécution ; la
// mémoire est gardée d'une répétition à l'autre.
struct ArenaBlock {  // 64 octets
    ArenaBlock* next;
    size_t cap, used;
    ubyte[40] pad;
}

struct Arena {
    ArenaBlock* first, cur;

    void* alloc(size_t n) {
        n = (n + 63) & ~cast(size_t)63;
        for (;;) {
            ArenaBlock* b = cur;
            if (b && b.used + n <= b.cap) {
                void* p = cast(ubyte*)(b + 1) + b.used;
                b.used += n;
                return p;
            }
            if (b && b.next && b.next.cap >= n) {
                cur = b.next;
                cur.used = 0;
                continue;
            }
            const size_t cap = n > ARENA_BLOCK - ArenaBlock.sizeof ? n : ARENA_BLOCK - ArenaBlock.sizeof;
            auto nb = cast(ArenaBlock*)hugeAlloc(ArenaBlock.sizeof + cap);
            nb.cap = cap;
            nb.used = 0;
            if (b) {
                nb.next = b.next;
                b.next = nb;
            } else {
                nb.next = null;
                first = nb;
            }
            cur = nb;
        }
    }

    T* make(T)(size_t count) {
        return cast(T*)alloc(count * T.sizeof);
    }

    void reset() {
        cur = first;
        if (cur)
            cur.used = 0;
    }
}

// ------------------------------------------------------------------------------------------------ fils persistants
// Les fils sont créés une fois ; entre deux phases, ils attendent, bloqués, sur une condition. Le fil principal est
// le fil 0.
alias TaskFn = void function(int tid);

struct Pool {
    int n;
    Mutex mu;
    Condition work, done;
    TaskFn fn;
    ulong gen;
    int pending;
}

__gshared Pool pool;

void worker(int tid) {
    ulong seen = 0;
    for (;;) {
        pool.mu.lock_nothrow();
        while (pool.gen == seen)
            pool.work.wait();
        seen = pool.gen;
        const TaskFn fn = pool.fn;
        pool.mu.unlock_nothrow();
        fn(tid);
        pool.mu.lock_nothrow();
        if (--pool.pending == 0)
            pool.done.notify();
        pool.mu.unlock_nothrow();
    }
}

// Un appel par fil : chaque fil garde son propre numéro (une fermeture écrite dans la boucle les partagerait).
Thread makeWorker(int tid) {
    return new Thread({ worker(tid); });
}

void poolStart(int n) {
    pool.n = n;
    pool.mu = new Mutex;
    pool.work = new Condition(pool.mu);
    pool.done = new Condition(pool.mu);
    foreach (i; 1 .. n) {
        auto th = makeWorker(i);
        th.isDaemon = true;
        th.start();
    }
}

// Exécute fn sur tous les fils et attend la fin de tous.
void run(TaskFn fn) {
    if (pool.n > 1) {
        pool.mu.lock_nothrow();
        pool.fn = fn;
        pool.pending = pool.n - 1;
        pool.gen++;
        pool.work.notifyAll();
        pool.mu.unlock_nothrow();
    }
    fn(0);
    if (pool.n > 1) {
        pool.mu.lock_nothrow();
        while (pool.pending)
            pool.done.wait();
        pool.mu.unlock_nothrow();
    }
}

// Compteur de morceaux partagé : la seule opération atomique.
struct Counter {
    shared ulong next;
    ulong n;

    void set(ulong count) {
        atomicStore(next, 0UL);
        n = count;
    }

    pragma(inline, true) long take() {
        const ulong i = atomicFetchAdd(next, 1UL);
        return i < n ? cast(long)i : -1;
    }
}

// ------------------------------------------------------------------------------------------------ colonnes
struct Entry {  // une entrée du répertoire des blocs : 48 octets
    long min, max;
    ulong data_off, aux_off;
    uint width, count, enc, par;
}

enum : uint {  // encodage d'un bloc : autour du minimum, dictionnaire, plages, deltas
    ENC_FOR,
    ENC_DICT,
    ENC_RLE,
    ENC_DELTA
}

struct Col {
    const(ubyte)* base;
    ulong size;
    uint kind, vtype;
    ulong nrows, nblocks, aux_count;
    const(Entry)* dir;
    const(ulong)* data;
    const(ubyte)* aux;

    pragma(inline, true) const(ulong)* blockWords(ulong b) const {
        return data + dir[b].data_off / 8;
    }

    // Octets d'une entrée de dictionnaire : ils suivent la table des positions.
    const(ubyte)* dictEntry(uint code, out uint len) const {
        uint[2] pos;
        memcpy(pos.ptr, aux + 4 * cast(ulong)code, 8);
        len = pos[1] - pos[0];
        return aux + 4 * (aux_count + 1) + pos[0];
    }
}

__gshared const(char)* DATA;  // répertoire des données

Col colOpen(const(char)* table, const(char)* name) {
    char[4096] path;
    snprintf(path.ptr, path.length, "%s/%s/%s.msc", DATA, table, name);
    const int fd = open(path.ptr, O_RDONLY);
    if (fd < 0) {
        perror(path.ptr);
        exit(2);
    }
    stat_t st;
    fstat(fd, &st);
    Col c;
    c.size = cast(ulong)st.st_size;
    auto base = cast(ubyte*)hugeAlloc(c.size + 64);  // la colonne est lue en entier : données chaudes, en pages larges
    for (ulong off = 0; off < c.size;) {
        const r = pread(fd, base + off, c.size - off, cast(long)off);
        if (r <= 0)
            die("lecture");
        off += cast(ulong)r;
    }
    memset(base + c.size, 0, 64);
    c.base = base;
    close(fd);
    if (memcmp(c.base, "MSC2".ptr, 4))
        die("format");
    uint[3] h32;
    ulong[6] h64;
    memcpy(h32.ptr, c.base + 4, 12);
    memcpy(h64.ptr, c.base + 16, 48);
    c.kind = h32[0];
    c.vtype = h32[1];
    if (h32[2] != BLOCK)
        die("taille de bloc");
    c.nrows = h64[0];
    c.nblocks = h64[1];
    c.dir = cast(const(Entry)*)(c.base + h64[2]);
    c.data = cast(const(ulong)*)(c.base + h64[3]);
    c.aux = c.base + h64[4];
    c.aux_count = h64[5];
    return c;
}

// ------------------------------------------------------------------------------------------------ décodage
// Une routine par largeur, instance d'un gabarit : un groupe de 64 valeurs occupe « largeur » mots ; les positions
// sont des constantes. Deux formes, comme la référence : quand la largeur divise 64, chaque valeur tient dans un mot ;
// sinon, deux mots voisins sont toujours combinés, et le groupe est déroulé à la compilation.
void unpackW(uint W)(@restrict const(ulong)* inp, @restrict int* outp, uint n, uint base) {
    enum ulong mask = (1UL << W) - 1;
    for (uint g = 0; g < n; g += 64, inp += W, outp += 64) {
        static if (64 % W == 0) {
            foreach (uint j; 0 .. 64) {
                const uint bit = j * W;
                outp[j] = cast(int)(cast(uint)((inp[bit >> 6] >> (bit & 63)) & mask) + base);
            }
        } else {
            static foreach (j; 0 .. 64) {
                {
                    enum uint idx = (j * W) >> 6, sh = (j * W) & 63;
                    const ulong v = (inp[idx] >> sh) | (inp[idx + 1] << 1 << (63 - sh));
                    outp[j] = cast(int)(cast(uint)(v & mask) + base);
                }
            }
        }
    }
}

alias UnpackFn = void function(const(ulong)*, int*, uint, uint);
immutable UnpackFn[33] UNPACK_FN = () {
    UnpackFn[33] t;
    static foreach (w; 1 .. 33)
        t[w] = &unpackW!w;
    return t;
}();

// Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute base ; écrit des groupes entiers de 64.
pragma(inline, true) void unpackBitsPortable(const(ulong)* inp, uint w, uint n, uint base, int* outp) {
    if (w == 0) {
        foreach (i; 0 .. n)
            outp[i] = cast(int)base;
        return;
    }
    UNPACK_FN[w](inp, outp, n, base);
}

// Les mêmes valeurs aux positions pos (rangs à partir du mot inp), dans l'ordre : outp[i] est celle de pos[i].
pragma(inline, true) void selBits(const(ulong)* inp, uint w, uint base, @restrict const(int)* pos, uint n,
        @restrict int* outp) {
    if (w == 0) {
        foreach (i; 0 .. n)
            outp[i] = cast(int)base;
        return;
    }
    const ulong mask = (1UL << w) - 1;
    foreach (i; 0 .. n) {
        const ulong bit = cast(ulong)pos[i] * w, idx = bit >> 6;
        const uint sh = bit & 63;
        const ulong v = (inp[idx] >> sh) | (inp[idx + 1] << 1 << (63 - sh));
        outp[i] = cast(int)(cast(uint)(v & mask) + base);
    }
}

// ------------------------------------------------------------------------------------------------ encodages
// Dictionnaire : chaque code devient sa valeur.
pragma(inline, true) void dictMap(const(int)* dict, int* outp, uint n) {
    foreach (i; 0 .. n)
        outp[i] = dict[cast(uint)outp[i]];
}

// Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon.
pragma(inline, true) void fillRuns(const(uint)* marks, const(int)* val, const(uint)* end, uint start, uint n,
        int* outp) {
    const uint stop = start + n;
    for (uint r = marks[start / STEP], row = start; row < stop; r++) {
        const uint e = end[r] < stop ? end[r] : stop;
        const int v = val[r];
        for (; row < e; row++)
            outp[row - start] = v;
    }
}

// Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de STEP si le bloc est en plages ou en
// deltas). Hors plages, écrit des groupes entiers de 64 (de 16 au niveau spécialisé).
void unpack(ref const Col c, ulong b, uint start, uint n, int* outp) {
    const(Entry)* e = &c.dir[b];
    const(ulong)* inp = c.blockWords(b);
    const uint w = e.width;
    switch (e.enc) {
    case ENC_FOR:
        unpackBits(inp + cast(ulong)(start / 64) * w, w, n, cast(uint)e.min, outp);
        break;
    case ENC_DICT:  // le dictionnaire, complété à un mot, puis les codes
        unpackBits(inp + (e.par + 1) / 2 + cast(ulong)(start / 64) * w, w, n, 0, outp);
        dictMap(cast(const(int)*)inp, outp, n);
        break;
    case ENC_RLE:  // jalons, valeurs, fins
        auto marks = cast(const(uint)*)inp;
        fillRuns(marks, cast(const(int)*)(marks + BLOCK / STEP), marks + BLOCK / STEP + e.par, start, n, outp);
        break;
    default:  // ENC_DELTA : premières valeurs des vecteurs, plus petit écart, puis les écarts
        auto first = cast(const(int)*)inp;
        const uint dmin = cast(uint)first[BLOCK / STEP];
        inp += (BLOCK / STEP + 2) / 2;
        for (uint o = 0; o < n; o += STEP) {  // vecteur par vecteur : chacun repart de son jalon
            const uint m = n - o < STEP ? n - o : STEP;
            unpackBits(inp + cast(ulong)((start + o) / 64) * w, w, m, dmin, outp + o);
            prefixSum(outp + o, m, first[(start + o) / STEP]);
        }
    }
}

// Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : outp[i] est celle de pos[i].
// Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp.
void unpackSel(ref const Col c, ulong b, @restrict const(int)* pos, uint n, @restrict int* outp, int* tmp) {
    const(Entry)* e = &c.dir[b];
    const(ulong)* inp = c.blockWords(b);
    if (e.enc == ENC_FOR) {
        selBits(inp, e.width, cast(uint)e.min, pos, n, outp);
    } else if (e.enc == ENC_DICT) {
        selBits(inp + (e.par + 1) / 2, e.width, 0, pos, n, outp);
        dictMap(cast(const(int)*)inp, outp, n);
    } else {
        uint cur = uint.max;
        foreach (i; 0 .. n) {
            const uint p = cast(uint)pos[i], v = p / STEP;
            if (v != cur) {
                cur = v;
                unpack(c, b, v * STEP, e.count - v * STEP < STEP ? e.count - v * STEP : STEP, tmp);
            }
            outp[i] = tmp[p % STEP];
        }
    }
}

// ------------------------------------------------------------------------------------------------ hachage
pragma(inline, true) ulong load64(const(ubyte)* p) {
    ulong v;
    memcpy(&v, p, 8);
    return v;
}

pragma(inline, true) ulong hash64(ulong k) {
    k *= K1;
    return k ^ (k >> 32);
}

// Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
pragma(inline, true) ulong hashBytes(const(ubyte)* p, uint n) {
    ulong h1 = K1 ^ n, h2 = K2;
    while (n >= 16) {
        h1 = (rol(h1, 5) ^ load64(p)) * K1;
        h2 = (rol(h2, 5) ^ load64(p + 8)) * K2;
        p += 16;
        n -= 16;
    }
    if (n >= 8) {
        h1 = (rol(h1, 5) ^ load64(p)) * K1;
        p += 8;
        n -= 8;
    }
    if (n)
        h2 = (rol(h2, 5) ^ (load64(p) & ((1UL << (8 * n)) - 1))) * K2;
    ulong h = (h1 ^ rol(h2, 32)) * K1;
    h ^= h >> 32;
    return h ? h : 1;  // 0 marque une case vide
}

pragma(inline, true) uint partOf(ulong h) {
    return cast(uint)(h >> (64 - PBITS));
}

// ------------------------------------------------------------------------------------------------ table de hachage
// Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case ; doublement
// quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide.
struct Cell {
    long key, val;
}

ulong pow2For(ulong n) {  // capacité pour n clés : au moins le double, 16 au moins
    ulong cap = 16;
    while (cap < 2 * n)
        cap *= 2;
    return cap;
}

// Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés.
ulong pow2Start(ulong n) {
    return pow2For(n / 8);
}

struct Map {
    Cell* cells;
    ulong mask, count;
    Arena* arena;

    void setup(Arena* a, ulong cap) {
        arena = a;
        mask = cap - 1;
        count = 0;
        cells = a.make!Cell(cap);
        memset(cells, 0xFF, cap * Cell.sizeof);
    }

    pragma(inline, true) inout(Cell)* findH(long key, ulong h) inout {  // h : hash64 de la clé
        for (ulong i = h & mask;; i = (i + 1) & mask) {
            inout(Cell)* c = &cells[i];
            if (c.key == key)
                return c;
            if (c.key == -1)
                return null;
        }
    }

    pragma(inline, true) inout(Cell)* find(long key) inout {
        return findH(key, hash64(cast(ulong)key));
    }

    void grow() {
        Map old = this;
        setup(old.arena, 2 * (old.mask + 1));
        foreach (j; 0 .. old.mask + 1)
            if (old.cells[j].key != -1) {
                ulong i = hash64(cast(ulong)old.cells[j].key) & mask;
                while (cells[i].key != -1)
                    i = (i + 1) & mask;
                cells[i] = old.cells[j];
            }
        count = old.count;
    }

    // Rend la case de la clé, créée avec la valeur 0 si elle manquait (fresh le dit).
    pragma(inline, true) Cell* upsert(long key, out bool fresh) {
        if ((count + 1) * 2 > mask + 1)
            grow();
        for (ulong i = hash64(cast(ulong)key) & mask;; i = (i + 1) & mask) {
            Cell* c = &cells[i];
            if (c.key == key) {
                fresh = false;
                return c;
            }
            if (c.key == -1) {
                c.key = key;
                c.val = 0;
                count++;
                fresh = true;
                return c;
            }
        }
    }

    pragma(inline, true) Cell* upsert(long key) {
        bool fresh;
        return upsert(key, fresh);
    }
}

// Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
// 64 bits. Un refus est sûr ; une acceptation se confirme dans la table.
struct Bloom {
    ulong* bits;
    ulong mask;

    void setup(Arena* a, ulong nkeys) {
        ulong words = 64;
        while (words * 4 < nkeys)
            words *= 2;
        bits = a.make!ulong(words);
        memset(bits, 0, words * 8);
        mask = words - 1;
    }

    pragma(inline, true) static ulong bitsOf(ulong h) {
        return 1UL << (h & 63) | 1UL << ((h >> 6) & 63);
    }

    pragma(inline, true) void add(ulong h) {
        bits[(h >> 12) & mask] |= bitsOf(h);
    }

    pragma(inline, true) bool test(ulong h) const {
        const ulong m = bitsOf(h);
        return (bits[(h >> 12) & mask] & m) == m;
    }
}

// Même table pour des clés faites d'un entier et d'une chaîne : la case garde le hachage, l'entier, la position et
// la longueur de la chaîne, et un compte. Hachage nul : case vide.
struct SCell {
    ulong hash;
    long ikey;
    ulong ref_;
    uint len, count;
}

struct SMap {
    SCell* cells;
    ulong mask, n;
    Arena* arena;
    const(ubyte)* bytes;

    void setup(Arena* a, ulong cap, const(ubyte)* b) {
        arena = a;
        mask = cap - 1;
        n = 0;
        bytes = b;
        cells = a.make!SCell(cap);
        memset(cells, 0, cap * SCell.sizeof);
    }

    void grow() {
        SMap old = this;
        setup(old.arena, 2 * (old.mask + 1), old.bytes);
        foreach (j; 0 .. old.mask + 1)
            if (old.cells[j].hash) {
                ulong i = old.cells[j].hash & mask;
                while (cells[i].hash)
                    i = (i + 1) & mask;
                cells[i] = old.cells[j];
            }
        n = old.n;
    }

    pragma(inline, true) void add(ulong hash, long ikey, ulong ref_, uint len) {
        if ((n + 1) * 2 > mask + 1)
            grow();
        for (ulong i = hash & mask;; i = (i + 1) & mask) {
            SCell* c = &cells[i];
            if (c.hash == hash && c.ikey == ikey && c.len == len && !memcmp(bytes + c.ref_, bytes + ref_, len)) {
                c.count++;
                return;
            }
            if (!c.hash) {
                *c = SCell(hash, ikey, ref_, len, 1);
                n++;
                return;
            }
        }
    }
}

// ------------------------------------------------------------------------------------------------ partitions
// En-tête d'un morceau de tampon de partition : 64 octets, suivis de CHUNK octets de tuples. Les tampons eux-mêmes
// (Parts) dépendent du niveau.
struct PChunk {
    PChunk* next;
    uint used, pad;
    ubyte[48] fill;
}

ulong partsCount(const(Parts)* p, int nt, uint k) {
    ulong n = 0;
    foreach (t; 0 .. nt)
        for (const(PChunk)* c = p[t].head[k]; c; c = c.next)
            n += c.used / p[t].tsize;
    return n;
}

// Parcours des tuples (de type T) de la partition k dans les tampons de tous les fils : fn reçoit le tuple et la fin
// de son morceau, que le niveau spécialisé lit pour précharger les tuples à venir.
pragma(inline, true) void partsEach(T, alias fn)(const(Parts)* parts, int nt, uint k) {
    foreach (t; 0 .. nt)
        for (const(PChunk)* c = parts[t].head[k]; c; c = c.next) {
            auto p = cast(const(T)*)(c + 1);
            auto e = cast(const(T)*)(cast(const(ubyte)*)(c + 1) + c.used);
            for (; p < e; p++)
                fn(p, e);
        }
}

// ------------------------------------------------------------------------------------------------ état des fils
struct Scratch {
    int[VEC + 16] a, b, c, d, e, f, g, sel, sel2, sel3, pos, tmp;
    long[VEC + 16] x, y;
    ulong[VEC + 16] h;
    int[BLOCK + 64] len, rows;
}

struct Agg1 {  // un groupe de T1
    long qty, base, disc_price, charge, disc, count;
    long[2] pad;
}

__gshared int NT;
__gshared Arena[MAXT] arena;
__gshared Scratch*[MAXT] scratch;
__gshared Parts[MAXT] parts, parts2;

// Liste d'entiers de 64 bits dans une arène.
struct List {
    long* v;
    ulong n, cap;
    Arena* a;

    void setup(Arena* arena_) {
        v = null;
        n = cap = 0;
        a = arena_;
    }

    pragma(inline, true) void push(long x) {
        if (n == cap) {
            const ulong ncap = cap ? 2 * cap : 1024;
            long* nv = a.make!long(ncap);
            if (n)
                memcpy(nv, v, n * 8);
            v = nv;
            cap = ncap;
        }
        v[n++] = x;
    }
}

// ------------------------------------------------------------------------------------------------ résultat
__gshared char* res;
__gshared size_t resLen, resCap;

void outBytes(const(void)* p, size_t n) {
    if (resLen + n > resCap) {
        resCap = 2 * (resLen + n) + 4096;
        res = cast(char*)realloc(res, resCap);
    }
    memcpy(res + resLen, p, n);
    resLen += n;
}

void outf(Args...)(const(char)* fmt, Args args) {
    char[512] buf;
    const int n = snprintf(buf.ptr, buf.length, fmt, args);
    outBytes(buf.ptr, cast(size_t)n);
}

ulong fnv1a(const(char)* p, size_t n) {
    ulong h = 0xCBF29CE484222325;
    foreach (i; 0 .. n) {
        h ^= cast(ubyte)p[i];
        h *= 0x100000001B3;
    }
    return h;
}

// ------------------------------------------------------------------------------------------------ dates
int daysFromCivil(int y, int m, int d) {  // jours depuis le 1er janvier 1970
    y -= m <= 2;
    const int era = (y >= 0 ? y : y - 399) / 400;
    const uint yoe = cast(uint)(y - era * 400);
    const uint doy = (153u * cast(uint)(m + (m > 2 ? -3 : 9)) + 2) / 5 + cast(uint)d - 1;
    const uint doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    return era * 146097 + cast(int)doe - 719468;
}

__gshared int[200] yearStart;  // premier jour de chaque année à partir de 1970

pragma(inline, true) int yearOf(int days) {
    int y = days / 366;
    while (yearStart[y + 1] <= days)
        y++;
    return 1970 + y;
}

// ------------------------------------------------------------------------------------------------ sous-chaînes
// Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
// d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
// l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans
// une ligne, et une ligne compte une fois.
enum ulong ONES = 0x0101010101010101;
enum ulong HIGHS = 0x8080808080808080;

pragma(inline, true) ulong zeroBytes(ulong x) {  // bit de poids fort de chaque octet nul de x, exactement
    return ~(((x & ~HIGHS) + ~HIGHS) | x) & HIGHS;
}

uint searchBlock(const(ubyte)* buf, ulong nbytes, const(int)* len, const(ubyte)* needle, uint m, int* rows) {
    uint r = 0, k = 0;
    ulong row_end = nbytes ? cast(ulong)len[0] : 0;
    const ulong first = ONES * needle[0], last = ONES * needle[m - 1];
    const ulong stop = nbytes >= m ? nbytes - m + 1 : 0;  // positions de départ possibles : [0, stop)
    for (ulong i = 0; i < stop;) {
        ulong cand = 0, step = 8;
        int shift = 3;  // un bit candidat par octet du mot : rang du bit / 8
        static if (SEARCH_STEP > 0) {
            // plusieurs positions d'un coup, un bit candidat par position ; la boucle ne s'arrête qu'à une candidate
            while (i + SEARCH_STEP + m - 1 <= nbytes) {
                cand = searchCandidates(buf + i, m, needle[0], needle[m - 1]);
                if (cand)
                    break;
                i += SEARCH_STEP;
            }
        }
        if (cand) {
            step = SEARCH_STEP;
            shift = 0;
        } else {
            // boucle serrée sur les mots sans candidate
            while (i + 8 <= stop) {
                cand = zeroBytes((load64(buf + i) ^ first) | (load64(buf + i + m - 1) ^ last));
                if (cand)
                    break;
                i += 8;
            }
            if (!cand)  // fin du bloc : moins de 8 positions, octet par octet
                for (ulong j = i; j < stop; j++)
                    if (buf[j] == needle[0] && buf[j + m - 1] == needle[m - 1])
                        cand |= 0x80UL << (8 * (j - i));
        }
        ulong next = i + step;
        for (; cand; cand &= cand - 1) {
            const ulong at = i + (cast(ulong)bsf(cand) >> shift);
            if (memcmp(buf + at + 1, needle + 1, m - 2))
                continue;
            while (row_end <= at)
                row_end += cast(ulong)len[++r];
            if (at + m <= row_end) {  // la suite de la ligne est sautée
                rows[k++] = cast(int)r;
                next = row_end;
                break;
            }
        }
        i = next;
    }
    return k;
}

// Longueurs d'un bloc de chaînes (dans len) ; rend le nombre de ses octets.
ulong blockLengths(ref const Col c, ulong b, int* len) {
    const uint n = c.dir[b].count;
    unpack(c, b, 0, n, len);
    ulong total = 0;
    foreach (i; 0 .. n)
        total += cast(ulong)len[i];
    return total;
}

// ------------------------------------------------------------------------------------------------ dix premiers
struct Top {
    uint count, len;
    long ikey;
    ulong ref_;
}

__gshared const(ubyte)* topBytes;

bool topBefore(ref const Top a, ref const Top b) {  // ordre : compte décroissant, entier croissant, chaîne croissante
    if (a.count != b.count)
        return a.count > b.count;
    if (a.ikey != b.ikey)
        return a.ikey < b.ikey;
    const uint n = a.len < b.len ? a.len : b.len;
    const int c = memcmp(topBytes + a.ref_, topBytes + b.ref_, n);
    return c ? c < 0 : a.len < b.len;
}

struct Top10 {
    Top[10] t;
    int n;

    void add(Top x) {
        if (n == 10 && !topBefore(x, t[9]))
            return;
        int i = n < 10 ? n++ : 9;
        for (; i > 0 && topBefore(x, t[i - 1]); i--)
            t[i] = t[i - 1];
        t[i] = x;
    }
}

// ================================================================================================ T1 (TPC-H Q1)
struct T1 {
    Col ship, rf, ls, qty, ext, disc, tax;
    Counter ctr;
    int cut;
    Agg1[6][MAXT] agg;
}

__gshared T1 t1;

void t1Task(int tid) {
    Scratch* s = scratch[tid];
    Agg1[6] agg;
    for (long b; (b = t1.ctr.take()) >= 0;) {
        const(Entry)* e = &t1.ship.dir[b];
        if (e.min > t1.cut)
            continue;  // bloc exclu par sa carte de zones
        const bool all = e.max <= t1.cut;  // bloc retenu en entier : le filtre n'est pas évalué
        for (uint st = 0; st < e.count; st += VEC) {
            const uint n = e.count - st < VEC ? e.count - st : VEC;
            unpack(t1.rf, b, st, n, s.a.ptr);
            unpack(t1.ls, b, st, n, s.b.ptr);
            unpack(t1.qty, b, st, n, s.c.ptr);
            unpack(t1.ext, b, st, n, s.d.ptr);
            unpack(t1.disc, b, st, n, s.e.ptr);
            unpack(t1.tax, b, st, n, s.f.ptr);
            foreach (i; 0 .. n)
                s.x[i] = cast(long)s.d[i] * (100 - s.e[i]);
            foreach (i; 0 .. n)
                s.y[i] = s.x[i] * (100 + s.f[i]);
            foreach (i; 0 .. n)
                s.g[i] = s.a[i] * 2 + s.b[i];
            const(int)* ship = null;
            if (!all) {
                unpack(t1.ship, b, st, n, s.pos.ptr);
                ship = s.pos.ptr;
            }
            t1Aggregate(agg.ptr, s.g.ptr, s.c.ptr, s.d.ptr, s.e.ptr, s.x.ptr, s.y.ptr, ship, t1.cut, n, s.sel.ptr);
        }
    }
    t1.agg[tid] = agg;
}

void t1Open() {
    t1.ship = colOpen("lineitem", "l_shipdate");
    t1.rf = colOpen("lineitem", "l_returnflag");
    t1.ls = colOpen("lineitem", "l_linestatus");
    t1.qty = colOpen("lineitem", "l_quantity");
    t1.ext = colOpen("lineitem", "l_extendedprice");
    t1.disc = colOpen("lineitem", "l_discount");
    t1.tax = colOpen("lineitem", "l_tax");
    t1.cut = daysFromCivil(1998, 9, 2);
}

void t1Run() {
    t1.ctr.set(t1.ship.nblocks);
    run(&t1Task);
    foreach (g; 0 .. 6) {
        Agg1 a;
        foreach (t; 0 .. NT) {
            const(Agg1)* x = &t1.agg[t][g];
            a.qty += x.qty;
            a.base += x.base;
            a.disc_price += x.disc_price;
            a.charge += x.charge;
            a.disc += x.disc;
            a.count += x.count;
        }
        if (!a.count)
            continue;
        uint n1, n2;
        const(ubyte)* rf = t1.rf.dictEntry(cast(uint)g / 2, n1), ls = t1.ls.dictEntry(cast(uint)g % 2, n2);
        outBytes(rf, n1);
        outf("|");
        outBytes(ls, n2);
        outf("|%lld|%lld|%lld|%lld|%lld|%lld\n", a.qty, a.base, a.disc_price, a.charge, a.disc, a.count);
    }
}

// ================================================================================================ T6 (TPC-H Q6)
struct T6 {
    Col ship, disc, qty, ext;
    Counter ctr;
    int lo, hi;
    long[8][MAXT] sum;
}

__gshared T6 t6;

void t6Task(int tid) {
    Scratch* s = scratch[tid];
    long sum = 0;
    for (long b; (b = t6.ctr.take()) >= 0;) {
        const(Entry)* e = &t6.ship.dir[b];
        if (e.max < t6.lo || e.min >= t6.hi)
            continue;
        for (uint st = 0; st < e.count; st += VEC) {
            const uint n = e.count - st < VEC ? e.count - st : VEC;
            unpack(t6.ship, b, st, n, s.a.ptr);
            const uint k = selBetween(s.a.ptr, n, t6.lo, t6.hi - 1, st, s.pos.ptr);
            if (!k)
                continue;
            unpackSel(t6.disc, b, s.pos.ptr, k, s.b.ptr, s.tmp.ptr);
            const uint k2 = keepBetween(s.b.ptr, s.pos.ptr, s.b.ptr, k, 5, 7, s.sel.ptr, s.c.ptr);
            if (!k2)
                continue;
            unpackSel(t6.qty, b, s.sel.ptr, k2, s.d.ptr, s.tmp.ptr);
            const uint k3 = keepBetween(s.d.ptr, s.sel.ptr, s.c.ptr, k2, int.min, 2399, s.sel2.ptr, s.e.ptr);
            if (!k3)
                continue;
            unpackSel(t6.ext, b, s.sel2.ptr, k3, s.f.ptr, s.tmp.ptr);
            foreach (i; 0 .. k3)
                sum += cast(long)s.f[i] * s.e[i];
        }
    }
    t6.sum[tid][0] = sum;
}

void t6Open() {
    t6.ship = colOpen("lineitem", "l_shipdate");
    t6.disc = colOpen("lineitem", "l_discount");
    t6.qty = colOpen("lineitem", "l_quantity");
    t6.ext = colOpen("lineitem", "l_extendedprice");
    t6.lo = daysFromCivil(1994, 1, 1);
    t6.hi = daysFromCivil(1995, 1, 1);
}

void t6Run() {
    t6.ctr.set(t6.ship.nblocks);
    run(&t6Task);
    long sum = 0;
    foreach (t; 0 .. NT)
        sum += t6.sum[t][0];
    outf("%lld\n", sum);
}

// ================================================================================================ T9 (TPC-H Q9)
// 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
// 2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
// 4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
// 5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
//    commandes ; agrégat par nation et année.
struct T9Tuple {
    int okey, nation;
    long amount;
}

struct T9Order {
    int okey, date;
}

struct T9 {
    Col p_partkey, p_name, ps_partkey, ps_suppkey, ps_cost, s_suppkey, s_nationkey, n_nationkey, n_name, l_partkey,
        l_suppkey, l_orderkey, l_qty, l_ext, l_disc, o_orderkey, o_orderdate;
    Counter ctr;
    List[MAXT] l1, l2;  // listes des fils
    Map part, ps, supp;
    Map[MAXT] agg;
    Bloom fpart;
}

__gshared T9 t9;

void t9PartTask(int tid) {
    Scratch* s = scratch[tid];
    t9.l1[tid].setup(&arena[tid]);
    for (long b; (b = t9.ctr.take()) >= 0;) {
        const ulong nbytes = blockLengths(t9.p_name, b, s.len.ptr);
        const uint k = searchBlock(t9.p_name.aux + t9.p_name.dir[b].aux_off, nbytes, s.len.ptr,
                cast(const(ubyte)*)"green".ptr, 5, s.rows.ptr);
        for (uint i = 0; i < k; i += VEC) {
            const uint n = k - i < VEC ? k - i : VEC;
            unpackSel(t9.p_partkey, b, s.rows.ptr + i, n, s.a.ptr, s.tmp.ptr);
            foreach (j; 0 .. n)
                t9.l1[tid].push(s.a[j]);
        }
    }
}

// Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans la table, derrière son filtre.
pragma(inline, true) uint semi(ref const Bloom f, ref const Map m, const(int)* key, uint n, uint st, int* pos,
        int* outp) {
    uint k = 0;
    foreach (i; 0 .. n) {
        const ulong h = hash64(cast(ulong)key[i]);
        if (f.test(h) && m.findH(key[i], h)) {
            pos[k] = cast(int)(st + i);
            outp[k++] = key[i];
        }
    }
    return k;
}

void t9PsTask(int tid) {
    Scratch* s = scratch[tid];
    t9.l1[tid].setup(&arena[tid]);
    t9.l2[tid].setup(&arena[tid]);
    for (long b; (b = t9.ctr.take()) >= 0;) {
        const uint count = t9.ps_partkey.dir[b].count;
        for (uint st = 0; st < count; st += VEC) {
            const uint n = count - st < VEC ? count - st : VEC;
            unpack(t9.ps_partkey, b, st, n, s.a.ptr);
            const uint k = semi(t9.fpart, t9.part, s.a.ptr, n, st, s.pos.ptr, s.b.ptr);
            if (!k)
                continue;
            unpackSel(t9.ps_suppkey, b, s.pos.ptr, k, s.c.ptr, s.tmp.ptr);
            unpackSel(t9.ps_cost, b, s.pos.ptr, k, s.d.ptr, s.tmp.ptr);
            foreach (i; 0 .. k) {
                t9.l1[tid].push(cast(long)s.b[i] << 32 | s.c[i]);
                t9.l2[tid].push(s.d[i]);
            }
        }
    }
}

void t9LineTask(int tid) {
    Scratch* s = scratch[tid];
    Parts* p = &parts[tid];
    p.setup(&arena[tid], T9Tuple.sizeof);
    for (long b; (b = t9.ctr.take()) >= 0;) {
        const uint count = t9.l_partkey.dir[b].count;
        for (uint st = 0; st < count; st += VEC) {
            const uint n = count - st < VEC ? count - st : VEC;
            unpack(t9.l_partkey, b, st, n, s.a.ptr);
            const uint k = semi(t9.fpart, t9.part, s.a.ptr, n, st, s.pos.ptr, s.b.ptr);
            if (!k)
                continue;
            unpackSel(t9.l_suppkey, b, s.pos.ptr, k, s.c.ptr, s.tmp.ptr);
            unpackSel(t9.l_orderkey, b, s.pos.ptr, k, s.d.ptr, s.tmp.ptr);
            unpackSel(t9.l_qty, b, s.pos.ptr, k, s.e.ptr, s.tmp.ptr);
            unpackSel(t9.l_ext, b, s.pos.ptr, k, s.f.ptr, s.tmp.ptr);
            unpackSel(t9.l_disc, b, s.pos.ptr, k, s.g.ptr, s.tmp.ptr);
            static if (SPECIAL)
                foreach (i; 0 .. k) {  // les cases des deux tables sont préchargées pour tout le vecteur
                    prefetch(&t9.ps.cells[hash64(cast(ulong)(cast(long)s.b[i] << 32 | s.c[i])) & t9.ps.mask]);
                    prefetch(&t9.supp.cells[hash64(cast(ulong)s.c[i]) & t9.supp.mask]);
                }
            foreach (i; 0 .. k) {
                const long cost = t9.ps.find(cast(long)s.b[i] << 32 | s.c[i]).val;
                const long nation = t9.supp.find(s.c[i]).val;
                auto t = cast(T9Tuple*)p.push(partOf(hash64(cast(ulong)s.d[i])));
                t.okey = s.d[i];
                t.nation = cast(int)nation;
                t.amount = cast(long)s.f[i] * (100 - s.g[i]) - cost * s.e[i];
            }
        }
    }
    p.close();
}

void t9OrdersTask(int tid) {
    Scratch* s = scratch[tid];
    Parts* p = &parts2[tid];
    p.setup(&arena[tid], T9Order.sizeof);
    for (long b; (b = t9.ctr.take()) >= 0;) {
        const uint count = t9.o_orderkey.dir[b].count;
        for (uint st = 0; st < count; st += VEC) {
            const uint n = count - st < VEC ? count - st : VEC;
            unpack(t9.o_orderkey, b, st, n, s.a.ptr);
            unpack(t9.o_orderdate, b, st, n, s.b.ptr);
            foreach (i; 0 .. n)
                s.h[i] = hash64(cast(ulong)s.a[i]);
            foreach (i; 0 .. n) {
                auto t = cast(T9Order*)p.push(partOf(s.h[i]));
                t.okey = s.a[i];
                t.date = s.b[i];
            }
        }
    }
    p.close();
}

void t9JoinTask(int tid) {
    Map* agg = &t9.agg[tid];
    agg.setup(&arena[tid], 1024);
    for (long k; (k = t9.ctr.take()) >= 0;) {
        const ulong n = partsCount(parts.ptr, NT, cast(uint)k);
        if (!n)
            continue;
        T9Tuple* tu = arena[tid].make!T9Tuple(n);
        int* next = arena[tid].make!int(n);
        Map m;  // commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande
        m.setup(&arena[tid], pow2For(n));
        ulong i = 0;
        partsEach!(T9Tuple, (const(T9Tuple)* t, const(T9Tuple)* e) {
            bool fresh;
            Cell* c = m.upsert(t.okey, fresh);
            tu[i] = *t;
            next[i] = fresh ? -1 : cast(int)c.val;
            c.val = cast(long)i++;
        })(parts.ptr, NT, cast(uint)k);
        partsEach!(T9Order, (const(T9Order)* o, const(T9Order)* e) {
            static if (SPECIAL)
                if (o + AHEAD < e)
                    prefetch(&m.cells[hash64(cast(ulong)o[AHEAD].okey) & m.mask]);
            const(Cell)* c = m.find(o.okey);
            if (!c)
                return;
            const long year = yearOf(o.date);
            for (int j = cast(int)c.val; j >= 0; j = next[j])
                agg.upsert(cast(long)tu[j].nation << 16 | year).val += tu[j].amount;
        })(parts2.ptr, NT, cast(uint)k);
    }
}

void t9Open() {
    t9.p_partkey = colOpen("part", "p_partkey");
    t9.p_name = colOpen("part", "p_name");
    t9.ps_partkey = colOpen("partsupp", "ps_partkey");
    t9.ps_suppkey = colOpen("partsupp", "ps_suppkey");
    t9.ps_cost = colOpen("partsupp", "ps_supplycost");
    t9.s_suppkey = colOpen("supplier", "s_suppkey");
    t9.s_nationkey = colOpen("supplier", "s_nationkey");
    t9.n_nationkey = colOpen("nation", "n_nationkey");
    t9.n_name = colOpen("nation", "n_name");
    t9.l_partkey = colOpen("lineitem", "l_partkey");
    t9.l_suppkey = colOpen("lineitem", "l_suppkey");
    t9.l_orderkey = colOpen("lineitem", "l_orderkey");
    t9.l_qty = colOpen("lineitem", "l_quantity");
    t9.l_ext = colOpen("lineitem", "l_extendedprice");
    t9.l_disc = colOpen("lineitem", "l_discount");
    t9.o_orderkey = colOpen("orders", "o_orderkey");
    t9.o_orderdate = colOpen("orders", "o_orderdate");
}

struct T9Row {
    const(ubyte)* name;
    uint len;
    long year, sum;
}

bool t9Before(ref const T9Row a, ref const T9Row b) {  // nom de la nation, puis année décroissante
    const uint n = a.len < b.len ? a.len : b.len;
    const int c = memcmp(a.name, b.name, n);
    if (c)
        return c < 0;
    if (a.len != b.len)
        return a.len < b.len;
    return a.year > b.year;
}

void t9Run() {
    Arena* a0 = &arena[0];
    Scratch* s = scratch[0];
    t9.ctr.set(t9.p_name.nblocks);
    run(&t9PartTask);
    ulong n = 0;
    foreach (t; 0 .. NT)
        n += t9.l1[t].n;
    t9.part.setup(a0, pow2For(n));
    t9.fpart.setup(a0, n);
    foreach (t; 0 .. NT)
        foreach (i; 0 .. t9.l1[t].n) {
            t9.part.upsert(t9.l1[t].v[i]);
            t9.fpart.add(hash64(cast(ulong)t9.l1[t].v[i]));
        }
    t9.ctr.set(t9.ps_partkey.nblocks);
    run(&t9PsTask);
    n = 0;
    foreach (t; 0 .. NT)
        n += t9.l1[t].n;
    t9.ps.setup(a0, pow2For(n));
    foreach (t; 0 .. NT)
        foreach (i; 0 .. t9.l1[t].n)
            t9.ps.upsert(t9.l1[t].v[i]).val = t9.l2[t].v[i];
    t9.supp.setup(a0, pow2For(t9.s_suppkey.nrows));
    foreach (b; 0 .. t9.s_suppkey.nblocks) {
        const uint count = t9.s_suppkey.dir[b].count;
        for (uint st = 0; st < count; st += VEC) {
            const uint m = count - st < VEC ? count - st : VEC;
            unpack(t9.s_suppkey, b, st, m, s.a.ptr);
            unpack(t9.s_nationkey, b, st, m, s.b.ptr);
            foreach (i; 0 .. m)
                t9.supp.upsert(s.a[i]).val = s.b[i];
        }
    }
    t9.ctr.set(t9.l_partkey.nblocks);
    run(&t9LineTask);
    t9.ctr.set(t9.o_orderkey.nblocks);
    run(&t9OrdersTask);
    t9.ctr.set(NPART);
    run(&t9JoinTask);
    // fusion ; nation -> nom ; tri par nom puis année décroissante
    Map total;
    total.setup(a0, 1024);
    foreach (t; 0 .. NT)
        foreach (j; 0 .. t9.agg[t].mask + 1)
            if (t9.agg[t].cells[j].key != -1)
                total.upsert(t9.agg[t].cells[j].key).val += t9.agg[t].cells[j].val;
    Map nat;
    nat.setup(a0, 64);
    unpack(t9.n_nationkey, 0, 0, cast(uint)t9.n_nationkey.nrows, s.a.ptr);
    unpack(t9.n_name, 0, 0, cast(uint)t9.n_name.nrows, s.b.ptr);
    foreach (i; 0 .. cast(uint)t9.n_nationkey.nrows)
        nat.upsert(s.a[i]).val = s.b[i];
    T9Row* rows = a0.make!T9Row(total.count + 1);
    ulong nr = 0;
    foreach (j; 0 .. total.mask + 1)
        if (total.cells[j].key != -1) {
            T9Row* r = &rows[nr++];
            r.name = t9.n_name.dictEntry(cast(uint)nat.find(total.cells[j].key >> 16).val, r.len);
            r.year = total.cells[j].key & 0xFFFF;
            r.sum = total.cells[j].val;
        }
    sort!t9Before(rows[0 .. nr]);
    foreach (i; 0 .. nr) {
        outBytes(rows[i].name, rows[i].len);
        outf("|%lld|%lld\n", rows[i].year, rows[i].sum);
    }
}

// ================================================================================================ T18 (TPC-H Q18)
struct KQ {
    int key, qty;
}

struct T18Row {
    long okey, cust, date, price, sum;
    const(ubyte)* name;
    uint len;
}

struct T18 {
    Col l_orderkey, l_qty, o_orderkey, o_custkey, o_orderdate, o_totalprice, c_custkey, c_name;
    Counter ctr;
    List[MAXT] l1, l2, l3, l4;
    Map big, cust;
    Map[MAXT] sums;
    Bloom fbig, fcust;
}

__gshared T18 t18;

void t18ScatterTask(int tid) {  // lineitem réparti par commande
    Scratch* s = scratch[tid];
    Parts* p = &parts[tid];
    p.setup(&arena[tid], KQ.sizeof);
    for (long b; (b = t18.ctr.take()) >= 0;) {
        const uint count = t18.l_orderkey.dir[b].count;
        for (uint st = 0; st < count; st += VEC) {
            const uint n = count - st < VEC ? count - st : VEC;
            unpack(t18.l_orderkey, b, st, n, s.a.ptr);
            unpack(t18.l_qty, b, st, n, s.b.ptr);
            foreach (i; 0 .. n)
                s.h[i] = hash64(cast(ulong)s.a[i]);
            foreach (i; 0 .. n) {
                auto t = cast(KQ*)p.push(partOf(s.h[i]));
                t.key = s.a[i];
                t.qty = s.b[i];
            }
        }
    }
    p.close();
}

void t18AggTask(int tid) {  // une partition : somme par commande ; garde celles de plus de 300 unités
    t18.l1[tid].setup(&arena[tid]);
    for (long k; (k = t18.ctr.take()) >= 0;) {
        Map m;
        m.setup(&arena[tid], pow2Start(partsCount(parts.ptr, NT, cast(uint)k)));
        partsEach!(KQ, (const(KQ)* t, const(KQ)* e) {
            static if (SPECIAL)
                if (t + AHEAD < e)
                    prefetch(&m.cells[hash64(cast(ulong)t[AHEAD].key) & m.mask]);
            m.upsert(t.key).val += t.qty;
        })(parts.ptr, NT, cast(uint)k);
        foreach (j; 0 .. m.mask + 1)
            if (m.cells[j].key != -1 && m.cells[j].val > 30000)
                t18.l1[tid].push(m.cells[j].key);
    }
}

void t18OrdersTask(int tid) {  // commandes retenues : client, date, prix
    Scratch* s = scratch[tid];
    t18.l1[tid].setup(&arena[tid]);
    t18.l2[tid].setup(&arena[tid]);
    t18.l3[tid].setup(&arena[tid]);
    t18.l4[tid].setup(&arena[tid]);
    for (long b; (b = t18.ctr.take()) >= 0;) {
        const uint count = t18.o_orderkey.dir[b].count;
        for (uint st = 0; st < count; st += VEC) {
            const uint n = count - st < VEC ? count - st : VEC;
            unpack(t18.o_orderkey, b, st, n, s.a.ptr);
            const uint k = semi(t18.fbig, t18.big, s.a.ptr, n, st, s.pos.ptr, s.b.ptr);
            if (!k)
                continue;
            unpackSel(t18.o_custkey, b, s.pos.ptr, k, s.c.ptr, s.tmp.ptr);
            unpackSel(t18.o_orderdate, b, s.pos.ptr, k, s.d.ptr, s.tmp.ptr);
            unpackSel(t18.o_totalprice, b, s.pos.ptr, k, s.e.ptr, s.tmp.ptr);
            foreach (i; 0 .. k) {
                t18.l1[tid].push(s.b[i]);
                t18.l2[tid].push(s.c[i]);
                t18.l3[tid].push(s.d[i]);
                t18.l4[tid].push(s.e[i]);
            }
        }
    }
}

void t18CustTask(int tid) {  // clients de ces commandes : position et longueur de leur nom
    Scratch* s = scratch[tid];
    t18.l1[tid].setup(&arena[tid]);
    t18.l2[tid].setup(&arena[tid]);
    t18.l3[tid].setup(&arena[tid]);
    for (long b; (b = t18.ctr.take()) >= 0;) {
        const uint count = t18.c_custkey.dir[b].count;
        ulong pos = t18.c_name.dir[b].aux_off;
        for (uint st = 0; st < count; st += VEC) {
            const uint n = count - st < VEC ? count - st : VEC;
            unpack(t18.c_custkey, b, st, n, s.a.ptr);
            unpack(t18.c_name, b, st, n, s.b.ptr);
            foreach (i; 0 .. n) {
                const ulong h = hash64(cast(ulong)s.a[i]);
                if (t18.fcust.test(h) && t18.cust.findH(s.a[i], h)) {
                    t18.l1[tid].push(s.a[i]);
                    t18.l2[tid].push(cast(long)pos);
                    t18.l3[tid].push(s.b[i]);
                }
                pos += cast(ulong)s.b[i];
            }
        }
    }
}

void t18SumTask(int tid) {  // lineitem des commandes retenues : somme des quantités
    Scratch* s = scratch[tid];
    Map* m = &t18.sums[tid];
    m.setup(&arena[tid], 1024);
    for (long b; (b = t18.ctr.take()) >= 0;) {
        const uint count = t18.l_orderkey.dir[b].count;
        for (uint st = 0; st < count; st += VEC) {
            const uint n = count - st < VEC ? count - st : VEC;
            unpack(t18.l_orderkey, b, st, n, s.a.ptr);
            const uint k = semi(t18.fbig, t18.big, s.a.ptr, n, st, s.pos.ptr, s.b.ptr);
            if (!k)
                continue;
            unpackSel(t18.l_qty, b, s.pos.ptr, k, s.c.ptr, s.tmp.ptr);
            foreach (i; 0 .. k)
                m.upsert(s.b[i]).val += s.c[i];
        }
    }
}

void t18Open() {
    t18.l_orderkey = colOpen("lineitem", "l_orderkey");
    t18.l_qty = colOpen("lineitem", "l_quantity");
    t18.o_orderkey = colOpen("orders", "o_orderkey");
    t18.o_custkey = colOpen("orders", "o_custkey");
    t18.o_orderdate = colOpen("orders", "o_orderdate");
    t18.o_totalprice = colOpen("orders", "o_totalprice");
    t18.c_custkey = colOpen("customer", "c_custkey");
    t18.c_name = colOpen("customer", "c_name");
}

bool t18Before(ref const T18Row a, ref const T18Row b) {  // prix décroissant, date, commande
    if (a.price != b.price)
        return a.price > b.price;
    if (a.date != b.date)
        return a.date < b.date;
    return a.okey < b.okey;
}

void t18Run() {
    Arena* a0 = &arena[0];
    // 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
    t18.ctr.set(t18.l_orderkey.nblocks);
    run(&t18ScatterTask);
    t18.ctr.set(NPART);
    run(&t18AggTask);
    ulong n = 0;
    foreach (t; 0 .. NT)
        n += t18.l1[t].n;
    t18.big.setup(a0, pow2For(n));
    t18.fbig.setup(a0, n);
    foreach (t; 0 .. NT)
        foreach (i; 0 .. t18.l1[t].n) {
            t18.big.upsert(t18.l1[t].v[i]);
            t18.fbig.add(hash64(cast(ulong)t18.l1[t].v[i]));
        }
    // 4. leurs lignes dans orders
    t18.ctr.set(t18.o_orderkey.nblocks);
    run(&t18OrdersTask);
    T18Row* rows = a0.make!T18Row(n + 1);
    ulong nr = 0;
    t18.cust.setup(a0, pow2For(n));
    t18.fcust.setup(a0, n);
    foreach (t; 0 .. NT)
        foreach (i; 0 .. t18.l1[t].n) {
            rows[nr++] = T18Row(t18.l1[t].v[i], t18.l2[t].v[i], t18.l3[t].v[i], t18.l4[t].v[i], 0, null, 0);
            t18.cust.upsert(t18.l2[t].v[i]);
            t18.fcust.add(hash64(cast(ulong)t18.l2[t].v[i]));
        }
    // 5. leurs clients ; 6. leurs lignes dans lineitem
    t18.ctr.set(t18.c_custkey.nblocks);
    run(&t18CustTask);
    Map name;  // client -> rang dans les listes des fils
    name.setup(a0, pow2For(n));
    List pos, len;
    pos.setup(a0);
    len.setup(a0);
    foreach (t; 0 .. NT)
        foreach (i; 0 .. t18.l1[t].n) {
            name.upsert(t18.l1[t].v[i]).val = cast(long)pos.n;
            pos.push(t18.l2[t].v[i]);
            len.push(t18.l3[t].v[i]);
        }
    t18.ctr.set(t18.l_orderkey.nblocks);
    run(&t18SumTask);
    foreach (i; 0 .. nr) {
        foreach (t; 0 .. NT) {
            const(Cell)* c = t18.sums[t].find(rows[i].okey);
            if (c)
                rows[i].sum += c.val;
        }
        const long j = name.find(rows[i].cust).val;
        rows[i].name = t18.c_name.aux + pos.v[j];
        rows[i].len = cast(uint)len.v[j];
    }
    sort!t18Before(rows[0 .. nr]);
    for (ulong i = 0; i < nr && i < 100; i++) {
        outBytes(rows[i].name, rows[i].len);
        outf("|%lld|%lld|%lld|%lld|%lld\n", rows[i].cust, rows[i].okey, rows[i].date, rows[i].price, rows[i].sum);
    }
}

// ================================================================================================ TS (tri de orders)
// Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
// bits hauts, date sur les 16 bits bas), puis clé de commande.
enum TS_RANKS = 10_000;  // rangs par ligne du résultat

struct TSTuple {
    long key, okey;
}

struct TS {
    Col price, date, okey;
    Counter ctr;
    long pmax, total, nblocks;
    int shift;                     // partition : écart au prix maximal >> shift
    ulong[NPART] base;             // rang de départ de chaque partition
    long*[MAXT] sum, lkey, lokey;  // par fil et par bloc de rangs : somme, dernière ligne
}

__gshared TS ts;

void tsScatterTask(int tid) {  // tuples répartis par plages de prix
    Scratch* s = scratch[tid];
    Parts* p = &parts[tid];
    p.setup(&arena[tid], TSTuple.sizeof);
    for (long b; (b = ts.ctr.take()) >= 0;) {
        const uint count = ts.price.dir[b].count;
        for (uint st = 0; st < count; st += VEC) {
            const uint n = count - st < VEC ? count - st : VEC;
            unpack(ts.price, b, st, n, s.a.ptr);
            unpack(ts.date, b, st, n, s.b.ptr);
            unpack(ts.okey, b, st, n, s.c.ptr);
            foreach (i; 0 .. n)
                s.x[i] = ts.pmax - s.a[i];
            foreach (i; 0 .. n) {
                auto t = cast(TSTuple*)p.push(cast(uint)(s.x[i] >> ts.shift));
                t.key = s.x[i] << 16 | s.b[i];
                t.okey = s.c[i];
            }
        }
    }
    p.close();
}

pragma(inline, true) bool tsLess(ref const TSTuple a, ref const TSTuple b) {
    return a.key < b.key || (a.key == b.key && a.okey < b.okey);
}

/// Tri d'une partition (SPEC 4.8), paramétré par le type et par la comparaison, connue à la compilation.
void quickSort(T, alias less)(T* a, long n) {
    while (n > 24) {
        T* m = a + n / 2, l = a + n - 1;
        T x;
        if (less(*m, *a)) { x = *a; *a = *m; *m = x; }
        if (less(*l, *a)) { x = *a; *a = *l; *l = x; }
        if (less(*l, *m)) { x = *m; *m = *l; *l = x; }
        const T pivot = *m;
        long i = 0, j = n - 1;
        for (;;) {
            do i++; while (less(a[i], pivot));
            do j--; while (less(pivot, a[j]));
            if (i >= j)
                break;
            x = a[i]; a[i] = a[j]; a[j] = x;
        }
        const long left = j + 1;  // a[0 .. left] <= pivot <= a[left .. n]
        if (left < n - left) {
            quickSort!(T, less)(a, left);
            a += left;
            n -= left;
        } else {
            quickSort!(T, less)(a + left, n - left);
            n = left;
        }
    }
    foreach (i; 1 .. n) {
        const T x = a[i];
        long j = i;
        for (; j > 0 && less(x, a[j - 1]); j--)
            a[j] = a[j - 1];
        a[j] = x;
    }
}

void tsSortTask(int tid) {  // une partition : recopiée, triée, puis parcourue avec le rang de chaque ligne
    Arena* a = &arena[tid];
    long* sum = ts.sum[tid] = cast(long*)a.alloc(ts.nblocks * 8);
    long* lkey = ts.lkey[tid] = cast(long*)a.alloc(ts.nblocks * 8);
    long* lokey = ts.lokey[tid] = cast(long*)a.alloc(ts.nblocks * 8);
    foreach (b; 0 .. ts.nblocks) {
        sum[b] = 0;
        lokey[b] = -1;
    }
    for (long k; (k = ts.ctr.take()) >= 0;) {
        const ulong n = partsCount(parts.ptr, NT, cast(uint)k);
        if (!n)
            continue;
        auto tu = cast(TSTuple*)a.alloc(n * TSTuple.sizeof);
        ulong i = 0;
        partsEach!(TSTuple, (const(TSTuple)* t, const(TSTuple)* e) { tu[i++] = *t; })(parts.ptr, NT, cast(uint)k);
        quickSort!(TSTuple, tsLess)(tu, cast(long)n);
        long r = cast(long)ts.base[k];  // rang de la ligne qui précède la partition
        for (i = 0; i < n; i++) {
            r++;
            const long b = (r - 1) / TS_RANKS;
            sum[b] += r * (tu[i].okey % 1000);
            if (r % TS_RANKS == 0 || r == ts.total) {
                lkey[b] = tu[i].key;
                lokey[b] = tu[i].okey;
            }
        }
    }
}

void tsOpen() {
    ts.price = colOpen("orders", "o_totalprice");
    ts.date = colOpen("orders", "o_orderdate");
    ts.okey = colOpen("orders", "o_orderkey");
    long pmin = long.max;
    ts.pmax = long.min;
    foreach (b; 0 .. ts.price.nblocks) {  // bornes du prix : cartes de zones
        if (ts.price.dir[b].min < pmin)
            pmin = ts.price.dir[b].min;
        if (ts.price.dir[b].max > ts.pmax)
            ts.pmax = ts.price.dir[b].max;
    }
    ts.total = cast(long)ts.price.nrows;
    ts.nblocks = (ts.total + TS_RANKS - 1) / TS_RANKS;
    for (ts.shift = 0; (ts.pmax - pmin) >> ts.shift >= NPART; ts.shift++) {
    }
}

void tsRun() {
    ts.ctr.set(ts.price.nblocks);
    run(&tsScatterTask);
    ulong rank = 0;
    foreach (uint k; 0 .. NPART) {
        ts.base[k] = rank;
        rank += partsCount(parts.ptr, NT, k);
    }
    ts.ctr.set(NPART);
    run(&tsSortTask);
    foreach (b; 0 .. ts.nblocks) {
        long sum = 0, key = 0, okey = -1;
        foreach (t; 0 .. NT) {
            sum += ts.sum[t][b];
            if (ts.lokey[t][b] >= 0) {
                key = ts.lkey[t][b];
                okey = ts.lokey[t][b];
            }
        }
        const long last = (b + 1) * TS_RANKS < ts.total ? (b + 1) * TS_RANKS : ts.total;
        outf("%lld|%lld|%lld|%lld|%lld\n", last, okey, ts.pmax - (key >> 16), key & 0xFFFF, sum);
    }
}

// ================================================================================================ C4
struct C4 {
    Col uid;
    Counter ctr;
    ulong[8][MAXT] count;
    int[16][MAXT] minus1;
}

__gshared C4 c4;

void c4ScatterTask(int tid) {
    Scratch* s = scratch[tid];
    Parts* p = &parts[tid];
    p.setup(&arena[tid], 8);
    for (long b; (b = c4.ctr.take()) >= 0;) {
        const uint count = c4.uid.dir[b].count;
        auto v = cast(const(long)*)c4.uid.blockWords(b);  // 64 bits : valeurs telles quelles
        for (uint st = 0; st < count; st += VEC) {
            const uint n = count - st < VEC ? count - st : VEC;
            foreach (i; 0 .. n)
                s.h[i] = hash64(cast(ulong)v[st + i]);
            foreach (i; 0 .. n)
                *cast(long*)p.push(partOf(s.h[i])) = v[st + i];
        }
    }
    p.close();
}

void c4CountTask(int tid) {
    ulong count = 0;
    int minus1 = 0;
    for (long k; (k = c4.ctr.take()) >= 0;) {
        Map m;
        m.setup(&arena[tid], pow2Start(partsCount(parts.ptr, NT, cast(uint)k)));
        partsEach!(long, (const(long)* t, const(long)* e) {
            static if (SPECIAL)
                if (t + AHEAD < e)
                    prefetch(&m.cells[hash64(cast(ulong)t[AHEAD]) & m.mask]);
            if (*t == -1)
                minus1 = 1;  // la valeur qui marque les cases vides est comptée à part
            else
                m.upsert(*t);
        })(parts.ptr, NT, cast(uint)k);
        count += m.count;
    }
    c4.count[tid][0] = count;
    c4.minus1[tid][0] = minus1;
}

void c4Open() {
    c4.uid = colOpen("hits", "UserID");
}

void c4Run() {
    c4.ctr.set(c4.uid.nblocks);
    run(&c4ScatterTask);
    c4.ctr.set(NPART);
    run(&c4CountTask);
    ulong count = 0;
    int minus1 = 0;
    foreach (t; 0 .. NT) {
        count += c4.count[t][0];
        minus1 |= c4.minus1[t][0];
    }
    outf("%llu\n", count + cast(ulong)minus1);
}

// ================================================================================================ agrégations par chaîne
// C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
// fil garde ses dix premiers groupes.
struct STuple {
    ulong hash;
    long ikey;
    ulong ref_;
    uint len, pad;
}

struct CS {
    Col str, uid, counter, date, dch, refresh;
    Counter ctr;
    int mode;  // 12, 16, 33, 36
    int lo, hi;
    Top10[MAXT] top;
}

__gshared CS cs;

void csScatterTask(int tid) {
    Scratch* s = scratch[tid];
    Parts* p = &parts[tid];
    p.setup(&arena[tid], STuple.sizeof);
    const(ubyte)* bytes = cs.str.aux;
    for (long b; (b = cs.ctr.take()) >= 0;) {
        const uint count = cs.str.dir[b].count;
        if (cs.mode == 36) {  // cartes de zones : compteur et date
            const(Entry)* ec = &cs.counter.dir[b], ed = &cs.date.dir[b];
            if (ec.min > 62 || ec.max < 62 || ed.max < cs.lo || ed.min > cs.hi)
                continue;
        }
        const(long)* uid = cs.mode == 16 ? cast(const(long)*)cs.uid.blockWords(b) : null;
        ulong pos = cs.str.dir[b].aux_off;
        for (uint st = 0; st < count; st += VEC) {
            const uint n = count - st < VEC ? count - st : VEC;
            unpack(cs.str, b, st, n, s.a.ptr);  // longueurs
            foreach (i; 0 .. n) {
                s.x[i] = cast(long)pos;
                pos += cast(ulong)s.a[i];
            }
            uint k = 0;
            if (cs.mode == 36) {
                unpack(cs.counter, b, st, n, s.b.ptr);
                k = selBetween(s.b.ptr, n, 62, 62, st, s.pos.ptr);
                if (!k)
                    continue;
                unpackSel(cs.date, b, s.pos.ptr, k, s.c.ptr, s.tmp.ptr);
                unpackSel(cs.dch, b, s.pos.ptr, k, s.d.ptr, s.tmp.ptr);
                unpackSel(cs.refresh, b, s.pos.ptr, k, s.e.ptr, s.tmp.ptr);
                uint k2 = 0;
                foreach (i; 0 .. k) {
                    const uint j = cast(uint)s.pos[i] - st;
                    s.sel[k2] = cast(int)j;
                    k2 += (s.c[i] >= cs.lo) & (s.c[i] <= cs.hi) & (s.d[i] == 0) & (s.e[i] == 0) & (s.a[j] > 0);
                }
                k = k2;
            } else if (cs.mode == 12) {
                k = selBetween(s.a.ptr, n, 1, int.max, 0, s.sel.ptr);
            } else {
                foreach (i; 0 .. n)
                    s.sel[i] = cast(int)i;
                k = n;
            }
            foreach (j; 0 .. k) {
                const uint i = cast(uint)s.sel[j];
                s.h[j] = hashBytes(bytes + s.x[i], cast(uint)s.a[i]);
            }
            if (uid)
                foreach (j; 0 .. k) {
                    const ulong h = hash64(s.h[j] ^ (cast(ulong)uid[st + cast(uint)s.sel[j]] * K2));
                    s.h[j] = h ? h : 1;
                }
            foreach (j; 0 .. k) {
                const uint i = cast(uint)s.sel[j];
                auto t = cast(STuple*)p.push(partOf(s.h[j]));
                t.hash = s.h[j];
                t.ikey = uid ? uid[st + i] : 0;
                t.ref_ = cast(ulong)s.x[i];
                t.len = cast(uint)s.a[i];
            }
        }
    }
    p.close();
}

void csAggTask(int tid) {
    Top10* top = &cs.top[tid];
    top.n = 0;
    for (long k; (k = cs.ctr.take()) >= 0;) {
        SMap m;
        m.setup(&arena[tid], pow2Start(partsCount(parts.ptr, NT, cast(uint)k)), cs.str.aux);
        partsEach!(STuple, (const(STuple)* t, const(STuple)* e) {
            static if (SPECIAL)
                if (t + AHEAD < e) {  // à AHEAD tuples : la case et les octets du tuple ; à mi-distance : les octets de la case
                    prefetch(&m.cells[t[AHEAD].hash & m.mask]);
                    prefetch(m.bytes + t[AHEAD].ref_);
                    const(SCell)* c = &m.cells[t[AHEAD / 2].hash & m.mask];
                    if (c.hash == t[AHEAD / 2].hash)
                        prefetch(m.bytes + c.ref_);
                }
            m.add(t.hash, t.ikey, t.ref_, t.len);
        })(parts.ptr, NT, cast(uint)k);
        foreach (j; 0 .. m.mask + 1)
            if (m.cells[j].hash)
                top.add(Top(m.cells[j].count, m.cells[j].len, m.cells[j].ikey, m.cells[j].ref_));
    }
}

void csOpen(int mode) {
    cs.mode = mode;
    cs.str = colOpen("hits", mode == 12 || mode == 16 ? "SearchPhrase" : "URL");
    if (mode == 16)
        cs.uid = colOpen("hits", "UserID");
    if (mode == 36) {
        cs.counter = colOpen("hits", "CounterID");
        cs.date = colOpen("hits", "EventDate");
        cs.dch = colOpen("hits", "DontCountHits");
        cs.refresh = colOpen("hits", "IsRefresh");
        cs.lo = daysFromCivil(2013, 7, 1);
        cs.hi = daysFromCivil(2013, 7, 31);
    }
}

void csRun() {
    cs.ctr.set(cs.str.nblocks);
    run(&csScatterTask);
    topBytes = cs.str.aux;
    cs.ctr.set(NPART);
    run(&csAggTask);
    Top10 all;
    foreach (t; 0 .. NT)
        foreach (i; 0 .. cs.top[t].n)
            all.add(cs.top[t].t[i]);
    foreach (i; 0 .. all.n) {
        if (cs.mode == 16)
            outf("%lld|", all.t[i].ikey);
        outBytes(cs.str.aux + all.t[i].ref_, all.t[i].len);
        outf("|%u\n", all.t[i].count);
    }
}

// ================================================================================================ C20
struct C20 {
    Col url;
    Counter ctr;
    ulong[8][MAXT] count;
}

__gshared C20 c20;

void c20Task(int tid) {
    Scratch* s = scratch[tid];
    ulong count = 0;
    for (long b; (b = c20.ctr.take()) >= 0;) {
        const ulong nbytes = blockLengths(c20.url, b, s.len.ptr);
        count += searchBlock(c20.url.aux + c20.url.dir[b].aux_off, nbytes, s.len.ptr, cast(const(ubyte)*)"google".ptr,
                6, s.rows.ptr);
    }
    c20.count[tid][0] = count;
}

void c20Open() {
    c20.url = colOpen("hits", "URL");
}

void c20Run() {
    c20.ctr.set(c20.url.nblocks);
    run(&c20Task);
    ulong count = 0;
    foreach (t; 0 .. NT)
        count += c20.count[t][0];
    outf("%llu\n", count);
}

// ================================================================================================ VK
// Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
// de la base. Morceaux de VEC vecteurs de base, par tranches : leurs normes, puis la tranche, transposée une fois
// (SPEC, 4.9), et les distances de chaque requête à ses vecteurs : norme de la requête + norme du vecteur - 2 x
// produit. Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par (distance, identifiant). Les
// normes passent par Dots, du niveau : produits annoncés (prepare), puis demandés un à un (at).
enum VK_K = 10;

struct Near {
    float d;
    int id;
}

struct VK {
    Col base, query;
    const(float)* bv, qv;
    uint nq;
    float* qn;
    Near* best;
    Counter ctr;
}

__gshared VK vk;

pragma(inline, true) bool nearBefore(float d, int id, ref const Near x) {
    return d < x.d || (d == x.d && id < x.id);
}

pragma(inline, true) void nearInsert(Near* b, float d, int id) {
    int j = VK_K - 1;
    for (; j > 0 && nearBefore(d, id, b[j - 1]); j--)
        b[j] = b[j - 1];
    b[j].d = d;
    b[j].id = id;
}

// Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id, devant ses dix
// meilleurs. Si toutes dépassent celle du dixième, rien à faire : un compte au niveau portable, le masque d'une
// comparaison au niveau spécialisé. Sinon elles sont présentées dans l'ordre des identifiants, comme si les vecteurs
// étaient venus un par un.
pragma(inline, true) void vkOffer(@restrict const(float)* dist, uint n, int id, @restrict Near* b) {
    static if (SPECIAL) {
        for (ulong m = vkMask(dist, b[VK_K - 1].d) & (n < 64 ? (1UL << n) - 1 : ~0UL); m; m &= m - 1) {
            const int i = bsf(m);
            if (nearBefore(dist[i], id + i, b[VK_K - 1]))
                nearInsert(b, dist[i], id + i);
        }
    } else {
        if (!vkReach(dist, b[VK_K - 1].d))
            return;
        foreach (i; 0 .. n)
            if (nearBefore(dist[i], id + i, b[VK_K - 1]))
                nearInsert(b, dist[i], id + i);
    }
}

void vkTask(int tid) {
    Near* best = vk.best + cast(size_t)tid * vk.nq * VK_K;
    foreach (i; 0 .. vk.nq * VK_K)
        best[i] = Near(float.infinity, int.max);
    float[VK_TILE] norm = void;
    align(64) float[VK_DIM * VK_TILE] tile = void;  // la tranche transposée : 32 Kio
    align(64) float[VK_FRONT * VK_TILE] dist = void;
    Dots dots = void;
    for (long m; (m = vk.ctr.take()) >= 0;) {
        const ulong row = cast(ulong)m * VEC;
        const uint n = vk.base.nrows - row < VEC ? cast(uint)(vk.base.nrows - row) : VEC;
        for (uint t = 0; t < n; t += VK_TILE) {  // tranche de vecteurs qui tient dans le cache de premier niveau
            const uint tn = n - t < VK_TILE ? n - t : VK_TILE;
            const(float)* v = vk.bv + (row + t) * VK_DIM;
            const int id = cast(int)(row + t);
            dots.prepare(v, VK_DIM, v, tn);  // normes : chaque vecteur avec lui-même
            foreach (i; 0 .. tn)
                norm[i] = dots.at(i);
            foreach (i; tn .. VK_TILE)  // tranche incomplète : normes des zéros
                norm[i] = 0;
            vkTranspose(v, tn, tile.ptr);
            uint q = 0;
            for (; q + VK_FRONT <= vk.nq; q += VK_FRONT) {
                vkFront(tile.ptr, vk.qv + cast(size_t)q * VK_DIM, norm.ptr, vk.qn + q, dist.ptr);
                foreach (z; 0 .. VK_FRONT)
                    vkOffer(dist.ptr + z * VK_TILE, tn, id, best + cast(size_t)(q + z) * VK_K);
            }
            for (; q < vk.nq; q++) {
                vkOne(tile.ptr, vk.qv + cast(size_t)q * VK_DIM, norm.ptr, vk.qn + q, dist.ptr);
                vkOffer(dist.ptr, tn, id, best + cast(size_t)q * VK_K);
            }
        }
    }
}

void vkOpen() {
    vk.base = colOpen("base", "vec");
    vk.query = colOpen("query", "vec");
    if (vk.base.kind != 3 || vk.query.kind != 3 || vk.base.aux_count != VK_DIM || vk.query.aux_count != VK_DIM)
        die("vecteurs");
    vk.bv = cast(const(float)*)vk.base.data;
    vk.qv = cast(const(float)*)vk.query.data;
    vk.nq = cast(uint)vk.query.nrows;
    vk.qn = cast(float*)hugeAlloc(vk.nq * float.sizeof);
    vk.best = cast(Near*)hugeAlloc(cast(size_t)NT * vk.nq * VK_K * Near.sizeof);
}

void vkRun() {
    Dots dots = void;
    for (uint o = 0; o < vk.nq; o += VK_TILE) {  // normes des requêtes
        const uint m = vk.nq - o < VK_TILE ? vk.nq - o : VK_TILE;
        const(float)* x = vk.qv + cast(size_t)o * VK_DIM;
        dots.prepare(x, VK_DIM, x, m);
        foreach (i; 0 .. m)
            vk.qn[o + i] = dots.at(i);
    }
    vk.ctr.set((vk.base.nrows + VEC - 1) / VEC);
    run(&vkTask);
    foreach (q; 0 .. vk.nq) {  // fusion des dix meilleurs de chaque fil
        Near[VK_K] top = Near(float.infinity, int.max);
        foreach (t; 0 .. NT) {
            const(Near)* b = vk.best + (cast(size_t)t * vk.nq + q) * VK_K;
            foreach (j; 0 .. VK_K)
                if (nearBefore(b[j].d, b[j].id, top[VK_K - 1]))
                    nearInsert(top.ptr, b[j].d, b[j].id);
        }
        foreach (j; 0 .. VK_K)
            if (top[j].id != int.max)
                outf("%u|%d|%d|%lld\n", q, j + 1, top[j].id, cast(long)top[j].d);
    }
}

// ================================================================================================ principal
void c12Open() {
    csOpen(12);
}

void c16Open() {
    csOpen(16);
}

void c33Open() {
    csOpen(33);
}

void c36Open() {
    csOpen(36);
}

extern (C) int main(int argc, char** argv) {
    import core.runtime : rt_init;

    rt_init();
    if (argc < 5)
        die("usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]");
    const(char)* q = argv[1];
    NT = atoi(argv[2]);
    const int reps = atoi(argv[3]);
    DATA = argv[4];
    const bool print = argc > 5 && !strcmp(argv[5], "--print");
    if (NT < 1 || NT > MAXT)
        die("nombre de fils");
    foreach (y; 0 .. 200)
        yearStart[y] = daysFromCivil(1970 + y, 1, 1);
    levelInit();
    foreach (t; 0 .. NT)
        scratch[t] = cast(Scratch*)hugeAlloc(Scratch.sizeof);
    void function() runq = null;
    static struct Query {
        string name;
        void function() open, run;
    }

    static immutable Query[12] queries = [
        Query("t1", &t1Open, &t1Run), Query("t6", &t6Open, &t6Run), Query("t9", &t9Open, &t9Run),
        Query("t18", &t18Open, &t18Run), Query("ts", &tsOpen, &tsRun), Query("c4", &c4Open, &c4Run),
        Query("c12", &c12Open, &csRun), Query("c16", &c16Open, &csRun), Query("c33", &c33Open, &csRun),
        Query("c36", &c36Open, &csRun), Query("c20", &c20Open, &c20Run), Query("vk", &vkOpen, &vkRun),
    ];
    foreach (ref query; queries)
        if (!strcmp(q, query.name.ptr)) {
            query.open();
            runq = query.run;
        }
    if (!runq)
        die("requête inconnue");
    poolStart(NT);
    foreach (r; 0 .. reps) {
        foreach (t; 0 .. NT)
            arena[t].reset();
        resLen = 0;
        const t0 = MonoTime.currTime;
        runq();
        const double dt = (MonoTime.currTime - t0).total!"nsecs" * 1e-9;
        printf("RESULT;%s;%s;%d;%d;%.6f;%016llx\n", q, LEVEL.ptr, NT, r, dt, fnv1a(res, resLen));
        if (print && r == reps - 1)
            fwrite(res, 1, resLen, stdout);
        fflush(stdout);
    }
    return 0;
}
