//go:build goexperiment.simd

// Niveau spécialisé des primitives à deux niveaux (olap/SPEC.md, 7) : AVX-512 par le paquet expérimental
// simd/archsimd (GOEXPERIMENT=simd). Même plan, mêmes structures, mêmes fonctions de hachage.
//
//  0. décodage : seize valeurs à la fois, par permutation d'octets et décalages variables ;
//  1. sélection : comparaison de 16 valeurs et compression des positions retenues ;
//  2. agrégation de T1 : sommes masquées par groupe, huit lignes à la fois ;
//  3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois ;
//  4. expressions de T1 et hachage des clés, huit lignes à la fois : le compilateur ne vectorise pas de lui-même ;
//  5. VK : la tranche transposée par registres, deux requêtes de front, le masque d'une comparaison ; pour les
//     normes, le produit scalaire à seize voies dans un registre, multiplication et addition fusionnées ;
//  6. somme préfixe des blocs en deltas : seize valeurs à la fois, par décalages de voies.
//
// Le paquet n'offre ni écriture non temporelle ni préchargement : la répartition et les sondes restent celles du
// niveau portable. Ce sont deux manques.
package main

import (
	"math/bits"
	"simd/archsimd"
	"unsafe"
)

const (
	level      = "s"
	searchStep = 64
)

// ------------------------------------------------------------------------------------------------ 0. décodage

// Seize valeurs à la fois (largeur de 25 bits au plus) : elles occupent 2 x largeur octets ; une permutation
// d'octets amène dans chaque voie de 32 bits les 4 octets où commence sa valeur, un décalage variable la cale, un
// masque la borne. Au-delà de 25 bits : huit valeurs à la fois dans des voies de 64 bits. Chaque pas lit 64 octets :
// les colonnes sont chargées avec cette marge.
type unpackTab struct {
	idx  [64]uint8
	sh32 [16]uint32
	sh64 [8]uint64
}

var unpackTabs = func() (t [33]unpackTab) {
	for w := 1; w <= 32; w++ {
		lanes, size := 16, 4
		if w > 25 {
			lanes, size = 8, 8
		}
		for j := range lanes {
			for k := range size {
				t[w].idx[size*j+k] = uint8(j*w>>3 + k)
			}
			if w <= 25 {
				t[w].sh32[j] = uint32(j * w & 7)
			} else {
				t[w].sh64[j] = uint64(j * w & 7)
			}
		}
	}
	return
}()

// Décode n valeurs de w bits, compactées à partir du premier mot de in, et leur ajoute min ; écrit des groupes
// entiers de 16.
func unpackBits(in []uint64, w, n int, min uint32, out []int32) {
	base := archsimd.BroadcastInt32x16(int32(min))
	if w == 0 {
		for i := 0; i < n; i += 16 {
			base.Store(out[i:])
		}
		archsimd.ClearAVXUpperBits()
		return
	}
	p := unsafe.Pointer(&in[0])
	t := &unpackTabs[w]
	idx := archsimd.LoadUint8x64Array(&t.idx)
	if w <= 25 {
		sh, mask := archsimd.LoadUint32x16Array(&t.sh32), archsimd.BroadcastUint32x16(1<<w-1)
		for i := 0; i < n; i += 16 {
			x := archsimd.LoadUint8x64Array((*[64]uint8)(p)).Permute(idx).AsUint32x16()
			x.ShiftRight(sh).And(mask).AsInt32x16().Add(base).Store(out[i:])
			p = unsafe.Add(p, 2*w)
		}
	} else {
		sh, mask := archsimd.LoadUint64x8Array(&t.sh64), archsimd.BroadcastUint64x8(1<<w-1)
		base8 := archsimd.BroadcastInt32x8(int32(min))
		for i := 0; i < n; i += 8 {
			x := archsimd.LoadUint8x64Array((*[64]uint8)(p)).Permute(idx).AsUint64x8()
			x.ShiftRight(sh).And(mask).TruncToUint32().AsInt32x8().Add(base8).Store(out[i:])
			p = unsafe.Add(p, w)
		}
	}
	archsimd.ClearAVXUpperBits()
}

// ------------------------------------------------------------------------------------------------ 1. sélection

var iota16 = [16]int32{0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15}

// Voies vivantes d'un pas de 16 quand il reste `left` valeurs.
func live16(left int) uint16 {
	if left >= 16 {
		return 0xFFFF
	}
	return 1<<left - 1
}

// Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises. Les vecteurs de travail ont 16
// cases de marge : chaque pas lit et écrit 16 voies entières.
func selBetween(v []int32, lo, hi int32, base uint32, pos []int32) int {
	vlo, vhi := archsimd.BroadcastInt32x16(lo), archsimd.BroadcastInt32x16(hi)
	idx := archsimd.BroadcastInt32x16(int32(base)).Add(archsimd.LoadInt32x16Array(&iota16))
	step := archsimd.BroadcastInt32x16(16)
	n, k := len(v), 0
	for i := 0; i < n; i += 16 {
		x := archsimd.LoadInt32x16(v[i : i+16])
		m := x.GreaterEqual(vlo).And(x.LessEqual(vhi)).ToBits() & live16(n-i)
		idx.Compress(archsimd.Mask32x16FromBits(m)).Store(pos[k : k+16])
		k += bits.OnesCount16(m)
		idx = idx.Add(step)
	}
	archsimd.ClearAVXUpperBits()
	return k
}

// Parmi les entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
func keepBetween(v, posIn, payIn []int32, lo, hi int32, posOut, payOut []int32) int {
	vlo, vhi := archsimd.BroadcastInt32x16(lo), archsimd.BroadcastInt32x16(hi)
	n, k := len(v), 0
	for i := 0; i < n; i += 16 {
		x := archsimd.LoadInt32x16(v[i : i+16])
		bitsKept := x.GreaterEqual(vlo).And(x.LessEqual(vhi)).ToBits() & live16(n-i)
		m := archsimd.Mask32x16FromBits(bitsKept)
		archsimd.LoadInt32x16(posIn[i : i+16]).Compress(m).Store(posOut[k : k+16])
		archsimd.LoadInt32x16(payIn[i : i+16]).Compress(m).Store(payOut[k : k+16])
		k += bits.OnesCount16(bitsKept)
	}
	archsimd.ClearAVXUpperBits()
	return k
}

// ------------------------------------------------------------------------------------------------ 2. agrégation de T1

// Huit lignes à la fois, un groupe après l'autre : un masque et cinq additions masquées. Chaque groupe fait sa
// passe sur le vecteur pour que ses cinq accumulateurs soient des variables locales, que le compilateur garde en
// registres ; un tableau d'accumulateurs resterait en mémoire.
func t1Aggregate(agg *[6]Agg1, grp, qty, ext, disc []int32, dp, ch []int64, ship []int32, cut int32, sel []int32) {
	vcut := archsimd.BroadcastInt32x8(cut)
	n := len(grp)
	for g := range agg {
		var q, e, x, y, d archsimd.Int64x8
		vg := archsimd.BroadcastInt32x8(int32(g))
		cnt := 0
		for i := 0; i < n; i += 8 {
			kept := archsimd.LoadInt32x8(grp[i : i+8]).Equal(vg).ToBits()
			if n-i < 8 {
				kept &= 1<<(n-i) - 1
			}
			if ship != nil {
				kept &= archsimd.LoadInt32x8(ship[i : i+8]).LessEqual(vcut).ToBits()
			}
			m := archsimd.Mask64x8FromBits(kept)
			q = q.Add(archsimd.LoadInt32x8(qty[i : i+8]).ExtendToInt64().Masked(m))
			e = e.Add(archsimd.LoadInt32x8(ext[i : i+8]).ExtendToInt64().Masked(m))
			x = x.Add(archsimd.LoadInt64x8(dp[i : i+8]).Masked(m))
			y = y.Add(archsimd.LoadInt64x8(ch[i : i+8]).Masked(m))
			d = d.Add(archsimd.LoadInt32x8(disc[i : i+8]).ExtendToInt64().Masked(m))
			cnt += bits.OnesCount8(kept)
		}
		a := &agg[g]
		a.qty += sum8(q)
		a.base += sum8(e)
		a.discPrice += sum8(x)
		a.charge += sum8(y)
		a.disc += sum8(d)
		a.count += int64(cnt)
	}
	archsimd.ClearAVXUpperBits()
}

// Somme des huit voies, sans passer par la mémoire : tant que les registres vectoriels sont en usage, le code scalaire
// que le compilateur écrit pour un tableau (mise à zéro en SSE) subirait la pénalité de transition entre AVX et SSE.
func sum8(v archsimd.Int64x8) int64 {
	v4 := v.GetLo().Add(v.GetHi())
	v2 := v4.GetLo().Add(v4.GetHi())
	return v2.GetElem(0) + v2.GetElem(1)
}

// ------------------------------------------------------------------------------------------------ 3. sous-chaînes

// Candidates parmi les 64 positions qui partent de p : premier octet de l'aiguille en p + i, dernier en p + i + m - 1.
func searchCandidates(p []byte, m int, c0, c1 byte) uint64 {
	a := archsimd.LoadUint8x64Array((*[64]uint8)(unsafe.Pointer(&p[0])))
	b := archsimd.LoadUint8x64Array((*[64]uint8)(unsafe.Pointer(&p[m-1])))
	r := a.Equal(archsimd.BroadcastUint8x64(c0)).ToBits() & b.Equal(archsimd.BroadcastUint8x64(c1)).ToBits()
	archsimd.ClearAVXUpperBits()
	return r
}

// ------------------------------------------------------------------------------------------------ 4. expressions, hachage

// Expressions de T1 sur un vecteur, huit lignes à la fois : prix remisé, prix taxé, groupe. Les vecteurs de travail
// ont la marge qu'il faut pour des pas entiers.
func t1Expr(ext, disc, tax, rf, ls []int32, x, y []int64, g []int32) {
	hundred := archsimd.BroadcastInt64x8(100)
	for i := 0; i < len(x); i += 8 {
		e := archsimd.LoadInt32x8(ext[i : i+8]).ExtendToInt64()
		d := archsimd.LoadInt32x8(disc[i : i+8]).ExtendToInt64()
		t := archsimd.LoadInt32x8(tax[i : i+8]).ExtendToInt64()
		xv := e.Mul(hundred.Sub(d))
		xv.Store(x[i : i+8])
		xv.Mul(hundred.Add(t)).Store(y[i : i+8])
		archsimd.LoadInt32x8(rf[i : i+8]).ShiftAllLeft(1).Add(archsimd.LoadInt32x8(ls[i : i+8])).Store(g[i : i+8])
	}
	archsimd.ClearAVXUpperBits()
}

// Hachage d'un vecteur de clés de 32 bits, huit à la fois.
func hashKeys(key []int32, h []uint64) {
	k1 := archsimd.BroadcastUint64x8(K1)
	for i := 0; i < len(h); i += 8 {
		k := archsimd.LoadInt32x8(key[i : i+8]).ExtendToInt64().AsUint64x8().Mul(k1)
		k.Xor(k.ShiftAllRight(32)).Store(h[i : i+8])
	}
	archsimd.ClearAVXUpperBits()
}

// Hachage d'un vecteur de clés de 64 bits lues dans la colonne : huit à la fois, puis le reste une à une.
func hashLongs(v []int64, h []uint64) {
	k1 := archsimd.BroadcastUint64x8(K1)
	i := 0
	for ; i+8 <= len(v); i += 8 {
		k := archsimd.LoadInt64x8(v[i : i+8]).AsUint64x8().Mul(k1)
		k.Xor(k.ShiftAllRight(32)).Store(h[i : i+8])
	}
	for ; i < len(v); i++ {
		h[i] = hash64(uint64(v[i]))
	}
	archsimd.ClearAVXUpperBits()
}

// ------------------------------------------------------------------------------------------------ 5. VK

// Produit scalaire de deux vecteurs de VK, pour les normes : seize voies dans un registre, multiplication et
// addition fusionnées. Réduction par moitiés dans les registres, puis par la mémoire : le code scalaire du
// compilateur, en SSE, ne doit pas s'exécuter tant que les moitiés hautes des registres sont en usage.
func dot(a, b *[vkDim]float32) float32 {
	var s archsimd.Float32x16
	for k := 0; k < vkDim; k += 16 {
		s = archsimd.LoadFloat32x16(a[k:k+16]).MulAdd(archsimd.LoadFloat32x16(b[k:k+16]), s)
	}
	s8 := s.GetLo().Add(s.GetHi())
	var t [4]float32
	s8.GetLo().Add(s8.GetHi()).StoreArray(&t)
	archsimd.ClearAVXUpperBits()
	return (t[0] + t[2]) + (t[1] + t[3])
}

// Tranche transposée (SPEC, 4.9) : t porte les 64 vecteurs d'une tranche composante par composante, quatre registres
// par rangée. Seize vecteurs sur seize composantes se transposent dans les registres : voies entrelacées par paires,
// puis par quatre, puis quarts de registre échangés ; chaque étape est une permutation de deux registres, dont voici
// les indices (16 et plus : le second registre).
const vkFront = 2 // requêtes menées de front devant une tranche

var vkWeave = [6][16]uint32{
	{0, 16, 1, 17, 4, 20, 5, 21, 8, 24, 9, 25, 12, 28, 13, 29},   // paires : voies basses de chaque quart
	{2, 18, 3, 19, 6, 22, 7, 23, 10, 26, 11, 27, 14, 30, 15, 31}, // voies hautes
	{0, 1, 16, 17, 4, 5, 20, 21, 8, 9, 24, 25, 12, 13, 28, 29},   // par quatre : paires basses
	{2, 3, 18, 19, 6, 7, 22, 23, 10, 11, 26, 27, 14, 15, 30, 31}, // paires hautes
	{0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27},   // quarts pairs
	{4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31}, // quarts impairs
}

func vkTranspose(v [][vkDim]float32, t *Tile) {
	if len(v) < vkTile { // tranche incomplète, la dernière d'une table : copie, complétée par des zéros
		for k := range t {
			row := &t[k]
			for j := range v {
				row[j] = v[j][k]
			}
			for j := len(v); j < vkTile; j++ {
				row[j] = 0
			}
		}
		return
	}
	pl, ph := archsimd.LoadUint32x16Array(&vkWeave[0]), archsimd.LoadUint32x16Array(&vkWeave[1])
	fl, fh := archsimd.LoadUint32x16Array(&vkWeave[2]), archsimd.LoadUint32x16Array(&vkWeave[3])
	qe, qo := archsimd.LoadUint32x16Array(&vkWeave[4]), archsimd.LoadUint32x16Array(&vkWeave[5])
	var r, s [16]archsimd.Float32x16
	for jb := 0; jb < vkTile; jb += 16 {
		for kb := 0; kb < vkDim; kb += 16 {
			for i := range r {
				r[i] = archsimd.LoadFloat32x16(v[jb+i][kb : kb+16])
			}
			for i := 0; i < 16; i += 2 {
				s[i], s[i+1] = r[i].ConcatPermute(r[i+1], pl), r[i].ConcatPermute(r[i+1], ph)
			}
			for i := 0; i < 16; i += 4 {
				r[i], r[i+1] = s[i].ConcatPermute(s[i+2], fl), s[i].ConcatPermute(s[i+2], fh)
				r[i+2], r[i+3] = s[i+1].ConcatPermute(s[i+3], fl), s[i+1].ConcatPermute(s[i+3], fh)
			}
			for e := range 4 {
				abLo, abHi := r[e].ConcatPermute(r[4+e], qe), r[e].ConcatPermute(r[4+e], qo)
				cdLo, cdHi := r[8+e].ConcatPermute(r[12+e], qe), r[8+e].ConcatPermute(r[12+e], qo)
				abLo.ConcatPermute(cdLo, qe).Store(t[kb+e][jb : jb+16])
				abHi.ConcatPermute(cdHi, qe).Store(t[kb+4+e][jb : jb+16])
				abLo.ConcatPermute(cdLo, qo).Store(t[kb+8+e][jb : jb+16])
				abHi.ConcatPermute(cdHi, qo).Store(t[kb+12+e][jb : jb+16])
			}
		}
	}
	archsimd.ClearAVXUpperBits()
}

// Distances d'une requête, puis de deux menées de front, aux 64 vecteurs de la tranche. Chaque composante d'une
// requête, diffusée dans un registre, multiplie une rangée de t ; quatre registres d'accumulateurs par requête sont
// ses 64 produits scalaires, sans réduction. À deux requêtes, chaque rangée, lue une fois, sert les deux. Deux, et
// non quatre comme la référence : le compilateur ne garde que quinze registres d'un tour de boucle à l'autre, et
// seize accumulateurs passent en partie par la pile (VK : 112 ms à quatre requêtes, 92 à deux ou à trois).
func vkOne(t *Tile, q *[vkDim]float32, norm *[vkTile]float32, qn float32, dist *[vkTile]float32) {
	var a0, a1, a2, a3 archsimd.Float32x16
	for k := range t {
		row, x := &t[k], archsimd.BroadcastFloat32x16(q[k])
		a0 = x.MulAdd(archsimd.LoadFloat32x16(row[0:16]), a0)
		a1 = x.MulAdd(archsimd.LoadFloat32x16(row[16:32]), a1)
		a2 = x.MulAdd(archsimd.LoadFloat32x16(row[32:48]), a2)
		a3 = x.MulAdd(archsimd.LoadFloat32x16(row[48:64]), a3)
	}
	vkDist(a0, a1, a2, a3, norm, qn, dist)
	archsimd.ClearAVXUpperBits()
}

func vkMany(t *Tile, q [][vkDim]float32, norm *[vkTile]float32, qn []float32, dist *[vkFront][vkTile]float32) {
	var a0, a1, a2, a3, b0, b1, b2, b3 archsimd.Float32x16
	qa, qb := &q[0], &q[1]
	for k := range t {
		row := &t[k]
		t0, t1 := archsimd.LoadFloat32x16(row[0:16]), archsimd.LoadFloat32x16(row[16:32])
		t2, t3 := archsimd.LoadFloat32x16(row[32:48]), archsimd.LoadFloat32x16(row[48:64])
		x := archsimd.BroadcastFloat32x16(qa[k])
		a0, a1, a2, a3 = x.MulAdd(t0, a0), x.MulAdd(t1, a1), x.MulAdd(t2, a2), x.MulAdd(t3, a3)
		x = archsimd.BroadcastFloat32x16(qb[k])
		b0, b1, b2, b3 = x.MulAdd(t0, b0), x.MulAdd(t1, b1), x.MulAdd(t2, b2), x.MulAdd(t3, b3)
	}
	vkDist(a0, a1, a2, a3, norm, qn[0], &dist[0])
	vkDist(b0, b1, b2, b3, norm, qn[1], &dist[1])
	archsimd.ClearAVXUpperBits()
}

// Les distances d'une requête : norme de la requête + normes des vecteurs - 2 x ses quatre registres de produits.
func vkDist(s0, s1, s2, s3 archsimd.Float32x16, norm *[vkTile]float32, qn float32, dist *[vkTile]float32) {
	n, two := archsimd.BroadcastFloat32x16(qn), archsimd.BroadcastFloat32x16(-2)
	two.MulAdd(s0, n.Add(archsimd.LoadFloat32x16(norm[0:16]))).Store(dist[0:16])
	two.MulAdd(s1, n.Add(archsimd.LoadFloat32x16(norm[16:32]))).Store(dist[16:32])
	two.MulAdd(s2, n.Add(archsimd.LoadFloat32x16(norm[32:48]))).Store(dist[32:48])
	two.MulAdd(s3, n.Add(archsimd.LoadFloat32x16(norm[48:64]))).Store(dist[48:64])
}

// Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id, devant ses dix
// meilleurs : le masque de celles qui ne dépassent pas celle du dixième, puis ses bits dans l'ordre des identifiants,
// comme si les vecteurs étaient venus un par un.
func vkOffer(dist *[vkTile]float32, n int, id int32, b *Best) {
	w := archsimd.BroadcastFloat32x16(b[vkK-1].d)
	m := uint64(archsimd.LoadFloat32x16(dist[0:16]).LessEqual(w).ToBits()) |
		uint64(archsimd.LoadFloat32x16(dist[16:32]).LessEqual(w).ToBits())<<16 |
		uint64(archsimd.LoadFloat32x16(dist[32:48]).LessEqual(w).ToBits())<<32 |
		uint64(archsimd.LoadFloat32x16(dist[48:64]).LessEqual(w).ToBits())<<48
	archsimd.ClearAVXUpperBits()
	if n < vkTile {
		m &= 1<<n - 1
	}
	for ; m != 0; m &= m - 1 {
		i := bits.TrailingZeros64(m)
		c := Near{dist[i], id + int32(i)}
		if c.before(b[vkK-1]) {
			b.insert(c)
		}
	}
}

// ------------------------------------------------------------------------------------------------ 6. somme préfixe

// Indices qui décalent les voies de 1, 2, 4 et 8 rangs vers le haut ; 16 désigne une voie nulle.
var laneShift = func() (t [4][16]uint32) {
	for s := range t {
		for j := range 16 {
			t[s][j] = 16
			if j >= 1<<s {
				t[s][j] = uint32(j - 1<<s)
			}
		}
	}
	return
}()

// Deltas : out porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
// Seize valeurs à la fois : quatre additions du registre décalé de 1, 2, 4 puis 8 voies, plus la dernière valeur du
// registre d'avant. Écrit des groupes entiers de 16.
func prefixSum(out []int32, n int, first int32) {
	out[0] = first
	var zero, carry archsimd.Int32x16
	s1, s2 := archsimd.LoadUint32x16Array(&laneShift[0]), archsimd.LoadUint32x16Array(&laneShift[1])
	s4, s8 := archsimd.LoadUint32x16Array(&laneShift[2]), archsimd.LoadUint32x16Array(&laneShift[3])
	last := archsimd.BroadcastUint32x16(15)
	for i := 0; i < n; i += 16 {
		x := archsimd.LoadInt32x16(out[i : i+16])
		x = x.Add(x.ConcatPermute(zero, s1))
		x = x.Add(x.ConcatPermute(zero, s2))
		x = x.Add(x.ConcatPermute(zero, s4))
		x = x.Add(x.ConcatPermute(zero, s8))
		x = x.Add(carry)
		x.Store(out[i : i+16])
		carry = x.Permute(last)
	}
	archsimd.ClearAVXUpperBits()
}
