// v7 : niveau portable des primitives à deux niveaux du banc OLAP en C# (compilé sans la constante SPECIAL). Aucune
// vectorisation explicite, aucune construction propre à une famille de processeurs.
#if !SPECIAL
using System;
using System.Runtime.CompilerServices;

/// Partitions. Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène.
unsafe struct Parts {
    byte** cur, end;
    public PChunk** head;
    PChunk** tail;
    public uint tsize;
    Arena* arena;

    public void Create() {
        byte** m = (byte**)Olap.HugeAlloc((nuint)(4 * Olap.NPART * sizeof(void*)));
        cur = m; end = m + Olap.NPART; head = (PChunk**)(m + 2 * Olap.NPART); tail = (PChunk**)(m + 3 * Olap.NPART);
    }
    public void Init(Arena* a, uint ts) {
        new Span<byte>(cur, 4 * Olap.NPART * sizeof(void*)).Clear();
        tsize = ts; arena = a;
    }
    [MethodImpl(MethodImplOptions.NoInlining)]
    byte* Chunk(uint k) {
        PChunk* c = (PChunk*)arena->Alloc(64 + Olap.CHUNK);
        c->next = null; c->used = 0;
        if (tail[k] != null) { tail[k]->used = (uint)(cur[k] - (byte*)(tail[k] + 1)); tail[k]->next = c; }
        else head[k] = c;
        tail[k] = c;
        cur[k] = (byte*)(c + 1);
        end[k] = cur[k] + Olap.CHUNK / tsize * tsize;
        return cur[k];
    }
    /// Place du prochain tuple de la partition k.
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    public void* Push(uint k) {
        byte* t = cur[k];
        if (t == end[k]) t = Chunk(k);
        cur[k] = t + tsize;
        return t;
    }
    public void Close() {
        for (int k = 0; k < Olap.NPART; k++)
            if (tail[k] != null) tail[k]->used = (uint)(cur[k] - (byte*)(tail[k] + 1));
    }
}

static unsafe partial class Olap {
    const string Level = "p";
    const ulong SearchStep = 0;  // pas de recherche par 64 positions à ce niveau

    static ulong SearchCandidates(byte* p, uint m, byte c0, byte c1) => 0;

    static void UnpackBits(ulong* inp, uint w, int n, uint bas, int* outp) => UnpackBitsPortable(inp, w, n, bas, outp);

    /// Deltas : outp porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
    static void PrefixSum(int* outp, int n, int first) {
        int v = first;
        outp[0] = first;
        for (int i = 1; i < n; i++) { v += outp[i]; outp[i] = v; }
    }

    /// Produit scalaire de deux vecteurs de VK, en simple précision. Huit voies : la composante k va à l'accumulateur
    /// k mod 8. Le compilateur à la volée ne vectorise pas : huit accumulateurs scalaires ; MathF.FusedMultiplyAdd
    /// demande la multiplication et l'addition fusionnées, que le langage ne fait pas de lui-même. Intégré en ligne
    /// à la demande, comme celui du niveau spécialisé : sans l'attribut, il restait un appel par couple de vecteurs.
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    static float Dot(float* a, float* b) {
        float s0 = 0, s1 = 0, s2 = 0, s3 = 0, s4 = 0, s5 = 0, s6 = 0, s7 = 0;
        for (int k = 0; k < VK_DIM; k += 8) {
            s0 = MathF.FusedMultiplyAdd(a[k], b[k], s0);
            s1 = MathF.FusedMultiplyAdd(a[k + 1], b[k + 1], s1);
            s2 = MathF.FusedMultiplyAdd(a[k + 2], b[k + 2], s2);
            s3 = MathF.FusedMultiplyAdd(a[k + 3], b[k + 3], s3);
            s4 = MathF.FusedMultiplyAdd(a[k + 4], b[k + 4], s4);
            s5 = MathF.FusedMultiplyAdd(a[k + 5], b[k + 5], s5);
            s6 = MathF.FusedMultiplyAdd(a[k + 6], b[k + 6], s6);
            s7 = MathF.FusedMultiplyAdd(a[k + 7], b[k + 7], s7);
        }
        // réduction par moitiés : les voies j et j + 4, puis j et j + 2, puis 0 et 1
        return ((s0 + s4) + (s2 + s6)) + ((s1 + s5) + (s3 + s7));
    }
    /// Une requête devant une tranche de n vecteurs, dont le premier a l'identifiant id0. Le code reste scalaire : il
    /// n'y a pas de registres où garder les 128 composantes de la requête.
    static void VkTile(float* x, float xn, float* v, float* norm, int n, int id0, Near* b) {
        for (int i = 0; i < n; i++) {
            float d = xn + norm[i] - 2.0f * Dot(x, v + i * VK_DIM);
            if (NearBefore(d, id0 + i, b + VK_K - 1)) NearInsert(b, d, id0 + i);
        }
    }

    /// 1 si x est entre lo et lo + span, 0 sinon ; sans branchement : la retenue d'une soustraction non signée.
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    static int InRange(int x, int lo, ulong span) => (int)(1 - ((span - (uint)(x - lo)) >> 63));

    /// Sélection. Positions (bas + i) des valeurs v[i] comprises entre lo et hi, bornes comprises.
    static int SelBetween(int* v, int n, int lo, int hi, uint bas, int* pos) {
        ulong span = (uint)(hi - lo);
        int k = 0;
        for (int i = 0; i < n; i++) {
            pos[k] = (int)(bas + (uint)i);
            k += InRange(v[i], lo, span);
        }
        return k;
    }
    /// Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
    static int KeepBetween(int* v, int* posIn, int* payIn, int n, int lo, int hi, int* posOut, int* payOut) {
        ulong span = (uint)(hi - lo);
        int k = 0;
        for (int i = 0; i < n; i++) {
            posOut[k] = posIn[i]; payOut[k] = payIn[i];
            k += InRange(v[i], lo, span);
        }
        return k;
    }

    /// Expressions de T1 sur un vecteur : prix remisé, prix taxé, groupe.
    static void T1Expr(int* ext, int* disc, int* tax, int* rf, int* ls, long* x, long* y, int* g, int n) {
        for (int i = 0; i < n; i++) x[i] = (long)ext[i] * (100 - disc[i]);
        for (int i = 0; i < n; i++) y[i] = x[i] * (100 + tax[i]);
        for (int i = 0; i < n; i++) g[i] = rf[i] * 2 + ls[i];
    }
    /// Hachage d'un vecteur de clés de 32 bits, puis de 64 bits.
    static void HashKeys(int* key, int n, ulong* h) {
        for (int i = 0; i < n; i++) h[i] = Hash64((ulong)key[i]);
    }
    static void HashLongs(long* v, int n, ulong* h) {
        for (int i = 0; i < n; i++) h[i] = Hash64((ulong)v[i]);
    }

    /// Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes ; ship non nul : seules comptent les
    /// lignes dont la date ne dépasse pas cut (vecteur de sélection dans sel).
    static void T1Aggregate(Agg1* agg, int* grp, int* qty, int* ext, int* disc, long* dp, long* ch, int* ship, int cut, int n, int* sel) {
        if (ship == null) {
            for (int i = 0; i < n; i++) {
                Agg1* g = agg + grp[i];
                g->qty += qty[i]; g->bas += ext[i]; g->discPrice += dp[i]; g->charge += ch[i]; g->disc += disc[i]; g->count++;
            }
        } else {
            int k = SelBetween(ship, n, int.MinValue, cut, 0, sel);
            for (int j = 0; j < k; j++) {
                int i = sel[j];
                Agg1* g = agg + grp[i];
                g->qty += qty[i]; g->bas += ext[i]; g->discPrice += dp[i]; g->charge += ch[i]; g->disc += disc[i]; g->count++;
            }
        }
    }
}
#endif
