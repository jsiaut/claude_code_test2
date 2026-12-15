// v7 : niveau spécialisé des primitives à deux niveaux du banc OLAP en Java (classe Level du binaire olap_s ;
// olap/SPEC.md, 7) : AVX-512 par l'API vectorielle (jdk.incubator.vector). Même plan, mêmes structures, mêmes
// fonctions de hachage.
//
//   0. décodage : seize valeurs à la fois, par permutation d'octets et décalages variables ;
//   1. sélection : comparaison de 16 valeurs et compression des positions retenues ;
//   2. agrégation de T1 : sommes masquées par groupe, huit lignes à la fois ;
//   3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois ;
//   4. expressions de T1 et hachage des clés, huit lignes à la fois ;
//   5. VK : la tranche transposée par registres, quatre requêtes de front, le masque d'une comparaison ; pour les
//      normes, le produit scalaire à seize voies dans un registre, multiplication et addition fusionnées ;
//   6. somme préfixe des blocs en deltas : seize valeurs à la fois, par décalages de voies.
//
// Le langage n'offre ni écriture non temporelle ni préchargement : la répartition et les sondes restent celles du
// niveau portable. Ce sont deux manques.
import java.nio.ByteOrder;
import jdk.incubator.vector.ByteVector;
import jdk.incubator.vector.FloatVector;
import jdk.incubator.vector.IntVector;
import jdk.incubator.vector.LongVector;
import jdk.incubator.vector.VectorMask;
import jdk.incubator.vector.VectorOperators;
import jdk.incubator.vector.VectorShuffle;
import jdk.incubator.vector.VectorSpecies;

final class Level {
    static final String LEVEL = "s";
    static final int SEARCH_STEP = 64;

    static final VectorSpecies<Integer> I16 = IntVector.SPECIES_512, I8 = IntVector.SPECIES_256;
    static final VectorSpecies<Long> L8 = LongVector.SPECIES_512;
    static final VectorSpecies<Byte> B64 = ByteVector.SPECIES_512;
    static final VectorSpecies<Float> F16 = FloatVector.SPECIES_512;

    // ------------------------------------------------------------------------------------------------ 0. décodage
    // Seize valeurs à la fois (largeur de 25 bits au plus) : elles occupent 2 x largeur octets ; une permutation
    // d'octets amène dans chaque voie de 32 bits les 4 octets où commence sa valeur, un décalage variable la cale, un
    // masque la borne. Au-delà de 25 bits : huit valeurs à la fois dans des voies de 64 bits. Chaque pas lit 64
    // octets : les colonnes sont chargées avec cette marge.
    @SuppressWarnings({"unchecked", "rawtypes"})
    static final VectorShuffle<Byte>[] IDX = new VectorShuffle[33];
    static final IntVector[] SH32 = new IntVector[33];
    static final LongVector[] SH64 = new LongVector[33];
    static {
        for (int w = 1; w <= 32; w++) {
            final int lanes = w <= 25 ? 16 : 8, size = 64 / lanes;
            final int[] idx = new int[64], sh32 = new int[16];
            final long[] sh64 = new long[8];
            for (int j = 0; j < lanes; j++) {
                for (int k = 0; k < size; k++) idx[size * j + k] = (j * w >> 3) + k;
                if (w <= 25) sh32[j] = j * w & 7; else sh64[j] = j * w & 7;
            }
            IDX[w] = VectorShuffle.fromArray(B64, idx, 0);
            SH32[w] = IntVector.fromArray(I16, sh32, 0);
            SH64[w] = LongVector.fromArray(L8, sh64, 0);
        }
    }
    static void unpack(long in, int[] out, int off, int n, int base, int w) {
        final VectorShuffle<Byte> idx = IDX[w];
        if (w <= 25) {
            final IntVector sh = SH32[w];
            final int mask = (1 << w) - 1;
            for (int i = off, end = off + n; i < end; i += 16, in += 2L * w) {
                final IntVector x = ByteVector.fromMemorySegment(B64, Olap.MEM, in, ByteOrder.LITTLE_ENDIAN).rearrange(idx).reinterpretAsInts();
                x.lanewise(VectorOperators.LSHR, sh).and(mask).add(base).intoArray(out, i);
            }
        } else {
            final LongVector sh = SH64[w];
            final long mask = (1L << w) - 1;
            for (int i = off, end = off + n; i < end; i += 8, in += w) {
                final LongVector x = ByteVector.fromMemorySegment(B64, Olap.MEM, in, ByteOrder.LITTLE_ENDIAN).rearrange(idx).reinterpretAsLongs();
                ((IntVector) x.lanewise(VectorOperators.LSHR, sh).and(mask).convertShape(VectorOperators.L2I, I8, 0)).add(base).intoArray(out, i);
            }
        }
    }

    // ------------------------------------------------------------------------------------------------ 1. sélection
    /** Masque des valeurs de v[i..i+16) comprises entre lo et hi, limité aux n - i valeurs qui restent. */
    private static VectorMask<Integer> between(int[] v, int i, int n, int lo, int hi) {
        final IntVector x = IntVector.fromArray(I16, v, i);
        final VectorMask<Integer> m = x.compare(VectorOperators.GE, lo).and(x.compare(VectorOperators.LE, hi));
        return n - i >= 16 ? m : m.and(VectorMask.fromLong(I16, (1L << (n - i)) - 1));
    }
    /** Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises. */
    static int selBetween(int[] v, int n, int lo, int hi, int base, int[] pos) {
        IntVector idx = IntVector.broadcast(I16, base).addIndex(1);
        int k = 0;
        for (int i = 0; i < n; i += 16) {
            final VectorMask<Integer> m = between(v, i, n, lo, hi);
            idx.compress(m).intoArray(pos, k);
            k += m.trueCount();
            idx = idx.add(16);
        }
        return k;
    }
    /** Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi. */
    static int keepBetween(int[] v, int[] posIn, int[] payIn, int n, int lo, int hi, int[] posOut, int[] payOut) {
        int k = 0;
        for (int i = 0; i < n; i += 16) {
            final VectorMask<Integer> m = between(v, i, n, lo, hi);
            IntVector.fromArray(I16, posIn, i).compress(m).intoArray(posOut, k);
            IntVector.fromArray(I16, payIn, i).compress(m).intoArray(payOut, k);
            k += m.trueCount();
        }
        return k;
    }

    // ------------------------------------------------------------------------------------------------ 2. agrégation de T1
    // Huit lignes à la fois : pour chacun des six groupes, un masque et cinq additions masquées. Les accumulateurs
    // sont des voies d'un tableau de travail du fil appelant (six groupes de cinq sommes de huit voies).
    private static final ThreadLocal<long[]> ACC = ThreadLocal.withInitial(() -> new long[6 * 5 * 8]);

    static void t1Aggregate(long[] agg, int[] grp, int[] qty, int[] ext, int[] disc, long[] dp, long[] ch, int[] ship, int cut, int n,
            int[] sel) {
        final long[] acc = ACC.get();
        java.util.Arrays.fill(acc, 0);
        final int[] cnt = new int[6];
        for (int i = 0; i < n; i += 8) {
            VectorMask<Integer> live = n - i >= 8 ? I8.maskAll(true) : VectorMask.fromLong(I8, (1L << (n - i)) - 1);
            if (ship != null) live = live.and(IntVector.fromArray(I8, ship, i).compare(VectorOperators.LE, cut));
            final IntVector g8 = IntVector.fromArray(I8, grp, i);
            final LongVector q = (LongVector) IntVector.fromArray(I8, qty, i).convertShape(VectorOperators.I2L, L8, 0);
            final LongVector e = (LongVector) IntVector.fromArray(I8, ext, i).convertShape(VectorOperators.I2L, L8, 0);
            final LongVector d = (LongVector) IntVector.fromArray(I8, disc, i).convertShape(VectorOperators.I2L, L8, 0);
            final LongVector x = LongVector.fromArray(L8, dp, i), y = LongVector.fromArray(L8, ch, i);
            for (int g = 0; g < 6; g++) {
                final VectorMask<Integer> m32 = g8.compare(VectorOperators.EQ, g).and(live);
                final VectorMask<Long> m = m32.cast(L8);
                final int o = g * 40;
                LongVector.fromArray(L8, acc, o).add(q, m).intoArray(acc, o);
                LongVector.fromArray(L8, acc, o + 8).add(e, m).intoArray(acc, o + 8);
                LongVector.fromArray(L8, acc, o + 16).add(x, m).intoArray(acc, o + 16);
                LongVector.fromArray(L8, acc, o + 24).add(y, m).intoArray(acc, o + 24);
                LongVector.fromArray(L8, acc, o + 32).add(d, m).intoArray(acc, o + 32);
                cnt[g] += m32.trueCount();
            }
        }
        for (int g = 0; g < 6; g++) {
            for (int j = 0; j < 5; j++) {
                long sum = 0;
                for (int l = 0; l < 8; l++) sum += acc[g * 40 + j * 8 + l];
                agg[g * 8 + j] += sum;
            }
            agg[g * 8 + 5] += cnt[g];
        }
    }

    // ------------------------------------------------------------------------------------------------ 4. expressions, hachage
    private static LongVector widen(int[] v, int i) {
        return (LongVector) IntVector.fromArray(I8, v, i).convertShape(VectorOperators.I2L, L8, 0);
    }
    /** Expressions de T1 sur un vecteur, huit lignes à la fois : prix remisé, prix taxé, groupe. */
    static void t1Expr(int[] ext, int[] disc, int[] tax, int[] rf, int[] ls, long[] x, long[] y, int[] g, int n) {
        for (int i = 0; i < n; i += 8) {
            final LongVector xv = widen(ext, i).mul(widen(disc, i).neg().add(100));
            xv.intoArray(x, i);
            xv.mul(widen(tax, i).add(100)).intoArray(y, i);
            IntVector.fromArray(I8, rf, i).lanewise(VectorOperators.LSHL, 1).add(IntVector.fromArray(I8, ls, i)).intoArray(g, i);
        }
    }
    /** Hachage d'un vecteur de clés de 32 bits, huit à la fois. */
    static void hashKeys(int[] key, int n, long[] h) {
        for (int i = 0; i < n; i += 8) {
            final LongVector k = widen(key, i).mul(Olap.K1);
            k.lanewise(VectorOperators.XOR, k.lanewise(VectorOperators.LSHR, 32)).intoArray(h, i);
        }
    }
    /** Hachage d'un vecteur de clés de 64 bits lues à une adresse : huit à la fois, puis le reste une à une. */
    static void hashLongs(long v, int n, long[] h) {
        int i = 0;
        for (; i + 8 <= n; i += 8) {
            final LongVector k = LongVector.fromMemorySegment(L8, Olap.MEM, v + 8L * i, ByteOrder.LITTLE_ENDIAN).mul(Olap.K1);
            k.lanewise(VectorOperators.XOR, k.lanewise(VectorOperators.LSHR, 32)).intoArray(h, i);
        }
        for (; i < n; i++) h[i] = Olap.hash64(Olap.getLong(v + 8L * i));
    }

    // ------------------------------------------------------------------------------------------------ 3. sous-chaînes
    /** Candidates parmi les 64 positions qui partent de p : premier octet de l'aiguille en p + i, dernier en p + i + m - 1. */
    static long searchCandidates(long p, int m, byte c0, byte c1) {
        return ByteVector.fromMemorySegment(B64, Olap.MEM, p, ByteOrder.LITTLE_ENDIAN).eq(c0).toLong()
                & ByteVector.fromMemorySegment(B64, Olap.MEM, p + m - 1, ByteOrder.LITTLE_ENDIAN).eq(c1).toLong();
    }

    // ------------------------------------------------------------------------------------------------ 5. VK
    private static FloatVector floats(long a) { return FloatVector.fromMemorySegment(F16, Olap.MEM, a, ByteOrder.LITTLE_ENDIAN); }
    /** Produit scalaire de deux vecteurs de VK lus à leurs adresses : seize voies dans un registre, multiplication et
     *  addition fusionnées. */
    static float dot(long a, long b) {
        FloatVector s = FloatVector.zero(F16);
        for (int k = 0; k < 4 * Olap.VK_DIM; k += 64) s = floats(a + k).fma(floats(b + k), s);
        return s.reduceLanes(VectorOperators.ADD);
    }
    static final int VK_FRONT = 4;  // requêtes menées de front devant une tranche
    // Tranche transposée (SPEC, 4.9) : t porte les 64 vecteurs d'une tranche composante par composante, quatre
    // registres par rangée. Seize vecteurs sur seize composantes se transposent dans les registres : voies entrelacées
    // par paires, puis par quatre, puis quarts de registre échangés ; chaque étape est une permutation de deux
    // registres, dont voici les indices (16 et plus : le second registre). Les flottants y sont menés comme des
    // entiers, leurs bits : les indices sont alors lus tels quels.
    static final IntVector PAIRS_LOW = indexes(0, 16, 1, 17, 4, 20, 5, 21, 8, 24, 9, 25, 12, 28, 13, 29);
    static final IntVector PAIRS_HIGH = indexes(2, 18, 3, 19, 6, 22, 7, 23, 10, 26, 11, 27, 14, 30, 15, 31);
    static final IntVector FOURS_LOW = indexes(0, 1, 16, 17, 4, 5, 20, 21, 8, 9, 24, 25, 12, 13, 28, 29);
    static final IntVector FOURS_HIGH = indexes(2, 3, 18, 19, 6, 7, 22, 23, 10, 11, 26, 27, 14, 15, 30, 31);
    static final IntVector EVEN = indexes(0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27);
    static final IntVector ODD = indexes(4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31);
    static final long VK_BYTES = 4L * Olap.VK_DIM;  // octets d'un vecteur
    private static IntVector indexes(int... i) { return IntVector.fromArray(I16, i, 0); }
    private static IntVector bits(long a) { return IntVector.fromMemorySegment(I16, Olap.MEM, a, ByteOrder.LITTLE_ENDIAN); }
    // Le compilateur à la volée n'intègre les opérations vectorielles que dans des méthodes courtes, et un registre
    // qui passe d'une méthode à l'autre devient un objet. La transposition est donc en deux méthodes courtes, qui se
    // passent leurs seize registres par un tableau de travail (d'un seul tenant : VK 108 ms au lieu de 87).
    /** Quatre vecteurs qui se suivent à partir de l'adresse p, sur seize composantes, entrelacés par paires puis par
     *  quatre : quatre registres, écrits en u[o], u[o + 16], u[o + 32] et u[o + 48]. */
    private static void weave(long p, int[] u, int o) {
        final IntVector r0 = bits(p), r1 = bits(p + VK_BYTES), r2 = bits(p + 2 * VK_BYTES), r3 = bits(p + 3 * VK_BYTES);
        final IntVector lo01 = PAIRS_LOW.selectFrom(r0, r1), hi01 = PAIRS_HIGH.selectFrom(r0, r1);
        final IntVector lo23 = PAIRS_LOW.selectFrom(r2, r3), hi23 = PAIRS_HIGH.selectFrom(r2, r3);
        FOURS_LOW.selectFrom(lo01, lo23).intoArray(u, o);
        FOURS_HIGH.selectFrom(lo01, lo23).intoArray(u, o + 16);
        FOURS_LOW.selectFrom(hi01, hi23).intoArray(u, o + 32);
        FOURS_HIGH.selectFrom(hi01, hi23).intoArray(u, o + 48);
    }
    /** Quarts de registre échangés entre les quatre registres u[c], u[c + 64], u[c + 128] et u[c + 192], un par
     *  groupe de quatre vecteurs : quatre rangées de la tranche, écrites en o, o + 4 rangées, o + 8 et o + 12. */
    private static void quarters(int[] u, int c, float[] t, int o) {
        final IntVector a = IntVector.fromArray(I16, u, c), b = IntVector.fromArray(I16, u, c + 64);
        final IntVector e = IntVector.fromArray(I16, u, c + 128), d = IntVector.fromArray(I16, u, c + 192);
        final IntVector abLo = EVEN.selectFrom(a, b), abHi = ODD.selectFrom(a, b);
        final IntVector edLo = EVEN.selectFrom(e, d), edHi = ODD.selectFrom(e, d);
        EVEN.selectFrom(abLo, edLo).reinterpretAsFloats().intoArray(t, o);
        EVEN.selectFrom(abHi, edHi).reinterpretAsFloats().intoArray(t, o + 4 * Olap.VK_TILE);
        ODD.selectFrom(abLo, edLo).reinterpretAsFloats().intoArray(t, o + 8 * Olap.VK_TILE);
        ODD.selectFrom(abHi, edHi).reinterpretAsFloats().intoArray(t, o + 12 * Olap.VK_TILE);
    }
    static void transpose(long v, int n, float[] t, int[] work) {
        if (n < Olap.VK_TILE) {  // tranche incomplète, la dernière d'une table : copie, complétée par des zéros
            for (int k = 0; k < Olap.VK_DIM; k++) {
                final int o = k * Olap.VK_TILE;
                for (int j = 0; j < n; j++) t[o + j] = Olap.getFloat(v + 4L * (j * Olap.VK_DIM + k));
                for (int j = n; j < Olap.VK_TILE; j++) t[o + j] = 0;
            }
            return;
        }
        for (int jb = 0; jb < Olap.VK_TILE; jb += 16) {
            for (int kb = 0; kb < Olap.VK_DIM; kb += 16) {
                final long p = v + jb * VK_BYTES + 4L * kb;
                for (int g = 0; g < 4; g++) weave(p + 4 * g * VK_BYTES, work, 64 * g);
                final int o = kb * Olap.VK_TILE + jb;
                for (int c = 0; c < 4; c++) quarters(work, 16 * c, t, o + c * Olap.VK_TILE);
            }
        }
    }
    /** Les produits d'une requête, écrits en dist[o], deviennent ses distances : norme de la requête + normes des
     *  vecteurs - 2 x produits. Une méthode à part, pour la même raison. */
    private static void finish(float[] dist, int o, float[] norm, float qn) {
        final FloatVector n = FloatVector.broadcast(F16, qn), two = FloatVector.broadcast(F16, -2.0f);
        for (int i = 0; i < Olap.VK_TILE; i += 16) {
            two.fma(FloatVector.fromArray(F16, dist, o + i), n.add(FloatVector.fromArray(F16, norm, i))).intoArray(dist, o + i);
        }
    }
    /** Distances d'une requête, qui commence en q[qo], aux 64 vecteurs de la tranche. Chaque composante de la requête,
     *  diffusée dans un registre, multiplie une rangée de t ; quatre registres d'accumulateurs sont ses 64 produits
     *  scalaires, sans réduction. */
    static void one(float[] t, float[] q, int qo, float[] norm, float qn, float[] dist) {
        FloatVector a0 = FloatVector.zero(F16), a1 = a0, a2 = a0, a3 = a0;
        for (int k = 0; k < Olap.VK_DIM; k++) {
            final int o = k * Olap.VK_TILE;
            final FloatVector x = FloatVector.broadcast(F16, q[qo + k]);
            a0 = x.fma(FloatVector.fromArray(F16, t, o), a0);
            a1 = x.fma(FloatVector.fromArray(F16, t, o + 16), a1);
            a2 = x.fma(FloatVector.fromArray(F16, t, o + 32), a2);
            a3 = x.fma(FloatVector.fromArray(F16, t, o + 48), a3);
        }
        a0.intoArray(dist, 0);
        a1.intoArray(dist, 16);
        a2.intoArray(dist, 32);
        a3.intoArray(dist, 48);
        finish(dist, 0, norm, qn);
    }
    /** Les mêmes, pour quatre requêtes qui se suivent, menées de front : chaque rangée, lue une fois, sert les quatre.
     *  Les requêtes sont lues dans un tableau du tas : lues à leurs adresses, la méthode dépasse ce que le compilateur
     *  à la volée intègre, et ses seize accumulateurs deviennent des objets (VK : 1,7 s). */
    static void front(float[] t, float[] q, int qo, float[] norm, float[] qn, int qi, float[] dist) {
        FloatVector a0 = FloatVector.zero(F16), a1 = a0, a2 = a0, a3 = a0, b0 = a0, b1 = a0, b2 = a0, b3 = a0;
        FloatVector c0 = a0, c1 = a0, c2 = a0, c3 = a0, d0 = a0, d1 = a0, d2 = a0, d3 = a0;
        for (int k = 0; k < Olap.VK_DIM; k++) {
            final int o = k * Olap.VK_TILE;
            final FloatVector t0 = FloatVector.fromArray(F16, t, o), t1 = FloatVector.fromArray(F16, t, o + 16);
            final FloatVector t2 = FloatVector.fromArray(F16, t, o + 32), t3 = FloatVector.fromArray(F16, t, o + 48);
            FloatVector x = FloatVector.broadcast(F16, q[qo + k]);
            a0 = x.fma(t0, a0);
            a1 = x.fma(t1, a1);
            a2 = x.fma(t2, a2);
            a3 = x.fma(t3, a3);
            x = FloatVector.broadcast(F16, q[qo + Olap.VK_DIM + k]);
            b0 = x.fma(t0, b0);
            b1 = x.fma(t1, b1);
            b2 = x.fma(t2, b2);
            b3 = x.fma(t3, b3);
            x = FloatVector.broadcast(F16, q[qo + 2 * Olap.VK_DIM + k]);
            c0 = x.fma(t0, c0);
            c1 = x.fma(t1, c1);
            c2 = x.fma(t2, c2);
            c3 = x.fma(t3, c3);
            x = FloatVector.broadcast(F16, q[qo + 3 * Olap.VK_DIM + k]);
            d0 = x.fma(t0, d0);
            d1 = x.fma(t1, d1);
            d2 = x.fma(t2, d2);
            d3 = x.fma(t3, d3);
        }
        a0.intoArray(dist, 0);
        a1.intoArray(dist, 16);
        a2.intoArray(dist, 32);
        a3.intoArray(dist, 48);
        b0.intoArray(dist, 64);
        b1.intoArray(dist, 80);
        b2.intoArray(dist, 96);
        b3.intoArray(dist, 112);
        c0.intoArray(dist, 128);
        c1.intoArray(dist, 144);
        c2.intoArray(dist, 160);
        c3.intoArray(dist, 176);
        d0.intoArray(dist, 192);
        d1.intoArray(dist, 208);
        d2.intoArray(dist, 224);
        d3.intoArray(dist, 240);
        for (int z = 0; z < VK_FRONT; z++) finish(dist, z * Olap.VK_TILE, norm, qn[qi + z]);
    }
    /** Les distances d'une requête (à partir de dist[o]) aux n vecteurs d'une tranche, dont le premier a l'identifiant
     *  id, devant ses dix meilleurs, qui commencent en b : le masque de celles qui ne dépassent pas celle du dixième,
     *  puis ses bits dans l'ordre des identifiants, comme si les vecteurs étaient venus un par un. */
    static void offer(float[] dist, int o, int n, int id, float[] bd, int[] bi, int b) {
        final FloatVector w = FloatVector.broadcast(F16, bd[b + Olap.VK_K - 1]);
        long m = FloatVector.fromArray(F16, dist, o).compare(VectorOperators.LE, w).toLong()
                | FloatVector.fromArray(F16, dist, o + 16).compare(VectorOperators.LE, w).toLong() << 16
                | FloatVector.fromArray(F16, dist, o + 32).compare(VectorOperators.LE, w).toLong() << 32
                | FloatVector.fromArray(F16, dist, o + 48).compare(VectorOperators.LE, w).toLong() << 48;
        if (n < Olap.VK_TILE) m &= (1L << n) - 1;
        for (; m != 0; m &= m - 1) {
            final int i = Long.numberOfTrailingZeros(m);
            final float d = dist[o + i];
            if (Olap.VK.before(d, id + i, bd[b + Olap.VK_K - 1], bi[b + Olap.VK_K - 1])) Olap.VK.insert(bd, bi, b, d, id + i);
        }
    }

    // ------------------------------------------------------------------------------------------------ 6. somme préfixe
    // Décalage des voies de 1, 2, 4 et 8 rangs vers le haut : une permutation, dont un masque met à zéro les premières voies.
    @SuppressWarnings({"unchecked", "rawtypes"})
    static final VectorShuffle<Integer>[] UP = new VectorShuffle[4];
    @SuppressWarnings({"unchecked", "rawtypes"})
    static final VectorMask<Integer>[] KEEP = new VectorMask[4];
    static final VectorShuffle<Integer> LAST = VectorShuffle.fromOp(I16, j -> 15);
    static {
        for (int s = 0; s < 4; s++) {
            final int k = 1 << s;
            UP[s] = VectorShuffle.fromOp(I16, j -> j >= k ? j - k : j);
            KEEP[s] = VectorMask.fromLong(I16, (0xFFFFL << k) & 0xFFFFL);
        }
    }
    /** Deltas : out[off..off + n) porte les écarts d'un vecteur ; il reçoit ses valeurs, la première étant celle du
     *  jalon. Seize valeurs à la fois : quatre additions du registre décalé de 1, 2, 4 puis 8 voies, plus la dernière
     *  valeur du registre d'avant. Écrit des groupes entiers de 16. */
    static void prefixSum(int[] out, int off, int n, int first) {
        out[off] = first;
        final VectorShuffle<Integer> u1 = UP[0], u2 = UP[1], u4 = UP[2], u8 = UP[3];
        final VectorMask<Integer> k1 = KEEP[0], k2 = KEEP[1], k4 = KEEP[2], k8 = KEEP[3];
        IntVector carry = IntVector.zero(I16);
        for (int i = off, end = off + n; i < end; i += 16) {
            IntVector x = IntVector.fromArray(I16, out, i);
            x = x.add(x.rearrange(u1, k1));
            x = x.add(x.rearrange(u2, k2));
            x = x.add(x.rearrange(u4, k4));
            x = x.add(x.rearrange(u8, k8));
            x = x.add(carry);
            x.intoArray(out, i);
            carry = x.rearrange(LAST);
        }
    }
}
