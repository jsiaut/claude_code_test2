// v7 : niveau spécialisé des primitives du banc OLAP en D (olap/SPEC.md, 7), compilé à la place de portable.d. Même
// plan, mêmes structures, mêmes fonctions de hachage ; AVX-512 (F, BW, DQ, VL, VBMI).
//
//   0. décodage : seize valeurs à la fois, par permutation d'octets et décalages variables ;
//   1. sélection : comparaison de 16 valeurs et compression des positions retenues ;
//   2. agrégation de T1 : sommes masquées par groupe, huit lignes à la fois ;
//   3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois ;
//   4. répartition : un tampon de 64 octets par partition, vidé par une écriture non temporelle ;
//   5. préchargement des cases et des octets à venir (dans olap.d, sous SPECIAL) ;
//   6. produit scalaire de VK : seize voies dans un registre, multiplication et addition fusionnées ;
//   7. somme préfixe des deltas : seize valeurs à la fois, par additions du registre décalé.
//
// Les types vectoriels sont ceux du langage (core.simd) et leur arithmétique s'écrit avec ses opérateurs. Quatre
// instructions viennent des fonctions intégrées du compilateur (ldc.gccbuiltins_x86) ; la permutation de voies et
// l'opération fusionnée, de sa bibliothèque (ldc.simd, ldc.intrinsics). Ce pour quoi le langage n'a pas de mot
// (masque d'un bit par voie, chargement masqué, compression, écriture non temporelle, somme des voies) est écrit dans
// la représentation intermédiaire de LLVM, que le compilateur accepte en ligne (ldc.llvmasm).
module level;

import core.bitop : popcnt;
import core.simd;
import core.stdc.string : memcpy, memset;
import ldc.gccbuiltins_x86 : __builtin_ia32_permvarqi512, __builtin_ia32_psrlv16si, __builtin_ia32_psrlv8di,
    __builtin_ia32_sfence;
import ldc.intrinsics : llvm_fma, llvm_prefetch;
import ldc.llvmasm : __irEx, __irEx_pure, __ir_pure;
import ldc.simd : loadUnaligned, shufflevector, storeUnaligned;
import olap;

enum LEVEL = "s";
enum SPECIAL = true;
enum SEARCH_STEP = 64;

pragma(inline, true) void prefetch(const(void)* p) {
    llvm_prefetch(p, 0, 3, 1);
}

// ------------------------------------------------------------------------------------------------ en IR de LLVM
// Masques : un bit par voie, dans un entier.
alias maskBetween16 = __ir_pure!(`
    %a = icmp sge <16 x i32> %0, %1
    %b = icmp sle <16 x i32> %0, %2
    %c = and <16 x i1> %a, %b
    %m = bitcast <16 x i1> %c to i16
    ret i16 %m`, ushort, int16, int16, int16);  // bit i : lo[i] <= x[i] <= hi[i]
alias maskLe8 = __ir_pure!(`
    %c = icmp sle <8 x i32> %0, %1
    %m = bitcast <8 x i1> %c to i8
    ret i8 %m`, ubyte, int8, int8);
alias maskEq8 = __ir_pure!(`
    %c = icmp eq <8 x i32> %0, %1
    %m = bitcast <8 x i1> %c to i8
    ret i8 %m`, ubyte, int8, int8);
alias maskEq64 = __ir_pure!(`
    %c = icmp eq <64 x i8> %0, %1
    %m = bitcast <64 x i1> %c to i64
    ret i64 %m`, ulong, ubyte64, ubyte64);
// acc + x dans les voies du masque, acc ailleurs.
alias addMasked = __ir_pure!(`
    %m = bitcast i8 %1 to <8 x i1>
    %s = add <8 x i64> %0, %2
    %r = select <8 x i1> %m, <8 x i64> %s, <8 x i64> %0
    ret <8 x i64> %r`, long8, long8, ubyte, long8);
alias widen = __ir_pure!(`
    %r = sext <8 x i32> %0 to <8 x i64>
    ret <8 x i64> %r`, long8, int8);
alias narrow = __ir_pure!(`
    %r = trunc <8 x i64> %0 to <8 x i32>
    ret <8 x i32> %r`, int8, long8);
alias reduceAdd = __irEx_pure!(`declare i64 @llvm.vector.reduce.add.v8i64(<8 x i64>)`, `
    %r = call i64 @llvm.vector.reduce.add.v8i64(<8 x i64> %0)
    ret i64 %r`, ``, long, long8);
// Somme des seize voies, par moitiés (l'ordre est laissé au compilateur).
alias reduceAddFloat = __irEx_pure!(`declare float @llvm.vector.reduce.fadd.v16f32(float, <16 x float>)`, `
    %r = call reassoc float @llvm.vector.reduce.fadd.v16f32(float -0.0, <16 x float> %0)
    ret float %r`, ``, float, float16);
// Les octets du masque, lus à l'adresse ; les autres sont nuls et ne sont pas lus.
alias loadBytesMasked = __irEx!(`declare <64 x i8> @llvm.masked.load.v64i8.p0(ptr, i32, <64 x i1>, <64 x i8>)`, `
    %m = bitcast i64 %1 to <64 x i1>
    %v = call <64 x i8> @llvm.masked.load.v64i8.p0(ptr %0, i32 1, <64 x i1> %m, <64 x i8> zeroinitializer)
    ret <64 x i8> %v`, ``, ubyte64, const(ubyte)*, ulong);
// Les voies du masque, écrites à la suite à l'adresse.
alias compressStore = __irEx!(`declare void @llvm.masked.compressstore.v16i32(<16 x i32>, ptr, <16 x i1>)`, `
    %m = bitcast i16 %1 to <16 x i1>
    call void @llvm.masked.compressstore.v16i32(<16 x i32> %2, ptr %0, <16 x i1> %m)
    ret void`, ``, void, int*, ushort, int16);
// 64 octets alignés, écrits sans passer par le cache.
alias streamStore = __irEx!(``, `
    %v = load <8 x i64>, ptr %1, align 64
    store <8 x i64> %v, ptr %0, align 64, !nontemporal !0
    ret void`, `!0 = !{i32 1}`, void, ubyte*, const(ubyte)*);

// ------------------------------------------------------------------------------------------------ 0. décodage
// Seize valeurs à la fois (largeur de 25 bits au plus) : elles occupent 2 x largeur octets ; une permutation
// d'octets (vpermb) amène dans chaque voie de 32 bits les 4 octets où commence sa valeur, un décalage variable la
// cale, un masque la borne. Au-delà de 25 bits : huit valeurs à la fois dans des voies de 64 bits.
struct UnpackTab {
    align(64) ubyte[64] idx;
    uint[16] sh32;
    ulong[8] sh64;
}

__gshared UnpackTab[33] unpackTab;

void levelInit() {
    foreach (uint w; 1 .. 33) {
        if (w <= 25) {
            foreach (uint j; 0 .. 16) {
                foreach (uint k; 0 .. 4)
                    unpackTab[w].idx[4 * j + k] = cast(ubyte)((j * w >> 3) + k);
                unpackTab[w].sh32[j] = j * w & 7;
            }
        } else {
            foreach (uint j; 0 .. 8) {
                foreach (uint k; 0 .. 8)
                    unpackTab[w].idx[8 * j + k] = cast(ubyte)((j * w >> 3) + k);
                unpackTab[w].sh64[j] = j * w & 7;
            }
        }
    }
}

// Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute min ; écrit des groupes entiers de 16.
pragma(inline, true) void unpackBits(const(ulong)* inp, uint w, uint n, uint min, int* outp) {
    int16 base = cast(int)min;
    if (w == 0) {
        for (uint i = 0; i < n; i += 16)
            storeUnaligned!int16(base, outp + i);
        return;
    }
    auto p = cast(const(ubyte)*)inp;
    byte64 idx = loadUnaligned!byte64(cast(const(byte)*)unpackTab[w].idx.ptr);
    if (w <= 25) {
        int16 sh = loadUnaligned!int16(cast(const(int)*)unpackTab[w].sh32.ptr);
        int16 mask = cast(int)((1u << w) - 1);
        const ulong need = (1UL << (2 * w + 4)) - 1;  // octets lus : pas au-delà de ce que le format garantit
        for (uint i = 0; i < n; i += 16, p += 2 * w) {
            int16 x = cast(int16)__builtin_ia32_permvarqi512(cast(byte64)loadBytesMasked(p, need), idx);
            x = (__builtin_ia32_psrlv16si(x, sh) & mask) + base;
            storeUnaligned!int16(x, outp + i);
        }
    } else {
        long8 sh = loadUnaligned!long8(cast(const(long)*)unpackTab[w].sh64.ptr);
        long8 mask = cast(long)((1UL << w) - 1);
        int8 base8 = cast(int)min;
        const ulong need = (1UL << (w + 8)) - 1;
        for (uint i = 0; i < n; i += 8, p += w) {
            long8 x = cast(long8)__builtin_ia32_permvarqi512(cast(byte64)loadBytesMasked(p, need), idx);
            int8 y = narrow(__builtin_ia32_psrlv8di(x, sh) & mask) + base8;
            storeUnaligned!int8(y, outp + i);
        }
    }
}

// ------------------------------------------------------------------------------------------------ 7. somme préfixe
// Deltas : outp porte les écarts d'un vecteur ; il reçoit ses valeurs, la première étant celle du jalon. Seize valeurs
// à la fois : quatre additions du registre décalé de 1, 2, 4 puis 8 voies, plus la dernière valeur du registre
// d'avant. Écrit des groupes entiers de 16.
pragma(inline, true) void prefixSum(int* outp, uint n, int first) {
    outp[0] = first;
    int16 zero = 0, carry = 0;
    for (uint i = 0; i < n; i += 16) {
        int16 x = loadUnaligned!int16(outp + i);
        x += shufflevector!(int16, 16, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14)(x, zero);
        x += shufflevector!(int16, 16, 16, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13)(x, zero);
        x += shufflevector!(int16, 16, 16, 16, 16, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11)(x, zero);
        x += shufflevector!(int16, 16, 16, 16, 16, 16, 16, 16, 16, 0, 1, 2, 3, 4, 5, 6, 7)(x, zero);
        x += carry;
        storeUnaligned!int16(x, outp + i);
        carry = shufflevector!(int16, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15)(x, x);
    }
}

// ------------------------------------------------------------------------------------------------ 6. produit scalaire
// Seize voies dans un registre, multiplication et addition fusionnées.
pragma(inline, true) float dot(const(float)* a, const(float)* b) {
    float16 s = 0;
    for (uint k = 0; k < VK_DIM; k += 16)
        s = llvm_fma(loadUnaligned!float16(a + k), loadUnaligned!float16(b + k), s);
    return reduceAddFloat(s);
}

// Produits scalaires d'une tranche de VK : ceux de a + i x astep et de b + i x VK_DIM (astep nul : un même vecteur
// devant chacun de ceux de b). Rien n'est calculé d'avance : chaque produit est fait au moment où il est demandé,
// comme dans la référence.
struct Dots {
    const(float)* a, b;
    size_t astep;

    pragma(inline, true) void prepare(const(float)* a, size_t astep, const(float)* b, uint n) {
        this.a = a;
        this.astep = astep;
        this.b = b;
    }

    pragma(inline, true) float at(uint i) const {
        return dot(a + i * astep, b + cast(size_t)i * VK_DIM);
    }
}

// ------------------------------------------------------------------------------------------------ 1. sélection
// Les vecteurs lus ont seize cases de marge : la dernière lecture est entière, et le masque écarte ce qui dépasse n.
pragma(inline, true) ushort live16(uint left) {
    return left >= 16 ? 0xFFFF : cast(ushort)((1u << left) - 1);
}

// Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises.
pragma(inline, true) uint selBetween(const(int)* v, uint n, int lo, int hi, uint base, int* pos) {
    static immutable int[16] ramp = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15];
    int16 vlo = lo, vhi = hi, step = 16;
    int16 idx = loadUnaligned!int16(ramp.ptr);
    idx += cast(int)base;
    uint k = 0;
    for (uint i = 0; i < n; i += 16) {
        const ushort m = maskBetween16(loadUnaligned!int16(v + i), vlo, vhi) & live16(n - i);
        compressStore(pos + k, m, idx);
        k += popcnt(m);
        idx += step;
    }
    return k;
}

// Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
pragma(inline, true) uint keepBetween(const(int)* v, const(int)* pos_in, const(int)* pay_in, uint n, int lo, int hi,
        int* pos_out, int* pay_out) {
    int16 vlo = lo, vhi = hi;
    uint k = 0;
    for (uint i = 0; i < n; i += 16) {
        const ushort m = maskBetween16(loadUnaligned!int16(v + i), vlo, vhi) & live16(n - i);
        compressStore(pos_out + k, m, loadUnaligned!int16(pos_in + i));
        compressStore(pay_out + k, m, loadUnaligned!int16(pay_in + i));
        k += popcnt(m);
    }
    return k;
}

// ------------------------------------------------------------------------------------------------ 2. agrégation de T1
// Huit lignes à la fois : pour chacun des six groupes, un masque et cinq additions masquées.
pragma(inline, true) void t1Aggregate(Agg1* agg, const(int)* grp, const(int)* qty, const(int)* ext, const(int)* disc,
        const(long)* dp, const(long)* ch, const(int)* ship, int cut, uint n, int* sel) {
    long8[5][6] acc = void;
    ulong[6] cnt = 0;
    long8 zero = 0;
    foreach (g; 0 .. 6)
        foreach (j; 0 .. 5)
            acc[g][j] = zero;
    int8 vcut = cut;
    for (uint i = 0; i < n; i += 8) {
        ubyte live = n - i >= 8 ? 0xFF : cast(ubyte)((1u << (n - i)) - 1);
        if (ship)
            live &= maskLe8(loadUnaligned!int8(ship + i), vcut);
        int8 g8 = loadUnaligned!int8(grp + i);
        long8 q = widen(loadUnaligned!int8(qty + i));
        long8 e = widen(loadUnaligned!int8(ext + i));
        long8 d = widen(loadUnaligned!int8(disc + i));
        long8 x = loadUnaligned!long8(dp + i), y = loadUnaligned!long8(ch + i);
        foreach (int g; 0 .. 6) {
            int8 vg = g;
            const ubyte m = maskEq8(g8, vg) & live;
            acc[g][0] = addMasked(acc[g][0], m, q);
            acc[g][1] = addMasked(acc[g][1], m, e);
            acc[g][2] = addMasked(acc[g][2], m, x);
            acc[g][3] = addMasked(acc[g][3], m, y);
            acc[g][4] = addMasked(acc[g][4], m, d);
            cnt[g] += popcnt(m);
        }
    }
    foreach (g; 0 .. 6) {
        agg[g].qty += reduceAdd(acc[g][0]);
        agg[g].base += reduceAdd(acc[g][1]);
        agg[g].disc_price += reduceAdd(acc[g][2]);
        agg[g].charge += reduceAdd(acc[g][3]);
        agg[g].disc += reduceAdd(acc[g][4]);
        agg[g].count += cast(long)cnt[g];
    }
}

// ------------------------------------------------------------------------------------------------ 3. sous-chaînes
// Candidates parmi les 64 positions qui partent de p : premier octet de l'aiguille en p + i, dernier en p + i + m - 1.
pragma(inline, true) ulong searchCandidates(const(ubyte)* p, uint m, ubyte c0, ubyte c1) {
    ubyte64 first = c0, last = c1;
    return maskEq64(loadUnaligned!ubyte64(p), first) & maskEq64(loadUnaligned!ubyte64(p + m - 1), last);
}

// ------------------------------------------------------------------------------------------------ 4. répartition
// Chaque partition a un tampon de 64 octets ; plein, il part d'un trait dans le morceau, sans passer par le cache.
struct Parts {
    ubyte*[NPART] dst, end;
    PChunk*[NPART] head, tail;
    ubyte[NPART] fill;
    uint tsize;
    Arena* arena;
    ubyte[64]* wc;

    void setup(Arena* a, uint size) {
        auto buffers = wc;
        if (!buffers)
            buffers = cast(ubyte[64]*)hugeAlloc(NPART * 64);
        memset(&this, 0, Parts.sizeof);
        tsize = size;
        arena = a;
        wc = buffers;
    }

    void chunk(uint k) {
        auto c = cast(PChunk*)arena.alloc(PChunk.sizeof + CHUNK);
        c.next = null;
        c.used = 0;
        if (tail[k]) {
            tail[k].used = cast(uint)(dst[k] - cast(ubyte*)(tail[k] + 1));
            tail[k].next = c;
        } else
            head[k] = c;
        tail[k] = c;
        dst[k] = cast(ubyte*)(c + 1);
        end[k] = dst[k] + CHUNK;
    }

    pragma(inline, true) void* push(uint k) {
        uint f = fill[k];
        if (f == 64) {  // tampon plein : il est vidé avant de resservir
            if (dst[k] == end[k])
                chunk(k);
            streamStore(dst[k], wc[k].ptr);
            dst[k] += 64;
            f = 0;
        }
        fill[k] = cast(ubyte)(f + tsize);
        return wc[k].ptr + f;
    }

    void close() {
        foreach (uint k; 0 .. NPART) {
            if (fill[k]) {
                if (dst[k] == end[k])
                    chunk(k);
                memcpy(dst[k], wc[k].ptr, fill[k]);
                dst[k] += fill[k];
                fill[k] = 0;
            }
            if (tail[k])
                tail[k].used = cast(uint)(dst[k] - cast(ubyte*)(tail[k] + 1));
        }
        __builtin_ia32_sfence();
    }
}
