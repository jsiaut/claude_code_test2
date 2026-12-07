// Code engendré par GenUnpack.cs ; ne pas modifier.
static unsafe partial class Olap {
    // Tables des petites largeurs : pour chaque octet, ses valeurs, une par entier de 32 bits.
    static readonly ulong* Tab1 = UnpackTable(1), Tab2 = UnpackTable(2), Tab4 = UnpackTable(4);
    static ulong* UnpackTable(int w) {
        int per = 8 / w, words = per / 2;
        ulong* t = (ulong*)System.Runtime.InteropServices.NativeMemory.AlignedAlloc((nuint)(256 * words * 8), 64);
        for (uint v = 0; v < 256; v++)
            for (int j = 0; j < words; j++)
                t[v * words + j] = (v >> (2 * j * w) & ((1u << w) - 1)) | (ulong)(v >> ((2 * j + 1) * w) & ((1u << w) - 1)) << 32;
        return t;
    }
    static void Unpack1(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; inp++) {
            ulong x = *inp;
            for (int s = 0; s < 64; s += 8, o += 4) {
                ulong* t = Tab1 + ((x >> s & 0xFF) << 2);
                o[0] = t[0] + bb; o[1] = t[1] + bb; o[2] = t[2] + bb; o[3] = t[3] + bb;
            }
        }
    }
    static void Unpack2(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; inp++) {
            ulong x = *inp;
            for (int s = 0; s < 64; s += 8, o += 2) {
                ulong* t = Tab2 + ((x >> s & 0xFF) << 1);
                o[0] = t[0] + bb; o[1] = t[1] + bb;
            }
        }
    }
    static void Unpack3(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 3) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2];
            { ulong x = w0; o[0] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w0 >> 6); o[1] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w0 >> 12); o[2] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w0 >> 18); o[3] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w0 >> 24); o[4] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w0 >> 30); o[5] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w0 >> 36); o[6] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w0 >> 42); o[7] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w0 >> 48); o[8] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w0 >> 54); o[9] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w0 >> 60 | w1 << 4); o[10] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 2); o[11] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 8); o[12] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 14); o[13] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 20); o[14] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 26); o[15] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 32); o[16] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 38); o[17] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 44); o[18] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 50); o[19] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 56); o[20] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w1 >> 62 | w2 << 2); o[21] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w2 >> 4); o[22] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w2 >> 10); o[23] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w2 >> 16); o[24] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w2 >> 22); o[25] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w2 >> 28); o[26] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w2 >> 34); o[27] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w2 >> 40); o[28] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w2 >> 46); o[29] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w2 >> 52); o[30] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
            { ulong x = (w2 >> 58); o[31] = (x & 0x7 | x << 29 & 0x700000000) + bb; }
        }
    }
    static void Unpack4(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; inp++) {
            ulong x = *inp;
            for (int s = 0; s < 64; s += 8, o += 1) {
                ulong* t = Tab4 + ((x >> s & 0xFF));
                o[0] = t[0] + bb;
            }
        }
    }
    static void Unpack5(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 5) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4];
            { ulong x = w0; o[0] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w0 >> 10); o[1] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w0 >> 20); o[2] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w0 >> 30); o[3] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w0 >> 40); o[4] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w0 >> 50); o[5] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w0 >> 60 | w1 << 4); o[6] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w1 >> 6); o[7] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w1 >> 16); o[8] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w1 >> 26); o[9] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w1 >> 36); o[10] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w1 >> 46); o[11] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w1 >> 56 | w2 << 8); o[12] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w2 >> 2); o[13] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w2 >> 12); o[14] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w2 >> 22); o[15] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w2 >> 32); o[16] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w2 >> 42); o[17] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w2 >> 52); o[18] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w2 >> 62 | w3 << 2); o[19] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w3 >> 8); o[20] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w3 >> 18); o[21] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w3 >> 28); o[22] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w3 >> 38); o[23] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w3 >> 48); o[24] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w3 >> 58 | w4 << 6); o[25] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w4 >> 4); o[26] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w4 >> 14); o[27] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w4 >> 24); o[28] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w4 >> 34); o[29] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w4 >> 44); o[30] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
            { ulong x = (w4 >> 54); o[31] = (x & 0x1F | x << 27 & 0x1F00000000) + bb; }
        }
    }
    static void Unpack6(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 6) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5];
            { ulong x = w0; o[0] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w0 >> 12); o[1] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w0 >> 24); o[2] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w0 >> 36); o[3] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w0 >> 48); o[4] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w0 >> 60 | w1 << 4); o[5] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w1 >> 8); o[6] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w1 >> 20); o[7] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w1 >> 32); o[8] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w1 >> 44); o[9] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w1 >> 56 | w2 << 8); o[10] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w2 >> 4); o[11] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w2 >> 16); o[12] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w2 >> 28); o[13] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w2 >> 40); o[14] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w2 >> 52); o[15] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = w3; o[16] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w3 >> 12); o[17] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w3 >> 24); o[18] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w3 >> 36); o[19] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w3 >> 48); o[20] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w3 >> 60 | w4 << 4); o[21] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w4 >> 8); o[22] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w4 >> 20); o[23] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w4 >> 32); o[24] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w4 >> 44); o[25] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w4 >> 56 | w5 << 8); o[26] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w5 >> 4); o[27] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w5 >> 16); o[28] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w5 >> 28); o[29] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w5 >> 40); o[30] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
            { ulong x = (w5 >> 52); o[31] = (x & 0x3F | x << 26 & 0x3F00000000) + bb; }
        }
    }
    static void Unpack7(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 7) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6];
            { ulong x = w0; o[0] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w0 >> 14); o[1] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w0 >> 28); o[2] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w0 >> 42); o[3] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w0 >> 56 | w1 << 8); o[4] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w1 >> 6); o[5] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w1 >> 20); o[6] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w1 >> 34); o[7] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w1 >> 48); o[8] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w1 >> 62 | w2 << 2); o[9] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w2 >> 12); o[10] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w2 >> 26); o[11] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w2 >> 40); o[12] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w2 >> 54 | w3 << 10); o[13] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w3 >> 4); o[14] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w3 >> 18); o[15] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w3 >> 32); o[16] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w3 >> 46); o[17] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w3 >> 60 | w4 << 4); o[18] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w4 >> 10); o[19] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w4 >> 24); o[20] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w4 >> 38); o[21] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w4 >> 52 | w5 << 12); o[22] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w5 >> 2); o[23] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w5 >> 16); o[24] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w5 >> 30); o[25] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w5 >> 44); o[26] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w5 >> 58 | w6 << 6); o[27] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w6 >> 8); o[28] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w6 >> 22); o[29] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w6 >> 36); o[30] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
            { ulong x = (w6 >> 50); o[31] = (x & 0x7F | x << 25 & 0x7F00000000) + bb; }
        }
    }
    static void Unpack8(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 8) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7];
            { ulong x = w0; o[0] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w0 >> 16); o[1] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w0 >> 32); o[2] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w0 >> 48); o[3] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = w1; o[4] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w1 >> 16); o[5] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w1 >> 32); o[6] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w1 >> 48); o[7] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = w2; o[8] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w2 >> 16); o[9] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w2 >> 32); o[10] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w2 >> 48); o[11] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = w3; o[12] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w3 >> 16); o[13] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w3 >> 32); o[14] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w3 >> 48); o[15] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = w4; o[16] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w4 >> 16); o[17] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w4 >> 32); o[18] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w4 >> 48); o[19] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = w5; o[20] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w5 >> 16); o[21] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w5 >> 32); o[22] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w5 >> 48); o[23] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = w6; o[24] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w6 >> 16); o[25] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w6 >> 32); o[26] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w6 >> 48); o[27] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = w7; o[28] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w7 >> 16); o[29] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w7 >> 32); o[30] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
            { ulong x = (w7 >> 48); o[31] = (x & 0xFF | x << 24 & 0xFF00000000) + bb; }
        }
    }
    static void Unpack9(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 9) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8];
            { ulong x = w0; o[0] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w0 >> 18); o[1] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w0 >> 36); o[2] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w0 >> 54 | w1 << 10); o[3] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w1 >> 8); o[4] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w1 >> 26); o[5] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w1 >> 44); o[6] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w1 >> 62 | w2 << 2); o[7] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w2 >> 16); o[8] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w2 >> 34); o[9] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w2 >> 52 | w3 << 12); o[10] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w3 >> 6); o[11] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w3 >> 24); o[12] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w3 >> 42); o[13] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w3 >> 60 | w4 << 4); o[14] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w4 >> 14); o[15] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w4 >> 32); o[16] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w4 >> 50 | w5 << 14); o[17] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w5 >> 4); o[18] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w5 >> 22); o[19] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w5 >> 40); o[20] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w5 >> 58 | w6 << 6); o[21] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w6 >> 12); o[22] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w6 >> 30); o[23] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w6 >> 48 | w7 << 16); o[24] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w7 >> 2); o[25] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w7 >> 20); o[26] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w7 >> 38); o[27] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w7 >> 56 | w8 << 8); o[28] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w8 >> 10); o[29] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w8 >> 28); o[30] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
            { ulong x = (w8 >> 46); o[31] = (x & 0x1FF | x << 23 & 0x1FF00000000) + bb; }
        }
    }
    static void Unpack10(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 10) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9];
            { ulong x = w0; o[0] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w0 >> 20); o[1] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w0 >> 40); o[2] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w0 >> 60 | w1 << 4); o[3] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w1 >> 16); o[4] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w1 >> 36); o[5] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w1 >> 56 | w2 << 8); o[6] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w2 >> 12); o[7] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w2 >> 32); o[8] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w2 >> 52 | w3 << 12); o[9] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w3 >> 8); o[10] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w3 >> 28); o[11] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w3 >> 48 | w4 << 16); o[12] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w4 >> 4); o[13] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w4 >> 24); o[14] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w4 >> 44); o[15] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = w5; o[16] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w5 >> 20); o[17] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w5 >> 40); o[18] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w5 >> 60 | w6 << 4); o[19] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w6 >> 16); o[20] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w6 >> 36); o[21] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w6 >> 56 | w7 << 8); o[22] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w7 >> 12); o[23] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w7 >> 32); o[24] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w7 >> 52 | w8 << 12); o[25] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w8 >> 8); o[26] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w8 >> 28); o[27] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w8 >> 48 | w9 << 16); o[28] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w9 >> 4); o[29] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w9 >> 24); o[30] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
            { ulong x = (w9 >> 44); o[31] = (x & 0x3FF | x << 22 & 0x3FF00000000) + bb; }
        }
    }
    static void Unpack11(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 11) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10];
            { ulong x = w0; o[0] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w0 >> 22); o[1] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w0 >> 44 | w1 << 20); o[2] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w1 >> 2); o[3] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w1 >> 24); o[4] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w1 >> 46 | w2 << 18); o[5] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w2 >> 4); o[6] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w2 >> 26); o[7] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w2 >> 48 | w3 << 16); o[8] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w3 >> 6); o[9] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w3 >> 28); o[10] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w3 >> 50 | w4 << 14); o[11] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w4 >> 8); o[12] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w4 >> 30); o[13] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w4 >> 52 | w5 << 12); o[14] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w5 >> 10); o[15] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w5 >> 32); o[16] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w5 >> 54 | w6 << 10); o[17] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w6 >> 12); o[18] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w6 >> 34); o[19] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w6 >> 56 | w7 << 8); o[20] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w7 >> 14); o[21] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w7 >> 36); o[22] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w7 >> 58 | w8 << 6); o[23] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w8 >> 16); o[24] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w8 >> 38); o[25] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w8 >> 60 | w9 << 4); o[26] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w9 >> 18); o[27] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w9 >> 40); o[28] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w9 >> 62 | w10 << 2); o[29] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w10 >> 20); o[30] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
            { ulong x = (w10 >> 42); o[31] = (x & 0x7FF | x << 21 & 0x7FF00000000) + bb; }
        }
    }
    static void Unpack12(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 12) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11];
            { ulong x = w0; o[0] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w0 >> 24); o[1] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w0 >> 48 | w1 << 16); o[2] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w1 >> 8); o[3] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w1 >> 32); o[4] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w1 >> 56 | w2 << 8); o[5] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w2 >> 16); o[6] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w2 >> 40); o[7] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = w3; o[8] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w3 >> 24); o[9] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w3 >> 48 | w4 << 16); o[10] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w4 >> 8); o[11] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w4 >> 32); o[12] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w4 >> 56 | w5 << 8); o[13] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w5 >> 16); o[14] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w5 >> 40); o[15] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = w6; o[16] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w6 >> 24); o[17] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w6 >> 48 | w7 << 16); o[18] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w7 >> 8); o[19] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w7 >> 32); o[20] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w7 >> 56 | w8 << 8); o[21] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w8 >> 16); o[22] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w8 >> 40); o[23] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = w9; o[24] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w9 >> 24); o[25] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w9 >> 48 | w10 << 16); o[26] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w10 >> 8); o[27] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w10 >> 32); o[28] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w10 >> 56 | w11 << 8); o[29] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w11 >> 16); o[30] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
            { ulong x = (w11 >> 40); o[31] = (x & 0xFFF | x << 20 & 0xFFF00000000) + bb; }
        }
    }
    static void Unpack13(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 13) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12];
            { ulong x = w0; o[0] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w0 >> 26); o[1] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w0 >> 52 | w1 << 12); o[2] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w1 >> 14); o[3] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w1 >> 40 | w2 << 24); o[4] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w2 >> 2); o[5] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w2 >> 28); o[6] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w2 >> 54 | w3 << 10); o[7] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w3 >> 16); o[8] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w3 >> 42 | w4 << 22); o[9] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w4 >> 4); o[10] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w4 >> 30); o[11] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w4 >> 56 | w5 << 8); o[12] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w5 >> 18); o[13] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w5 >> 44 | w6 << 20); o[14] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w6 >> 6); o[15] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w6 >> 32); o[16] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w6 >> 58 | w7 << 6); o[17] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w7 >> 20); o[18] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w7 >> 46 | w8 << 18); o[19] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w8 >> 8); o[20] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w8 >> 34); o[21] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w8 >> 60 | w9 << 4); o[22] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w9 >> 22); o[23] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w9 >> 48 | w10 << 16); o[24] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w10 >> 10); o[25] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w10 >> 36); o[26] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w10 >> 62 | w11 << 2); o[27] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w11 >> 24); o[28] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w11 >> 50 | w12 << 14); o[29] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w12 >> 12); o[30] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
            { ulong x = (w12 >> 38); o[31] = (x & 0x1FFF | x << 19 & 0x1FFF00000000) + bb; }
        }
    }
    static void Unpack14(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 14) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13];
            { ulong x = w0; o[0] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w0 >> 28); o[1] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w0 >> 56 | w1 << 8); o[2] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w1 >> 20); o[3] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w1 >> 48 | w2 << 16); o[4] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w2 >> 12); o[5] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w2 >> 40 | w3 << 24); o[6] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w3 >> 4); o[7] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w3 >> 32); o[8] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w3 >> 60 | w4 << 4); o[9] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w4 >> 24); o[10] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w4 >> 52 | w5 << 12); o[11] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w5 >> 16); o[12] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w5 >> 44 | w6 << 20); o[13] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w6 >> 8); o[14] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w6 >> 36); o[15] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = w7; o[16] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w7 >> 28); o[17] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w7 >> 56 | w8 << 8); o[18] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w8 >> 20); o[19] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w8 >> 48 | w9 << 16); o[20] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w9 >> 12); o[21] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w9 >> 40 | w10 << 24); o[22] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w10 >> 4); o[23] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w10 >> 32); o[24] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w10 >> 60 | w11 << 4); o[25] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w11 >> 24); o[26] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w11 >> 52 | w12 << 12); o[27] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w12 >> 16); o[28] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w12 >> 44 | w13 << 20); o[29] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w13 >> 8); o[30] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
            { ulong x = (w13 >> 36); o[31] = (x & 0x3FFF | x << 18 & 0x3FFF00000000) + bb; }
        }
    }
    static void Unpack15(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 15) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14];
            { ulong x = w0; o[0] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w0 >> 30); o[1] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w0 >> 60 | w1 << 4); o[2] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w1 >> 26); o[3] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w1 >> 56 | w2 << 8); o[4] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w2 >> 22); o[5] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w2 >> 52 | w3 << 12); o[6] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w3 >> 18); o[7] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w3 >> 48 | w4 << 16); o[8] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w4 >> 14); o[9] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w4 >> 44 | w5 << 20); o[10] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w5 >> 10); o[11] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w5 >> 40 | w6 << 24); o[12] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w6 >> 6); o[13] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w6 >> 36 | w7 << 28); o[14] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w7 >> 2); o[15] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w7 >> 32); o[16] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w7 >> 62 | w8 << 2); o[17] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w8 >> 28); o[18] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w8 >> 58 | w9 << 6); o[19] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w9 >> 24); o[20] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w9 >> 54 | w10 << 10); o[21] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w10 >> 20); o[22] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w10 >> 50 | w11 << 14); o[23] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w11 >> 16); o[24] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w11 >> 46 | w12 << 18); o[25] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w12 >> 12); o[26] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w12 >> 42 | w13 << 22); o[27] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w13 >> 8); o[28] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w13 >> 38 | w14 << 26); o[29] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w14 >> 4); o[30] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
            { ulong x = (w14 >> 34); o[31] = (x & 0x7FFF | x << 17 & 0x7FFF00000000) + bb; }
        }
    }
    static void Unpack16(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 16) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15];
            { ulong x = w0; o[0] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w0 >> 32); o[1] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w1; o[2] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w1 >> 32); o[3] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w2; o[4] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w2 >> 32); o[5] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w3; o[6] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w3 >> 32); o[7] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w4; o[8] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w4 >> 32); o[9] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w5; o[10] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w5 >> 32); o[11] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w6; o[12] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w6 >> 32); o[13] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w7; o[14] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w7 >> 32); o[15] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w8; o[16] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w8 >> 32); o[17] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w9; o[18] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w9 >> 32); o[19] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w10; o[20] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w10 >> 32); o[21] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w11; o[22] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w11 >> 32); o[23] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w12; o[24] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w12 >> 32); o[25] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w13; o[26] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w13 >> 32); o[27] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w14; o[28] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w14 >> 32); o[29] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = w15; o[30] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
            { ulong x = (w15 >> 32); o[31] = (x & 0xFFFF | x << 16 & 0xFFFF00000000) + bb; }
        }
    }
    static void Unpack17(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 17) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16];
            { ulong x = w0; o[0] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w0 >> 34 | w1 << 30); o[1] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w1 >> 4); o[2] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w1 >> 38 | w2 << 26); o[3] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w2 >> 8); o[4] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w2 >> 42 | w3 << 22); o[5] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w3 >> 12); o[6] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w3 >> 46 | w4 << 18); o[7] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w4 >> 16); o[8] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w4 >> 50 | w5 << 14); o[9] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w5 >> 20); o[10] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w5 >> 54 | w6 << 10); o[11] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w6 >> 24); o[12] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w6 >> 58 | w7 << 6); o[13] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w7 >> 28); o[14] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w7 >> 62 | w8 << 2); o[15] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w8 >> 32 | w9 << 32); o[16] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w9 >> 2); o[17] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w9 >> 36 | w10 << 28); o[18] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w10 >> 6); o[19] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w10 >> 40 | w11 << 24); o[20] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w11 >> 10); o[21] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w11 >> 44 | w12 << 20); o[22] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w12 >> 14); o[23] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w12 >> 48 | w13 << 16); o[24] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w13 >> 18); o[25] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w13 >> 52 | w14 << 12); o[26] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w14 >> 22); o[27] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w14 >> 56 | w15 << 8); o[28] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w15 >> 26); o[29] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w15 >> 60 | w16 << 4); o[30] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
            { ulong x = (w16 >> 30); o[31] = (x & 0x1FFFF | x << 15 & 0x1FFFF00000000) + bb; }
        }
    }
    static void Unpack18(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 18) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17];
            { ulong x = w0; o[0] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w0 >> 36 | w1 << 28); o[1] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w1 >> 8); o[2] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w1 >> 44 | w2 << 20); o[3] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w2 >> 16); o[4] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w2 >> 52 | w3 << 12); o[5] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w3 >> 24); o[6] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w3 >> 60 | w4 << 4); o[7] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w4 >> 32 | w5 << 32); o[8] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w5 >> 4); o[9] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w5 >> 40 | w6 << 24); o[10] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w6 >> 12); o[11] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w6 >> 48 | w7 << 16); o[12] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w7 >> 20); o[13] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w7 >> 56 | w8 << 8); o[14] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w8 >> 28); o[15] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = w9; o[16] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w9 >> 36 | w10 << 28); o[17] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w10 >> 8); o[18] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w10 >> 44 | w11 << 20); o[19] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w11 >> 16); o[20] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w11 >> 52 | w12 << 12); o[21] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w12 >> 24); o[22] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w12 >> 60 | w13 << 4); o[23] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w13 >> 32 | w14 << 32); o[24] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w14 >> 4); o[25] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w14 >> 40 | w15 << 24); o[26] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w15 >> 12); o[27] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w15 >> 48 | w16 << 16); o[28] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w16 >> 20); o[29] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w16 >> 56 | w17 << 8); o[30] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
            { ulong x = (w17 >> 28); o[31] = (x & 0x3FFFF | x << 14 & 0x3FFFF00000000) + bb; }
        }
    }
    static void Unpack19(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 19) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18];
            { ulong x = w0; o[0] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w0 >> 38 | w1 << 26); o[1] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w1 >> 12); o[2] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w1 >> 50 | w2 << 14); o[3] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w2 >> 24); o[4] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w2 >> 62 | w3 << 2); o[5] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w3 >> 36 | w4 << 28); o[6] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w4 >> 10); o[7] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w4 >> 48 | w5 << 16); o[8] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w5 >> 22); o[9] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w5 >> 60 | w6 << 4); o[10] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w6 >> 34 | w7 << 30); o[11] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w7 >> 8); o[12] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w7 >> 46 | w8 << 18); o[13] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w8 >> 20); o[14] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w8 >> 58 | w9 << 6); o[15] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w9 >> 32 | w10 << 32); o[16] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w10 >> 6); o[17] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w10 >> 44 | w11 << 20); o[18] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w11 >> 18); o[19] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w11 >> 56 | w12 << 8); o[20] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w12 >> 30 | w13 << 34); o[21] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w13 >> 4); o[22] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w13 >> 42 | w14 << 22); o[23] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w14 >> 16); o[24] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w14 >> 54 | w15 << 10); o[25] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w15 >> 28 | w16 << 36); o[26] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w16 >> 2); o[27] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w16 >> 40 | w17 << 24); o[28] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w17 >> 14); o[29] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w17 >> 52 | w18 << 12); o[30] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
            { ulong x = (w18 >> 26); o[31] = (x & 0x7FFFF | x << 13 & 0x7FFFF00000000) + bb; }
        }
    }
    static void Unpack20(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 20) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19];
            { ulong x = w0; o[0] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w0 >> 40 | w1 << 24); o[1] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w1 >> 16); o[2] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w1 >> 56 | w2 << 8); o[3] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w2 >> 32 | w3 << 32); o[4] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w3 >> 8); o[5] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w3 >> 48 | w4 << 16); o[6] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w4 >> 24); o[7] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = w5; o[8] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w5 >> 40 | w6 << 24); o[9] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w6 >> 16); o[10] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w6 >> 56 | w7 << 8); o[11] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w7 >> 32 | w8 << 32); o[12] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w8 >> 8); o[13] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w8 >> 48 | w9 << 16); o[14] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w9 >> 24); o[15] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = w10; o[16] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w10 >> 40 | w11 << 24); o[17] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w11 >> 16); o[18] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w11 >> 56 | w12 << 8); o[19] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w12 >> 32 | w13 << 32); o[20] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w13 >> 8); o[21] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w13 >> 48 | w14 << 16); o[22] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w14 >> 24); o[23] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = w15; o[24] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w15 >> 40 | w16 << 24); o[25] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w16 >> 16); o[26] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w16 >> 56 | w17 << 8); o[27] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w17 >> 32 | w18 << 32); o[28] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w18 >> 8); o[29] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w18 >> 48 | w19 << 16); o[30] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
            { ulong x = (w19 >> 24); o[31] = (x & 0xFFFFF | x << 12 & 0xFFFFF00000000) + bb; }
        }
    }
    static void Unpack21(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 21) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20];
            { ulong x = w0; o[0] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w0 >> 42 | w1 << 22); o[1] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w1 >> 20); o[2] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w1 >> 62 | w2 << 2); o[3] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w2 >> 40 | w3 << 24); o[4] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w3 >> 18); o[5] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w3 >> 60 | w4 << 4); o[6] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w4 >> 38 | w5 << 26); o[7] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w5 >> 16); o[8] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w5 >> 58 | w6 << 6); o[9] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w6 >> 36 | w7 << 28); o[10] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w7 >> 14); o[11] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w7 >> 56 | w8 << 8); o[12] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w8 >> 34 | w9 << 30); o[13] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w9 >> 12); o[14] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w9 >> 54 | w10 << 10); o[15] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w10 >> 32 | w11 << 32); o[16] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w11 >> 10); o[17] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w11 >> 52 | w12 << 12); o[18] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w12 >> 30 | w13 << 34); o[19] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w13 >> 8); o[20] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w13 >> 50 | w14 << 14); o[21] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w14 >> 28 | w15 << 36); o[22] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w15 >> 6); o[23] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w15 >> 48 | w16 << 16); o[24] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w16 >> 26 | w17 << 38); o[25] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w17 >> 4); o[26] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w17 >> 46 | w18 << 18); o[27] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w18 >> 24 | w19 << 40); o[28] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w19 >> 2); o[29] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w19 >> 44 | w20 << 20); o[30] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
            { ulong x = (w20 >> 22); o[31] = (x & 0x1FFFFF | x << 11 & 0x1FFFFF00000000) + bb; }
        }
    }
    static void Unpack22(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 22) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21];
            { ulong x = w0; o[0] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w0 >> 44 | w1 << 20); o[1] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w1 >> 24 | w2 << 40); o[2] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w2 >> 4); o[3] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w2 >> 48 | w3 << 16); o[4] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w3 >> 28 | w4 << 36); o[5] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w4 >> 8); o[6] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w4 >> 52 | w5 << 12); o[7] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w5 >> 32 | w6 << 32); o[8] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w6 >> 12); o[9] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w6 >> 56 | w7 << 8); o[10] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w7 >> 36 | w8 << 28); o[11] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w8 >> 16); o[12] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w8 >> 60 | w9 << 4); o[13] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w9 >> 40 | w10 << 24); o[14] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w10 >> 20); o[15] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = w11; o[16] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w11 >> 44 | w12 << 20); o[17] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w12 >> 24 | w13 << 40); o[18] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w13 >> 4); o[19] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w13 >> 48 | w14 << 16); o[20] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w14 >> 28 | w15 << 36); o[21] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w15 >> 8); o[22] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w15 >> 52 | w16 << 12); o[23] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w16 >> 32 | w17 << 32); o[24] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w17 >> 12); o[25] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w17 >> 56 | w18 << 8); o[26] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w18 >> 36 | w19 << 28); o[27] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w19 >> 16); o[28] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w19 >> 60 | w20 << 4); o[29] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w20 >> 40 | w21 << 24); o[30] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
            { ulong x = (w21 >> 20); o[31] = (x & 0x3FFFFF | x << 10 & 0x3FFFFF00000000) + bb; }
        }
    }
    static void Unpack23(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 23) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21], w22 = inp[22];
            { ulong x = w0; o[0] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w0 >> 46 | w1 << 18); o[1] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w1 >> 28 | w2 << 36); o[2] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w2 >> 10); o[3] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w2 >> 56 | w3 << 8); o[4] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w3 >> 38 | w4 << 26); o[5] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w4 >> 20 | w5 << 44); o[6] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w5 >> 2); o[7] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w5 >> 48 | w6 << 16); o[8] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w6 >> 30 | w7 << 34); o[9] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w7 >> 12); o[10] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w7 >> 58 | w8 << 6); o[11] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w8 >> 40 | w9 << 24); o[12] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w9 >> 22 | w10 << 42); o[13] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w10 >> 4); o[14] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w10 >> 50 | w11 << 14); o[15] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w11 >> 32 | w12 << 32); o[16] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w12 >> 14); o[17] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w12 >> 60 | w13 << 4); o[18] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w13 >> 42 | w14 << 22); o[19] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w14 >> 24 | w15 << 40); o[20] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w15 >> 6); o[21] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w15 >> 52 | w16 << 12); o[22] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w16 >> 34 | w17 << 30); o[23] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w17 >> 16); o[24] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w17 >> 62 | w18 << 2); o[25] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w18 >> 44 | w19 << 20); o[26] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w19 >> 26 | w20 << 38); o[27] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w20 >> 8); o[28] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w20 >> 54 | w21 << 10); o[29] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w21 >> 36 | w22 << 28); o[30] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
            { ulong x = (w22 >> 18); o[31] = (x & 0x7FFFFF | x << 9 & 0x7FFFFF00000000) + bb; }
        }
    }
    static void Unpack24(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 24) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21], w22 = inp[22], w23 = inp[23];
            { ulong x = w0; o[0] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w0 >> 48 | w1 << 16); o[1] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w1 >> 32 | w2 << 32); o[2] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w2 >> 16); o[3] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = w3; o[4] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w3 >> 48 | w4 << 16); o[5] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w4 >> 32 | w5 << 32); o[6] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w5 >> 16); o[7] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = w6; o[8] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w6 >> 48 | w7 << 16); o[9] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w7 >> 32 | w8 << 32); o[10] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w8 >> 16); o[11] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = w9; o[12] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w9 >> 48 | w10 << 16); o[13] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w10 >> 32 | w11 << 32); o[14] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w11 >> 16); o[15] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = w12; o[16] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w12 >> 48 | w13 << 16); o[17] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w13 >> 32 | w14 << 32); o[18] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w14 >> 16); o[19] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = w15; o[20] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w15 >> 48 | w16 << 16); o[21] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w16 >> 32 | w17 << 32); o[22] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w17 >> 16); o[23] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = w18; o[24] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w18 >> 48 | w19 << 16); o[25] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w19 >> 32 | w20 << 32); o[26] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w20 >> 16); o[27] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = w21; o[28] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w21 >> 48 | w22 << 16); o[29] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w22 >> 32 | w23 << 32); o[30] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
            { ulong x = (w23 >> 16); o[31] = (x & 0xFFFFFF | x << 8 & 0xFFFFFF00000000) + bb; }
        }
    }
    static void Unpack25(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 25) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21], w22 = inp[22], w23 = inp[23], w24 = inp[24];
            { ulong x = w0; o[0] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w0 >> 50 | w1 << 14); o[1] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w1 >> 36 | w2 << 28); o[2] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w2 >> 22 | w3 << 42); o[3] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w3 >> 8); o[4] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w3 >> 58 | w4 << 6); o[5] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w4 >> 44 | w5 << 20); o[6] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w5 >> 30 | w6 << 34); o[7] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w6 >> 16 | w7 << 48); o[8] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w7 >> 2); o[9] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w7 >> 52 | w8 << 12); o[10] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w8 >> 38 | w9 << 26); o[11] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w9 >> 24 | w10 << 40); o[12] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w10 >> 10); o[13] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w10 >> 60 | w11 << 4); o[14] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w11 >> 46 | w12 << 18); o[15] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w12 >> 32 | w13 << 32); o[16] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w13 >> 18 | w14 << 46); o[17] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w14 >> 4); o[18] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w14 >> 54 | w15 << 10); o[19] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w15 >> 40 | w16 << 24); o[20] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w16 >> 26 | w17 << 38); o[21] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w17 >> 12); o[22] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w17 >> 62 | w18 << 2); o[23] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w18 >> 48 | w19 << 16); o[24] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w19 >> 34 | w20 << 30); o[25] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w20 >> 20 | w21 << 44); o[26] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w21 >> 6); o[27] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w21 >> 56 | w22 << 8); o[28] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w22 >> 42 | w23 << 22); o[29] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w23 >> 28 | w24 << 36); o[30] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
            { ulong x = (w24 >> 14); o[31] = (x & 0x1FFFFFF | x << 7 & 0x1FFFFFF00000000) + bb; }
        }
    }
    static void Unpack26(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 26) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21], w22 = inp[22], w23 = inp[23], w24 = inp[24], w25 = inp[25];
            { ulong x = w0; o[0] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w0 >> 52 | w1 << 12); o[1] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w1 >> 40 | w2 << 24); o[2] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w2 >> 28 | w3 << 36); o[3] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w3 >> 16 | w4 << 48); o[4] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w4 >> 4); o[5] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w4 >> 56 | w5 << 8); o[6] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w5 >> 44 | w6 << 20); o[7] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w6 >> 32 | w7 << 32); o[8] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w7 >> 20 | w8 << 44); o[9] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w8 >> 8); o[10] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w8 >> 60 | w9 << 4); o[11] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w9 >> 48 | w10 << 16); o[12] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w10 >> 36 | w11 << 28); o[13] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w11 >> 24 | w12 << 40); o[14] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w12 >> 12); o[15] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = w13; o[16] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w13 >> 52 | w14 << 12); o[17] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w14 >> 40 | w15 << 24); o[18] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w15 >> 28 | w16 << 36); o[19] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w16 >> 16 | w17 << 48); o[20] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w17 >> 4); o[21] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w17 >> 56 | w18 << 8); o[22] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w18 >> 44 | w19 << 20); o[23] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w19 >> 32 | w20 << 32); o[24] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w20 >> 20 | w21 << 44); o[25] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w21 >> 8); o[26] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w21 >> 60 | w22 << 4); o[27] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w22 >> 48 | w23 << 16); o[28] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w23 >> 36 | w24 << 28); o[29] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w24 >> 24 | w25 << 40); o[30] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
            { ulong x = (w25 >> 12); o[31] = (x & 0x3FFFFFF | x << 6 & 0x3FFFFFF00000000) + bb; }
        }
    }
    static void Unpack27(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 27) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21], w22 = inp[22], w23 = inp[23], w24 = inp[24], w25 = inp[25], w26 = inp[26];
            { ulong x = w0; o[0] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w0 >> 54 | w1 << 10); o[1] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w1 >> 44 | w2 << 20); o[2] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w2 >> 34 | w3 << 30); o[3] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w3 >> 24 | w4 << 40); o[4] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w4 >> 14 | w5 << 50); o[5] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w5 >> 4); o[6] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w5 >> 58 | w6 << 6); o[7] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w6 >> 48 | w7 << 16); o[8] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w7 >> 38 | w8 << 26); o[9] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w8 >> 28 | w9 << 36); o[10] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w9 >> 18 | w10 << 46); o[11] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w10 >> 8); o[12] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w10 >> 62 | w11 << 2); o[13] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w11 >> 52 | w12 << 12); o[14] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w12 >> 42 | w13 << 22); o[15] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w13 >> 32 | w14 << 32); o[16] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w14 >> 22 | w15 << 42); o[17] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w15 >> 12 | w16 << 52); o[18] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w16 >> 2); o[19] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w16 >> 56 | w17 << 8); o[20] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w17 >> 46 | w18 << 18); o[21] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w18 >> 36 | w19 << 28); o[22] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w19 >> 26 | w20 << 38); o[23] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w20 >> 16 | w21 << 48); o[24] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w21 >> 6); o[25] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w21 >> 60 | w22 << 4); o[26] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w22 >> 50 | w23 << 14); o[27] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w23 >> 40 | w24 << 24); o[28] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w24 >> 30 | w25 << 34); o[29] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w25 >> 20 | w26 << 44); o[30] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
            { ulong x = (w26 >> 10); o[31] = (x & 0x7FFFFFF | x << 5 & 0x7FFFFFF00000000) + bb; }
        }
    }
    static void Unpack28(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 28) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21], w22 = inp[22], w23 = inp[23], w24 = inp[24], w25 = inp[25], w26 = inp[26], w27 = inp[27];
            { ulong x = w0; o[0] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w0 >> 56 | w1 << 8); o[1] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w1 >> 48 | w2 << 16); o[2] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w2 >> 40 | w3 << 24); o[3] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w3 >> 32 | w4 << 32); o[4] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w4 >> 24 | w5 << 40); o[5] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w5 >> 16 | w6 << 48); o[6] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w6 >> 8); o[7] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = w7; o[8] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w7 >> 56 | w8 << 8); o[9] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w8 >> 48 | w9 << 16); o[10] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w9 >> 40 | w10 << 24); o[11] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w10 >> 32 | w11 << 32); o[12] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w11 >> 24 | w12 << 40); o[13] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w12 >> 16 | w13 << 48); o[14] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w13 >> 8); o[15] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = w14; o[16] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w14 >> 56 | w15 << 8); o[17] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w15 >> 48 | w16 << 16); o[18] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w16 >> 40 | w17 << 24); o[19] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w17 >> 32 | w18 << 32); o[20] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w18 >> 24 | w19 << 40); o[21] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w19 >> 16 | w20 << 48); o[22] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w20 >> 8); o[23] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = w21; o[24] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w21 >> 56 | w22 << 8); o[25] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w22 >> 48 | w23 << 16); o[26] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w23 >> 40 | w24 << 24); o[27] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w24 >> 32 | w25 << 32); o[28] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w25 >> 24 | w26 << 40); o[29] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w26 >> 16 | w27 << 48); o[30] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
            { ulong x = (w27 >> 8); o[31] = (x & 0xFFFFFFF | x << 4 & 0xFFFFFFF00000000) + bb; }
        }
    }
    static void Unpack29(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 29) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21], w22 = inp[22], w23 = inp[23], w24 = inp[24], w25 = inp[25], w26 = inp[26], w27 = inp[27], w28 = inp[28];
            { ulong x = w0; o[0] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w0 >> 58 | w1 << 6); o[1] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w1 >> 52 | w2 << 12); o[2] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w2 >> 46 | w3 << 18); o[3] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w3 >> 40 | w4 << 24); o[4] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w4 >> 34 | w5 << 30); o[5] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w5 >> 28 | w6 << 36); o[6] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w6 >> 22 | w7 << 42); o[7] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w7 >> 16 | w8 << 48); o[8] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w8 >> 10 | w9 << 54); o[9] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w9 >> 4); o[10] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w9 >> 62 | w10 << 2); o[11] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w10 >> 56 | w11 << 8); o[12] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w11 >> 50 | w12 << 14); o[13] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w12 >> 44 | w13 << 20); o[14] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w13 >> 38 | w14 << 26); o[15] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w14 >> 32 | w15 << 32); o[16] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w15 >> 26 | w16 << 38); o[17] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w16 >> 20 | w17 << 44); o[18] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w17 >> 14 | w18 << 50); o[19] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w18 >> 8 | w19 << 56); o[20] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w19 >> 2); o[21] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w19 >> 60 | w20 << 4); o[22] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w20 >> 54 | w21 << 10); o[23] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w21 >> 48 | w22 << 16); o[24] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w22 >> 42 | w23 << 22); o[25] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w23 >> 36 | w24 << 28); o[26] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w24 >> 30 | w25 << 34); o[27] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w25 >> 24 | w26 << 40); o[28] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w26 >> 18 | w27 << 46); o[29] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w27 >> 12 | w28 << 52); o[30] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
            { ulong x = (w28 >> 6); o[31] = (x & 0x1FFFFFFF | x << 3 & 0x1FFFFFFF00000000) + bb; }
        }
    }
    static void Unpack30(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 30) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21], w22 = inp[22], w23 = inp[23], w24 = inp[24], w25 = inp[25], w26 = inp[26], w27 = inp[27], w28 = inp[28], w29 = inp[29];
            { ulong x = w0; o[0] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w0 >> 60 | w1 << 4); o[1] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w1 >> 56 | w2 << 8); o[2] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w2 >> 52 | w3 << 12); o[3] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w3 >> 48 | w4 << 16); o[4] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w4 >> 44 | w5 << 20); o[5] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w5 >> 40 | w6 << 24); o[6] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w6 >> 36 | w7 << 28); o[7] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w7 >> 32 | w8 << 32); o[8] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w8 >> 28 | w9 << 36); o[9] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w9 >> 24 | w10 << 40); o[10] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w10 >> 20 | w11 << 44); o[11] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w11 >> 16 | w12 << 48); o[12] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w12 >> 12 | w13 << 52); o[13] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w13 >> 8 | w14 << 56); o[14] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w14 >> 4); o[15] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = w15; o[16] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w15 >> 60 | w16 << 4); o[17] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w16 >> 56 | w17 << 8); o[18] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w17 >> 52 | w18 << 12); o[19] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w18 >> 48 | w19 << 16); o[20] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w19 >> 44 | w20 << 20); o[21] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w20 >> 40 | w21 << 24); o[22] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w21 >> 36 | w22 << 28); o[23] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w22 >> 32 | w23 << 32); o[24] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w23 >> 28 | w24 << 36); o[25] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w24 >> 24 | w25 << 40); o[26] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w25 >> 20 | w26 << 44); o[27] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w26 >> 16 | w27 << 48); o[28] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w27 >> 12 | w28 << 52); o[29] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w28 >> 8 | w29 << 56); o[30] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
            { ulong x = (w29 >> 4); o[31] = (x & 0x3FFFFFFF | x << 2 & 0x3FFFFFFF00000000) + bb; }
        }
    }
    static void Unpack31(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 31) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21], w22 = inp[22], w23 = inp[23], w24 = inp[24], w25 = inp[25], w26 = inp[26], w27 = inp[27], w28 = inp[28], w29 = inp[29], w30 = inp[30];
            { ulong x = w0; o[0] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w0 >> 62 | w1 << 2); o[1] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w1 >> 60 | w2 << 4); o[2] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w2 >> 58 | w3 << 6); o[3] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w3 >> 56 | w4 << 8); o[4] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w4 >> 54 | w5 << 10); o[5] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w5 >> 52 | w6 << 12); o[6] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w6 >> 50 | w7 << 14); o[7] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w7 >> 48 | w8 << 16); o[8] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w8 >> 46 | w9 << 18); o[9] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w9 >> 44 | w10 << 20); o[10] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w10 >> 42 | w11 << 22); o[11] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w11 >> 40 | w12 << 24); o[12] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w12 >> 38 | w13 << 26); o[13] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w13 >> 36 | w14 << 28); o[14] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w14 >> 34 | w15 << 30); o[15] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w15 >> 32 | w16 << 32); o[16] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w16 >> 30 | w17 << 34); o[17] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w17 >> 28 | w18 << 36); o[18] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w18 >> 26 | w19 << 38); o[19] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w19 >> 24 | w20 << 40); o[20] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w20 >> 22 | w21 << 42); o[21] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w21 >> 20 | w22 << 44); o[22] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w22 >> 18 | w23 << 46); o[23] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w23 >> 16 | w24 << 48); o[24] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w24 >> 14 | w25 << 50); o[25] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w25 >> 12 | w26 << 52); o[26] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w26 >> 10 | w27 << 54); o[27] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w27 >> 8 | w28 << 56); o[28] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w28 >> 6 | w29 << 58); o[29] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w29 >> 4 | w30 << 60); o[30] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
            { ulong x = (w30 >> 2); o[31] = (x & 0x7FFFFFFF | x << 1 & 0x7FFFFFFF00000000) + bb; }
        }
    }
    static void Unpack32(ulong* inp, int* outp, int n, ulong bb) {
        ulong* o = (ulong*)outp;
        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += 32) {
            ulong w0 = inp[0], w1 = inp[1], w2 = inp[2], w3 = inp[3], w4 = inp[4], w5 = inp[5], w6 = inp[6], w7 = inp[7], w8 = inp[8], w9 = inp[9], w10 = inp[10], w11 = inp[11], w12 = inp[12], w13 = inp[13], w14 = inp[14], w15 = inp[15], w16 = inp[16], w17 = inp[17], w18 = inp[18], w19 = inp[19], w20 = inp[20], w21 = inp[21], w22 = inp[22], w23 = inp[23], w24 = inp[24], w25 = inp[25], w26 = inp[26], w27 = inp[27], w28 = inp[28], w29 = inp[29], w30 = inp[30], w31 = inp[31];
            o[0] = w0 + bb;
            o[1] = w1 + bb;
            o[2] = w2 + bb;
            o[3] = w3 + bb;
            o[4] = w4 + bb;
            o[5] = w5 + bb;
            o[6] = w6 + bb;
            o[7] = w7 + bb;
            o[8] = w8 + bb;
            o[9] = w9 + bb;
            o[10] = w10 + bb;
            o[11] = w11 + bb;
            o[12] = w12 + bb;
            o[13] = w13 + bb;
            o[14] = w14 + bb;
            o[15] = w15 + bb;
            o[16] = w16 + bb;
            o[17] = w17 + bb;
            o[18] = w18 + bb;
            o[19] = w19 + bb;
            o[20] = w20 + bb;
            o[21] = w21 + bb;
            o[22] = w22 + bb;
            o[23] = w23 + bb;
            o[24] = w24 + bb;
            o[25] = w25 + bb;
            o[26] = w26 + bb;
            o[27] = w27 + bb;
            o[28] = w28 + bb;
            o[29] = w29 + bb;
            o[30] = w30 + bb;
            o[31] = w31 + bb;
        }
    }
    static readonly delegate*<ulong*, int*, int, ulong, void>[] UnpackFn = {
        null, &Unpack1, &Unpack2, &Unpack3, &Unpack4, &Unpack5, &Unpack6, &Unpack7, &Unpack8, &Unpack9, &Unpack10, &Unpack11, &Unpack12, &Unpack13, &Unpack14, &Unpack15, &Unpack16, &Unpack17, &Unpack18, &Unpack19, &Unpack20, &Unpack21, &Unpack22, &Unpack23, &Unpack24, &Unpack25, &Unpack26, &Unpack27, &Unpack28, &Unpack29, &Unpack30, &Unpack31, &Unpack32,
    };
}
