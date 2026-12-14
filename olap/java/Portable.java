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

    /** Produit scalaire de deux vecteurs de VK, en simple précision, lus à leurs adresses. Huit voies : la composante k
     *  va à l'accumulateur k mod 8. */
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
    /** Produits scalaires de la requête x et de chacun des n vecteurs d'une tranche, à partir de l'adresse v. Trois
     *  vecteurs à la fois : chaque composante de la requête, lue une fois, sert trois produits ; quatre voies par
     *  vecteur, multiplication et addition fusionnées (Math.fma) : douze chaînes, ce que le processeur mène de front.
     *  Le reste de la tranche, un vecteur à la fois. */
    static void dots(long x, long v, int n, float[] out) {
        int i = 0;
        for (; i + 3 <= n; i += 3) {
            final long u = v + 4L * Olap.VK_DIM * i, w = u + 4L * Olap.VK_DIM, z = w + 4L * Olap.VK_DIM;
            float a0 = 0, a1 = 0, a2 = 0, a3 = 0, b0 = 0, b1 = 0, b2 = 0, b3 = 0, c0 = 0, c1 = 0, c2 = 0, c3 = 0;
            for (int k = 0; k < 4 * Olap.VK_DIM; k += 16) {
                final float x0 = Olap.getFloat(x + k), x1 = Olap.getFloat(x + k + 4);
                final float x2 = Olap.getFloat(x + k + 8), x3 = Olap.getFloat(x + k + 12);
                a0 = Math.fma(x0, Olap.getFloat(u + k), a0);
                b0 = Math.fma(x0, Olap.getFloat(w + k), b0);
                c0 = Math.fma(x0, Olap.getFloat(z + k), c0);
                a1 = Math.fma(x1, Olap.getFloat(u + k + 4), a1);
                b1 = Math.fma(x1, Olap.getFloat(w + k + 4), b1);
                c1 = Math.fma(x1, Olap.getFloat(z + k + 4), c1);
                a2 = Math.fma(x2, Olap.getFloat(u + k + 8), a2);
                b2 = Math.fma(x2, Olap.getFloat(w + k + 8), b2);
                c2 = Math.fma(x2, Olap.getFloat(z + k + 8), c2);
                a3 = Math.fma(x3, Olap.getFloat(u + k + 12), a3);
                b3 = Math.fma(x3, Olap.getFloat(w + k + 12), b3);
                c3 = Math.fma(x3, Olap.getFloat(z + k + 12), c3);
            }
            out[i] = (a0 + a2) + (a1 + a3);
            out[i + 1] = (b0 + b2) + (b1 + b3);
            out[i + 2] = (c0 + c2) + (c1 + c3);
        }
        for (; i < n; i++) out[i] = dot(x, v + 4L * Olap.VK_DIM * i);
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
