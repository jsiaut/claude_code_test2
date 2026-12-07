// Engendre UnpackGen.cs : une routine de décodage par largeur (dotnet run --file GenUnpack.cs). Le compilateur à la volée ne
// déroule ni ne vectorise la boucle générale ; le banc engendre donc ce code. Un groupe de 64 valeurs occupe W mots :
// la position de chaque valeur est une constante, et le texte sait d'avance lesquelles chevauchent deux mots.
//
// Le code étant scalaire, chaque routine écrit deux valeurs à la fois, par un mot de 64 bits : la paire est prise d'un
// seul décalage, ses deux valeurs écartées à 32 bits l'une de l'autre, la base ajoutée aux deux d'une addition, puis
// le mot écrit. Largeurs 1, 2 et 4 : un octet d'entrée porte 8, 4 ou 2 valeurs, lues toutes faites dans une table.
// L'appelant ne donne la base (dans les deux moitiés du mot bb) que si aucune retenue ne peut passer d'une valeur à sa
// voisine ; sinon il donne zéro et ajoute la base ensuite.
using System.Linq;
using System.Text;

var text = new StringBuilder();
text.Append("// Code engendré par GenUnpack.cs ; ne pas modifier.\nstatic unsafe partial class Olap {\n");
text.Append("    // Tables des petites largeurs : pour chaque octet, ses valeurs, une par entier de 32 bits.\n");
text.Append("    static readonly ulong* Tab1 = UnpackTable(1), Tab2 = UnpackTable(2), Tab4 = UnpackTable(4);\n");
text.Append("    static ulong* UnpackTable(int w) {\n");
text.Append("        int per = 8 / w, words = per / 2;\n");
text.Append("        ulong* t = (ulong*)System.Runtime.InteropServices.NativeMemory.AlignedAlloc((nuint)(256 * words * 8), 64);\n");
text.Append("        for (uint v = 0; v < 256; v++)\n");
text.Append("            for (int j = 0; j < words; j++)\n");
text.Append("                t[v * words + j] = (v >> (2 * j * w) & ((1u << w) - 1)) | (ulong)(v >> ((2 * j + 1) * w) & ((1u << w) - 1)) << 32;\n");
text.Append("        return t;\n    }\n");
for (int w = 1; w <= 32; w++) {
    text.Append($"    static void Unpack{w}(ulong* inp, int* outp, int n, ulong bb) {{\n");
    text.Append("        ulong* o = (ulong*)outp;\n");
    if (w == 1 || w == 2 || w == 4) {  // par table : un octet d'entrée donne 8 / w valeurs, écrites par mots
        int words = 4 / w, shift = w == 1 ? 2 : w == 2 ? 1 : 0;
        text.Append("        for (ulong* end = o + (n + 1) / 2; o < end; inp++) {\n");
        text.Append("            ulong x = *inp;\n");
        text.Append($"            for (int s = 0; s < 64; s += 8, o += {words}) {{\n");
        text.Append($"                ulong* t = Tab{w} + ((x >> s & 0xFF){(shift == 0 ? "" : " << " + shift)});\n");
        text.Append("                " + string.Join(" ", Enumerable.Range(0, words).Select(k => $"o[{k}] = t[{k}] + bb;")) + "\n");
        text.Append("            }\n        }\n    }\n");
        continue;
    }
    ulong mask = (1UL << w) - 1;
    text.Append($"        for (ulong* end = o + (n + 1) / 2; o < end; o += 32, inp += {w}) {{\n");
    text.Append("            ulong " + string.Join(", ", Enumerable.Range(0, w).Select(k => $"w{k} = inp[{k}]")) + ";\n");
    for (int j = 0; j < 64; j += 2) {
        int idx = j * w >> 6, sh = j * w & 63;
        string x = sh == 0 ? $"w{idx}" : sh + 2 * w <= 64 ? $"(w{idx} >> {sh})" : $"(w{idx} >> {sh} | w{idx + 1} << {64 - sh})";
        if (w == 32) text.Append($"            o[{j / 2}] = {x} + bb;\n");
        else text.Append($"            {{ ulong x = {x}; o[{j / 2}] = (x & 0x{mask:X} | x << {32 - w} & 0x{mask << 32:X}) + bb; }}\n");
    }
    text.Append("        }\n    }\n");
}
text.Append("    static readonly delegate*<ulong*, int*, int, ulong, void>[] UnpackFn = {\n        null, ");
text.Append(string.Join(", ", Enumerable.Range(1, 32).Select(w => $"&Unpack{w}")) + ",\n    };\n}\n");
System.IO.File.WriteAllText("UnpackGen.cs", text.ToString());
