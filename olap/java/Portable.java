// v7 : niveau portable des primitives à deux niveaux du banc OLAP en Java (classe Level du binaire olap_p). Aucune
// vectorisation explicite : le compilateur à la volée vectorise ce qu'il sait vectoriser.
final class Level {
    static final String LEVEL = "p";
    static final int SEARCH_STEP = 0;  // pas de recherche par 64 positions à ce niveau

    static long searchCandidates(long p, int m, byte c0, byte c1) { return 0; }

    /** Décodage : une routine par largeur, engendrée (GenUnpack.java écrit UnpackGen.java). */
    static void unpack(long in, int[] out, int off, int n, int base, int w) { UnpackGen.unpack(in, out, off, n, base, w); }

    /** Deltas : out[off..off + n) porte les écarts d'un vecteur ; il reçoit ses valeurs, la première étant celle du
     *  jalon. */
    static void prefixSum(int[] out, int off, int n, int first) {
        int v = first;
        out[off] = first;
        for (int i = off + 1; i < off + n; i++) {
            v += out[i];
            out[i] = v;
        }
    }

    /** Produit scalaire de deux vecteurs de VK, en simple précision, lus à leurs adresses ; il sert aux normes. Huit
     *  voies : la composante k va à l'accumulateur k mod 8. */
    static float dot(long a, long b) {
        float s0 = 0, s1 = 0, s2 = 0, s3 = 0, s4 = 0, s5 = 0, s6 = 0, s7 = 0;
        for (int k = 0; k < 4 * Olap.VK_DIM; k += 32) {
            s0 += Olap.getFloat(a + k) * Olap.getFloat(b + k);
            s1 += Olap.getFloat(a + k + 4) * Olap.getFloat(b + k + 4);
            s2 += Olap.getFloat(a + k + 8) * Olap.getFloat(b + k + 8);
            s3 += Olap.getFloat(a + k + 12) * Olap.getFloat(b + k + 12);
            s4 += Olap.getFloat(a + k + 16) * Olap.getFloat(b + k + 16);
            s5 += Olap.getFloat(a + k + 20) * Olap.getFloat(b + k + 20);
            s6 += Olap.getFloat(a + k + 24) * Olap.getFloat(b + k + 24);
            s7 += Olap.getFloat(a + k + 28) * Olap.getFloat(b + k + 28);
        }
        // réduction par moitiés : les voies j et j + 4, puis j et j + 2, puis 0 et 1
        return ((s0 + s4) + (s2 + s6)) + ((s1 + s5) + (s3 + s7));
    }
    static final int VK_FRONT = 2;  // requêtes menées de front devant une tranche
    /** Tranche transposée (SPEC, 4.9) : t porte les VK_TILE vecteurs d'une tranche, lus à partir de l'adresse v,
     *  composante par composante (t[k * VK_TILE + j] = composante k du vecteur j), une tranche incomplète complétée
     *  par des zéros. La copie va rangée par rangée ; work ne sert qu'au niveau spécialisé. */
    static void transpose(long v, int n, float[] t, int[] work) {
        for (int k = 0; k < Olap.VK_DIM; k++) {
            final int o = k * Olap.VK_TILE;
            for (int j = 0; j < n; j++) t[o + j] = Olap.getFloat(v + 4L * (j * Olap.VK_DIM + k));
            for (int j = n; j < Olap.VK_TILE; j++) t[o + j] = 0;
        }
    }
    /** Distances d'une requête, qui commence en q[qo], aux VK_TILE vecteurs de la tranche. Le compilateur à la volée
     *  ne vectorise pas la rangée ; la tranche est donc parcourue quatre vecteurs à la fois, voisins dans chaque
     *  rangée : leurs accumulateurs restent dans des registres, multiplication et addition fusionnées (Math.fma). Avec
     *  des accumulateurs en mémoire, un par vecteur, VK prend 2,5 fois plus de temps. */
    static void one(float[] t, float[] q, int qo, float[] norm, float qn, float[] dist) {
        for (int j = 0; j < Olap.VK_TILE; j += 4) {
            float a0 = 0, a1 = 0, a2 = 0, a3 = 0;
            for (int k = 0; k < Olap.VK_DIM; k++) {
                final float x = q[qo + k];
                final int o = k * Olap.VK_TILE + j;
                a0 = Math.fma(x, t[o], a0);
                a1 = Math.fma(x, t[o + 1], a1);
                a2 = Math.fma(x, t[o + 2], a2);
                a3 = Math.fma(x, t[o + 3], a3);
            }
            dist[j] = qn + norm[j] - 2.0f * a0;
            dist[j + 1] = qn + norm[j + 1] - 2.0f * a1;
            dist[j + 2] = qn + norm[j + 2] - 2.0f * a2;
            dist[j + 3] = qn + norm[j + 3] - 2.0f * a3;
        }
    }
    /** Les mêmes, pour deux requêtes qui se suivent, menées de front : chaque case de la tranche, lue une fois, sert
     *  les deux ; huit accumulateurs. */
    static void front(float[] t, float[] q, int qo, float[] norm, float[] qn, int qi, float[] dist) {
        final float n0 = qn[qi], n1 = qn[qi + 1];
        for (int j = 0; j < Olap.VK_TILE; j += 4) {
            float a0 = 0, a1 = 0, a2 = 0, a3 = 0, b0 = 0, b1 = 0, b2 = 0, b3 = 0;
            for (int k = 0; k < Olap.VK_DIM; k++) {
                final float x = q[qo + k], y = q[qo + Olap.VK_DIM + k];
                final int o = k * Olap.VK_TILE + j;
                final float r0 = t[o], r1 = t[o + 1], r2 = t[o + 2], r3 = t[o + 3];
                a0 = Math.fma(x, r0, a0);
                a1 = Math.fma(x, r1, a1);
                a2 = Math.fma(x, r2, a2);
                a3 = Math.fma(x, r3, a3);
                b0 = Math.fma(y, r0, b0);
                b1 = Math.fma(y, r1, b1);
                b2 = Math.fma(y, r2, b2);
                b3 = Math.fma(y, r3, b3);
            }
            dist[j] = n0 + norm[j] - 2.0f * a0;
            dist[j + 1] = n0 + norm[j + 1] - 2.0f * a1;
            dist[j + 2] = n0 + norm[j + 2] - 2.0f * a2;
            dist[j + 3] = n0 + norm[j + 3] - 2.0f * a3;
            dist[Olap.VK_TILE + j] = n1 + norm[j] - 2.0f * b0;
            dist[Olap.VK_TILE + j + 1] = n1 + norm[j + 1] - 2.0f * b1;
            dist[Olap.VK_TILE + j + 2] = n1 + norm[j + 2] - 2.0f * b2;
            dist[Olap.VK_TILE + j + 3] = n1 + norm[j + 3] - 2.0f * b3;
        }
    }
    /** Les distances d'une requête (à partir de dist[o]) aux n vecteurs d'une tranche, dont le premier a l'identifiant
     *  id, devant ses dix meilleurs, qui commencent en b : dans l'ordre des identifiants, comme si les vecteurs
     *  étaient venus un par un. */
    static void offer(float[] dist, int o, int n, int id, float[] bd, int[] bi, int b) {
        for (int i = 0; i < n; i++) {
            final float d = dist[o + i];
            if (Olap.VK.before(d, id + i, bd[b + Olap.VK_K - 1], bi[b + Olap.VK_K - 1])) Olap.VK.insert(bd, bi, b, d, id + i);
        }
    }

    /** Expressions de T1 sur un vecteur : prix remisé, prix taxé, groupe. */
    static void t1Expr(int[] ext, int[] disc, int[] tax, int[] rf, int[] ls, long[] x, long[] y, int[] g, int n) {
        for (int i = 0; i < n; i++) x[i] = (long) ext[i] * (100 - disc[i]);
        for (int i = 0; i < n; i++) y[i] = x[i] * (100 + tax[i]);
        for (int i = 0; i < n; i++) g[i] = rf[i] * 2 + ls[i];
    }
    /** Hachage d'un vecteur de clés de 32 bits, puis de 64 bits lues à une adresse. */
    static void hashKeys(int[] key, int n, long[] h) {
        for (int i = 0; i < n; i++) h[i] = Olap.hash64(key[i]);
    }
    static void hashLongs(long v, int n, long[] h) {
        for (int i = 0; i < n; i++) h[i] = Olap.hash64(Olap.getLong(v + 8L * i));
    }

    /** 1 si x est entre lo et lo + lim - 1, 0 sinon ; sans branchement : le signe d'une soustraction sur 64 bits. */
    private static long inRange(int x, int lo, long lim) {
        return (((x - lo) & 0xFFFFFFFFL) - lim) >>> 63;
    }
    /** Sélection. Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises. */
    static int selBetween(int[] v, int n, int lo, int hi, int base, int[] pos) {
        final long lim = ((hi - lo) & 0xFFFFFFFFL) + 1;
        long k = 0;
        for (int i = 0; i < n; i++) {
            Olap.set(pos, k, base + i);
            k += inRange(v[i], lo, lim);
        }
        return (int) k;
    }
    /** Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi. */
    static int keepBetween(int[] v, int[] posIn, int[] payIn, int n, int lo, int hi, int[] posOut, int[] payOut) {
        final long lim = ((hi - lo) & 0xFFFFFFFFL) + 1;
        long k = 0;
        for (int i = 0; i < n; i++) {
            Olap.set(posOut, k, posIn[i]);
            Olap.set(payOut, k, payIn[i]);
            k += inRange(v[i], lo, lim);
        }
        return (int) k;
    }

    /**
     * Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes (huit cases par groupe) ; ship non
     * nul : seules comptent les lignes dont la date ne dépasse pas cut (vecteur de sélection dans sel).
     */
    static void t1Aggregate(long[] agg, int[] grp, int[] qty, int[] ext, int[] disc, long[] dp, long[] ch, int[] ship, int cut, int n,
            int[] sel) {
        if (ship == null) {
            for (int i = 0; i < n; i++) add(agg, grp[i] * 8, qty[i], ext[i], dp[i], ch[i], disc[i]);
        } else {
            final int k = selBetween(ship, n, Integer.MIN_VALUE, cut, 0, sel);
            for (int j = 0; j < k; j++) {
                final long i = sel[j], g = (long) Olap.at(grp, i) << 3;
                Olap.set(agg, g, Olap.at(agg, g) + Olap.at(qty, i));
                Olap.set(agg, g + 1, Olap.at(agg, g + 1) + Olap.at(ext, i));
                Olap.set(agg, g + 2, Olap.at(agg, g + 2) + Olap.at(dp, i));
                Olap.set(agg, g + 3, Olap.at(agg, g + 3) + Olap.at(ch, i));
                Olap.set(agg, g + 4, Olap.at(agg, g + 4) + Olap.at(disc, i));
                Olap.set(agg, g + 5, Olap.at(agg, g + 5) + 1);
            }
        }
    }
    private static void add(long[] agg, int g, int qty, int ext, long dp, long ch, int disc) {
        agg[g] += qty;
        agg[g + 1] += ext;
        agg[g + 2] += dp;
        agg[g + 3] += ch;
        agg[g + 4] += disc;
        agg[g + 5]++;
    }
}
