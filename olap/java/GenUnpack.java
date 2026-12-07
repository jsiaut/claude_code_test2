// Engendre UnpackGen.java : une routine de décodage par largeur (java GenUnpack.java). Le langage n'a ni généricité sur
// les constantes ni macros, et son compilateur à la volée ne déroule ni ne vectorise la boucle générale ; comme les
// moteurs écrits en Java, le banc engendre ce code. Un groupe de 64 valeurs occupe W mots : la position de chaque
// valeur est une constante, et le texte sait d'avance lesquelles chevauchent deux mots.
//
// Le code étant scalaire, chaque routine écrit deux valeurs à la fois, par un mot de 64 bits : la paire est prise
// d'un seul décalage, ses deux valeurs écartées à 32 bits l'une de l'autre, puis écrite. Largeurs 1, 2 et 4 : un octet
// d'entrée porte 8, 4 ou 2 valeurs, lues toutes faites dans une table. La base est ajoutée ensuite, par un parcours du
// vecteur que le compilateur vectorise.
import java.nio.file.Files;
import java.nio.file.Path;

public class GenUnpack {
    public static void main(String[] args) throws Exception {
        final StringBuilder b = new StringBuilder();
        b.append("// Code engendré par GenUnpack.java ; ne pas modifier.\n");
        b.append("final class UnpackGen {\n");
        b.append("    // Tables des petites largeurs : pour chaque octet, ses valeurs, une par entier de 32 bits.\n");
        b.append("    private static final long[] T1 = new long[256 * 4], T2 = new long[256 * 2], T4 = new long[256];\n");
        b.append("    static {\n        for (int v = 0; v < 256; v++) {\n");
        b.append("            for (int j = 0; j < 4; j++) T1[4 * v + j] = (long) (v >> (2 * j) & 1) | (long) (v >> (2 * j + 1) & 1) << 32;\n");
        b.append("            for (int j = 0; j < 2; j++) T2[2 * v + j] = (long) (v >> (4 * j) & 3) | (long) (v >> (4 * j + 2) & 3) << 32;\n");
        b.append("            T4[v] = (long) (v & 15) | (long) (v >> 4) << 32;\n        }\n    }\n\n");
        b.append("    /** Décode n valeurs de largeur w, par groupes entiers de 64, de l'adresse in vers out[off..]. */\n");
        b.append("    static void unpack(long in, int[] out, int off, int n, int base, int w) {\n        switch (w) {\n");
        for (int w = 1; w <= 32; w++) b.append("            case " + w + " -> unpack" + w + "(in, out, off, n);\n");
        b.append("            default -> throw new IllegalArgumentException();\n        }\n");
        b.append("        if (base != 0) for (int i = off; i < off + n; i++) out[i] += base;\n    }\n");
        for (int w = 1; w <= 32; w++) {
            b.append("\n    private static void unpack" + w + "(long in, int[] out, int off, int n) {\n");
            b.append("        long o = Olap.AI + 4L * off;\n");
            if (w == 1 || w == 2 || w == 4) {  // par table : un octet d'entrée donne 8 / w valeurs, écrites par mots
                final int words = 4 / w, shift = w == 1 ? 5 : w == 2 ? 4 : 3;
                b.append("        for (final long end = o + 4L * n; o < end; in += 8) {\n");
                b.append("            final long x = Olap.getLong(in);\n");
                b.append("            for (int s = 0; s < 64; s += 8, o += " + 8 * words + ") {\n");
                b.append("                final long t = (x >>> s & 0xFF) << " + shift + ";\n");
                for (int k = 0; k < words; k++)
                    b.append("                Olap.setPair(out, o" + (k == 0 ? "" : " + " + 8 * k) + ", Olap.word(T" + w + ", t" + (k == 0 ? "" : " + " + 8 * k) + "));\n");
                b.append("            }\n        }\n    }\n");
                continue;
            }
            final long mask = (1L << w) - 1;
            b.append("        for (final long end = o + 4L * n; o < end; o += 256, in += " + 8 * w + ") {\n");
            for (int k = 0; k < w; k++) b.append("            final long w" + k + " = Olap.getLong(in" + (k == 0 ? "" : " + " + 8 * k) + ");\n");
            for (int j = 0; j < 64; j += 2) {
                final int idx = j * w >> 6, sh = j * w & 63;
                final String x = sh == 0 ? "w" + idx
                        : sh + 2 * w <= 64 ? "(w" + idx + " >>> " + sh + ")"
                        : "(w" + idx + " >>> " + sh + " | w" + (idx + 1) + " << " + (64 - sh) + ")";
                final String at = "o" + (j == 0 ? "" : " + " + 4 * j);
                if (w == 32) b.append("            Olap.setPair(out, " + at + ", " + x + ");\n");
                else b.append("            { final long x = " + x + "; Olap.setPair(out, " + at + ", x & 0x" + Long.toHexString(mask) + "L | x << " + (32 - w)
                        + " & 0x" + Long.toHexString(mask << 32) + "L); }\n");
            }
            b.append("        }\n    }\n");
        }
        b.append("}\n");
        Files.writeString(Path.of("UnpackGen.java"), b);
    }
}
