// Engendre unpack_gen.swift : une routine de décodage par largeur (voir build.sh). Le langage n'a ni déroulage de
// boucle à la compilation ni moyen de dire que deux pointeurs ne se recouvrent pas : le texte des routines est écrit
// par ce programme. Un groupe de 64 valeurs occupe W mots. Quatre formes, selon ce que le compilateur vectorise :
//   * 8, 16 et 32 bits : le bloc est un tableau d'entiers de cette taille (boucle unpackElements de olap.swift) ;
//   * 2 et 4 bits : chaque octet porte des valeurs entières (boucle unpackBits de olap.swift) ;
//   * 1 bit : les demi-mots de 32 bits du groupe sont lus d'abord, puis les 64 valeurs écrites, sur 32 bits ;
//   * autres largeurs : les mots du groupe sont lus d'abord, puis les 64 valeurs écrites ; deux mots voisins sont
//     toujours combinés, sans test, comme en C.
let sig = "(_ inp: UnsafePointer<UInt64>, _ out: UnsafeMutablePointer<Int32>, _ n: Int, _ base: Int32) {\n"
var s = "// Code engendré par gen_unpack.swift ; ne pas modifier.\n"
for w in 1...32 {
    s += "\n@inline(never) func unpack\(w)" + sig
    if w == 8 || w == 16 || w == 32 {
        s += "    unpackElements(UInt\(w).self, inp, out, n, base)\n}\n"
        continue
    }
    if w == 2 || w == 4 {
        s += "    unpackBits(\(w), inp, out, n, base)\n}\n"
        continue
    }
    if w == 1 {
        s += "    var i = UnsafeRawPointer(inp).assumingMemoryBound(to: UInt32.self), o = out, g = 0\n    while g < n {\n"
        s += "        let h0 = i[0], h1 = i[1]\n"
        for j in 0..<64 { s += "        o[\(j)] = Int32(bitPattern: (h\(j / 32) &>> \(j % 32)) & 1) &+ base\n" }
        s += "        i += 2\n        o += 64\n        g += 64\n    }\n}\n"
        continue
    }
    let mask = (UInt64(1) << UInt64(w)) - 1
    s += "    var i = inp, o = out, g = 0\n    while g < n {\n"
    for k in 0...w { s += "        let w\(k) = i[\(k)]\n" }
    for j in 0..<64 {
        let idx = (j * w) >> 6, sh = (j * w) & 63
        let v = "(w\(idx) &>> \(sh)) | ((w\(idx + 1) &<< 1) &<< \(63 - sh))"
        s += "        o[\(j)] = Int32(truncatingIfNeeded: (\(v)) & \(mask)) &+ base\n"
    }
    s += "        i += \(w)\n        o += 64\n        g += 64\n    }\n}\n"
}
s += "\n@inline(never) func unpackWidth(_ w: Int, _ inp: UnsafePointer<UInt64>, _ out: UnsafeMutablePointer<Int32>,"
s += " _ n: Int, _ base: Int32) {\n    switch w {\n"
for w in 1...32 { s += "    case \(w): unpack\(w)(inp, out, n, base)\n" }
s += "    default: break\n    }\n}\n"
print(s, terminator: "")
