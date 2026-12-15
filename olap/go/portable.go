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

// Produit scalaire de deux vecteurs de VK, en simple précision ; il sert aux normes. Huit voies : la composante k va
// à l'accumulateur k mod 8. Le compilateur ne vectorise pas et ne fusionne pas la multiplication et l'addition en
// simple précision.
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

// Tranche transposée (SPEC, 4.9) : t porte les vkTile vecteurs d'une tranche composante par composante (t[k][j] =
// composante k du vecteur j), une tranche incomplète complétée par des zéros. La copie va rangée par rangée.
const vkFront = 2 // requêtes menées de front devant une tranche

func vkTranspose(v [][vkDim]float32, t *Tile) {
	for k := range t {
		row := &t[k]
		for j := range v {
			row[j] = v[j][k]
		}
		for j := len(v); j < vkTile; j++ {
			row[j] = 0
		}
	}
}

// Distances d'une requête, puis de deux menées de front, aux vkTile vecteurs de la tranche. Le compilateur ne
// vectorise pas la rangée : la tranche est parcourue quatre vecteurs à la fois, voisins dans chaque rangée, et leurs
// accumulateurs restent dans des registres. À deux requêtes, chaque case de la tranche, lue une fois, sert les deux,
// et le compilateur fusionne alors la multiplication et l'addition (il ne le fait qu'entre registres) : huit
// accumulateurs, deux composantes de requête et quatre cases, quatorze des quinze registres. Avec un accumulateur en
// mémoire par vecteur, VK prend une fois et demie plus de temps.
func vkOne(t *Tile, q *[vkDim]float32, norm *[vkTile]float32, qn float32, dist *[vkTile]float32) {
	for j := 0; j < vkTile; j += 4 {
		var a0, a1, a2, a3 float32
		for k := range t {
			x, r := q[k], (*[4]float32)(t[k][j:])
			a0 += x * r[0]
			a1 += x * r[1]
			a2 += x * r[2]
			a3 += x * r[3]
		}
		n, d := (*[4]float32)(norm[j:]), (*[4]float32)(dist[j:])
		d[0], d[1], d[2], d[3] = qn+n[0]-2*a0, qn+n[1]-2*a1, qn+n[2]-2*a2, qn+n[3]-2*a3
	}
}

func vkMany(t *Tile, q [][vkDim]float32, norm *[vkTile]float32, qn []float32, dist *[vkFront][vkTile]float32) {
	q0, q1, n0, n1 := &q[0], &q[1], qn[0], qn[1]
	for j := 0; j < vkTile; j += 4 {
		var a0, a1, a2, a3, b0, b1, b2, b3 float32
		for k := range t {
			x, y, r := q0[k], q1[k], (*[4]float32)(t[k][j:])
			r0, r1, r2, r3 := r[0], r[1], r[2], r[3]
			a0 += x * r0
			a1 += x * r1
			a2 += x * r2
			a3 += x * r3
			b0 += y * r0
			b1 += y * r1
			b2 += y * r2
			b3 += y * r3
		}
		n, d0, d1 := (*[4]float32)(norm[j:]), (*[4]float32)(dist[0][j:]), (*[4]float32)(dist[1][j:])
		d0[0], d0[1], d0[2], d0[3] = n0+n[0]-2*a0, n0+n[1]-2*a1, n0+n[2]-2*a2, n0+n[3]-2*a3
		d1[0], d1[1], d1[2], d1[3] = n1+n[0]-2*b0, n1+n[1]-2*b1, n1+n[2]-2*b2, n1+n[3]-2*b3
	}
}

// Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id, devant ses dix
// meilleurs : dans l'ordre des identifiants, comme si les vecteurs étaient venus un par un.
func vkOffer(dist *[vkTile]float32, n int, id int32, b *Best) {
	for i, d := range dist[:n] {
		c := Near{d, id + int32(i)}
		if c.before(b[vkK-1]) {
			b.insert(c)
		}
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
