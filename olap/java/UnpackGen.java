// Code engendré par GenUnpack.java ; ne pas modifier.
final class UnpackGen {
    // Tables des petites largeurs : pour chaque octet, ses valeurs, une par entier de 32 bits.
    private static final long[] T1 = new long[256 * 4], T2 = new long[256 * 2], T4 = new long[256];
    static {
        for (int v = 0; v < 256; v++) {
            for (int j = 0; j < 4; j++) T1[4 * v + j] = (long) (v >> (2 * j) & 1) | (long) (v >> (2 * j + 1) & 1) << 32;
            for (int j = 0; j < 2; j++) T2[2 * v + j] = (long) (v >> (4 * j) & 3) | (long) (v >> (4 * j + 2) & 3) << 32;
            T4[v] = (long) (v & 15) | (long) (v >> 4) << 32;
        }
    }

    /** Décode n valeurs de largeur w, par groupes entiers de 64, de l'adresse in vers out[off..]. */
    static void unpack(long in, int[] out, int off, int n, int base, int w) {
        switch (w) {
            case 1 -> unpack1(in, out, off, n);
            case 2 -> unpack2(in, out, off, n);
            case 3 -> unpack3(in, out, off, n);
            case 4 -> unpack4(in, out, off, n);
            case 5 -> unpack5(in, out, off, n);
            case 6 -> unpack6(in, out, off, n);
            case 7 -> unpack7(in, out, off, n);
            case 8 -> unpack8(in, out, off, n);
            case 9 -> unpack9(in, out, off, n);
            case 10 -> unpack10(in, out, off, n);
            case 11 -> unpack11(in, out, off, n);
            case 12 -> unpack12(in, out, off, n);
            case 13 -> unpack13(in, out, off, n);
            case 14 -> unpack14(in, out, off, n);
            case 15 -> unpack15(in, out, off, n);
            case 16 -> unpack16(in, out, off, n);
            case 17 -> unpack17(in, out, off, n);
            case 18 -> unpack18(in, out, off, n);
            case 19 -> unpack19(in, out, off, n);
            case 20 -> unpack20(in, out, off, n);
            case 21 -> unpack21(in, out, off, n);
            case 22 -> unpack22(in, out, off, n);
            case 23 -> unpack23(in, out, off, n);
            case 24 -> unpack24(in, out, off, n);
            case 25 -> unpack25(in, out, off, n);
            case 26 -> unpack26(in, out, off, n);
            case 27 -> unpack27(in, out, off, n);
            case 28 -> unpack28(in, out, off, n);
            case 29 -> unpack29(in, out, off, n);
            case 30 -> unpack30(in, out, off, n);
            case 31 -> unpack31(in, out, off, n);
            case 32 -> unpack32(in, out, off, n);
            default -> throw new IllegalArgumentException();
        }
        if (base != 0) for (int i = off; i < off + n; i++) out[i] += base;
    }

    private static void unpack1(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; in += 8) {
            final long x = Olap.getLong(in);
            for (int s = 0; s < 64; s += 8, o += 32) {
                final long t = (x >>> s & 0xFF) << 5;
                Olap.setPair(out, o, Olap.word(T1, t));
                Olap.setPair(out, o + 8, Olap.word(T1, t + 8));
                Olap.setPair(out, o + 16, Olap.word(T1, t + 16));
                Olap.setPair(out, o + 24, Olap.word(T1, t + 24));
            }
        }
    }

    private static void unpack2(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; in += 8) {
            final long x = Olap.getLong(in);
            for (int s = 0; s < 64; s += 8, o += 16) {
                final long t = (x >>> s & 0xFF) << 4;
                Olap.setPair(out, o, Olap.word(T2, t));
                Olap.setPair(out, o + 8, Olap.word(T2, t + 8));
            }
        }
    }

    private static void unpack3(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 24) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            { final long x = w0; Olap.setPair(out, o, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w0 >>> 6); Olap.setPair(out, o + 8, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w0 >>> 12); Olap.setPair(out, o + 16, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w0 >>> 18); Olap.setPair(out, o + 24, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w0 >>> 24); Olap.setPair(out, o + 32, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w0 >>> 30); Olap.setPair(out, o + 40, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w0 >>> 36); Olap.setPair(out, o + 48, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w0 >>> 42); Olap.setPair(out, o + 56, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w0 >>> 48); Olap.setPair(out, o + 64, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w0 >>> 54); Olap.setPair(out, o + 72, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w0 >>> 60 | w1 << 4); Olap.setPair(out, o + 80, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 2); Olap.setPair(out, o + 88, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 8); Olap.setPair(out, o + 96, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 14); Olap.setPair(out, o + 104, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 20); Olap.setPair(out, o + 112, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 26); Olap.setPair(out, o + 120, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 32); Olap.setPair(out, o + 128, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 38); Olap.setPair(out, o + 136, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 44); Olap.setPair(out, o + 144, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 50); Olap.setPair(out, o + 152, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 56); Olap.setPair(out, o + 160, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w1 >>> 62 | w2 << 2); Olap.setPair(out, o + 168, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w2 >>> 4); Olap.setPair(out, o + 176, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w2 >>> 10); Olap.setPair(out, o + 184, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w2 >>> 16); Olap.setPair(out, o + 192, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w2 >>> 22); Olap.setPair(out, o + 200, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w2 >>> 28); Olap.setPair(out, o + 208, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w2 >>> 34); Olap.setPair(out, o + 216, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w2 >>> 40); Olap.setPair(out, o + 224, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w2 >>> 46); Olap.setPair(out, o + 232, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w2 >>> 52); Olap.setPair(out, o + 240, x & 0x7L | x << 29 & 0x700000000L); }
            { final long x = (w2 >>> 58); Olap.setPair(out, o + 248, x & 0x7L | x << 29 & 0x700000000L); }
        }
    }

    private static void unpack4(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; in += 8) {
            final long x = Olap.getLong(in);
            for (int s = 0; s < 64; s += 8, o += 8) {
                final long t = (x >>> s & 0xFF) << 3;
                Olap.setPair(out, o, Olap.word(T4, t));
            }
        }
    }

    private static void unpack5(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 40) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            { final long x = w0; Olap.setPair(out, o, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w0 >>> 10); Olap.setPair(out, o + 8, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w0 >>> 20); Olap.setPair(out, o + 16, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w0 >>> 30); Olap.setPair(out, o + 24, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w0 >>> 40); Olap.setPair(out, o + 32, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w0 >>> 50); Olap.setPair(out, o + 40, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w0 >>> 60 | w1 << 4); Olap.setPair(out, o + 48, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w1 >>> 6); Olap.setPair(out, o + 56, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w1 >>> 16); Olap.setPair(out, o + 64, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w1 >>> 26); Olap.setPair(out, o + 72, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w1 >>> 36); Olap.setPair(out, o + 80, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w1 >>> 46); Olap.setPair(out, o + 88, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w1 >>> 56 | w2 << 8); Olap.setPair(out, o + 96, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w2 >>> 2); Olap.setPair(out, o + 104, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w2 >>> 12); Olap.setPair(out, o + 112, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w2 >>> 22); Olap.setPair(out, o + 120, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w2 >>> 32); Olap.setPair(out, o + 128, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w2 >>> 42); Olap.setPair(out, o + 136, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w2 >>> 52); Olap.setPair(out, o + 144, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w2 >>> 62 | w3 << 2); Olap.setPair(out, o + 152, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w3 >>> 8); Olap.setPair(out, o + 160, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w3 >>> 18); Olap.setPair(out, o + 168, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w3 >>> 28); Olap.setPair(out, o + 176, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w3 >>> 38); Olap.setPair(out, o + 184, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w3 >>> 48); Olap.setPair(out, o + 192, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w3 >>> 58 | w4 << 6); Olap.setPair(out, o + 200, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w4 >>> 4); Olap.setPair(out, o + 208, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w4 >>> 14); Olap.setPair(out, o + 216, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w4 >>> 24); Olap.setPair(out, o + 224, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w4 >>> 34); Olap.setPair(out, o + 232, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w4 >>> 44); Olap.setPair(out, o + 240, x & 0x1fL | x << 27 & 0x1f00000000L); }
            { final long x = (w4 >>> 54); Olap.setPair(out, o + 248, x & 0x1fL | x << 27 & 0x1f00000000L); }
        }
    }

    private static void unpack6(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 48) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            { final long x = w0; Olap.setPair(out, o, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w0 >>> 12); Olap.setPair(out, o + 8, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w0 >>> 24); Olap.setPair(out, o + 16, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w0 >>> 36); Olap.setPair(out, o + 24, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w0 >>> 48); Olap.setPair(out, o + 32, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w0 >>> 60 | w1 << 4); Olap.setPair(out, o + 40, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w1 >>> 8); Olap.setPair(out, o + 48, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w1 >>> 20); Olap.setPair(out, o + 56, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w1 >>> 32); Olap.setPair(out, o + 64, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w1 >>> 44); Olap.setPair(out, o + 72, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w1 >>> 56 | w2 << 8); Olap.setPair(out, o + 80, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w2 >>> 4); Olap.setPair(out, o + 88, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w2 >>> 16); Olap.setPair(out, o + 96, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w2 >>> 28); Olap.setPair(out, o + 104, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w2 >>> 40); Olap.setPair(out, o + 112, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w2 >>> 52); Olap.setPair(out, o + 120, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = w3; Olap.setPair(out, o + 128, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w3 >>> 12); Olap.setPair(out, o + 136, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w3 >>> 24); Olap.setPair(out, o + 144, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w3 >>> 36); Olap.setPair(out, o + 152, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w3 >>> 48); Olap.setPair(out, o + 160, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w3 >>> 60 | w4 << 4); Olap.setPair(out, o + 168, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w4 >>> 8); Olap.setPair(out, o + 176, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w4 >>> 20); Olap.setPair(out, o + 184, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w4 >>> 32); Olap.setPair(out, o + 192, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w4 >>> 44); Olap.setPair(out, o + 200, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w4 >>> 56 | w5 << 8); Olap.setPair(out, o + 208, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w5 >>> 4); Olap.setPair(out, o + 216, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w5 >>> 16); Olap.setPair(out, o + 224, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w5 >>> 28); Olap.setPair(out, o + 232, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w5 >>> 40); Olap.setPair(out, o + 240, x & 0x3fL | x << 26 & 0x3f00000000L); }
            { final long x = (w5 >>> 52); Olap.setPair(out, o + 248, x & 0x3fL | x << 26 & 0x3f00000000L); }
        }
    }

    private static void unpack7(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 56) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            { final long x = w0; Olap.setPair(out, o, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w0 >>> 14); Olap.setPair(out, o + 8, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w0 >>> 28); Olap.setPair(out, o + 16, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w0 >>> 42); Olap.setPair(out, o + 24, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w0 >>> 56 | w1 << 8); Olap.setPair(out, o + 32, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w1 >>> 6); Olap.setPair(out, o + 40, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w1 >>> 20); Olap.setPair(out, o + 48, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w1 >>> 34); Olap.setPair(out, o + 56, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w1 >>> 48); Olap.setPair(out, o + 64, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w1 >>> 62 | w2 << 2); Olap.setPair(out, o + 72, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w2 >>> 12); Olap.setPair(out, o + 80, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w2 >>> 26); Olap.setPair(out, o + 88, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w2 >>> 40); Olap.setPair(out, o + 96, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w2 >>> 54 | w3 << 10); Olap.setPair(out, o + 104, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w3 >>> 4); Olap.setPair(out, o + 112, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w3 >>> 18); Olap.setPair(out, o + 120, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w3 >>> 32); Olap.setPair(out, o + 128, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w3 >>> 46); Olap.setPair(out, o + 136, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w3 >>> 60 | w4 << 4); Olap.setPair(out, o + 144, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w4 >>> 10); Olap.setPair(out, o + 152, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w4 >>> 24); Olap.setPair(out, o + 160, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w4 >>> 38); Olap.setPair(out, o + 168, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w4 >>> 52 | w5 << 12); Olap.setPair(out, o + 176, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w5 >>> 2); Olap.setPair(out, o + 184, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w5 >>> 16); Olap.setPair(out, o + 192, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w5 >>> 30); Olap.setPair(out, o + 200, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w5 >>> 44); Olap.setPair(out, o + 208, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w5 >>> 58 | w6 << 6); Olap.setPair(out, o + 216, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w6 >>> 8); Olap.setPair(out, o + 224, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w6 >>> 22); Olap.setPair(out, o + 232, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w6 >>> 36); Olap.setPair(out, o + 240, x & 0x7fL | x << 25 & 0x7f00000000L); }
            { final long x = (w6 >>> 50); Olap.setPair(out, o + 248, x & 0x7fL | x << 25 & 0x7f00000000L); }
        }
    }

    private static void unpack8(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 64) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            { final long x = w0; Olap.setPair(out, o, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w0 >>> 16); Olap.setPair(out, o + 8, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w0 >>> 32); Olap.setPair(out, o + 16, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w0 >>> 48); Olap.setPair(out, o + 24, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = w1; Olap.setPair(out, o + 32, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w1 >>> 16); Olap.setPair(out, o + 40, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w1 >>> 32); Olap.setPair(out, o + 48, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w1 >>> 48); Olap.setPair(out, o + 56, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = w2; Olap.setPair(out, o + 64, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w2 >>> 16); Olap.setPair(out, o + 72, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w2 >>> 32); Olap.setPair(out, o + 80, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w2 >>> 48); Olap.setPair(out, o + 88, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = w3; Olap.setPair(out, o + 96, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w3 >>> 16); Olap.setPair(out, o + 104, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w3 >>> 32); Olap.setPair(out, o + 112, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w3 >>> 48); Olap.setPair(out, o + 120, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = w4; Olap.setPair(out, o + 128, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w4 >>> 16); Olap.setPair(out, o + 136, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w4 >>> 32); Olap.setPair(out, o + 144, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w4 >>> 48); Olap.setPair(out, o + 152, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = w5; Olap.setPair(out, o + 160, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w5 >>> 16); Olap.setPair(out, o + 168, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w5 >>> 32); Olap.setPair(out, o + 176, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w5 >>> 48); Olap.setPair(out, o + 184, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = w6; Olap.setPair(out, o + 192, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w6 >>> 16); Olap.setPair(out, o + 200, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w6 >>> 32); Olap.setPair(out, o + 208, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w6 >>> 48); Olap.setPair(out, o + 216, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = w7; Olap.setPair(out, o + 224, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w7 >>> 16); Olap.setPair(out, o + 232, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w7 >>> 32); Olap.setPair(out, o + 240, x & 0xffL | x << 24 & 0xff00000000L); }
            { final long x = (w7 >>> 48); Olap.setPair(out, o + 248, x & 0xffL | x << 24 & 0xff00000000L); }
        }
    }

    private static void unpack9(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 72) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            { final long x = w0; Olap.setPair(out, o, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w0 >>> 18); Olap.setPair(out, o + 8, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w0 >>> 36); Olap.setPair(out, o + 16, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w0 >>> 54 | w1 << 10); Olap.setPair(out, o + 24, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w1 >>> 8); Olap.setPair(out, o + 32, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w1 >>> 26); Olap.setPair(out, o + 40, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w1 >>> 44); Olap.setPair(out, o + 48, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w1 >>> 62 | w2 << 2); Olap.setPair(out, o + 56, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w2 >>> 16); Olap.setPair(out, o + 64, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w2 >>> 34); Olap.setPair(out, o + 72, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w2 >>> 52 | w3 << 12); Olap.setPair(out, o + 80, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w3 >>> 6); Olap.setPair(out, o + 88, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w3 >>> 24); Olap.setPair(out, o + 96, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w3 >>> 42); Olap.setPair(out, o + 104, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w3 >>> 60 | w4 << 4); Olap.setPair(out, o + 112, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w4 >>> 14); Olap.setPair(out, o + 120, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w4 >>> 32); Olap.setPair(out, o + 128, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w4 >>> 50 | w5 << 14); Olap.setPair(out, o + 136, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w5 >>> 4); Olap.setPair(out, o + 144, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w5 >>> 22); Olap.setPair(out, o + 152, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w5 >>> 40); Olap.setPair(out, o + 160, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w5 >>> 58 | w6 << 6); Olap.setPair(out, o + 168, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w6 >>> 12); Olap.setPair(out, o + 176, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w6 >>> 30); Olap.setPair(out, o + 184, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w6 >>> 48 | w7 << 16); Olap.setPair(out, o + 192, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w7 >>> 2); Olap.setPair(out, o + 200, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w7 >>> 20); Olap.setPair(out, o + 208, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w7 >>> 38); Olap.setPair(out, o + 216, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w7 >>> 56 | w8 << 8); Olap.setPair(out, o + 224, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w8 >>> 10); Olap.setPair(out, o + 232, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w8 >>> 28); Olap.setPair(out, o + 240, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
            { final long x = (w8 >>> 46); Olap.setPair(out, o + 248, x & 0x1ffL | x << 23 & 0x1ff00000000L); }
        }
    }

    private static void unpack10(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 80) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            { final long x = w0; Olap.setPair(out, o, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w0 >>> 20); Olap.setPair(out, o + 8, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w0 >>> 40); Olap.setPair(out, o + 16, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w0 >>> 60 | w1 << 4); Olap.setPair(out, o + 24, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w1 >>> 16); Olap.setPair(out, o + 32, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w1 >>> 36); Olap.setPair(out, o + 40, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w1 >>> 56 | w2 << 8); Olap.setPair(out, o + 48, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w2 >>> 12); Olap.setPair(out, o + 56, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w2 >>> 32); Olap.setPair(out, o + 64, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w2 >>> 52 | w3 << 12); Olap.setPair(out, o + 72, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w3 >>> 8); Olap.setPair(out, o + 80, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w3 >>> 28); Olap.setPair(out, o + 88, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w3 >>> 48 | w4 << 16); Olap.setPair(out, o + 96, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w4 >>> 4); Olap.setPair(out, o + 104, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w4 >>> 24); Olap.setPair(out, o + 112, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w4 >>> 44); Olap.setPair(out, o + 120, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = w5; Olap.setPair(out, o + 128, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w5 >>> 20); Olap.setPair(out, o + 136, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w5 >>> 40); Olap.setPair(out, o + 144, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w5 >>> 60 | w6 << 4); Olap.setPair(out, o + 152, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w6 >>> 16); Olap.setPair(out, o + 160, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w6 >>> 36); Olap.setPair(out, o + 168, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w6 >>> 56 | w7 << 8); Olap.setPair(out, o + 176, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w7 >>> 12); Olap.setPair(out, o + 184, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w7 >>> 32); Olap.setPair(out, o + 192, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w7 >>> 52 | w8 << 12); Olap.setPair(out, o + 200, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w8 >>> 8); Olap.setPair(out, o + 208, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w8 >>> 28); Olap.setPair(out, o + 216, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w8 >>> 48 | w9 << 16); Olap.setPair(out, o + 224, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w9 >>> 4); Olap.setPair(out, o + 232, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w9 >>> 24); Olap.setPair(out, o + 240, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
            { final long x = (w9 >>> 44); Olap.setPair(out, o + 248, x & 0x3ffL | x << 22 & 0x3ff00000000L); }
        }
    }

    private static void unpack11(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 88) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            { final long x = w0; Olap.setPair(out, o, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w0 >>> 22); Olap.setPair(out, o + 8, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w0 >>> 44 | w1 << 20); Olap.setPair(out, o + 16, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w1 >>> 2); Olap.setPair(out, o + 24, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w1 >>> 24); Olap.setPair(out, o + 32, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w1 >>> 46 | w2 << 18); Olap.setPair(out, o + 40, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w2 >>> 4); Olap.setPair(out, o + 48, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w2 >>> 26); Olap.setPair(out, o + 56, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w2 >>> 48 | w3 << 16); Olap.setPair(out, o + 64, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w3 >>> 6); Olap.setPair(out, o + 72, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w3 >>> 28); Olap.setPair(out, o + 80, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w3 >>> 50 | w4 << 14); Olap.setPair(out, o + 88, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w4 >>> 8); Olap.setPair(out, o + 96, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w4 >>> 30); Olap.setPair(out, o + 104, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w4 >>> 52 | w5 << 12); Olap.setPair(out, o + 112, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w5 >>> 10); Olap.setPair(out, o + 120, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w5 >>> 32); Olap.setPair(out, o + 128, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w5 >>> 54 | w6 << 10); Olap.setPair(out, o + 136, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w6 >>> 12); Olap.setPair(out, o + 144, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w6 >>> 34); Olap.setPair(out, o + 152, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w6 >>> 56 | w7 << 8); Olap.setPair(out, o + 160, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w7 >>> 14); Olap.setPair(out, o + 168, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w7 >>> 36); Olap.setPair(out, o + 176, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w7 >>> 58 | w8 << 6); Olap.setPair(out, o + 184, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w8 >>> 16); Olap.setPair(out, o + 192, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w8 >>> 38); Olap.setPair(out, o + 200, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w8 >>> 60 | w9 << 4); Olap.setPair(out, o + 208, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w9 >>> 18); Olap.setPair(out, o + 216, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w9 >>> 40); Olap.setPair(out, o + 224, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w9 >>> 62 | w10 << 2); Olap.setPair(out, o + 232, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w10 >>> 20); Olap.setPair(out, o + 240, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
            { final long x = (w10 >>> 42); Olap.setPair(out, o + 248, x & 0x7ffL | x << 21 & 0x7ff00000000L); }
        }
    }

    private static void unpack12(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 96) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            { final long x = w0; Olap.setPair(out, o, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w0 >>> 24); Olap.setPair(out, o + 8, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w0 >>> 48 | w1 << 16); Olap.setPair(out, o + 16, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w1 >>> 8); Olap.setPair(out, o + 24, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w1 >>> 32); Olap.setPair(out, o + 32, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w1 >>> 56 | w2 << 8); Olap.setPair(out, o + 40, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w2 >>> 16); Olap.setPair(out, o + 48, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w2 >>> 40); Olap.setPair(out, o + 56, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = w3; Olap.setPair(out, o + 64, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w3 >>> 24); Olap.setPair(out, o + 72, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w3 >>> 48 | w4 << 16); Olap.setPair(out, o + 80, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w4 >>> 8); Olap.setPair(out, o + 88, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w4 >>> 32); Olap.setPair(out, o + 96, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w4 >>> 56 | w5 << 8); Olap.setPair(out, o + 104, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w5 >>> 16); Olap.setPair(out, o + 112, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w5 >>> 40); Olap.setPair(out, o + 120, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = w6; Olap.setPair(out, o + 128, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w6 >>> 24); Olap.setPair(out, o + 136, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w6 >>> 48 | w7 << 16); Olap.setPair(out, o + 144, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w7 >>> 8); Olap.setPair(out, o + 152, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w7 >>> 32); Olap.setPair(out, o + 160, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w7 >>> 56 | w8 << 8); Olap.setPair(out, o + 168, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w8 >>> 16); Olap.setPair(out, o + 176, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w8 >>> 40); Olap.setPair(out, o + 184, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = w9; Olap.setPair(out, o + 192, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w9 >>> 24); Olap.setPair(out, o + 200, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w9 >>> 48 | w10 << 16); Olap.setPair(out, o + 208, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w10 >>> 8); Olap.setPair(out, o + 216, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w10 >>> 32); Olap.setPair(out, o + 224, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w10 >>> 56 | w11 << 8); Olap.setPair(out, o + 232, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w11 >>> 16); Olap.setPair(out, o + 240, x & 0xfffL | x << 20 & 0xfff00000000L); }
            { final long x = (w11 >>> 40); Olap.setPair(out, o + 248, x & 0xfffL | x << 20 & 0xfff00000000L); }
        }
    }

    private static void unpack13(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 104) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            { final long x = w0; Olap.setPair(out, o, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w0 >>> 26); Olap.setPair(out, o + 8, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w0 >>> 52 | w1 << 12); Olap.setPair(out, o + 16, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w1 >>> 14); Olap.setPair(out, o + 24, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w1 >>> 40 | w2 << 24); Olap.setPair(out, o + 32, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w2 >>> 2); Olap.setPair(out, o + 40, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w2 >>> 28); Olap.setPair(out, o + 48, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w2 >>> 54 | w3 << 10); Olap.setPair(out, o + 56, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w3 >>> 16); Olap.setPair(out, o + 64, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w3 >>> 42 | w4 << 22); Olap.setPair(out, o + 72, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w4 >>> 4); Olap.setPair(out, o + 80, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w4 >>> 30); Olap.setPair(out, o + 88, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w4 >>> 56 | w5 << 8); Olap.setPair(out, o + 96, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w5 >>> 18); Olap.setPair(out, o + 104, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w5 >>> 44 | w6 << 20); Olap.setPair(out, o + 112, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w6 >>> 6); Olap.setPair(out, o + 120, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w6 >>> 32); Olap.setPair(out, o + 128, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w6 >>> 58 | w7 << 6); Olap.setPair(out, o + 136, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w7 >>> 20); Olap.setPair(out, o + 144, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w7 >>> 46 | w8 << 18); Olap.setPair(out, o + 152, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w8 >>> 8); Olap.setPair(out, o + 160, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w8 >>> 34); Olap.setPair(out, o + 168, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w8 >>> 60 | w9 << 4); Olap.setPair(out, o + 176, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w9 >>> 22); Olap.setPair(out, o + 184, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w9 >>> 48 | w10 << 16); Olap.setPair(out, o + 192, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w10 >>> 10); Olap.setPair(out, o + 200, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w10 >>> 36); Olap.setPair(out, o + 208, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w10 >>> 62 | w11 << 2); Olap.setPair(out, o + 216, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w11 >>> 24); Olap.setPair(out, o + 224, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w11 >>> 50 | w12 << 14); Olap.setPair(out, o + 232, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w12 >>> 12); Olap.setPair(out, o + 240, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
            { final long x = (w12 >>> 38); Olap.setPair(out, o + 248, x & 0x1fffL | x << 19 & 0x1fff00000000L); }
        }
    }

    private static void unpack14(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 112) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            { final long x = w0; Olap.setPair(out, o, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w0 >>> 28); Olap.setPair(out, o + 8, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w0 >>> 56 | w1 << 8); Olap.setPair(out, o + 16, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w1 >>> 20); Olap.setPair(out, o + 24, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w1 >>> 48 | w2 << 16); Olap.setPair(out, o + 32, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w2 >>> 12); Olap.setPair(out, o + 40, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w2 >>> 40 | w3 << 24); Olap.setPair(out, o + 48, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w3 >>> 4); Olap.setPair(out, o + 56, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w3 >>> 32); Olap.setPair(out, o + 64, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w3 >>> 60 | w4 << 4); Olap.setPair(out, o + 72, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w4 >>> 24); Olap.setPair(out, o + 80, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w4 >>> 52 | w5 << 12); Olap.setPair(out, o + 88, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w5 >>> 16); Olap.setPair(out, o + 96, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w5 >>> 44 | w6 << 20); Olap.setPair(out, o + 104, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w6 >>> 8); Olap.setPair(out, o + 112, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w6 >>> 36); Olap.setPair(out, o + 120, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = w7; Olap.setPair(out, o + 128, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w7 >>> 28); Olap.setPair(out, o + 136, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w7 >>> 56 | w8 << 8); Olap.setPair(out, o + 144, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w8 >>> 20); Olap.setPair(out, o + 152, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w8 >>> 48 | w9 << 16); Olap.setPair(out, o + 160, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w9 >>> 12); Olap.setPair(out, o + 168, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w9 >>> 40 | w10 << 24); Olap.setPair(out, o + 176, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w10 >>> 4); Olap.setPair(out, o + 184, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w10 >>> 32); Olap.setPair(out, o + 192, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w10 >>> 60 | w11 << 4); Olap.setPair(out, o + 200, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w11 >>> 24); Olap.setPair(out, o + 208, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w11 >>> 52 | w12 << 12); Olap.setPair(out, o + 216, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w12 >>> 16); Olap.setPair(out, o + 224, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w12 >>> 44 | w13 << 20); Olap.setPair(out, o + 232, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w13 >>> 8); Olap.setPair(out, o + 240, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
            { final long x = (w13 >>> 36); Olap.setPair(out, o + 248, x & 0x3fffL | x << 18 & 0x3fff00000000L); }
        }
    }

    private static void unpack15(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 120) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            { final long x = w0; Olap.setPair(out, o, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w0 >>> 30); Olap.setPair(out, o + 8, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w0 >>> 60 | w1 << 4); Olap.setPair(out, o + 16, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w1 >>> 26); Olap.setPair(out, o + 24, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w1 >>> 56 | w2 << 8); Olap.setPair(out, o + 32, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w2 >>> 22); Olap.setPair(out, o + 40, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w2 >>> 52 | w3 << 12); Olap.setPair(out, o + 48, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w3 >>> 18); Olap.setPair(out, o + 56, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w3 >>> 48 | w4 << 16); Olap.setPair(out, o + 64, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w4 >>> 14); Olap.setPair(out, o + 72, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w4 >>> 44 | w5 << 20); Olap.setPair(out, o + 80, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w5 >>> 10); Olap.setPair(out, o + 88, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w5 >>> 40 | w6 << 24); Olap.setPair(out, o + 96, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w6 >>> 6); Olap.setPair(out, o + 104, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w6 >>> 36 | w7 << 28); Olap.setPair(out, o + 112, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w7 >>> 2); Olap.setPair(out, o + 120, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w7 >>> 32); Olap.setPair(out, o + 128, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w7 >>> 62 | w8 << 2); Olap.setPair(out, o + 136, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w8 >>> 28); Olap.setPair(out, o + 144, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w8 >>> 58 | w9 << 6); Olap.setPair(out, o + 152, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w9 >>> 24); Olap.setPair(out, o + 160, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w9 >>> 54 | w10 << 10); Olap.setPair(out, o + 168, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w10 >>> 20); Olap.setPair(out, o + 176, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w10 >>> 50 | w11 << 14); Olap.setPair(out, o + 184, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w11 >>> 16); Olap.setPair(out, o + 192, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w11 >>> 46 | w12 << 18); Olap.setPair(out, o + 200, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w12 >>> 12); Olap.setPair(out, o + 208, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w12 >>> 42 | w13 << 22); Olap.setPair(out, o + 216, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w13 >>> 8); Olap.setPair(out, o + 224, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w13 >>> 38 | w14 << 26); Olap.setPair(out, o + 232, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w14 >>> 4); Olap.setPair(out, o + 240, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
            { final long x = (w14 >>> 34); Olap.setPair(out, o + 248, x & 0x7fffL | x << 17 & 0x7fff00000000L); }
        }
    }

    private static void unpack16(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 128) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            { final long x = w0; Olap.setPair(out, o, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w0 >>> 32); Olap.setPair(out, o + 8, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w1; Olap.setPair(out, o + 16, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w1 >>> 32); Olap.setPair(out, o + 24, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w2; Olap.setPair(out, o + 32, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w2 >>> 32); Olap.setPair(out, o + 40, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w3; Olap.setPair(out, o + 48, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w3 >>> 32); Olap.setPair(out, o + 56, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w4; Olap.setPair(out, o + 64, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w4 >>> 32); Olap.setPair(out, o + 72, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w5; Olap.setPair(out, o + 80, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w5 >>> 32); Olap.setPair(out, o + 88, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w6; Olap.setPair(out, o + 96, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w6 >>> 32); Olap.setPair(out, o + 104, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w7; Olap.setPair(out, o + 112, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w7 >>> 32); Olap.setPair(out, o + 120, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w8; Olap.setPair(out, o + 128, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w8 >>> 32); Olap.setPair(out, o + 136, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w9; Olap.setPair(out, o + 144, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w9 >>> 32); Olap.setPair(out, o + 152, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w10; Olap.setPair(out, o + 160, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w10 >>> 32); Olap.setPair(out, o + 168, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w11; Olap.setPair(out, o + 176, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w11 >>> 32); Olap.setPair(out, o + 184, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w12; Olap.setPair(out, o + 192, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w12 >>> 32); Olap.setPair(out, o + 200, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w13; Olap.setPair(out, o + 208, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w13 >>> 32); Olap.setPair(out, o + 216, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w14; Olap.setPair(out, o + 224, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w14 >>> 32); Olap.setPair(out, o + 232, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = w15; Olap.setPair(out, o + 240, x & 0xffffL | x << 16 & 0xffff00000000L); }
            { final long x = (w15 >>> 32); Olap.setPair(out, o + 248, x & 0xffffL | x << 16 & 0xffff00000000L); }
        }
    }

    private static void unpack17(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 136) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            { final long x = w0; Olap.setPair(out, o, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w0 >>> 34 | w1 << 30); Olap.setPair(out, o + 8, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w1 >>> 4); Olap.setPair(out, o + 16, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w1 >>> 38 | w2 << 26); Olap.setPair(out, o + 24, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w2 >>> 8); Olap.setPair(out, o + 32, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w2 >>> 42 | w3 << 22); Olap.setPair(out, o + 40, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w3 >>> 12); Olap.setPair(out, o + 48, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w3 >>> 46 | w4 << 18); Olap.setPair(out, o + 56, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w4 >>> 16); Olap.setPair(out, o + 64, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w4 >>> 50 | w5 << 14); Olap.setPair(out, o + 72, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w5 >>> 20); Olap.setPair(out, o + 80, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w5 >>> 54 | w6 << 10); Olap.setPair(out, o + 88, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w6 >>> 24); Olap.setPair(out, o + 96, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w6 >>> 58 | w7 << 6); Olap.setPair(out, o + 104, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w7 >>> 28); Olap.setPair(out, o + 112, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w7 >>> 62 | w8 << 2); Olap.setPair(out, o + 120, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w8 >>> 32 | w9 << 32); Olap.setPair(out, o + 128, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w9 >>> 2); Olap.setPair(out, o + 136, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w9 >>> 36 | w10 << 28); Olap.setPair(out, o + 144, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w10 >>> 6); Olap.setPair(out, o + 152, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w10 >>> 40 | w11 << 24); Olap.setPair(out, o + 160, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w11 >>> 10); Olap.setPair(out, o + 168, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w11 >>> 44 | w12 << 20); Olap.setPair(out, o + 176, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w12 >>> 14); Olap.setPair(out, o + 184, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w12 >>> 48 | w13 << 16); Olap.setPair(out, o + 192, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w13 >>> 18); Olap.setPair(out, o + 200, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w13 >>> 52 | w14 << 12); Olap.setPair(out, o + 208, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w14 >>> 22); Olap.setPair(out, o + 216, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w14 >>> 56 | w15 << 8); Olap.setPair(out, o + 224, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w15 >>> 26); Olap.setPair(out, o + 232, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w15 >>> 60 | w16 << 4); Olap.setPair(out, o + 240, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
            { final long x = (w16 >>> 30); Olap.setPair(out, o + 248, x & 0x1ffffL | x << 15 & 0x1ffff00000000L); }
        }
    }

    private static void unpack18(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 144) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            { final long x = w0; Olap.setPair(out, o, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w0 >>> 36 | w1 << 28); Olap.setPair(out, o + 8, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w1 >>> 8); Olap.setPair(out, o + 16, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w1 >>> 44 | w2 << 20); Olap.setPair(out, o + 24, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w2 >>> 16); Olap.setPair(out, o + 32, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w2 >>> 52 | w3 << 12); Olap.setPair(out, o + 40, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w3 >>> 24); Olap.setPair(out, o + 48, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w3 >>> 60 | w4 << 4); Olap.setPair(out, o + 56, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w4 >>> 32 | w5 << 32); Olap.setPair(out, o + 64, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w5 >>> 4); Olap.setPair(out, o + 72, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w5 >>> 40 | w6 << 24); Olap.setPair(out, o + 80, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w6 >>> 12); Olap.setPair(out, o + 88, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w6 >>> 48 | w7 << 16); Olap.setPair(out, o + 96, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w7 >>> 20); Olap.setPair(out, o + 104, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w7 >>> 56 | w8 << 8); Olap.setPair(out, o + 112, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w8 >>> 28); Olap.setPair(out, o + 120, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = w9; Olap.setPair(out, o + 128, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w9 >>> 36 | w10 << 28); Olap.setPair(out, o + 136, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w10 >>> 8); Olap.setPair(out, o + 144, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w10 >>> 44 | w11 << 20); Olap.setPair(out, o + 152, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w11 >>> 16); Olap.setPair(out, o + 160, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w11 >>> 52 | w12 << 12); Olap.setPair(out, o + 168, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w12 >>> 24); Olap.setPair(out, o + 176, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w12 >>> 60 | w13 << 4); Olap.setPair(out, o + 184, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w13 >>> 32 | w14 << 32); Olap.setPair(out, o + 192, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w14 >>> 4); Olap.setPair(out, o + 200, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w14 >>> 40 | w15 << 24); Olap.setPair(out, o + 208, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w15 >>> 12); Olap.setPair(out, o + 216, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w15 >>> 48 | w16 << 16); Olap.setPair(out, o + 224, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w16 >>> 20); Olap.setPair(out, o + 232, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w16 >>> 56 | w17 << 8); Olap.setPair(out, o + 240, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
            { final long x = (w17 >>> 28); Olap.setPair(out, o + 248, x & 0x3ffffL | x << 14 & 0x3ffff00000000L); }
        }
    }

    private static void unpack19(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 152) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            { final long x = w0; Olap.setPair(out, o, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w0 >>> 38 | w1 << 26); Olap.setPair(out, o + 8, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w1 >>> 12); Olap.setPair(out, o + 16, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w1 >>> 50 | w2 << 14); Olap.setPair(out, o + 24, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w2 >>> 24); Olap.setPair(out, o + 32, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w2 >>> 62 | w3 << 2); Olap.setPair(out, o + 40, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w3 >>> 36 | w4 << 28); Olap.setPair(out, o + 48, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w4 >>> 10); Olap.setPair(out, o + 56, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w4 >>> 48 | w5 << 16); Olap.setPair(out, o + 64, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w5 >>> 22); Olap.setPair(out, o + 72, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w5 >>> 60 | w6 << 4); Olap.setPair(out, o + 80, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w6 >>> 34 | w7 << 30); Olap.setPair(out, o + 88, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w7 >>> 8); Olap.setPair(out, o + 96, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w7 >>> 46 | w8 << 18); Olap.setPair(out, o + 104, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w8 >>> 20); Olap.setPair(out, o + 112, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w8 >>> 58 | w9 << 6); Olap.setPair(out, o + 120, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w9 >>> 32 | w10 << 32); Olap.setPair(out, o + 128, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w10 >>> 6); Olap.setPair(out, o + 136, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w10 >>> 44 | w11 << 20); Olap.setPair(out, o + 144, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w11 >>> 18); Olap.setPair(out, o + 152, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w11 >>> 56 | w12 << 8); Olap.setPair(out, o + 160, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w12 >>> 30 | w13 << 34); Olap.setPair(out, o + 168, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w13 >>> 4); Olap.setPair(out, o + 176, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w13 >>> 42 | w14 << 22); Olap.setPair(out, o + 184, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w14 >>> 16); Olap.setPair(out, o + 192, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w14 >>> 54 | w15 << 10); Olap.setPair(out, o + 200, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w15 >>> 28 | w16 << 36); Olap.setPair(out, o + 208, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w16 >>> 2); Olap.setPair(out, o + 216, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w16 >>> 40 | w17 << 24); Olap.setPair(out, o + 224, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w17 >>> 14); Olap.setPair(out, o + 232, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w17 >>> 52 | w18 << 12); Olap.setPair(out, o + 240, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
            { final long x = (w18 >>> 26); Olap.setPair(out, o + 248, x & 0x7ffffL | x << 13 & 0x7ffff00000000L); }
        }
    }

    private static void unpack20(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 160) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            { final long x = w0; Olap.setPair(out, o, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w0 >>> 40 | w1 << 24); Olap.setPair(out, o + 8, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w1 >>> 16); Olap.setPair(out, o + 16, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w1 >>> 56 | w2 << 8); Olap.setPair(out, o + 24, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w2 >>> 32 | w3 << 32); Olap.setPair(out, o + 32, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w3 >>> 8); Olap.setPair(out, o + 40, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w3 >>> 48 | w4 << 16); Olap.setPair(out, o + 48, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w4 >>> 24); Olap.setPair(out, o + 56, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = w5; Olap.setPair(out, o + 64, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w5 >>> 40 | w6 << 24); Olap.setPair(out, o + 72, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w6 >>> 16); Olap.setPair(out, o + 80, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w6 >>> 56 | w7 << 8); Olap.setPair(out, o + 88, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w7 >>> 32 | w8 << 32); Olap.setPair(out, o + 96, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w8 >>> 8); Olap.setPair(out, o + 104, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w8 >>> 48 | w9 << 16); Olap.setPair(out, o + 112, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w9 >>> 24); Olap.setPair(out, o + 120, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = w10; Olap.setPair(out, o + 128, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w10 >>> 40 | w11 << 24); Olap.setPair(out, o + 136, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w11 >>> 16); Olap.setPair(out, o + 144, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w11 >>> 56 | w12 << 8); Olap.setPair(out, o + 152, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w12 >>> 32 | w13 << 32); Olap.setPair(out, o + 160, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w13 >>> 8); Olap.setPair(out, o + 168, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w13 >>> 48 | w14 << 16); Olap.setPair(out, o + 176, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w14 >>> 24); Olap.setPair(out, o + 184, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = w15; Olap.setPair(out, o + 192, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w15 >>> 40 | w16 << 24); Olap.setPair(out, o + 200, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w16 >>> 16); Olap.setPair(out, o + 208, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w16 >>> 56 | w17 << 8); Olap.setPair(out, o + 216, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w17 >>> 32 | w18 << 32); Olap.setPair(out, o + 224, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w18 >>> 8); Olap.setPair(out, o + 232, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w18 >>> 48 | w19 << 16); Olap.setPair(out, o + 240, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
            { final long x = (w19 >>> 24); Olap.setPair(out, o + 248, x & 0xfffffL | x << 12 & 0xfffff00000000L); }
        }
    }

    private static void unpack21(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 168) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            { final long x = w0; Olap.setPair(out, o, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w0 >>> 42 | w1 << 22); Olap.setPair(out, o + 8, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w1 >>> 20); Olap.setPair(out, o + 16, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w1 >>> 62 | w2 << 2); Olap.setPair(out, o + 24, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w2 >>> 40 | w3 << 24); Olap.setPair(out, o + 32, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w3 >>> 18); Olap.setPair(out, o + 40, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w3 >>> 60 | w4 << 4); Olap.setPair(out, o + 48, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w4 >>> 38 | w5 << 26); Olap.setPair(out, o + 56, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w5 >>> 16); Olap.setPair(out, o + 64, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w5 >>> 58 | w6 << 6); Olap.setPair(out, o + 72, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w6 >>> 36 | w7 << 28); Olap.setPair(out, o + 80, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w7 >>> 14); Olap.setPair(out, o + 88, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w7 >>> 56 | w8 << 8); Olap.setPair(out, o + 96, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w8 >>> 34 | w9 << 30); Olap.setPair(out, o + 104, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w9 >>> 12); Olap.setPair(out, o + 112, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w9 >>> 54 | w10 << 10); Olap.setPair(out, o + 120, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w10 >>> 32 | w11 << 32); Olap.setPair(out, o + 128, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w11 >>> 10); Olap.setPair(out, o + 136, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w11 >>> 52 | w12 << 12); Olap.setPair(out, o + 144, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w12 >>> 30 | w13 << 34); Olap.setPair(out, o + 152, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w13 >>> 8); Olap.setPair(out, o + 160, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w13 >>> 50 | w14 << 14); Olap.setPair(out, o + 168, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w14 >>> 28 | w15 << 36); Olap.setPair(out, o + 176, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w15 >>> 6); Olap.setPair(out, o + 184, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w15 >>> 48 | w16 << 16); Olap.setPair(out, o + 192, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w16 >>> 26 | w17 << 38); Olap.setPair(out, o + 200, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w17 >>> 4); Olap.setPair(out, o + 208, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w17 >>> 46 | w18 << 18); Olap.setPair(out, o + 216, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w18 >>> 24 | w19 << 40); Olap.setPair(out, o + 224, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w19 >>> 2); Olap.setPair(out, o + 232, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w19 >>> 44 | w20 << 20); Olap.setPair(out, o + 240, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
            { final long x = (w20 >>> 22); Olap.setPair(out, o + 248, x & 0x1fffffL | x << 11 & 0x1fffff00000000L); }
        }
    }

    private static void unpack22(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 176) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            { final long x = w0; Olap.setPair(out, o, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w0 >>> 44 | w1 << 20); Olap.setPair(out, o + 8, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w1 >>> 24 | w2 << 40); Olap.setPair(out, o + 16, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w2 >>> 4); Olap.setPair(out, o + 24, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w2 >>> 48 | w3 << 16); Olap.setPair(out, o + 32, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w3 >>> 28 | w4 << 36); Olap.setPair(out, o + 40, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w4 >>> 8); Olap.setPair(out, o + 48, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w4 >>> 52 | w5 << 12); Olap.setPair(out, o + 56, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w5 >>> 32 | w6 << 32); Olap.setPair(out, o + 64, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w6 >>> 12); Olap.setPair(out, o + 72, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w6 >>> 56 | w7 << 8); Olap.setPair(out, o + 80, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w7 >>> 36 | w8 << 28); Olap.setPair(out, o + 88, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w8 >>> 16); Olap.setPair(out, o + 96, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w8 >>> 60 | w9 << 4); Olap.setPair(out, o + 104, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w9 >>> 40 | w10 << 24); Olap.setPair(out, o + 112, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w10 >>> 20); Olap.setPair(out, o + 120, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = w11; Olap.setPair(out, o + 128, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w11 >>> 44 | w12 << 20); Olap.setPair(out, o + 136, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w12 >>> 24 | w13 << 40); Olap.setPair(out, o + 144, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w13 >>> 4); Olap.setPair(out, o + 152, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w13 >>> 48 | w14 << 16); Olap.setPair(out, o + 160, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w14 >>> 28 | w15 << 36); Olap.setPair(out, o + 168, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w15 >>> 8); Olap.setPair(out, o + 176, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w15 >>> 52 | w16 << 12); Olap.setPair(out, o + 184, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w16 >>> 32 | w17 << 32); Olap.setPair(out, o + 192, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w17 >>> 12); Olap.setPair(out, o + 200, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w17 >>> 56 | w18 << 8); Olap.setPair(out, o + 208, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w18 >>> 36 | w19 << 28); Olap.setPair(out, o + 216, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w19 >>> 16); Olap.setPair(out, o + 224, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w19 >>> 60 | w20 << 4); Olap.setPair(out, o + 232, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w20 >>> 40 | w21 << 24); Olap.setPair(out, o + 240, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
            { final long x = (w21 >>> 20); Olap.setPair(out, o + 248, x & 0x3fffffL | x << 10 & 0x3fffff00000000L); }
        }
    }

    private static void unpack23(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 184) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            final long w22 = Olap.getLong(in + 176);
            { final long x = w0; Olap.setPair(out, o, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w0 >>> 46 | w1 << 18); Olap.setPair(out, o + 8, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w1 >>> 28 | w2 << 36); Olap.setPair(out, o + 16, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w2 >>> 10); Olap.setPair(out, o + 24, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w2 >>> 56 | w3 << 8); Olap.setPair(out, o + 32, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w3 >>> 38 | w4 << 26); Olap.setPair(out, o + 40, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w4 >>> 20 | w5 << 44); Olap.setPair(out, o + 48, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w5 >>> 2); Olap.setPair(out, o + 56, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w5 >>> 48 | w6 << 16); Olap.setPair(out, o + 64, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w6 >>> 30 | w7 << 34); Olap.setPair(out, o + 72, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w7 >>> 12); Olap.setPair(out, o + 80, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w7 >>> 58 | w8 << 6); Olap.setPair(out, o + 88, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w8 >>> 40 | w9 << 24); Olap.setPair(out, o + 96, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w9 >>> 22 | w10 << 42); Olap.setPair(out, o + 104, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w10 >>> 4); Olap.setPair(out, o + 112, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w10 >>> 50 | w11 << 14); Olap.setPair(out, o + 120, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w11 >>> 32 | w12 << 32); Olap.setPair(out, o + 128, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w12 >>> 14); Olap.setPair(out, o + 136, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w12 >>> 60 | w13 << 4); Olap.setPair(out, o + 144, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w13 >>> 42 | w14 << 22); Olap.setPair(out, o + 152, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w14 >>> 24 | w15 << 40); Olap.setPair(out, o + 160, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w15 >>> 6); Olap.setPair(out, o + 168, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w15 >>> 52 | w16 << 12); Olap.setPair(out, o + 176, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w16 >>> 34 | w17 << 30); Olap.setPair(out, o + 184, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w17 >>> 16); Olap.setPair(out, o + 192, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w17 >>> 62 | w18 << 2); Olap.setPair(out, o + 200, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w18 >>> 44 | w19 << 20); Olap.setPair(out, o + 208, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w19 >>> 26 | w20 << 38); Olap.setPair(out, o + 216, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w20 >>> 8); Olap.setPair(out, o + 224, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w20 >>> 54 | w21 << 10); Olap.setPair(out, o + 232, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w21 >>> 36 | w22 << 28); Olap.setPair(out, o + 240, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
            { final long x = (w22 >>> 18); Olap.setPair(out, o + 248, x & 0x7fffffL | x << 9 & 0x7fffff00000000L); }
        }
    }

    private static void unpack24(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 192) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            final long w22 = Olap.getLong(in + 176);
            final long w23 = Olap.getLong(in + 184);
            { final long x = w0; Olap.setPair(out, o, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w0 >>> 48 | w1 << 16); Olap.setPair(out, o + 8, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w1 >>> 32 | w2 << 32); Olap.setPair(out, o + 16, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w2 >>> 16); Olap.setPair(out, o + 24, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = w3; Olap.setPair(out, o + 32, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w3 >>> 48 | w4 << 16); Olap.setPair(out, o + 40, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w4 >>> 32 | w5 << 32); Olap.setPair(out, o + 48, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w5 >>> 16); Olap.setPair(out, o + 56, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = w6; Olap.setPair(out, o + 64, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w6 >>> 48 | w7 << 16); Olap.setPair(out, o + 72, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w7 >>> 32 | w8 << 32); Olap.setPair(out, o + 80, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w8 >>> 16); Olap.setPair(out, o + 88, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = w9; Olap.setPair(out, o + 96, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w9 >>> 48 | w10 << 16); Olap.setPair(out, o + 104, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w10 >>> 32 | w11 << 32); Olap.setPair(out, o + 112, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w11 >>> 16); Olap.setPair(out, o + 120, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = w12; Olap.setPair(out, o + 128, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w12 >>> 48 | w13 << 16); Olap.setPair(out, o + 136, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w13 >>> 32 | w14 << 32); Olap.setPair(out, o + 144, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w14 >>> 16); Olap.setPair(out, o + 152, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = w15; Olap.setPair(out, o + 160, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w15 >>> 48 | w16 << 16); Olap.setPair(out, o + 168, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w16 >>> 32 | w17 << 32); Olap.setPair(out, o + 176, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w17 >>> 16); Olap.setPair(out, o + 184, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = w18; Olap.setPair(out, o + 192, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w18 >>> 48 | w19 << 16); Olap.setPair(out, o + 200, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w19 >>> 32 | w20 << 32); Olap.setPair(out, o + 208, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w20 >>> 16); Olap.setPair(out, o + 216, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = w21; Olap.setPair(out, o + 224, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w21 >>> 48 | w22 << 16); Olap.setPair(out, o + 232, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w22 >>> 32 | w23 << 32); Olap.setPair(out, o + 240, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
            { final long x = (w23 >>> 16); Olap.setPair(out, o + 248, x & 0xffffffL | x << 8 & 0xffffff00000000L); }
        }
    }

    private static void unpack25(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 200) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            final long w22 = Olap.getLong(in + 176);
            final long w23 = Olap.getLong(in + 184);
            final long w24 = Olap.getLong(in + 192);
            { final long x = w0; Olap.setPair(out, o, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w0 >>> 50 | w1 << 14); Olap.setPair(out, o + 8, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w1 >>> 36 | w2 << 28); Olap.setPair(out, o + 16, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w2 >>> 22 | w3 << 42); Olap.setPair(out, o + 24, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w3 >>> 8); Olap.setPair(out, o + 32, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w3 >>> 58 | w4 << 6); Olap.setPair(out, o + 40, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w4 >>> 44 | w5 << 20); Olap.setPair(out, o + 48, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w5 >>> 30 | w6 << 34); Olap.setPair(out, o + 56, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w6 >>> 16 | w7 << 48); Olap.setPair(out, o + 64, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w7 >>> 2); Olap.setPair(out, o + 72, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w7 >>> 52 | w8 << 12); Olap.setPair(out, o + 80, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w8 >>> 38 | w9 << 26); Olap.setPair(out, o + 88, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w9 >>> 24 | w10 << 40); Olap.setPair(out, o + 96, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w10 >>> 10); Olap.setPair(out, o + 104, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w10 >>> 60 | w11 << 4); Olap.setPair(out, o + 112, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w11 >>> 46 | w12 << 18); Olap.setPair(out, o + 120, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w12 >>> 32 | w13 << 32); Olap.setPair(out, o + 128, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w13 >>> 18 | w14 << 46); Olap.setPair(out, o + 136, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w14 >>> 4); Olap.setPair(out, o + 144, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w14 >>> 54 | w15 << 10); Olap.setPair(out, o + 152, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w15 >>> 40 | w16 << 24); Olap.setPair(out, o + 160, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w16 >>> 26 | w17 << 38); Olap.setPair(out, o + 168, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w17 >>> 12); Olap.setPair(out, o + 176, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w17 >>> 62 | w18 << 2); Olap.setPair(out, o + 184, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w18 >>> 48 | w19 << 16); Olap.setPair(out, o + 192, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w19 >>> 34 | w20 << 30); Olap.setPair(out, o + 200, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w20 >>> 20 | w21 << 44); Olap.setPair(out, o + 208, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w21 >>> 6); Olap.setPair(out, o + 216, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w21 >>> 56 | w22 << 8); Olap.setPair(out, o + 224, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w22 >>> 42 | w23 << 22); Olap.setPair(out, o + 232, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w23 >>> 28 | w24 << 36); Olap.setPair(out, o + 240, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
            { final long x = (w24 >>> 14); Olap.setPair(out, o + 248, x & 0x1ffffffL | x << 7 & 0x1ffffff00000000L); }
        }
    }

    private static void unpack26(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 208) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            final long w22 = Olap.getLong(in + 176);
            final long w23 = Olap.getLong(in + 184);
            final long w24 = Olap.getLong(in + 192);
            final long w25 = Olap.getLong(in + 200);
            { final long x = w0; Olap.setPair(out, o, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w0 >>> 52 | w1 << 12); Olap.setPair(out, o + 8, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w1 >>> 40 | w2 << 24); Olap.setPair(out, o + 16, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w2 >>> 28 | w3 << 36); Olap.setPair(out, o + 24, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w3 >>> 16 | w4 << 48); Olap.setPair(out, o + 32, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w4 >>> 4); Olap.setPair(out, o + 40, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w4 >>> 56 | w5 << 8); Olap.setPair(out, o + 48, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w5 >>> 44 | w6 << 20); Olap.setPair(out, o + 56, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w6 >>> 32 | w7 << 32); Olap.setPair(out, o + 64, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w7 >>> 20 | w8 << 44); Olap.setPair(out, o + 72, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w8 >>> 8); Olap.setPair(out, o + 80, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w8 >>> 60 | w9 << 4); Olap.setPair(out, o + 88, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w9 >>> 48 | w10 << 16); Olap.setPair(out, o + 96, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w10 >>> 36 | w11 << 28); Olap.setPair(out, o + 104, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w11 >>> 24 | w12 << 40); Olap.setPair(out, o + 112, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w12 >>> 12); Olap.setPair(out, o + 120, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = w13; Olap.setPair(out, o + 128, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w13 >>> 52 | w14 << 12); Olap.setPair(out, o + 136, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w14 >>> 40 | w15 << 24); Olap.setPair(out, o + 144, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w15 >>> 28 | w16 << 36); Olap.setPair(out, o + 152, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w16 >>> 16 | w17 << 48); Olap.setPair(out, o + 160, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w17 >>> 4); Olap.setPair(out, o + 168, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w17 >>> 56 | w18 << 8); Olap.setPair(out, o + 176, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w18 >>> 44 | w19 << 20); Olap.setPair(out, o + 184, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w19 >>> 32 | w20 << 32); Olap.setPair(out, o + 192, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w20 >>> 20 | w21 << 44); Olap.setPair(out, o + 200, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w21 >>> 8); Olap.setPair(out, o + 208, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w21 >>> 60 | w22 << 4); Olap.setPair(out, o + 216, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w22 >>> 48 | w23 << 16); Olap.setPair(out, o + 224, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w23 >>> 36 | w24 << 28); Olap.setPair(out, o + 232, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w24 >>> 24 | w25 << 40); Olap.setPair(out, o + 240, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
            { final long x = (w25 >>> 12); Olap.setPair(out, o + 248, x & 0x3ffffffL | x << 6 & 0x3ffffff00000000L); }
        }
    }

    private static void unpack27(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 216) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            final long w22 = Olap.getLong(in + 176);
            final long w23 = Olap.getLong(in + 184);
            final long w24 = Olap.getLong(in + 192);
            final long w25 = Olap.getLong(in + 200);
            final long w26 = Olap.getLong(in + 208);
            { final long x = w0; Olap.setPair(out, o, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w0 >>> 54 | w1 << 10); Olap.setPair(out, o + 8, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w1 >>> 44 | w2 << 20); Olap.setPair(out, o + 16, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w2 >>> 34 | w3 << 30); Olap.setPair(out, o + 24, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w3 >>> 24 | w4 << 40); Olap.setPair(out, o + 32, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w4 >>> 14 | w5 << 50); Olap.setPair(out, o + 40, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w5 >>> 4); Olap.setPair(out, o + 48, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w5 >>> 58 | w6 << 6); Olap.setPair(out, o + 56, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w6 >>> 48 | w7 << 16); Olap.setPair(out, o + 64, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w7 >>> 38 | w8 << 26); Olap.setPair(out, o + 72, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w8 >>> 28 | w9 << 36); Olap.setPair(out, o + 80, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w9 >>> 18 | w10 << 46); Olap.setPair(out, o + 88, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w10 >>> 8); Olap.setPair(out, o + 96, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w10 >>> 62 | w11 << 2); Olap.setPair(out, o + 104, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w11 >>> 52 | w12 << 12); Olap.setPair(out, o + 112, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w12 >>> 42 | w13 << 22); Olap.setPair(out, o + 120, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w13 >>> 32 | w14 << 32); Olap.setPair(out, o + 128, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w14 >>> 22 | w15 << 42); Olap.setPair(out, o + 136, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w15 >>> 12 | w16 << 52); Olap.setPair(out, o + 144, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w16 >>> 2); Olap.setPair(out, o + 152, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w16 >>> 56 | w17 << 8); Olap.setPair(out, o + 160, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w17 >>> 46 | w18 << 18); Olap.setPair(out, o + 168, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w18 >>> 36 | w19 << 28); Olap.setPair(out, o + 176, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w19 >>> 26 | w20 << 38); Olap.setPair(out, o + 184, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w20 >>> 16 | w21 << 48); Olap.setPair(out, o + 192, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w21 >>> 6); Olap.setPair(out, o + 200, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w21 >>> 60 | w22 << 4); Olap.setPair(out, o + 208, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w22 >>> 50 | w23 << 14); Olap.setPair(out, o + 216, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w23 >>> 40 | w24 << 24); Olap.setPair(out, o + 224, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w24 >>> 30 | w25 << 34); Olap.setPair(out, o + 232, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w25 >>> 20 | w26 << 44); Olap.setPair(out, o + 240, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
            { final long x = (w26 >>> 10); Olap.setPair(out, o + 248, x & 0x7ffffffL | x << 5 & 0x7ffffff00000000L); }
        }
    }

    private static void unpack28(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 224) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            final long w22 = Olap.getLong(in + 176);
            final long w23 = Olap.getLong(in + 184);
            final long w24 = Olap.getLong(in + 192);
            final long w25 = Olap.getLong(in + 200);
            final long w26 = Olap.getLong(in + 208);
            final long w27 = Olap.getLong(in + 216);
            { final long x = w0; Olap.setPair(out, o, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w0 >>> 56 | w1 << 8); Olap.setPair(out, o + 8, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w1 >>> 48 | w2 << 16); Olap.setPair(out, o + 16, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w2 >>> 40 | w3 << 24); Olap.setPair(out, o + 24, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w3 >>> 32 | w4 << 32); Olap.setPair(out, o + 32, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w4 >>> 24 | w5 << 40); Olap.setPair(out, o + 40, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w5 >>> 16 | w6 << 48); Olap.setPair(out, o + 48, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w6 >>> 8); Olap.setPair(out, o + 56, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = w7; Olap.setPair(out, o + 64, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w7 >>> 56 | w8 << 8); Olap.setPair(out, o + 72, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w8 >>> 48 | w9 << 16); Olap.setPair(out, o + 80, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w9 >>> 40 | w10 << 24); Olap.setPair(out, o + 88, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w10 >>> 32 | w11 << 32); Olap.setPair(out, o + 96, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w11 >>> 24 | w12 << 40); Olap.setPair(out, o + 104, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w12 >>> 16 | w13 << 48); Olap.setPair(out, o + 112, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w13 >>> 8); Olap.setPair(out, o + 120, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = w14; Olap.setPair(out, o + 128, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w14 >>> 56 | w15 << 8); Olap.setPair(out, o + 136, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w15 >>> 48 | w16 << 16); Olap.setPair(out, o + 144, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w16 >>> 40 | w17 << 24); Olap.setPair(out, o + 152, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w17 >>> 32 | w18 << 32); Olap.setPair(out, o + 160, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w18 >>> 24 | w19 << 40); Olap.setPair(out, o + 168, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w19 >>> 16 | w20 << 48); Olap.setPair(out, o + 176, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w20 >>> 8); Olap.setPair(out, o + 184, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = w21; Olap.setPair(out, o + 192, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w21 >>> 56 | w22 << 8); Olap.setPair(out, o + 200, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w22 >>> 48 | w23 << 16); Olap.setPair(out, o + 208, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w23 >>> 40 | w24 << 24); Olap.setPair(out, o + 216, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w24 >>> 32 | w25 << 32); Olap.setPair(out, o + 224, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w25 >>> 24 | w26 << 40); Olap.setPair(out, o + 232, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w26 >>> 16 | w27 << 48); Olap.setPair(out, o + 240, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
            { final long x = (w27 >>> 8); Olap.setPair(out, o + 248, x & 0xfffffffL | x << 4 & 0xfffffff00000000L); }
        }
    }

    private static void unpack29(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 232) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            final long w22 = Olap.getLong(in + 176);
            final long w23 = Olap.getLong(in + 184);
            final long w24 = Olap.getLong(in + 192);
            final long w25 = Olap.getLong(in + 200);
            final long w26 = Olap.getLong(in + 208);
            final long w27 = Olap.getLong(in + 216);
            final long w28 = Olap.getLong(in + 224);
            { final long x = w0; Olap.setPair(out, o, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w0 >>> 58 | w1 << 6); Olap.setPair(out, o + 8, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w1 >>> 52 | w2 << 12); Olap.setPair(out, o + 16, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w2 >>> 46 | w3 << 18); Olap.setPair(out, o + 24, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w3 >>> 40 | w4 << 24); Olap.setPair(out, o + 32, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w4 >>> 34 | w5 << 30); Olap.setPair(out, o + 40, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w5 >>> 28 | w6 << 36); Olap.setPair(out, o + 48, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w6 >>> 22 | w7 << 42); Olap.setPair(out, o + 56, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w7 >>> 16 | w8 << 48); Olap.setPair(out, o + 64, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w8 >>> 10 | w9 << 54); Olap.setPair(out, o + 72, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w9 >>> 4); Olap.setPair(out, o + 80, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w9 >>> 62 | w10 << 2); Olap.setPair(out, o + 88, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w10 >>> 56 | w11 << 8); Olap.setPair(out, o + 96, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w11 >>> 50 | w12 << 14); Olap.setPair(out, o + 104, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w12 >>> 44 | w13 << 20); Olap.setPair(out, o + 112, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w13 >>> 38 | w14 << 26); Olap.setPair(out, o + 120, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w14 >>> 32 | w15 << 32); Olap.setPair(out, o + 128, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w15 >>> 26 | w16 << 38); Olap.setPair(out, o + 136, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w16 >>> 20 | w17 << 44); Olap.setPair(out, o + 144, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w17 >>> 14 | w18 << 50); Olap.setPair(out, o + 152, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w18 >>> 8 | w19 << 56); Olap.setPair(out, o + 160, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w19 >>> 2); Olap.setPair(out, o + 168, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w19 >>> 60 | w20 << 4); Olap.setPair(out, o + 176, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w20 >>> 54 | w21 << 10); Olap.setPair(out, o + 184, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w21 >>> 48 | w22 << 16); Olap.setPair(out, o + 192, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w22 >>> 42 | w23 << 22); Olap.setPair(out, o + 200, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w23 >>> 36 | w24 << 28); Olap.setPair(out, o + 208, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w24 >>> 30 | w25 << 34); Olap.setPair(out, o + 216, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w25 >>> 24 | w26 << 40); Olap.setPair(out, o + 224, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w26 >>> 18 | w27 << 46); Olap.setPair(out, o + 232, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w27 >>> 12 | w28 << 52); Olap.setPair(out, o + 240, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
            { final long x = (w28 >>> 6); Olap.setPair(out, o + 248, x & 0x1fffffffL | x << 3 & 0x1fffffff00000000L); }
        }
    }

    private static void unpack30(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 240) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            final long w22 = Olap.getLong(in + 176);
            final long w23 = Olap.getLong(in + 184);
            final long w24 = Olap.getLong(in + 192);
            final long w25 = Olap.getLong(in + 200);
            final long w26 = Olap.getLong(in + 208);
            final long w27 = Olap.getLong(in + 216);
            final long w28 = Olap.getLong(in + 224);
            final long w29 = Olap.getLong(in + 232);
            { final long x = w0; Olap.setPair(out, o, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w0 >>> 60 | w1 << 4); Olap.setPair(out, o + 8, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w1 >>> 56 | w2 << 8); Olap.setPair(out, o + 16, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w2 >>> 52 | w3 << 12); Olap.setPair(out, o + 24, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w3 >>> 48 | w4 << 16); Olap.setPair(out, o + 32, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w4 >>> 44 | w5 << 20); Olap.setPair(out, o + 40, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w5 >>> 40 | w6 << 24); Olap.setPair(out, o + 48, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w6 >>> 36 | w7 << 28); Olap.setPair(out, o + 56, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w7 >>> 32 | w8 << 32); Olap.setPair(out, o + 64, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w8 >>> 28 | w9 << 36); Olap.setPair(out, o + 72, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w9 >>> 24 | w10 << 40); Olap.setPair(out, o + 80, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w10 >>> 20 | w11 << 44); Olap.setPair(out, o + 88, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w11 >>> 16 | w12 << 48); Olap.setPair(out, o + 96, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w12 >>> 12 | w13 << 52); Olap.setPair(out, o + 104, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w13 >>> 8 | w14 << 56); Olap.setPair(out, o + 112, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w14 >>> 4); Olap.setPair(out, o + 120, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = w15; Olap.setPair(out, o + 128, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w15 >>> 60 | w16 << 4); Olap.setPair(out, o + 136, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w16 >>> 56 | w17 << 8); Olap.setPair(out, o + 144, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w17 >>> 52 | w18 << 12); Olap.setPair(out, o + 152, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w18 >>> 48 | w19 << 16); Olap.setPair(out, o + 160, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w19 >>> 44 | w20 << 20); Olap.setPair(out, o + 168, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w20 >>> 40 | w21 << 24); Olap.setPair(out, o + 176, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w21 >>> 36 | w22 << 28); Olap.setPair(out, o + 184, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w22 >>> 32 | w23 << 32); Olap.setPair(out, o + 192, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w23 >>> 28 | w24 << 36); Olap.setPair(out, o + 200, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w24 >>> 24 | w25 << 40); Olap.setPair(out, o + 208, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w25 >>> 20 | w26 << 44); Olap.setPair(out, o + 216, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w26 >>> 16 | w27 << 48); Olap.setPair(out, o + 224, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w27 >>> 12 | w28 << 52); Olap.setPair(out, o + 232, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w28 >>> 8 | w29 << 56); Olap.setPair(out, o + 240, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
            { final long x = (w29 >>> 4); Olap.setPair(out, o + 248, x & 0x3fffffffL | x << 2 & 0x3fffffff00000000L); }
        }
    }

    private static void unpack31(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 248) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            final long w22 = Olap.getLong(in + 176);
            final long w23 = Olap.getLong(in + 184);
            final long w24 = Olap.getLong(in + 192);
            final long w25 = Olap.getLong(in + 200);
            final long w26 = Olap.getLong(in + 208);
            final long w27 = Olap.getLong(in + 216);
            final long w28 = Olap.getLong(in + 224);
            final long w29 = Olap.getLong(in + 232);
            final long w30 = Olap.getLong(in + 240);
            { final long x = w0; Olap.setPair(out, o, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w0 >>> 62 | w1 << 2); Olap.setPair(out, o + 8, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w1 >>> 60 | w2 << 4); Olap.setPair(out, o + 16, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w2 >>> 58 | w3 << 6); Olap.setPair(out, o + 24, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w3 >>> 56 | w4 << 8); Olap.setPair(out, o + 32, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w4 >>> 54 | w5 << 10); Olap.setPair(out, o + 40, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w5 >>> 52 | w6 << 12); Olap.setPair(out, o + 48, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w6 >>> 50 | w7 << 14); Olap.setPair(out, o + 56, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w7 >>> 48 | w8 << 16); Olap.setPair(out, o + 64, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w8 >>> 46 | w9 << 18); Olap.setPair(out, o + 72, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w9 >>> 44 | w10 << 20); Olap.setPair(out, o + 80, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w10 >>> 42 | w11 << 22); Olap.setPair(out, o + 88, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w11 >>> 40 | w12 << 24); Olap.setPair(out, o + 96, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w12 >>> 38 | w13 << 26); Olap.setPair(out, o + 104, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w13 >>> 36 | w14 << 28); Olap.setPair(out, o + 112, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w14 >>> 34 | w15 << 30); Olap.setPair(out, o + 120, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w15 >>> 32 | w16 << 32); Olap.setPair(out, o + 128, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w16 >>> 30 | w17 << 34); Olap.setPair(out, o + 136, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w17 >>> 28 | w18 << 36); Olap.setPair(out, o + 144, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w18 >>> 26 | w19 << 38); Olap.setPair(out, o + 152, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w19 >>> 24 | w20 << 40); Olap.setPair(out, o + 160, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w20 >>> 22 | w21 << 42); Olap.setPair(out, o + 168, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w21 >>> 20 | w22 << 44); Olap.setPair(out, o + 176, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w22 >>> 18 | w23 << 46); Olap.setPair(out, o + 184, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w23 >>> 16 | w24 << 48); Olap.setPair(out, o + 192, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w24 >>> 14 | w25 << 50); Olap.setPair(out, o + 200, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w25 >>> 12 | w26 << 52); Olap.setPair(out, o + 208, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w26 >>> 10 | w27 << 54); Olap.setPair(out, o + 216, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w27 >>> 8 | w28 << 56); Olap.setPair(out, o + 224, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w28 >>> 6 | w29 << 58); Olap.setPair(out, o + 232, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w29 >>> 4 | w30 << 60); Olap.setPair(out, o + 240, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
            { final long x = (w30 >>> 2); Olap.setPair(out, o + 248, x & 0x7fffffffL | x << 1 & 0x7fffffff00000000L); }
        }
    }

    private static void unpack32(long in, int[] out, int off, int n) {
        long o = Olap.AI + 4L * off;
        for (final long end = o + 4L * n; o < end; o += 256, in += 256) {
            final long w0 = Olap.getLong(in);
            final long w1 = Olap.getLong(in + 8);
            final long w2 = Olap.getLong(in + 16);
            final long w3 = Olap.getLong(in + 24);
            final long w4 = Olap.getLong(in + 32);
            final long w5 = Olap.getLong(in + 40);
            final long w6 = Olap.getLong(in + 48);
            final long w7 = Olap.getLong(in + 56);
            final long w8 = Olap.getLong(in + 64);
            final long w9 = Olap.getLong(in + 72);
            final long w10 = Olap.getLong(in + 80);
            final long w11 = Olap.getLong(in + 88);
            final long w12 = Olap.getLong(in + 96);
            final long w13 = Olap.getLong(in + 104);
            final long w14 = Olap.getLong(in + 112);
            final long w15 = Olap.getLong(in + 120);
            final long w16 = Olap.getLong(in + 128);
            final long w17 = Olap.getLong(in + 136);
            final long w18 = Olap.getLong(in + 144);
            final long w19 = Olap.getLong(in + 152);
            final long w20 = Olap.getLong(in + 160);
            final long w21 = Olap.getLong(in + 168);
            final long w22 = Olap.getLong(in + 176);
            final long w23 = Olap.getLong(in + 184);
            final long w24 = Olap.getLong(in + 192);
            final long w25 = Olap.getLong(in + 200);
            final long w26 = Olap.getLong(in + 208);
            final long w27 = Olap.getLong(in + 216);
            final long w28 = Olap.getLong(in + 224);
            final long w29 = Olap.getLong(in + 232);
            final long w30 = Olap.getLong(in + 240);
            final long w31 = Olap.getLong(in + 248);
            Olap.setPair(out, o, w0);
            Olap.setPair(out, o + 8, w1);
            Olap.setPair(out, o + 16, w2);
            Olap.setPair(out, o + 24, w3);
            Olap.setPair(out, o + 32, w4);
            Olap.setPair(out, o + 40, w5);
            Olap.setPair(out, o + 48, w6);
            Olap.setPair(out, o + 56, w7);
            Olap.setPair(out, o + 64, w8);
            Olap.setPair(out, o + 72, w9);
            Olap.setPair(out, o + 80, w10);
            Olap.setPair(out, o + 88, w11);
            Olap.setPair(out, o + 96, w12);
            Olap.setPair(out, o + 104, w13);
            Olap.setPair(out, o + 112, w14);
            Olap.setPair(out, o + 120, w15);
            Olap.setPair(out, o + 128, w16);
            Olap.setPair(out, o + 136, w17);
            Olap.setPair(out, o + 144, w18);
            Olap.setPair(out, o + 152, w19);
            Olap.setPair(out, o + 160, w20);
            Olap.setPair(out, o + 168, w21);
            Olap.setPair(out, o + 176, w22);
            Olap.setPair(out, o + 184, w23);
            Olap.setPair(out, o + 192, w24);
            Olap.setPair(out, o + 200, w25);
            Olap.setPair(out, o + 208, w26);
            Olap.setPair(out, o + 216, w27);
            Olap.setPair(out, o + 224, w28);
            Olap.setPair(out, o + 232, w29);
            Olap.setPair(out, o + 240, w30);
            Olap.setPair(out, o + 248, w31);
        }
    }
}
