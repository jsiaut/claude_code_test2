// v7 : niveau spécialisé des primitives du banc OLAP en C3 (olap/SPEC.md, 7), compilé à la place de portable.c3. Même
// plan, mêmes structures, mêmes fonctions de hachage ; AVX-512 (F, BW, DQ, VL, VBMI).
//
//   0. décodage : seize valeurs à la fois, par permutation d'octets et décalages variables ;
//   1. sélection : comparaison de 16 valeurs, puis positions tassées par une table ;
//   2. agrégation de T1 : sommes masquées par groupe, huit lignes à la fois ;
//   3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois ;
//   5. préchargement des cases et des octets à venir (dans olap.c3, sous SPECIAL) ;
//   6. VK : la tranche transposée par registres, quatre requêtes de front, le masque d'une comparaison ; pour les
//      normes, le produit scalaire à seize voies dans un registre, multiplication et addition fusionnées ;
//   7. somme préfixe des deltas : seize valeurs à la fois, par additions du registre décalé.
//
// Tout est écrit avec les vecteurs du langage (int[<16>], char[<64>]) et les macros de sa bibliothèque. Le langage
// n'a ni compression des voies retenues, ni écriture non temporelle, ni assembleur en ligne qui les connaisse : la
// sélection tasse les positions par une table, et la répartition (4) reste celle du niveau portable. Sa permutation
// (swizzle) veut des indices connus à la compilation : le décodage a une instance par largeur, comme au niveau
// portable.
module olap;
import std::bits, std::math, std::core::mem;
import libc;

const String LEVEL = "s";
const bool SPECIAL = true;
const SEARCH_STEP = 64;

macro void prefetch(p) => @prefetch(p);

// ------------------------------------------------------------------------------------------------ 0. décodage
// Seize valeurs à la fois (largeur de 25 bits au plus) : elles occupent 2 x largeur octets ; une permutation
// d'octets amène dans chaque voie de 32 bits les 4 octets où commence sa valeur, un décalage variable la cale, un
// masque la borne. Au-delà de 25 bits : huit valeurs à la fois dans des voies de 64 bits. Les 64 octets sont lus en
// entier : la colonne est chargée avec 64 octets de marge.
macro char[<64>] bytes16($w, char[<64>] x)
{
	return swizzle(x,
		((0 * $w) >> 3) + 0, ((0 * $w) >> 3) + 1, ((0 * $w) >> 3) + 2, ((0 * $w) >> 3) + 3,
		((1 * $w) >> 3) + 0, ((1 * $w) >> 3) + 1, ((1 * $w) >> 3) + 2, ((1 * $w) >> 3) + 3,
		((2 * $w) >> 3) + 0, ((2 * $w) >> 3) + 1, ((2 * $w) >> 3) + 2, ((2 * $w) >> 3) + 3,
		((3 * $w) >> 3) + 0, ((3 * $w) >> 3) + 1, ((3 * $w) >> 3) + 2, ((3 * $w) >> 3) + 3,
		((4 * $w) >> 3) + 0, ((4 * $w) >> 3) + 1, ((4 * $w) >> 3) + 2, ((4 * $w) >> 3) + 3,
		((5 * $w) >> 3) + 0, ((5 * $w) >> 3) + 1, ((5 * $w) >> 3) + 2, ((5 * $w) >> 3) + 3,
		((6 * $w) >> 3) + 0, ((6 * $w) >> 3) + 1, ((6 * $w) >> 3) + 2, ((6 * $w) >> 3) + 3,
		((7 * $w) >> 3) + 0, ((7 * $w) >> 3) + 1, ((7 * $w) >> 3) + 2, ((7 * $w) >> 3) + 3,
		((8 * $w) >> 3) + 0, ((8 * $w) >> 3) + 1, ((8 * $w) >> 3) + 2, ((8 * $w) >> 3) + 3,
		((9 * $w) >> 3) + 0, ((9 * $w) >> 3) + 1, ((9 * $w) >> 3) + 2, ((9 * $w) >> 3) + 3,
		((10 * $w) >> 3) + 0, ((10 * $w) >> 3) + 1, ((10 * $w) >> 3) + 2, ((10 * $w) >> 3) + 3,
		((11 * $w) >> 3) + 0, ((11 * $w) >> 3) + 1, ((11 * $w) >> 3) + 2, ((11 * $w) >> 3) + 3,
		((12 * $w) >> 3) + 0, ((12 * $w) >> 3) + 1, ((12 * $w) >> 3) + 2, ((12 * $w) >> 3) + 3,
		((13 * $w) >> 3) + 0, ((13 * $w) >> 3) + 1, ((13 * $w) >> 3) + 2, ((13 * $w) >> 3) + 3,
		((14 * $w) >> 3) + 0, ((14 * $w) >> 3) + 1, ((14 * $w) >> 3) + 2, ((14 * $w) >> 3) + 3,
		((15 * $w) >> 3) + 0, ((15 * $w) >> 3) + 1, ((15 * $w) >> 3) + 2, ((15 * $w) >> 3) + 3);
}

macro char[<64>] bytes8($w, char[<64>] x)
{
	return swizzle(x,
		((0 * $w) >> 3) + 0, ((0 * $w) >> 3) + 1, ((0 * $w) >> 3) + 2, ((0 * $w) >> 3) + 3,
		((0 * $w) >> 3) + 4, ((0 * $w) >> 3) + 5, ((0 * $w) >> 3) + 6, ((0 * $w) >> 3) + 7,
		((1 * $w) >> 3) + 0, ((1 * $w) >> 3) + 1, ((1 * $w) >> 3) + 2, ((1 * $w) >> 3) + 3,
		((1 * $w) >> 3) + 4, ((1 * $w) >> 3) + 5, ((1 * $w) >> 3) + 6, ((1 * $w) >> 3) + 7,
		((2 * $w) >> 3) + 0, ((2 * $w) >> 3) + 1, ((2 * $w) >> 3) + 2, ((2 * $w) >> 3) + 3,
		((2 * $w) >> 3) + 4, ((2 * $w) >> 3) + 5, ((2 * $w) >> 3) + 6, ((2 * $w) >> 3) + 7,
		((3 * $w) >> 3) + 0, ((3 * $w) >> 3) + 1, ((3 * $w) >> 3) + 2, ((3 * $w) >> 3) + 3,
		((3 * $w) >> 3) + 4, ((3 * $w) >> 3) + 5, ((3 * $w) >> 3) + 6, ((3 * $w) >> 3) + 7,
		((4 * $w) >> 3) + 0, ((4 * $w) >> 3) + 1, ((4 * $w) >> 3) + 2, ((4 * $w) >> 3) + 3,
		((4 * $w) >> 3) + 4, ((4 * $w) >> 3) + 5, ((4 * $w) >> 3) + 6, ((4 * $w) >> 3) + 7,
		((5 * $w) >> 3) + 0, ((5 * $w) >> 3) + 1, ((5 * $w) >> 3) + 2, ((5 * $w) >> 3) + 3,
		((5 * $w) >> 3) + 4, ((5 * $w) >> 3) + 5, ((5 * $w) >> 3) + 6, ((5 * $w) >> 3) + 7,
		((6 * $w) >> 3) + 0, ((6 * $w) >> 3) + 1, ((6 * $w) >> 3) + 2, ((6 * $w) >> 3) + 3,
		((6 * $w) >> 3) + 4, ((6 * $w) >> 3) + 5, ((6 * $w) >> 3) + 6, ((6 * $w) >> 3) + 7,
		((7 * $w) >> 3) + 0, ((7 * $w) >> 3) + 1, ((7 * $w) >> 3) + 2, ((7 * $w) >> 3) + 3,
		((7 * $w) >> 3) + 4, ((7 * $w) >> 3) + 5, ((7 * $w) >> 3) + 6, ((7 * $w) >> 3) + 7);
}

macro void unpack_s($w, char* p, int* out, uint n, uint base)
{
	$if $w <= 25:
		uint[<16>] sh = { (0 * $w) & 7, (1 * $w) & 7, (2 * $w) & 7, (3 * $w) & 7, (4 * $w) & 7, (5 * $w) & 7, (6 * $w) & 7, (7 * $w) & 7, (8 * $w) & 7, (9 * $w) & 7, (10 * $w) & 7, (11 * $w) & 7, (12 * $w) & 7, (13 * $w) & 7, (14 * $w) & 7, (15 * $w) & 7 };
		uint[<16>] mask = (1u << $w) - 1;
		uint[<16>] vbase = base;
		for (uint i = 0; i < n; i += 16, p += 2 * $w)
		{
			uint[<16>] x = bitcast(bytes16($w, mem::load((char[<64>]*)p, 1)), uint[<16>]);
			mem::store((uint[<16>]*)(out + i), ((x >> sh) & mask) + vbase, 1);
		}
	$else
		ulong[<8>] sh = { (0 * $w) & 7, (1 * $w) & 7, (2 * $w) & 7, (3 * $w) & 7, (4 * $w) & 7, (5 * $w) & 7, (6 * $w) & 7, (7 * $w) & 7 };
		ulong[<8>] mask = (1UL << $w) - 1;
		uint[<8>] vbase = base;
		for (uint i = 0; i < n; i += 8, p += $w)
		{
			ulong[<8>] x = bitcast(bytes8($w, mem::load((char[<64>]*)p, 1)), ulong[<8>]);
			mem::store((uint[<8>]*)(out + i), (uint[<8>])((x >> sh) & mask) + vbase, 1);
		}
	$endif
}

alias UnpackSFn = fn void(char* p, int* out, uint n, uint base);

fn void unpack_s1(char* p, int* out, uint n, uint base) => unpack_s(1, p, out, n, base);
fn void unpack_s2(char* p, int* out, uint n, uint base) => unpack_s(2, p, out, n, base);
fn void unpack_s3(char* p, int* out, uint n, uint base) => unpack_s(3, p, out, n, base);
fn void unpack_s4(char* p, int* out, uint n, uint base) => unpack_s(4, p, out, n, base);
fn void unpack_s5(char* p, int* out, uint n, uint base) => unpack_s(5, p, out, n, base);
fn void unpack_s6(char* p, int* out, uint n, uint base) => unpack_s(6, p, out, n, base);
fn void unpack_s7(char* p, int* out, uint n, uint base) => unpack_s(7, p, out, n, base);
fn void unpack_s8(char* p, int* out, uint n, uint base) => unpack_s(8, p, out, n, base);
fn void unpack_s9(char* p, int* out, uint n, uint base) => unpack_s(9, p, out, n, base);
fn void unpack_s10(char* p, int* out, uint n, uint base) => unpack_s(10, p, out, n, base);
fn void unpack_s11(char* p, int* out, uint n, uint base) => unpack_s(11, p, out, n, base);
fn void unpack_s12(char* p, int* out, uint n, uint base) => unpack_s(12, p, out, n, base);
fn void unpack_s13(char* p, int* out, uint n, uint base) => unpack_s(13, p, out, n, base);
fn void unpack_s14(char* p, int* out, uint n, uint base) => unpack_s(14, p, out, n, base);
fn void unpack_s15(char* p, int* out, uint n, uint base) => unpack_s(15, p, out, n, base);
fn void unpack_s16(char* p, int* out, uint n, uint base) => unpack_s(16, p, out, n, base);
fn void unpack_s17(char* p, int* out, uint n, uint base) => unpack_s(17, p, out, n, base);
fn void unpack_s18(char* p, int* out, uint n, uint base) => unpack_s(18, p, out, n, base);
fn void unpack_s19(char* p, int* out, uint n, uint base) => unpack_s(19, p, out, n, base);
fn void unpack_s20(char* p, int* out, uint n, uint base) => unpack_s(20, p, out, n, base);
fn void unpack_s21(char* p, int* out, uint n, uint base) => unpack_s(21, p, out, n, base);
fn void unpack_s22(char* p, int* out, uint n, uint base) => unpack_s(22, p, out, n, base);
fn void unpack_s23(char* p, int* out, uint n, uint base) => unpack_s(23, p, out, n, base);
fn void unpack_s24(char* p, int* out, uint n, uint base) => unpack_s(24, p, out, n, base);
fn void unpack_s25(char* p, int* out, uint n, uint base) => unpack_s(25, p, out, n, base);
fn void unpack_s26(char* p, int* out, uint n, uint base) => unpack_s(26, p, out, n, base);
fn void unpack_s27(char* p, int* out, uint n, uint base) => unpack_s(27, p, out, n, base);
fn void unpack_s28(char* p, int* out, uint n, uint base) => unpack_s(28, p, out, n, base);
fn void unpack_s29(char* p, int* out, uint n, uint base) => unpack_s(29, p, out, n, base);
fn void unpack_s30(char* p, int* out, uint n, uint base) => unpack_s(30, p, out, n, base);
fn void unpack_s31(char* p, int* out, uint n, uint base) => unpack_s(31, p, out, n, base);
fn void unpack_s32(char* p, int* out, uint n, uint base) => unpack_s(32, p, out, n, base);

UnpackSFn[33] unpack_s_fn = {
	null, &unpack_s1, &unpack_s2, &unpack_s3, &unpack_s4, &unpack_s5, &unpack_s6, &unpack_s7,
	&unpack_s8, &unpack_s9, &unpack_s10, &unpack_s11, &unpack_s12, &unpack_s13, &unpack_s14, &unpack_s15,
	&unpack_s16, &unpack_s17, &unpack_s18, &unpack_s19, &unpack_s20, &unpack_s21, &unpack_s22, &unpack_s23,
	&unpack_s24, &unpack_s25, &unpack_s26, &unpack_s27, &unpack_s28, &unpack_s29, &unpack_s30, &unpack_s31,
	&unpack_s32,
};

// Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute min ; écrit des groupes entiers de 16.
fn void unpack_bits(ulong* inp, uint w, uint n, uint min, int* out) @inline
{
	if (w == 0)
	{
		int[<16>] base = (int)min;
		for (uint i = 0; i < n; i += 16) mem::store((int[<16>]*)(out + i), base, 1);
		return;
	}
	unpack_s_fn[w]((char*)inp, out, n, min);
}

// ------------------------------------------------------------------------------------------------ 7. somme préfixe
// Deltas : out porte les écarts d'un vecteur ; il reçoit ses valeurs, la première étant celle du jalon. Seize valeurs
// à la fois : quatre additions du registre décalé de 1, 2, 4 puis 8 voies, plus la dernière valeur du registre
// d'avant. Écrit des groupes entiers de 16.
fn void prefix_sum(int* out, uint n, int first) @inline
{
	out[0] = first;
	int[<16>] zero;
	int[<16>] carry;
	for (uint i = 0; i < n; i += 16)
	{
		int[<16>] x = mem::load((int[<16>]*)(out + i), 1);
		x += swizzle2(x, zero, 16, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14);
		x += swizzle2(x, zero, 16, 16, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13);
		x += swizzle2(x, zero, 16, 16, 16, 16, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11);
		x += swizzle2(x, zero, 16, 16, 16, 16, 16, 16, 16, 16, 0, 1, 2, 3, 4, 5, 6, 7);
		x += carry;
		mem::store((int[<16>]*)(out + i), x, 1);
		carry = (int[<16>])x[15];
	}
}

// ------------------------------------------------------------------------------------------------ 6. VK
// Produit scalaire : seize voies dans un registre, multiplication et addition fusionnées ; réduction par moitiés.
macro float[<16>] f16(float* p) => mem::load((float[<16>]*)p, 1);

fn float dot(float* a, float* b) @inline
{
	float[<16>] s;
	for (uint k = 0; k < VK_DIM; k += 16) s = math::fma(f16(a + k), f16(b + k), s);
	float[<8>] h = swizzle(s, 0, 1, 2, 3, 4, 5, 6, 7) + swizzle(s, 8, 9, 10, 11, 12, 13, 14, 15);
	float[<4>] q = swizzle(h, 0, 1, 2, 3) + swizzle(h, 4, 5, 6, 7);
	float[<2>] p = swizzle(q, 0, 1) + swizzle(q, 2, 3);
	return p[0] + p[1];
}

// Normes d'une tranche de VK : le produit de chaque vecteur de v avec lui-même. Rien n'est calculé d'avance : chaque
// produit est fait au moment où il est demandé, comme dans la référence.
struct Dots
{
	float* v;
}

fn void Dots.each(&self, float* v, uint n) @inline => self.v = v;
fn float Dots.at(&self, uint i) @inline => dot(self.v + (usz)i * VK_DIM, self.v + (usz)i * VK_DIM);

// Tranche transposée (SPEC, 4.9) : t porte les 64 vecteurs d'une tranche composante par composante, quatre registres
// par rangée. Seize vecteurs sur seize composantes se transposent dans les registres : voies entrelacées par paires,
// puis par quatre, puis quarts de registre échangés.
const VK_FRONT = 4;  // requêtes menées de front devant une tranche

macro float[<16>] pairs_low(float[<16>] a, float[<16>] b)
{
	return swizzle2(a, b, 0, 16, 1, 17, 4, 20, 5, 21, 8, 24, 9, 25, 12, 28, 13, 29);
}

macro float[<16>] pairs_high(float[<16>] a, float[<16>] b)
{
	return swizzle2(a, b, 2, 18, 3, 19, 6, 22, 7, 23, 10, 26, 11, 27, 14, 30, 15, 31);
}

macro float[<16>] fours_low(float[<16>] a, float[<16>] b)
{
	return swizzle2(a, b, 0, 1, 16, 17, 4, 5, 20, 21, 8, 9, 24, 25, 12, 13, 28, 29);
}

macro float[<16>] fours_high(float[<16>] a, float[<16>] b)
{
	return swizzle2(a, b, 2, 3, 18, 19, 6, 7, 22, 23, 10, 11, 26, 27, 14, 15, 30, 31);
}

macro float[<16>] quarters_even(float[<16>] a, float[<16>] b)
{
	return swizzle2(a, b, 0, 1, 2, 3, 8, 9, 10, 11, 16, 17, 18, 19, 24, 25, 26, 27);
}

macro float[<16>] quarters_odd(float[<16>] a, float[<16>] b)
{
	return swizzle2(a, b, 4, 5, 6, 7, 12, 13, 14, 15, 20, 21, 22, 23, 28, 29, 30, 31);
}

fn void transpose16(float[<16>]* r) @inline
{
	float[<16>][16] t @noinit;
	float[<16>][16] u @noinit;
	for (uint i = 0; i < 16; i += 2)
	{
		t[i] = pairs_low(r[i], r[i + 1]);
		t[i + 1] = pairs_high(r[i], r[i + 1]);
	}
	for (uint i = 0; i < 16; i += 4)
	{
		u[i] = fours_low(t[i], t[i + 2]);
		u[i + 1] = fours_high(t[i], t[i + 2]);
		u[i + 2] = fours_low(t[i + 1], t[i + 3]);
		u[i + 3] = fours_high(t[i + 1], t[i + 3]);
	}
	for (uint e = 0; e < 4; e++)
	{
		float[<16>] ab_lo = quarters_even(u[e], u[4 + e]);
		float[<16>] ab_hi = quarters_odd(u[e], u[4 + e]);
		float[<16>] cd_lo = quarters_even(u[8 + e], u[12 + e]);
		float[<16>] cd_hi = quarters_odd(u[8 + e], u[12 + e]);
		r[e] = quarters_even(ab_lo, cd_lo);
		r[4 + e] = quarters_even(ab_hi, cd_hi);
		r[8 + e] = quarters_odd(ab_lo, cd_lo);
		r[12 + e] = quarters_odd(ab_hi, cd_hi);
	}
}

fn void vk_transpose(float* v, uint n, float* t) @noinline
{
	if (n < VK_TILE)  // tranche incomplète, la dernière d'une table : copie, complétée par des zéros
	{
		for (uint k = 0; k < VK_DIM; k++)
		{
			for (uint j = 0; j < VK_TILE; j++) t[k * VK_TILE + j] = j < n ? v[(usz)j * VK_DIM + k] : 0.0f;
		}
		return;
	}
	for (uint jb = 0; jb < VK_TILE; jb += 16)
	{
		for (uint kb = 0; kb < VK_DIM; kb += 16)
		{
			float[<16>][16] r @noinit;
			for (uint i = 0; i < 16; i++) r[i] = f16(v + (usz)(jb + i) * VK_DIM + kb);
			transpose16(&r);
			for (uint d = 0; d < 16; d++) mem::store((float[<16>]*)(t + (kb + d) * VK_TILE + jb), r[d], 1);
		}
	}
}

// Distances d'une requête, puis de quatre menées de front, aux 64 vecteurs de la tranche. Chaque composante d'une
// requête, diffusée dans un registre, multiplie une rangée de t ; quatre registres d'accumulateurs par requête sont
// ses 64 produits scalaires, sans réduction. À quatre requêtes, chaque rangée, lue une fois, sert les quatre.
fn void vk_one(float* t, float* q, float* norm, float* qn, float* dist) @noinline
{
	float[<16>][4] s;
	for (uint k = 0; k < VK_DIM; k++)
	{
		float[<16>] x = q[k];
		for (uint i = 0; i < 4; i++) s[i] = math::fma(x, f16(t + k * VK_TILE + 16 * i), s[i]);
	}
	float[<16>] two = -2.0f;
	float[<16>] n = qn[0];
	for (uint i = 0; i < 4; i++)
	{
		mem::store((float[<16>]*)(dist + 16 * i), math::fma(two, s[i], n + f16(norm + 16 * i)), 1);
	}
}

fn void vk_front(float* t, float* q, float* norm, float* qn, float* dist) @noinline
{
	float[<16>][16] s;
	for (uint k = 0; k < VK_DIM; k++)
	{
		float[<16>] t0 = f16(t + k * VK_TILE);
		float[<16>] t1 = f16(t + k * VK_TILE + 16);
		float[<16>] t2 = f16(t + k * VK_TILE + 32);
		float[<16>] t3 = f16(t + k * VK_TILE + 48);
		$for var $z = 0; $z < 4; $z++:
		{
			float[<16>] x = q[$z * VK_DIM + k];
			s[4 * $z] = math::fma(x, t0, s[4 * $z]);
			s[4 * $z + 1] = math::fma(x, t1, s[4 * $z + 1]);
			s[4 * $z + 2] = math::fma(x, t2, s[4 * $z + 2]);
			s[4 * $z + 3] = math::fma(x, t3, s[4 * $z + 3]);
		}
		$endfor
	}
	float[<16>] two = -2.0f;
	for (uint z = 0; z < 4; z++)
	{
		float[<16>] n = qn[z];
		for (uint i = 0; i < 4; i++)
		{
			float[<16>] d = math::fma(two, s[4 * z + i], n + f16(norm + 16 * i));
			mem::store((float[<16>]*)(dist + z * VK_TILE + 16 * i), d, 1);
		}
	}
}

// Masque des distances de la tranche qui ne dépassent pas w : un bit par vecteur.
fn ulong vk_mask(float* dist, float w) @inline
{
	float[<16>] x = w;
	ulong m = 0;
	for (uint i = 0; i < 4; i++) m |= (ulong)f16(dist + 16 * i).comp_le(x).mask_to_int() << (16 * i);
	return m;
}

// ------------------------------------------------------------------------------------------------ 1. sélection
// Les vecteurs lus ont seize cases de marge : la dernière lecture est entière, et le masque écarte ce qui dépasse n.
macro uint between16(int* v, uint left, int[<16>] lo, int[<16>] hi)
{
	int[<16>] x = mem::load((int[<16>]*)v, 1);
	uint bits = (uint)(x.comp_ge(lo) & x.comp_le(hi)).mask_to_int();
	return left >= 16 ? bits : bits & ((1u << left) - 1);
}

// Le langage n'a pas la compression des voies retenues. À sa place, une table : pour chaque masque de 8 bits, les
// rangs de ses bits à un, tassés au début. Les huit rangs sont écrits d'un coup, et seuls les premiers comptent.
char[8][256] compact @align(8);

fn void level_init()
{
	for (uint m = 0; m < 256; m++)
	{
		uint k = 0;
		for (uint b = 0; b < 8; b++)
		{
			if (m >> b & 1) compact[m][k++] = (char)b;
		}
	}
}

// Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises. Les positions sont écrites par
// huit : pos a seize cases de marge.
fn uint sel_between(int* v, uint n, int lo, int hi, uint base, int* pos) @inline
{
	int[<16>] vlo = lo;
	int[<16>] vhi = hi;
	uint k = 0;
	for (uint i = 0; i < n; i += 16)
	{
		uint bits = between16(v + i, n - i, vlo, vhi);
		uint low = bits & 0xFF;
		uint high = bits >> 8;
		int[<8>] first = (int)(base + i);
		mem::store((int[<8>]*)(pos + k), (int[<8>])mem::load((char[<8>]*)&compact[low], 1) + first, 1);
		k += (uint)low.popcount();
		first += 8;
		mem::store((int[<8>]*)(pos + k), (int[<8>])mem::load((char[<8>]*)&compact[high], 1) + first, 1);
		k += (uint)high.popcount();
	}
	return k;
}

// Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
fn uint keep_between(int* v, int* pos_in, int* pay_in, uint n, int lo, int hi, int* pos_out, int* pay_out) @inline
{
	int[<16>] vlo = lo;
	int[<16>] vhi = hi;
	uint k = 0;
	for (uint i = 0; i < n; i += 16)
	{
		uint bits = between16(v + i, n - i, vlo, vhi);
		for (uint j = 0; j < 16; j++)
		{
			pos_out[k] = pos_in[i + j];
			pay_out[k] = pay_in[i + j];
			k += bits >> j & 1;
		}
	}
	return k;
}

// ------------------------------------------------------------------------------------------------ 2. agrégation de T1
// Huit lignes à la fois : pour chacun des six groupes, un masque et cinq additions masquées. La boucle des groupes
// est déroulée à la compilation ($for) : les trente accumulateurs tiennent dans des registres.
fn void t1_aggregate(Agg1* agg, int* grp, int* qty, int* ext, int* disc, long* dp, long* ch, int* ship, int cut, uint n,
                     int* sel) @inline
{
	long[<8>][5][6] acc;
	long[6] cnt;
	long[<8>] zero;
	int[<8>] vcut = cut;
	int[<8>] ramp = { 0, 1, 2, 3, 4, 5, 6, 7 };
	for (uint i = 0; i < n; i += 8)
	{
		bool[<8>] live = ramp.comp_lt((int[<8>])(int)(n - i));
		if (ship) live = live & mem::load((int[<8>]*)(ship + i), 1).comp_le(vcut);
		int[<8>] g8 = mem::load((int[<8>]*)(grp + i), 1);
		long[<8>] q = (long[<8>])mem::load((int[<8>]*)(qty + i), 1);
		long[<8>] e = (long[<8>])mem::load((int[<8>]*)(ext + i), 1);
		long[<8>] d = (long[<8>])mem::load((int[<8>]*)(disc + i), 1);
		long[<8>] x = mem::load((long[<8>]*)(dp + i), 1);
		long[<8>] y = mem::load((long[<8>]*)(ch + i), 1);
		$for var $g = 0; $g < 6; $g++:
		{
			bool[<8>] m = g8.comp_eq((int[<8>])$g) & live;
			acc[$g][0] += math::select(m, q, zero);
			acc[$g][1] += math::select(m, e, zero);
			acc[$g][2] += math::select(m, x, zero);
			acc[$g][3] += math::select(m, y, zero);
			acc[$g][4] += math::select(m, d, zero);
			cnt[$g] += ((uint)m.mask_to_int()).popcount();
		}
		$endfor
	}
	$for var $g = 0; $g < 6; $g++:
		agg[$g].qty += acc[$g][0].sum();
		agg[$g].base += acc[$g][1].sum();
		agg[$g].disc_price += acc[$g][2].sum();
		agg[$g].charge += acc[$g][3].sum();
		agg[$g].disc += acc[$g][4].sum();
		agg[$g].count += cnt[$g];
	$endfor
}

// ------------------------------------------------------------------------------------------------ 3. sous-chaînes
// Candidates parmi les 64 positions qui partent de p : premier octet de l'aiguille en p + i, dernier en p + i + m - 1.
fn ulong search_candidates(char* p, uint m, char c0, char c1) @inline
{
	char[<64>] a = mem::load((char[<64>]*)p, 1);
	char[<64>] b = mem::load((char[<64>]*)(p + m - 1), 1);
	return (ulong)(a.comp_eq((char[<64>])c0) & b.comp_eq((char[<64>])c1)).mask_to_int();
}
