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
        // les deux pointeurs avancent : un rang entier serait étendu à 64 bits à chaque accès
        for (float* end = a + VK_DIM; a < end; a += 8, b += 8) {
            s0 = MathF.FusedMultiplyAdd(a[0], b[0], s0);
            s1 = MathF.FusedMultiplyAdd(a[1], b[1], s1);
            s2 = MathF.FusedMultiplyAdd(a[2], b[2], s2);
            s3 = MathF.FusedMultiplyAdd(a[3], b[3], s3);
            s4 = MathF.FusedMultiplyAdd(a[4], b[4], s4);
            s5 = MathF.FusedMultiplyAdd(a[5], b[5], s5);
            s6 = MathF.FusedMultiplyAdd(a[6], b[6], s6);
            s7 = MathF.FusedMultiplyAdd(a[7], b[7], s7);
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

    /// 1 si x est entre lo et lo + lim - 1, 0 sinon ; sans branchement : le signe d'une soustraction sur 64 bits.
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    static nint InRange(int x, int lo, long lim) => (nint)((ulong)((long)(uint)(x - lo) - lim) >> 63);

    /// Sélection. Positions (bas + i) des valeurs v[i] comprises entre lo et hi, bornes comprises. Les compteurs ont la
    /// taille d'un pointeur : un entier de 32 bits serait étendu à chaque accès.
    static int SelBetween(int* v, int n, int lo, int hi, uint bas, int* pos) {
        long lim = (long)(uint)(hi - lo) + 1;
        nint k = 0;
        for (nint i = 0; i < n; i++) {
            pos[k] = (int)(bas + (uint)i);
            k += InRange(v[i], lo, lim);
        }
        return (int)k;
    }
    /// Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
    static int KeepBetween(int* v, int* posIn, int* payIn, int n, int lo, int hi, int* posOut, int* payOut) {
        long lim = (long)(uint)(hi - lo) + 1;
        nint k = 0;
        for (nint i = 0; i < n; i++) {
            posOut[k] = posIn[i]; payOut[k] = payIn[i];
            k += InRange(v[i], lo, lim);
        }
        return (int)k;
    }

    /// Expressions de T1 sur un vecteur : prix remisé, prix taxé, groupe. Une seule boucle : le compilateur à la volée
    /// ne vectorise pas, et trois boucles reliraient le prix remisé et paieraient trois fois le tour de boucle.
    static void T1Expr(int* ext, int* disc, int* tax, int* rf, int* ls, long* x, long* y, int* g, int n) {
        for (nint i = 0; i < n; i++) {
            long dp = ext[i] * (100L - disc[i]);
            x[i] = dp;
            y[i] = dp * (100L + tax[i]);
            g[i] = rf[i] * 2 + ls[i];
        }
    }
    /// Hachage d'un vecteur de clés de 32 bits, puis de 64 bits.
    static void HashKeys(int* key, int n, ulong* h) {
        for (int i = 0; i < n; i++) h[i] = Hash64((ulong)key[i]);
    }
    static void HashLongs(long* v, int n, ulong* h) {
        for (int i = 0; i < n; i++) h[i] = Hash64((ulong)v[i]);
    }

    /// Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes ; ship non nul : seules comptent les
    /// lignes dont la date ne dépasse pas cut (vecteur de sélection dans sel). Le groupe est vu comme six entiers
    /// de 64 bits voisins, et chaque somme écrite g[k] = g[k] + v : avec « += » sur un champ, le compilateur à la
    /// volée calcule l'adresse du champ à part avant de l'employer.
    static void T1Aggregate(Agg1* agg, int* grp, int* qty, int* ext, int* disc, long* dp, long* ch, int* ship, int cut, int n, int* sel) {
        if (ship == null) {
            for (nint i = 0; i < n; i++) {
                long* g = (long*)(agg + grp[i]);
                g[0] = g[0] + qty[i]; g[1] = g[1] + ext[i]; g[2] = g[2] + dp[i]; g[3] = g[3] + ch[i];
                g[4] = g[4] + disc[i]; g[5] = g[5] + 1;
            }
        } else {
            nint k = SelBetween(ship, n, int.MinValue, cut, 0, sel);
            for (nint j = 0; j < k; j++) {
                nint i = sel[j];
                long* g = (long*)(agg + grp[i]);
                g[0] = g[0] + qty[i]; g[1] = g[1] + ext[i]; g[2] = g[2] + dp[i]; g[3] = g[3] + ch[i];
                g[4] = g[4] + disc[i]; g[5] = g[5] + 1;
            }
        }
    }
}
#endif
