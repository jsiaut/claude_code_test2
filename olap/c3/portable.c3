// v7 : niveau portable des primitives du banc OLAP en C3 (olap/SPEC.md, 7) : aucune vectorisation explicite, aucune
// construction propre à une famille de processeurs.
module olap;
import libc, std::math;

const String LEVEL = "p";
const bool SPECIAL = false;
const SEARCH_STEP = 0;

fn void level_init() {}

macro void prefetch(p) {}

fn ulong search_candidates(char* p, uint m, char c0, char c1) => 0;

alias unpack_bits = unpack_bits_portable;

// Deltas : out porte les écarts d'un vecteur ; il reçoit ses valeurs, la première étant celle du jalon.
fn void prefix_sum(int* out, uint n, int first) @inline
{
	uint v = (uint)first;
	out[0] = first;
	for (uint i = 1; i < n; i++)
	{
		v += (uint)out[i];
		out[i] = (int)v;
	}
}

// Produits scalaires d'une tranche de VK, en simple précision, en deux temps : les seize voies de chaque produit,
// écrites en mémoire (one, each), puis leur réduction au moment où le produit est demandé (at). Écrits ensemble,
// comme dans la référence, les deux temps donnent un registre de 512 bits suivi de treize permutations pour le
// réduire (VK : 0,89 s).
struct Dots
{
	float[16 * VK_TILE] lanes;
}

// Les seize voies du produit de x et de y : la composante k va à l'accumulateur k mod 16 ; la méthode mad de la
// bibliothèque standard laisse le compilateur fusionner la multiplication et l'addition.
macro void dot_lanes(float* x, float* y, float* o)
{
	float[16] s;
	for (uint k = 0; k < VK_DIM; k += 16)
	{
		for (uint j = 0; j < 16; j++) s[j] = x[k + j].mad(y[k + j], s[j]);
	}
	for (uint j = 0; j < 16; j++) o[j] = s[j];
}

// Un même vecteur x devant chacun des n vecteurs de v. Les voies sont écrites sans recouvrir les vecteurs lus : le
// compilateur garde x dans des registres d'un produit à l'autre. La fonction n'est pas intégrée à son appelant, où
// elle perdrait cette déclaration.
fn void lanes_one(float* x @noalias, float* v @noalias, uint n, float* lanes @noalias) @noinline
{
	for (uint i = 0; i < n; i++) dot_lanes(x, v + (usz)i * VK_DIM, lanes + (usz)i * 16);
}

// Chacun des n vecteurs de v avec lui-même.
fn void lanes_each(float* v @noalias, uint n, float* lanes @noalias) @noinline
{
	for (uint i = 0; i < n; i++) dot_lanes(v + (usz)i * VK_DIM, v + (usz)i * VK_DIM, lanes + (usz)i * 16);
}

// n <= VK_TILE.
fn void Dots.one(&self, float* x, float* v, uint n) @inline => lanes_one(x, v, n, &self.lanes);
fn void Dots.each(&self, float* v, uint n) @inline => lanes_each(v, n, &self.lanes);

// Le produit de rang i : réduction par moitiés de ses seize voies (les voies j et j + h s'additionnent).
fn float Dots.at(&self, uint i) @inline
{
	float[16] s @noinit;
	for (uint j = 0; j < 16; j++) s[j] = self.lanes[(usz)i * 16 + j];
	for (uint h = 8; h >= 1; h /= 2)
	{
		for (uint j = 0; j < h; j++) s[j] += s[j + h];
	}
	return s[0];
}

// Sélection. Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises ; sans branchement.
fn uint sel_between(int* v, uint n, int lo, int hi, uint base, int* pos) @inline
{
	uint k = 0;
	for (uint i = 0; i < n; i++)
	{
		pos[k] = (int)(base + i);
		k += (uint)(v[i] >= lo) & (uint)(v[i] <= hi);
	}
	return k;
}

// Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
fn uint keep_between(int* v, int* pos_in, int* pay_in, uint n, int lo, int hi, int* pos_out, int* pay_out) @inline
{
	uint k = 0;
	for (uint i = 0; i < n; i++)
	{
		pos_out[k] = pos_in[i];
		pay_out[k] = pay_in[i];
		k += (uint)(v[i] >= lo) & (uint)(v[i] <= hi);
	}
	return k;
}

// Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes ; ship non nul : seules comptent les
// lignes dont la date ne dépasse pas cut (vecteur de sélection dans sel).
macro void t1_add(Agg1* agg, int* grp, int* qty, int* ext, int* disc, long* dp, long* ch, uint i)
{
	Agg1* g = &agg[grp[i]];
	g.qty += qty[i];
	g.base += ext[i];
	g.disc_price += dp[i];
	g.charge += ch[i];
	g.disc += disc[i];
	g.count++;
}

fn void t1_aggregate(Agg1* agg, int* grp, int* qty, int* ext, int* disc, long* dp, long* ch, int* ship, int cut, uint n,
                     int* sel) @inline
{
	if (!ship)
	{
		for (uint i = 0; i < n; i++) t1_add(agg, grp, qty, ext, disc, dp, ch, i);
	}
	else
	{
		uint k = sel_between(ship, n, int::min, cut, 0, sel);
		for (uint j = 0; j < k; j++) t1_add(agg, grp, qty, ext, disc, dp, ch, (uint)sel[j]);
	}
}
