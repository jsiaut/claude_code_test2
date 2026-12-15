// v7 : niveau portable des primitives du banc OLAP en D (olap/SPEC.md, 7) : aucune vectorisation explicite, aucune
// construction propre à une famille de processeurs.
module level;

import core.stdc.string : memset;
import ldc.attributes : llvmFastMathFlag, restrict;
import olap;

enum LEVEL = "p";
enum SPECIAL = false;
enum SEARCH_STEP = 0;

void levelInit() {
}

pragma(inline, true) void prefetch(const(void)* p) {
}

ulong searchCandidates(const(ubyte)* p, uint m, ubyte c0, ubyte c1) {
    return 0;
}

alias unpackBits = unpackBitsPortable;

// Deltas : outp porte les écarts d'un vecteur ; il reçoit ses valeurs, la première étant celle du jalon.
pragma(inline, true) void prefixSum(int* outp, uint n, int first) {
    uint v = cast(uint)first;
    outp[0] = first;
    foreach (i; 1 .. n) {
        v += cast(uint)outp[i];
        outp[i] = cast(int)v;
    }
}

// Produits scalaires d'une tranche de VK, en simple précision, en deux temps : les seize voies de chaque produit,
// écrites en mémoire (prepare), puis leur réduction au moment où le produit est demandé (at). Écrits ensemble, les
// deux temps sont vus d'un bloc par le compilateur, qui part alors de la dernière addition et n'assemble que des
// registres de deux voies (VK : 1,95 s au lieu de 0,6).

// Les voies des n produits de a + i x astep et de b + i x VK_DIM (astep nul : un même vecteur devant chacun de ceux
// de b). La composante k va à l'accumulateur k mod 16 ; le compilateur peut fusionner la multiplication et
// l'addition. Les voies sont écrites sans recouvrir les vecteurs lus : quand astep est nul, le compilateur garde le
// vecteur a dans des registres d'un produit à l'autre.
@llvmFastMathFlag("contract") void dotLanes(const(float)* a, size_t astep, const(float)* b, uint n,
        @restrict float* lanes) {
    foreach (i; 0 .. n) {
        const(float)* x = a + i * astep, y = b + cast(size_t)i * VK_DIM;
        float* o = lanes + cast(size_t)i * 16;
        float[16] s = 0;
        for (uint k = 0; k < VK_DIM; k += 16)
            foreach (j; 0 .. 16)
                s[j] += x[k + j] * y[k + j];
        o[0 .. 16] = s[];
    }
}

struct Dots {
    float[16 * VK_TILE] lanes = void;

    // n <= VK_TILE.
    pragma(inline, true) void prepare(const(float)* a, size_t astep, const(float)* b, uint n) {
        dotLanes(a, astep, b, n, lanes.ptr);
    }

    // Le produit de rang i : réduction par moitiés de ses seize voies (les voies j et j + h s'additionnent).
    pragma(inline, true) float at(uint i) const {
        float[16] s = lanes[cast(size_t)i * 16 .. cast(size_t)i * 16 + 16];
        for (uint h = 8; h >= 1; h /= 2)
            foreach (j; 0 .. h)
                s[j] += s[j + h];
        return s[0];
    }
}

// Tranche transposée de VK (SPEC, 4.9) : t porte les VK_TILE vecteurs d'une tranche composante par composante, la
// ligne k étant la composante k des vecteurs. Une tranche de n vecteurs seulement est complétée par des zéros. La
// copie va ligne par ligne, écritures à la suite, comme dans la référence.
enum VK_FRONT = 2;  // requêtes menées de front devant une tranche

void vkTranspose(@restrict const(float)* v, uint n, @restrict float* t) {
    foreach (k; 0 .. VK_DIM)
        foreach (j; 0 .. VK_TILE)
            t[k * VK_TILE + j] = j < n ? v[cast(size_t)j * VK_DIM + k] : 0.0f;
}

// Distances d'une requête, puis de deux menées de front, aux vecteurs de la tranche. Chaque composante de la requête
// multiplie une ligne de t ; les accumulateurs sont les produits scalaires : ni voies ni réduction, et la boucle sur j
// se vectorise sans réordonner d'additions. À deux requêtes, chaque ligne, lue une fois, sert les deux.
@llvmFastMathFlag("contract") void vkOne(@restrict const(float)* t, @restrict const(float)* q,
        @restrict const(float)* norm, @restrict const(float)* qn, @restrict float* dist) {
    float[VK_TILE] a = 0;
    foreach (k; 0 .. VK_DIM) {
        const float x = q[k];
        foreach (j; 0 .. VK_TILE)
            a[j] += x * t[k * VK_TILE + j];
    }
    foreach (j; 0 .. VK_TILE)
        dist[j] = qn[0] + norm[j] - 2.0f * a[j];
}

@llvmFastMathFlag("contract") void vkFront(@restrict const(float)* t, @restrict const(float)* q,
        @restrict const(float)* norm, @restrict const(float)* qn, @restrict float* dist) {
    float[VK_TILE] a = 0, b = 0;
    foreach (k; 0 .. VK_DIM) {
        const float x = q[k], y = q[VK_DIM + k];
        foreach (j; 0 .. VK_TILE) {
            a[j] += x * t[k * VK_TILE + j];
            b[j] += y * t[k * VK_TILE + j];
        }
    }
    foreach (j; 0 .. VK_TILE) {
        dist[j] = qn[0] + norm[j] - 2.0f * a[j];
        dist[VK_TILE + j] = qn[1] + norm[j] - 2.0f * b[j];
    }
}

// Nombre de distances de la tranche qui ne dépassent pas w : nul presque toujours, et la boucle se vectorise.
pragma(inline, true) uint vkReach(const(float)* dist, float w) {
    uint c = 0;
    foreach (j; 0 .. VK_TILE)
        c += dist[j] <= w;
    return c;
}

// Sélection. Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises ; sans branchement.
pragma(inline, true) uint selBetween(const(int)* v, uint n, int lo, int hi, uint base, int* pos) {
    uint k = 0;
    foreach (i; 0 .. n) {
        pos[k] = cast(int)(base + i);
        k += (v[i] >= lo) & (v[i] <= hi);
    }
    return k;
}

// Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
pragma(inline, true) uint keepBetween(const(int)* v, const(int)* pos_in, const(int)* pay_in, uint n, int lo, int hi,
        int* pos_out, int* pay_out) {
    uint k = 0;
    foreach (i; 0 .. n) {
        pos_out[k] = pos_in[i];
        pay_out[k] = pay_in[i];
        k += (v[i] >= lo) & (v[i] <= hi);
    }
    return k;
}

// Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes ; ship non nul : seules comptent les
// lignes dont la date ne dépasse pas cut (vecteur de sélection dans sel).
pragma(inline, true) void t1Aggregate(Agg1* agg, const(int)* grp, const(int)* qty, const(int)* ext, const(int)* disc,
        const(long)* dp, const(long)* ch, const(int)* ship, int cut, uint n, int* sel) {
    void add(uint i) {
        Agg1* g = &agg[grp[i]];
        g.qty += qty[i];
        g.base += ext[i];
        g.disc_price += dp[i];
        g.charge += ch[i];
        g.disc += disc[i];
        g.count++;
    }

    if (!ship) {
        foreach (i; 0 .. n)
            add(i);
    } else {
        const uint k = selBetween(ship, n, int.min, cut, 0, sel);
        foreach (j; 0 .. k)
            add(cast(uint)sel[j]);
    }
}

// Partitions. Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène.
struct Parts {
    ubyte*[NPART] cur, end;
    PChunk*[NPART] head, tail;
    uint tsize;
    Arena* arena;

    void setup(Arena* a, uint size) {
        memset(&this, 0, Parts.sizeof);
        tsize = size;
        arena = a;
    }

    ubyte* chunk(uint k) {
        auto c = cast(PChunk*)arena.alloc(PChunk.sizeof + CHUNK);
        c.next = null;
        c.used = 0;
        if (tail[k]) {
            tail[k].used = cast(uint)(cur[k] - cast(ubyte*)(tail[k] + 1));
            tail[k].next = c;
        } else
            head[k] = c;
        tail[k] = c;
        cur[k] = cast(ubyte*)(c + 1);
        end[k] = cur[k] + CHUNK / tsize * tsize;
        return cur[k];
    }

    pragma(inline, true) void* push(uint k) {
        ubyte* t = cur[k];
        if (t == end[k])
            t = chunk(k);
        cur[k] = t + tsize;
        return t;
    }

    void close() {
        foreach (k; 0 .. NPART)
            if (tail[k])
                tail[k].used = cast(uint)(cur[k] - cast(ubyte*)(tail[k] + 1));
    }
}
