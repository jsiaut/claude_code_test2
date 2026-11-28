// v7 : niveau portable des primitives du banc OLAP en C3 (olap/SPEC.md, 7) : aucune vectorisation explicite, aucune
// construction propre à une famille de processeurs.
module olap;
import libc;

const String LEVEL = "p";
const bool SPECIAL = false;
const SEARCH_STEP = 0;

fn void level_init() {}

macro void prefetch(p) {}

fn ulong search_candidates(char* p, uint m, char c0, char c1) => 0;

alias unpack = unpack_portable;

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

// Partitions. Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène.
struct Parts
{
	char*[NPART] cur, end;
	PChunk*[NPART] head, tail;
	uint tsize;
	Arena* arena;
}

fn void Parts.init(&self, Arena* a, uint tsize)
{
	libc::memset(self, 0, Parts::size);
	self.tsize = tsize;
	self.arena = a;
}

fn char* Parts.chunk(&self, uint k)
{
	PChunk* c = self.arena.alloc(PChunk::size + CHUNK);
	c.next = null;
	c.used = 0;
	if (self.tail[k])
	{
		self.tail[k].used = (uint)(self.cur[k] - (char*)(self.tail[k] + 1));
		self.tail[k].next = c;
	}
	else
	{
		self.head[k] = c;
	}
	self.tail[k] = c;
	self.cur[k] = (char*)(c + 1);
	self.end[k] = self.cur[k] + CHUNK / self.tsize * self.tsize;
	return self.cur[k];
}

fn void* Parts.push(&self, uint k) @inline
{
	char* t = self.cur[k];
	if (t == self.end[k]) t = self.chunk(k);
	self.cur[k] = t + self.tsize;
	return t;
}

fn void Parts.close(&self)
{
	for (uint k = 0; k < NPART; k++)
	{
		if (self.tail[k]) self.tail[k].used = (uint)(self.cur[k] - (char*)(self.tail[k] + 1));
	}
}
