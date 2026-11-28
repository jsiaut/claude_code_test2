// v7 : niveau portable des primitives du banc OLAP en D (olap/SPEC.md, 7) : aucune vectorisation explicite, aucune
// construction propre à une famille de processeurs.
module level;

import core.stdc.string : memset;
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

alias unpack = unpackPortable;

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
