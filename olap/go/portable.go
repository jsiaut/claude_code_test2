//go:build !goexperiment.simd

// Niveau portable des primitives à deux niveaux : aucune vectorisation explicite, aucune construction propre à une
// famille de processeurs. Le compilateur de Go ne vectorise pas : ces boucles restent scalaires.
package main

import (
	"math"
	"unsafe"
)

const (
	level      = "p"
	searchStep = 0 // pas de recherche par 64 positions à ce niveau
)

func searchCandidates(p []byte, m int, c0, c1 byte) uint64 { return 0 }

func unpackBits(in []uint64, w, n int, base uint32, out []int32) {
	unpackBitsPortable(in, w, n, base, out)
}

// Deltas : out porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
func prefixSum(out []int32, n int, first int32) {
	out = out[:n]
	v := first
	out[0] = first
	for i := 1; i < len(out); i++ {
		v += out[i]
		out[i] = v
	}
}

// Produit scalaire de deux vecteurs de VK, en simple précision. Huit voies : la composante k va à l'accumulateur
// k mod 8. Le compilateur ne vectorise pas et ne fusionne pas la multiplication et l'addition en simple précision.
func dot(a, b *[vkDim]float32) float32 {
	var s0, s1, s2, s3, s4, s5, s6, s7 float32
	for k := 0; k < vkDim; k += 8 {
		x, y := (*[8]float32)(a[k:]), (*[8]float32)(b[k:])
		s0 += x[0] * y[0]
		s1 += x[1] * y[1]
		s2 += x[2] * y[2]
		s3 += x[3] * y[3]
		s4 += x[4] * y[4]
		s5 += x[5] * y[5]
		s6 += x[6] * y[6]
		s7 += x[7] * y[7]
	}
	// réduction par moitiés : les voies j et j + 4, puis j et j + 2, puis 0 et 1
	return ((s0 + s4) + (s2 + s6)) + ((s1 + s5) + (s3 + s7))
}

// Produits scalaires de x et de trois vecteurs à la fois, deux voies chacun. Chaque composante de x, lue une fois,
// sert trois produits : sa lecture ne peut plus se fondre dans une multiplication, et le compilateur fusionne alors
// la multiplication et l'addition (il ne le fait qu'entre registres). Six accumulateurs, deux composantes de x et six
// des vecteurs : quatorze des quinze registres ; une voie de plus, et des accumulateurs iraient en pile.
func dot3(x, u, v, w *[vkDim]float32) (float32, float32, float32) {
	var a0, a1, b0, b1, c0, c1 float32
	for k := 0; k < vkDim; k += 2 {
		x0, x1 := x[k], x[k+1]
		a0 += x0 * u[k]
		b0 += x0 * v[k]
		c0 += x0 * w[k]
		a1 += x1 * u[k+1]
		b1 += x1 * v[k+1]
		c1 += x1 * w[k+1]
	}
	return a0 + a1, b0 + b1, c0 + c1
}

// Produits scalaires de x et de chaque vecteur d'une tranche : trois par trois, le reste un par un.
func dots(x *[vkDim]float32, v [][vkDim]float32, out []float32) {
	out = out[:len(v)]
	i := 0
	for ; i+3 <= len(v); i += 3 {
		out[i], out[i+1], out[i+2] = dot3(x, &v[i], &v[i+1], &v[i+2])
	}
	for ; i < len(v); i++ {
		out[i] = dot(x, &v[i])
	}
}

// 1 si x est entre lo et lo + span (bornes comprises), 0 sinon ; sans branchement : la distance à lo, non signée,
// est retranchée de span, et la retenue donne la réponse.
func inRange(x, lo int32, span uint64) int {
	return int(1 - (span-uint64(uint32(x)-uint32(lo)))>>63)
}

// Sélection. Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises.
func selBetween(v []int32, lo, hi int32, base uint32, pos []int32) int {
	span := uint64(uint32(hi) - uint32(lo))
	pos = pos[:len(v)]
	k := 0
	for i, x := range v {
		pos[k] = int32(base + uint32(i))
		k += inRange(x, lo, span)
	}
	return k
}

// Parmi les entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
func keepBetween(v, posIn, payIn []int32, lo, hi int32, posOut, payOut []int32) int {
	span := uint64(uint32(hi) - uint32(lo))
	n := len(v)
	posIn, payIn, posOut, payOut = posIn[:n], payIn[:n], posOut[:n], payOut[:n]
	k := 0
	for i, x := range v {
		posOut[k], payOut[k] = posIn[i], payIn[i]
		k += inRange(x, lo, span)
	}
	return k
}

// Agrégation de T1 : un vecteur dans le tableau des six groupes ; avec ship, seules comptent les lignes dont la
// date ne dépasse pas cut (vecteur de sélection dans sel).
func t1Aggregate(agg *[6]Agg1, grp, qty, ext, disc []int32, dp, ch []int64, ship []int32, cut int32, sel []int32) {
	n := len(grp)
	if n == 0 {
		return
	}
	qty, ext, disc, dp, ch = qty[:n], ext[:n], disc[:n], dp[:n], ch[:n]
	// Le rang vient des données (vecteur de sélection) : les colonnes sont lues par adresse, sans vérification.
	pg, pq, pe, pd := unsafe.Pointer(&grp[0]), unsafe.Pointer(&qty[0]), unsafe.Pointer(&ext[0]), unsafe.Pointer(&disc[0])
	px, pc := unsafe.Pointer(&dp[0]), unsafe.Pointer(&ch[0])
	add := func(i uintptr) {
		g := (*Agg1)(unsafe.Add(unsafe.Pointer(agg), uintptr(uint32(*(*int32)(unsafe.Add(pg, i*4))))*unsafe.Sizeof(Agg1{})))
		g.qty += int64(*(*int32)(unsafe.Add(pq, i*4)))
		g.base += int64(*(*int32)(unsafe.Add(pe, i*4)))
		g.discPrice += *(*int64)(unsafe.Add(px, i*8))
		g.charge += *(*int64)(unsafe.Add(pc, i*8))
		g.disc += int64(*(*int32)(unsafe.Add(pd, i*4)))
		g.count++
	}
	if ship == nil {
		for i := range grp {
			add(uintptr(i))
		}
	} else {
		k := selBetween(ship, math.MinInt32, cut, 0, sel)
		for _, i := range sel[:k] {
			add(uintptr(uint32(i)))
		}
	}
}

// Expressions de T1 sur un vecteur : prix remisé, prix taxé, groupe.
func t1Expr(ext, disc, tax, rf, ls []int32, x, y []int64, g []int32) {
	n := len(x)
	ext, disc, tax, rf, ls, y, g = ext[:n], disc[:n], tax[:n], rf[:n], ls[:n], y[:n], g[:n]
	for i := range x {
		dp := int64(ext[i]) * int64(100-disc[i])
		x[i] = dp
		y[i] = dp * int64(100+tax[i])
		g[i] = rf[i]*2 + ls[i]
	}
}

// Hachage d'un vecteur de clés de 32 bits, puis de 64 bits.
func hashKeys(key []int32, h []uint64) {
	key = key[:len(h)]
	for i := range h {
		h[i] = hash64(uint64(key[i]))
	}
}
func hashLongs(v []int64, h []uint64) {
	v = v[:len(h)]
	for i := range h {
		h[i] = hash64(uint64(v[i]))
	}
}
