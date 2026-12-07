//go:build ignore

// Engendre unpack_gen.go : une routine de décodage par largeur (go run gen_unpack.go). Le langage n'a pas de
// généricité sur les constantes ; son outillage prévoit le code engendré (go generate). Un groupe de 64 valeurs
// occupe W mots : la position de chaque valeur est une constante, et le texte sait d'avance lesquelles chevauchent
// deux mots.
//
// Le compilateur ne vectorise pas. Une valeur par écriture, sauf là où un mot de 64 bits en porte deux à moindre
// coût : les largeurs 1, 2 et 4, dont un octet d'entrée porte 8, 4 ou 2 valeurs, lues toutes faites dans une table,
// et la largeur 32, où un mot d'entrée est déjà deux valeurs. Mesuré à un fil : 0,12 ns par valeur au lieu de 0,23 à
// 0,27 ; aux autres largeurs, écrire par paires ne gagne rien (0,99 fois le temps), et la forme simple reste.
// L'appelant donne la base dans les deux moitiés du mot bb si aucune retenue ne peut passer d'une valeur à sa
// voisine ; sinon il donne zéro et ajoute la base ensuite.
package main

import (
	"fmt"
	"os"
	"strings"
)

func main() {
	var b strings.Builder
	b.WriteString("// Code engendré par gen_unpack.go ; ne pas modifier.\n\npackage main\n\nimport \"unsafe\"\n")
	b.WriteString(`
// Tables des petites largeurs : pour chaque octet, ses valeurs, une par entier de 32 bits, deux par mot.
var tab1, tab2, tab4 = func() (t1 [256][4]uint64, t2 [256][2]uint64, t4 [256]uint64) {
	for v := uint64(0); v < 256; v++ {
		for j := 0; j < 4; j++ {
			t1[v][j] = v>>(2*j)&1 | v>>(2*j+1)&1<<32
		}
		for j := 0; j < 2; j++ {
			t2[v][j] = v>>(4*j)&3 | v>>(4*j+2)&3<<32
		}
		t4[v] = v&15 | v>>4<<32
	}
	return
}()
`)
	for w := 1; w <= 32; w++ {
		fmt.Fprintf(&b, "\nfunc unpack%d(in []uint64, out []int32, bb uint64) {\n", w)
		switch w {
		case 1, 2, 4: // par table : un octet d'entrée donne 8 / w valeurs, écrites par mots
			fmt.Fprintf(&b, "\tfor len(out) >= 64 {\n\t\t_ = in[%d]\n", w-1)
			b.WriteString("\t\to := (*[32]uint64)(unsafe.Pointer(&out[0]))\n")
			fmt.Fprintf(&b, "\t\tb := (*[%d]uint8)(unsafe.Pointer(&in[0]))\n", 8*w)
			for k := 0; k < 8*w; k++ { // les octets du groupe
				if w == 4 {
					fmt.Fprintf(&b, "\t\to[%d] = tab4[b[%d]] + bb\n", k, k)
					continue
				}
				def := "="
				if k == 0 {
					def = ":="
				}
				fmt.Fprintf(&b, "\t\tt %s &tab%d[b[%d]]\n", def, w, k)
				for j := 0; j < 4/w; j++ {
					fmt.Fprintf(&b, "\t\to[%d] = t[%d] + bb\n", k*(4/w)+j, j)
				}
			}
		case 32: // un mot d'entrée est deux valeurs
			b.WriteString("\tfor len(out) >= 64 {\n\t\t_ = in[31]\n\t\to := (*[32]uint64)(unsafe.Pointer(&out[0]))\n")
			for k := 0; k < 32; k++ {
				fmt.Fprintf(&b, "\t\to[%d] = in[%d] + bb\n", k, k)
			}
		default:
			mask := uint64(1)<<w - 1
			fmt.Fprintf(&b, "\tbase := uint32(bb)\n\tfor len(out) >= 64 {\n\t\t_, _ = in[%d], out[63]\n", w-1)
			for j := 0; j < 64; j++ {
				idx, sh := j*w>>6, j*w&63
				if sh+w <= 64 {
					fmt.Fprintf(&b, "\t\tout[%d] = int32(uint32(in[%d]>>%d&%#x) + base)\n", j, idx, sh, mask)
				} else {
					fmt.Fprintf(&b, "\t\tout[%d] = int32(uint32((in[%d]>>%d|in[%d]<<%d)&%#x) + base)\n", j, idx, sh, idx+1, 64-sh, mask)
				}
			}
		}
		fmt.Fprintf(&b, "\t\tin, out = in[%d:], out[64:]\n\t}\n}\n", w)
	}
	b.WriteString("\nvar unpackFn = [33]func(in []uint64, out []int32, bb uint64){\n\tnil,")
	for w := 1; w <= 32; w++ {
		sep := " "
		if w%8 == 1 && w > 1 {
			sep = "\n\t"
		}
		fmt.Fprintf(&b, "%sunpack%d,", sep, w)
	}
	b.WriteString("\n}\n")
	if err := os.WriteFile("unpack_gen.go", []byte(b.String()), 0o644); err != nil {
		panic(err)
	}
}
