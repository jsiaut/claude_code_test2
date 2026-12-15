// v7 (docs/V7.md ; olap/SPEC.md) : le banc OLAP en C3. Les primitives qui dépendent du niveau sont dans portable.c3
// (aucune vectorisation explicite) ou special.c3, compilé à sa place.
//
// Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
//   requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
//   sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
//              le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
module olap;
import std::atomic, std::bits, std::core::mem, std::thread, std::time;
import libc, olap::qs;

const PBITS = 10;                // bits de partition
const VEC = 2048;                // lignes d'un vecteur
const CHUNK = 16384;             // octets utiles d'un morceau de tampon de partition
const BLOCK = 65536;             // lignes d'un bloc : un morceau
const STEP = 2048;               // lignes entre deux jalons du format ; VEC en est un multiple
const uint ENC_FOR = 0;          // encodage d'un bloc : autour du minimum,
const uint ENC_DICT = 1;         // dictionnaire,
const uint ENC_RLE = 2;          // plages ; 3 : deltas
const VK_DIM = 128;              // VK : composantes d'un vecteur
const VK_K = 10;                 // VK : voisins gardés
const VK_TILE = 64;              // VK : vecteurs de base d'une tranche (32 Kio)
const NPART = 1 << PBITS;        // partitions des grandes tables
const MAXT = 64;                 // fils au plus
const usz ARENA_BLOCK = 32 << 20; // octets d'un bloc d'arène
const usz HUGE_PAGE = 1 << 21;   // octets d'une page large
const AHEAD = 16;                // tuples d'avance pour le préchargement (niveau spécialisé)
const ulong K1 = 0x9E3779B97F4A7C15;
const ulong K2 = 0xC2B2AE3D27D4EB4F;

extern fn CInt posix_memalign(void** p, usz align, usz size);
extern fn CInt madvise(void* addr, usz len, CInt advice);
extern fn CInt open(ZString path, CInt flags, ...);
extern fn sz pread(CInt fd, void* buf, usz n, long off);
extern fn long lseek(CInt fd, long off, CInt whence);
extern fn CInt close(CInt fd);

fn void die(ZString msg)
{
	libc::fprintf(libc::stderr(), "olap : %s\n", msg);
	libc::exit(2);
}

// ------------------------------------------------------------------------------------------------ mémoire, arènes
// Toute la mémoire du programme (colonnes chargées, arènes, vecteurs de travail) vient du système par zones alignées
// sur 2 Mio et signalées comme pages larges.
fn void* huge_alloc(usz n)
{
	n = (n + HUGE_PAGE - 1) & ~(HUGE_PAGE - 1);
	void* p;
	if (posix_memalign(&p, HUGE_PAGE, n)) die("mémoire");
	madvise(p, n, 14);  // MADV_HUGEPAGE
	return p;
}

// Une arène par fil : allocation par déplacement d'un pointeur, remise à zéro du pointeur à chaque exécution ; la
// mémoire est gardée d'une répétition à l'autre.
struct ArenaBlock  // 64 octets
{
	ArenaBlock* next;
	usz cap, used;
	char[40] pad;
}

struct Arena
{
	ArenaBlock* first, cur;
}

fn void* Arena.alloc(&self, usz n)
{
	n = (n + 63) & ~(usz)63;
	while (true)
	{
		ArenaBlock* b = self.cur;
		if (b && b.used + n <= b.cap)
		{
			void* p = (char*)(b + 1) + b.used;
			b.used += n;
			return p;
		}
		if (b && b.next && b.next.cap >= n)
		{
			self.cur = b.next;
			self.cur.used = 0;
			continue;
		}
		usz cap = n > ARENA_BLOCK - ArenaBlock::size ? n : ARENA_BLOCK - ArenaBlock::size;
		ArenaBlock* nb = huge_alloc(ArenaBlock::size + cap);
		nb.cap = cap;
		nb.used = 0;
		if (b)
		{
			nb.next = b.next;
			b.next = nb;
		}
		else
		{
			nb.next = null;
			self.first = nb;
		}
		self.cur = nb;
	}
}

fn void Arena.reset(&self)
{
	self.cur = self.first;
	if (self.cur) self.cur.used = 0;
}

// ------------------------------------------------------------------------------------------------ fils persistants
// Les fils sont créés une fois ; entre deux phases, ils attendent, bloqués, sur une condition. Le fil principal est
// le fil 0.
alias TaskFn = fn void(int tid);

struct Pool
{
	int n;
	Mutex mu;
	ConditionVariable work, done;
	TaskFn task;
	ulong gen;
	int pending;
	Thread[MAXT] th;
}

Pool pool;

fn int worker(void* arg)
{
	int tid = (int)(iptr)arg;
	ulong seen = 0;
	while (true)
	{
		pool.mu.lock();
		while (pool.gen == seen) pool.work.wait(&pool.mu);
		seen = pool.gen;
		TaskFn task = pool.task;
		pool.mu.unlock();
		task(tid);
		pool.mu.lock();
		if (--pool.pending == 0) pool.done.signal();
		pool.mu.unlock();
	}
}

fn void pool_start(int n)
{
	pool.n = n;
	pool.mu.init()!!;
	pool.work.init()!!;
	pool.done.init()!!;
	for (int i = 1; i < n; i++) pool.th[i].create(&worker, (void*)(iptr)i)!!;
}

// Exécute task sur tous les fils et attend la fin de tous.
fn void run(TaskFn task)
{
	if (pool.n > 1)
	{
		pool.mu.lock();
		pool.task = task;
		pool.pending = pool.n - 1;
		pool.gen++;
		pool.work.broadcast();
		pool.mu.unlock();
	}
	task(0);
	if (pool.n > 1)
	{
		pool.mu.lock();
		while (pool.pending) pool.done.wait(&pool.mu);
		pool.mu.unlock();
	}
}

// Compteur de morceaux partagé : la seule opération atomique.
struct Counter
{
	Atomic{ulong} next;
	ulong n;
}

fn void Counter.set(&self, ulong n)
{
	self.next.store(0);
	self.n = n;
}

fn long Counter.take(&self) @inline
{
	ulong i = self.next.add(1, RELAXED);
	return i < self.n ? (long)i : -1;
}

// ------------------------------------------------------------------------------------------------ colonnes
struct Entry  // une entrée du répertoire des blocs : 48 octets
{
	long min, max;
	ulong data_off, aux_off;
	uint width, count, enc, par;
}

struct Col
{
	char* base;
	ulong size;
	uint kind, vtype;
	ulong nrows, nblocks, aux_count;
	Entry* dir;
	ulong* data;
	char* aux;
}

ZString data_dir;  // répertoire des données

fn Col col_open(ZString table, ZString name)
{
	char[4096] path;
	libc::snprintf(&path, path.len, "%s/%s/%s.msc", data_dir, table, name);
	CInt fd = open((ZString)&path, 0);
	if (fd < 0)
	{
		libc::fprintf(libc::stderr(), "olap : ouverture de %s\n", (ZString)&path);
		libc::exit(2);
	}
	Col c;
	c.size = (ulong)lseek(fd, 0, 2);
	char* base = huge_alloc(c.size + 64);  // la colonne est lue en entier : données chaudes, en pages larges
	for (ulong off = 0; off < c.size;)
	{
		sz r = pread(fd, base + off, c.size - off, (long)off);
		if (r <= 0) die("lecture");
		off += (ulong)r;
	}
	libc::memset(base + c.size, 0, 64);
	close(fd);
	c.base = base;
	if (base[0] != 'M' || base[1] != 'S' || base[2] != 'C' || base[3] != '2') die("format");
	uint[3] h32;
	ulong[6] h64;
	libc::memcpy(&h32, base + 4, 12);
	libc::memcpy(&h64, base + 16, 48);
	c.kind = h32[0];
	c.vtype = h32[1];
	if (h32[2] != BLOCK) die("taille de bloc");
	c.nrows = h64[0];
	c.nblocks = h64[1];
	c.dir = (Entry*)(base + h64[2]);
	c.data = (ulong*)(base + h64[3]);
	c.aux = base + h64[4];
	c.aux_count = h64[5];
	return c;
}

fn ulong* Col.block_words(&self, long b) @inline => self.data + self.dir[b].data_off / 8;

// Octets d'une entrée de dictionnaire : ils suivent la table des positions.
fn char* Col.dict_entry(&self, uint code, uint* len)
{
	uint[2] pos;
	libc::memcpy(&pos, self.aux + 4 * (ulong)code, 8);
	*len = pos[1] - pos[0];
	return self.aux + 4 * (self.aux_count + 1) + pos[0];
}

// ------------------------------------------------------------------------------------------------ décodage
// Une routine par largeur, instance d'une macro paramétrée par une constante : un groupe de 64 valeurs occupe
// « largeur » mots ; les positions sont des constantes. Deux formes, comme la référence : quand la largeur divise 64,
// chaque valeur tient dans un mot ; sinon, deux mots voisins sont toujours combinés, et le groupe est déroulé à la
// compilation.
macro void unpack_w($w, ulong* inp, int* out, uint n, uint base)
{
	const ulong MASK = (1UL << $w) - 1;
	for (uint g = 0; g < n; g += 64, inp += $w, out += 64)
	{
		// Les mots du groupe sont lus d'abord, puis ses 64 valeurs écrites : une lecture placée après une écriture
		// empêcherait la vectorisation, et dire que inp et out ne se recouvrent pas (@noalias) ne vaut que pour une
		// fonction qui n'est pas intégrée à son appelant.
		ulong[$w + 1] words @noinit;
		$for var $i = 0; $i <= $w; $i++:
			words[$i] = inp[$i];
		$endfor
		$if 64 % $w == 0:
			for (uint j = 0; j < 64; j++)
			{
				uint bit = j * $w;
				out[j] = (int)((uint)((words[bit >> 6] >> (bit & 63)) & MASK) + base);
			}
		$else
			$for var $j = 0; $j < 64; $j++:
			{
				ulong v = (words[($j * $w) >> 6] >> (($j * $w) & 63)) | ((words[(($j * $w) >> 6) + 1] << 1) << (63 - (($j * $w) & 63)));
				out[$j] = (int)((uint)(v & MASK) + base);
			}
			$endfor
		$endif
	}
}

alias UnpackFn = fn void(ulong* inp, int* out, uint n, uint base);

fn void unpack_1(ulong* inp, int* out, uint n, uint base) => unpack_w(1, inp, out, n, base);
fn void unpack_2(ulong* inp, int* out, uint n, uint base) => unpack_w(2, inp, out, n, base);
fn void unpack_3(ulong* inp, int* out, uint n, uint base) => unpack_w(3, inp, out, n, base);
fn void unpack_4(ulong* inp, int* out, uint n, uint base) => unpack_w(4, inp, out, n, base);
fn void unpack_5(ulong* inp, int* out, uint n, uint base) => unpack_w(5, inp, out, n, base);
fn void unpack_6(ulong* inp, int* out, uint n, uint base) => unpack_w(6, inp, out, n, base);
fn void unpack_7(ulong* inp, int* out, uint n, uint base) => unpack_w(7, inp, out, n, base);
fn void unpack_8(ulong* inp, int* out, uint n, uint base) => unpack_w(8, inp, out, n, base);
fn void unpack_9(ulong* inp, int* out, uint n, uint base) => unpack_w(9, inp, out, n, base);
fn void unpack_10(ulong* inp, int* out, uint n, uint base) => unpack_w(10, inp, out, n, base);
fn void unpack_11(ulong* inp, int* out, uint n, uint base) => unpack_w(11, inp, out, n, base);
fn void unpack_12(ulong* inp, int* out, uint n, uint base) => unpack_w(12, inp, out, n, base);
fn void unpack_13(ulong* inp, int* out, uint n, uint base) => unpack_w(13, inp, out, n, base);
fn void unpack_14(ulong* inp, int* out, uint n, uint base) => unpack_w(14, inp, out, n, base);
fn void unpack_15(ulong* inp, int* out, uint n, uint base) => unpack_w(15, inp, out, n, base);
fn void unpack_16(ulong* inp, int* out, uint n, uint base) => unpack_w(16, inp, out, n, base);
fn void unpack_17(ulong* inp, int* out, uint n, uint base) => unpack_w(17, inp, out, n, base);
fn void unpack_18(ulong* inp, int* out, uint n, uint base) => unpack_w(18, inp, out, n, base);
fn void unpack_19(ulong* inp, int* out, uint n, uint base) => unpack_w(19, inp, out, n, base);
fn void unpack_20(ulong* inp, int* out, uint n, uint base) => unpack_w(20, inp, out, n, base);
fn void unpack_21(ulong* inp, int* out, uint n, uint base) => unpack_w(21, inp, out, n, base);
fn void unpack_22(ulong* inp, int* out, uint n, uint base) => unpack_w(22, inp, out, n, base);
fn void unpack_23(ulong* inp, int* out, uint n, uint base) => unpack_w(23, inp, out, n, base);
fn void unpack_24(ulong* inp, int* out, uint n, uint base) => unpack_w(24, inp, out, n, base);
fn void unpack_25(ulong* inp, int* out, uint n, uint base) => unpack_w(25, inp, out, n, base);
fn void unpack_26(ulong* inp, int* out, uint n, uint base) => unpack_w(26, inp, out, n, base);
fn void unpack_27(ulong* inp, int* out, uint n, uint base) => unpack_w(27, inp, out, n, base);
fn void unpack_28(ulong* inp, int* out, uint n, uint base) => unpack_w(28, inp, out, n, base);
fn void unpack_29(ulong* inp, int* out, uint n, uint base) => unpack_w(29, inp, out, n, base);
fn void unpack_30(ulong* inp, int* out, uint n, uint base) => unpack_w(30, inp, out, n, base);
fn void unpack_31(ulong* inp, int* out, uint n, uint base) => unpack_w(31, inp, out, n, base);
fn void unpack_32(ulong* inp, int* out, uint n, uint base) => unpack_w(32, inp, out, n, base);

UnpackFn[33] unpack_fn = {
	null, &unpack_1, &unpack_2, &unpack_3, &unpack_4, &unpack_5, &unpack_6, &unpack_7, &unpack_8,
	&unpack_9, &unpack_10, &unpack_11, &unpack_12, &unpack_13, &unpack_14, &unpack_15, &unpack_16, &unpack_17,
	&unpack_18, &unpack_19, &unpack_20, &unpack_21, &unpack_22, &unpack_23, &unpack_24, &unpack_25, &unpack_26,
	&unpack_27, &unpack_28, &unpack_29, &unpack_30, &unpack_31, &unpack_32,
};

// Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute base ; écrit des groupes entiers de 64.
fn void unpack_bits_portable(ulong* inp, uint w, uint n, uint base, int* out) @inline
{
	if (w == 0)
	{
		for (uint i = 0; i < n; i++) out[i] = (int)base;
		return;
	}
	unpack_fn[w](inp, out, n, base);
}

// Les mêmes valeurs aux positions pos (rangs à partir du mot inp), dans l'ordre : out[i] est celle de pos[i].
fn void sel_bits(ulong* inp, uint w, uint base, int* pos, uint n, int* out) @inline
{
	if (w == 0)
	{
		for (uint i = 0; i < n; i++) out[i] = (int)base;
		return;
	}
	ulong mask = (1UL << w) - 1;
	for (uint i = 0; i < n; i++)
	{
		ulong bit = (ulong)pos[i] * w;
		ulong idx = bit >> 6;
		uint sh = (uint)(bit & 63);
		ulong v = (inp[idx] >> sh) | ((inp[idx + 1] << 1) << (63 - sh));
		out[i] = (int)((uint)(v & mask) + base);
	}
}

// ------------------------------------------------------------------------------------------------ encodages
// Dictionnaire : chaque code devient sa valeur.
fn void dict_map(int* dict, int* out, uint n) @inline
{
	for (uint i = 0; i < n; i++) out[i] = dict[(uint)out[i]];
}

// Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon.
fn void fill_runs(uint* marks, int* val, uint* end, uint start, uint n, int* out) @inline
{
	uint stop = start + n;
	uint row = start;
	for (uint r = marks[start / STEP]; row < stop; r++)
	{
		uint e = end[r] < stop ? end[r] : stop;
		int v = val[r];
		for (; row < e; row++) out[row - start] = v;
	}
}

// Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de STEP si le bloc est en plages ou en
// deltas). Hors plages, écrit des groupes entiers de 64 (de 16 au niveau spécialisé).
fn void unpack(Col* c, long b, uint start, uint n, int* out)
{
	Entry* e = &c.dir[b];
	ulong* inp = c.block_words(b);
	uint w = e.width;
	switch (e.enc)
	{
		case ENC_FOR:
			unpack_bits(inp + (ulong)(start / 64) * w, w, n, (uint)e.min, out);
		case ENC_DICT:  // le dictionnaire, complété à un mot, puis les codes
			unpack_bits(inp + (e.par + 1) / 2 + (ulong)(start / 64) * w, w, n, 0, out);
			dict_map((int*)inp, out, n);
		case ENC_RLE:  // jalons, valeurs, fins
			uint* marks = (uint*)inp;
			fill_runs(marks, (int*)(marks + BLOCK / STEP), marks + BLOCK / STEP + e.par, start, n, out);
		default:  // deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts
			int* first = (int*)inp;
			uint dmin = (uint)first[BLOCK / STEP];
			inp += (BLOCK / STEP + 2) / 2;
			for (uint o = 0; o < n; o += STEP)  // vecteur par vecteur : chacun repart de son jalon
			{
				uint m = n - o < STEP ? n - o : STEP;
				unpack_bits(inp + (ulong)((start + o) / 64) * w, w, m, dmin, out + o);
				prefix_sum(out + o, m, first[(start + o) / STEP]);
			}
	}
}

// Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : out[i] est celle de pos[i].
// Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp.
fn void unpack_sel(Col* c, long b, int* pos, uint n, int* out, int* tmp)
{
	Entry* e = &c.dir[b];
	ulong* inp = c.block_words(b);
	if (e.enc == ENC_FOR)
	{
		sel_bits(inp, e.width, (uint)e.min, pos, n, out);
	}
	else if (e.enc == ENC_DICT)
	{
		sel_bits(inp + (e.par + 1) / 2, e.width, 0, pos, n, out);
		dict_map((int*)inp, out, n);
	}
	else
	{
		uint cur = uint::max;
		for (uint i = 0; i < n; i++)
		{
			uint p = (uint)pos[i];
			uint v = p / STEP;
			if (v != cur)
			{
				cur = v;
				unpack(c, b, v * STEP, e.count - v * STEP < STEP ? e.count - v * STEP : STEP, tmp);
			}
			out[i] = tmp[p % STEP];
		}
	}
}

// ------------------------------------------------------------------------------------------------ hachage
macro ulong load64(p) => mem::load((ulong*)p, 1);

fn ulong hash64(ulong k) @inline
{
	k *= K1;
	return k ^ (k >> 32);
}

// Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
fn ulong hash_bytes(char* p, uint n) @inline
{
	ulong h1 = K1 ^ n;
	ulong h2 = K2;
	while (n >= 16)
	{
		h1 = (h1.rotl(5) ^ load64(p)) * K1;
		h2 = (h2.rotl(5) ^ load64(p + 8)) * K2;
		p += 16;
		n -= 16;
	}
	if (n >= 8)
	{
		h1 = (h1.rotl(5) ^ load64(p)) * K1;
		p += 8;
		n -= 8;
	}
	if (n) h2 = (h2.rotl(5) ^ (load64(p) & ((1UL << (8 * n)) - 1))) * K2;
	ulong h = (h1 ^ h2.rotl(32)) * K1;
	h ^= h >> 32;
	return h ? h : 1;  // 0 marque une case vide
}

fn uint part_of(ulong h) @inline => (uint)(h >> (64 - PBITS));

// ------------------------------------------------------------------------------------------------ table de hachage
// Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case ; doublement
// quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide.
struct Cell
{
	long key, val;
}

struct Map
{
	Cell* cells;
	ulong mask, count;
	Arena* arena;
}

fn void Map.init(&self, Arena* a, ulong cap)
{
	self.arena = a;
	self.mask = cap - 1;
	self.count = 0;
	self.cells = a.alloc(cap * Cell::size);
	libc::memset(self.cells, 0xFF, cap * Cell::size);
}

fn ulong pow2_for(ulong n)  // capacité pour n clés : au moins le double, 16 au moins
{
	ulong cap = 16;
	while (cap < 2 * n) cap *= 2;
	return cap;
}

// Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés.
fn ulong pow2_start(ulong n) => pow2_for(n / 8);

fn Cell* Map.find_h(&self, long key, ulong h) @inline  // h : hash64 de la clé
{
	for (ulong i = h & self.mask;; i = (i + 1) & self.mask)
	{
		Cell* c = &self.cells[i];
		if (c.key == key) return c;
		if (c.key == -1) return null;
	}
}

fn Cell* Map.find(&self, long key) @inline => self.find_h(key, hash64((ulong)key));

fn void Map.grow(&self)
{
	Map old = *self;
	self.init(old.arena, 2 * (old.mask + 1));
	for (ulong j = 0; j <= old.mask; j++)
	{
		if (old.cells[j].key != -1)
		{
			ulong i = hash64((ulong)old.cells[j].key) & self.mask;
			while (self.cells[i].key != -1) i = (i + 1) & self.mask;
			self.cells[i] = old.cells[j];
		}
	}
	self.count = old.count;
}

// Rend la case de la clé, créée avec la valeur 0 si elle manquait (fresh le dit).
fn Cell* Map.upsert(&self, long key, bool* fresh) @inline
{
	if ((self.count + 1) * 2 > self.mask + 1) self.grow();
	for (ulong i = hash64((ulong)key) & self.mask;; i = (i + 1) & self.mask)
	{
		Cell* c = &self.cells[i];
		if (c.key == key)
		{
			*fresh = false;
			return c;
		}
		if (c.key == -1)
		{
			c.key = key;
			c.val = 0;
			self.count++;
			*fresh = true;
			return c;
		}
	}
}

fn Cell* Map.put(&self, long key) @inline
{
	bool fresh;
	return self.upsert(key, &fresh);
}

// Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
// 64 bits. Un refus est sûr ; une acceptation se confirme dans la table.
struct Bloom
{
	ulong* bits;
	ulong mask;
}

fn void Bloom.init(&self, Arena* a, ulong nkeys)
{
	ulong words = 64;
	while (words * 4 < nkeys) words *= 2;
	self.bits = a.alloc(words * 8);
	libc::memset(self.bits, 0, words * 8);
	self.mask = words - 1;
}

fn ulong bloom_bits(ulong h) @inline => 1UL << (h & 63) | 1UL << ((h >> 6) & 63);

fn void Bloom.add(&self, ulong h) @inline
{
	self.bits[(h >> 12) & self.mask] |= bloom_bits(h);
}

fn bool Bloom.test(&self, ulong h) @inline
{
	ulong m = bloom_bits(h);
	return (self.bits[(h >> 12) & self.mask] & m) == m;
}

// Même table pour des clés faites d'un entier et d'une chaîne : la case garde le hachage, l'entier, la position et
// la longueur de la chaîne, et un compte. Hachage nul : case vide.
struct SCell
{
	ulong hash;
	long ikey;
	ulong ref;
	uint len, count;
}

struct SMap
{
	SCell* cells;
	ulong mask, n;
	Arena* arena;
	char* bytes;
}

fn void SMap.init(&self, Arena* a, ulong cap, char* bytes)
{
	self.arena = a;
	self.mask = cap - 1;
	self.n = 0;
	self.bytes = bytes;
	self.cells = a.alloc(cap * SCell::size);
	libc::memset(self.cells, 0, cap * SCell::size);
}

fn void SMap.grow(&self)
{
	SMap old = *self;
	self.init(old.arena, 2 * (old.mask + 1), old.bytes);
	for (ulong j = 0; j <= old.mask; j++)
	{
		if (old.cells[j].hash)
		{
			ulong i = old.cells[j].hash & self.mask;
			while (self.cells[i].hash) i = (i + 1) & self.mask;
			self.cells[i] = old.cells[j];
		}
	}
	self.n = old.n;
}

fn void SMap.add(&self, ulong hash, long ikey, ulong ref, uint len) @inline
{
	if ((self.n + 1) * 2 > self.mask + 1) self.grow();
	for (ulong i = hash & self.mask;; i = (i + 1) & self.mask)
	{
		SCell* c = &self.cells[i];
		if (c.hash == hash && c.ikey == ikey && c.len == len && !libc::memcmp(self.bytes + c.ref, self.bytes + ref, len))
		{
			c.count++;
			return;
		}
		if (!c.hash)
		{
			*c = { hash, ikey, ref, len, 1 };
			self.n++;
			return;
		}
	}
}

// ------------------------------------------------------------------------------------------------ partitions
// En-tête d'un morceau de tampon de partition : 64 octets, suivis de CHUNK octets de tuples.
struct PChunk
{
	PChunk* next;
	uint used, pad;
	char[48] fill;
}

// Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène. Les deux
// niveaux ont les mêmes : le langage n'a pas d'écriture non temporelle.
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

fn ulong parts_count(Parts* p, uint k)
{
	ulong n = 0;
	for (int t = 0; t < nt; t++)
	{
		for (PChunk* c = p[t].head[k]; c; c = c.next) n += c.used / p[t].tsize;
	}
	return n;
}

// Parcours des tuples (de type $Type) de la partition k dans les tampons de tous les fils : le corps reçoit le tuple
// et la fin de son morceau, que le niveau spécialisé lit pour précharger les tuples à venir.
macro @parts_each($Type, Parts* p, uint k; @body(t, e))
{
	for (int th = 0; th < nt; th++)
	{
		for (PChunk* ch = p[th].head[k]; ch; ch = ch.next)
		{
			$Type* cur = ($Type*)(ch + 1);
			$Type* end = ($Type*)((char*)(ch + 1) + ch.used);
			for (; cur < end; cur++) @body(cur, end);
		}
	}
}

// ------------------------------------------------------------------------------------------------ état des fils
struct Scratch
{
	int[VEC + 16] a, b, c, d, e, f, g, sel, sel2, sel3, pos, tmp;
	long[VEC + 16] x, y;
	ulong[VEC + 16] h;
	int[BLOCK + 64] len, rows;
}

struct Agg1  // un groupe de T1
{
	long qty, base, disc_price, charge, disc, count;
	long[2] pad;
}

int nt;
Arena[MAXT] arena;
Scratch*[MAXT] scratch;
Parts[MAXT] parts;
Parts[MAXT] parts2;

// Liste d'entiers de 64 bits dans une arène.
struct List
{
	long* v;
	ulong n, cap;
	Arena* a;
}

fn void List.init(&self, Arena* a)
{
	self.v = null;
	self.n = 0;
	self.cap = 0;
	self.a = a;
}

fn void List.push(&self, long x) @inline
{
	if (self.n == self.cap)
	{
		ulong cap = self.cap ? 2 * self.cap : 1024;
		long* v = self.a.alloc(cap * 8);
		if (self.n) libc::memcpy(v, self.v, self.n * 8);
		self.v = v;
		self.cap = cap;
	}
	self.v[self.n++] = x;
}

// ------------------------------------------------------------------------------------------------ résultat
char* res;
usz res_len, res_cap;

fn void out_bytes(void* p, usz n)
{
	if (res_len + n > res_cap)
	{
		res_cap = 2 * (res_len + n) + 4096;
		res = libc::realloc(res, res_cap);
	}
	libc::memcpy(res + res_len, p, n);
	res_len += n;
}

fn void out_str(String s) => out_bytes(s.ptr, s.len);

fn void out_int(long v)
{
	char[32] buf;
	CInt n = libc::snprintf(&buf, buf.len, "%lld", v);
	out_bytes(&buf, (usz)n);
}

fn ulong fnv1a(char* p, usz n)
{
	ulong h = 0xCBF29CE484222325;
	for (usz i = 0; i < n; i++)
	{
		h ^= p[i];
		h *= 0x100000001B3;
	}
	return h;
}

// ------------------------------------------------------------------------------------------------ dates
fn int days_from_civil(int y, int m, int d)  // jours depuis le 1er janvier 1970
{
	if (m <= 2) y--;
	int era = (y >= 0 ? y : y - 399) / 400;
	int yoe = y - era * 400;
	int doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1;
	int doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
	return era * 146097 + doe - 719468;
}

int[200] year_start;  // premier jour de chaque année à partir de 1970

fn int year_of(int days) @inline
{
	int y = days / 366;
	while (year_start[y + 1] <= days) y++;
	return 1970 + y;
}

// ------------------------------------------------------------------------------------------------ sous-chaînes
// Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
// d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
// l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans
// une ligne, et une ligne compte une fois.
const ulong ONES = 0x0101010101010101;
const ulong HIGHS = 0x8080808080808080;

fn ulong zero_bytes(ulong x) @inline => ~(((x & ~HIGHS) + ~HIGHS) | x) & HIGHS;  // bit de poids fort de chaque octet nul

fn uint search_block(char* buf, ulong nbytes, int* len, char* needle, uint m, int* rows)
{
	uint r = 0;
	uint k = 0;
	ulong row_end = nbytes ? (ulong)len[0] : 0;
	ulong first = ONES * needle[0];
	ulong last = ONES * needle[m - 1];
	ulong stop = nbytes >= m ? nbytes - m + 1 : 0;  // positions de départ possibles : [0, stop)
	for (ulong i = 0; i < stop;)
	{
		ulong cand = 0;
		ulong step = 8;
		uint shift = 3;  // un bit candidat par octet du mot : rang du bit / 8
		$if SEARCH_STEP > 0:
			// plusieurs positions d'un coup, un bit candidat par position ; la boucle ne s'arrête qu'à une candidate
			while (i + SEARCH_STEP + m - 1 <= nbytes)
			{
				cand = search_candidates(buf + i, m, needle[0], needle[m - 1]);
				if (cand) break;
				i += SEARCH_STEP;
			}
		$endif
		if (cand)
		{
			step = SEARCH_STEP;
			shift = 0;
		}
		else
		{
			while (i + 8 <= stop)  // boucle serrée sur les mots sans candidate
			{
				cand = zero_bytes((load64(buf + i) ^ first) | (load64(buf + i + m - 1) ^ last));
				if (cand) break;
				i += 8;
			}
			if (!cand)  // fin du bloc : moins de 8 positions, octet par octet
			{
				for (ulong j = i; j < stop; j++)
				{
					if (buf[j] == needle[0] && buf[j + m - 1] == needle[m - 1]) cand |= 0x80UL << (8 * (j - i));
				}
			}
		}
		ulong next = i + step;
		for (; cand; cand &= cand - 1)
		{
			ulong at = i + ((ulong)cand.ctz() >> shift);
			if (libc::memcmp(buf + at + 1, needle + 1, (usz)(m - 2))) continue;
			while (row_end <= at) row_end += (ulong)len[++r];
			if (at + m <= row_end)  // la suite de la ligne est sautée
			{
				rows[k++] = (int)r;
				next = row_end;
				break;
			}
		}
		i = next;
	}
	return k;
}

// Longueurs d'un bloc de chaînes (dans len) ; rend le nombre de ses octets.
fn ulong block_lengths(Col* c, long b, int* len)
{
	uint n = c.dir[b].count;
	unpack(c, b, 0, n, len);
	ulong total = 0;
	for (uint i = 0; i < n; i++) total += (ulong)len[i];
	return total;
}

// ------------------------------------------------------------------------------------------------ dix premiers
struct Top
{
	uint count, len;
	long ikey;
	ulong ref;
}

struct Top10
{
	Top[10] t;
	int n;
}

char* top_bytes;

fn bool top_before(Top* a, Top* b)  // ordre : compte décroissant, entier croissant, chaîne croissante
{
	if (a.count != b.count) return a.count > b.count;
	if (a.ikey != b.ikey) return a.ikey < b.ikey;
	uint n = a.len < b.len ? a.len : b.len;
	CInt c = libc::memcmp(top_bytes + a.ref, top_bytes + b.ref, n);
	return c ? c < 0 : a.len < b.len;
}

fn void Top10.add(&self, Top x)
{
	if (self.n == 10 && !top_before(&x, &self.t[9])) return;
	int i = self.n < 10 ? self.n++ : 9;
	for (; i > 0 && top_before(&x, &self.t[i - 1]); i--) self.t[i] = self.t[i - 1];
	self.t[i] = x;
}

// ================================================================================================ T1 (TPC-H Q1)
struct T1State
{
	Col ship, rf, ls, qty, ext, disc, tax;
	Counter ctr;
	int cut;
	Agg1[6][MAXT] agg;
}

T1State t1;

fn void t1_task(int tid)
{
	Scratch* s = scratch[tid];
	Agg1[6] agg;
	for (long b; (b = t1.ctr.take()) >= 0;)
	{
		Entry* e = &t1.ship.dir[b];
		if (e.min > t1.cut) continue;        // bloc exclu par sa carte de zones
		bool all = e.max <= t1.cut;          // bloc retenu en entier : le filtre n'est pas évalué
		for (uint st = 0; st < e.count; st += VEC)
		{
			uint n = e.count - st < VEC ? e.count - st : VEC;
			unpack(&t1.rf, b, st, n, &s.a);
			unpack(&t1.ls, b, st, n, &s.b);
			unpack(&t1.qty, b, st, n, &s.c);
			unpack(&t1.ext, b, st, n, &s.d);
			unpack(&t1.disc, b, st, n, &s.e);
			unpack(&t1.tax, b, st, n, &s.f);
			for (uint i = 0; i < n; i++) s.x[i] = (long)s.d[i] * (long)(100 - s.e[i]);
			for (uint i = 0; i < n; i++) s.y[i] = s.x[i] * (long)(100 + s.f[i]);
			for (uint i = 0; i < n; i++) s.g[i] = s.a[i] * 2 + s.b[i];
			int* ship = null;
			if (!all)
			{
				unpack(&t1.ship, b, st, n, &s.pos);
				ship = &s.pos;
			}
			t1_aggregate(&agg, &s.g, &s.c, &s.d, &s.e, &s.x, &s.y, ship, t1.cut, n, &s.sel);
		}
	}
	t1.agg[tid] = agg;
}

fn void t1_open()
{
	t1.ship = col_open("lineitem", "l_shipdate");
	t1.rf = col_open("lineitem", "l_returnflag");
	t1.ls = col_open("lineitem", "l_linestatus");
	t1.qty = col_open("lineitem", "l_quantity");
	t1.ext = col_open("lineitem", "l_extendedprice");
	t1.disc = col_open("lineitem", "l_discount");
	t1.tax = col_open("lineitem", "l_tax");
	t1.cut = days_from_civil(1998, 9, 2);
}

fn void t1_run()
{
	t1.ctr.set(t1.ship.nblocks);
	run(&t1_task);
	for (int g = 0; g < 6; g++)
	{
		Agg1 a;
		for (int t = 0; t < nt; t++)
		{
			Agg1* x = &t1.agg[t][g];
			a.qty += x.qty;
			a.base += x.base;
			a.disc_price += x.disc_price;
			a.charge += x.charge;
			a.disc += x.disc;
			a.count += x.count;
		}
		if (!a.count) continue;
		uint n1, n2;
		char* rf = t1.rf.dict_entry((uint)g / 2, &n1);
		char* ls = t1.ls.dict_entry((uint)g % 2, &n2);
		out_bytes(rf, n1);
		out_str("|");
		out_bytes(ls, n2);
		long[6] vals = { a.qty, a.base, a.disc_price, a.charge, a.disc, a.count };
		for (int j = 0; j < 6; j++)
		{
			out_str("|");
			out_int(vals[j]);
		}
		out_str("\n");
	}
}

// ================================================================================================ T6 (TPC-H Q6)
struct T6State
{
	Col ship, disc, qty, ext;
	Counter ctr;
	int lo, hi;
	long[8][MAXT] sum;
}

T6State t6;

fn void t6_task(int tid)
{
	Scratch* s = scratch[tid];
	long sum = 0;
	for (long b; (b = t6.ctr.take()) >= 0;)
	{
		Entry* e = &t6.ship.dir[b];
		if (e.max < t6.lo || e.min >= t6.hi) continue;
		for (uint st = 0; st < e.count; st += VEC)
		{
			uint n = e.count - st < VEC ? e.count - st : VEC;
			unpack(&t6.ship, b, st, n, &s.a);
			uint k = sel_between(&s.a, n, t6.lo, t6.hi - 1, st, &s.pos);
			if (!k) continue;
			unpack_sel(&t6.disc, b, &s.pos, k, &s.b, &s.tmp);
			uint k2 = keep_between(&s.b, &s.pos, &s.b, k, 5, 7, &s.sel, &s.c);
			if (!k2) continue;
			unpack_sel(&t6.qty, b, &s.sel, k2, &s.d, &s.tmp);
			uint k3 = keep_between(&s.d, &s.sel, &s.c, k2, int::min, 2399, &s.sel2, &s.e);
			if (!k3) continue;
			unpack_sel(&t6.ext, b, &s.sel2, k3, &s.f, &s.tmp);
			for (uint i = 0; i < k3; i++) sum += (long)s.f[i] * s.e[i];
		}
	}
	t6.sum[tid][0] = sum;
}

fn void t6_open()
{
	t6.ship = col_open("lineitem", "l_shipdate");
	t6.disc = col_open("lineitem", "l_discount");
	t6.qty = col_open("lineitem", "l_quantity");
	t6.ext = col_open("lineitem", "l_extendedprice");
	t6.lo = days_from_civil(1994, 1, 1);
	t6.hi = days_from_civil(1995, 1, 1);
}

fn void t6_run()
{
	t6.ctr.set(t6.ship.nblocks);
	run(&t6_task);
	long sum = 0;
	for (int t = 0; t < nt; t++) sum += t6.sum[t][0];
	out_int(sum);
	out_str("\n");
}

// ================================================================================================ T9 (TPC-H Q9)
// 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
// 2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
// 4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
// 5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
//    commandes ; agrégat par nation et année.
struct T9Tuple
{
	int okey, nation;
	long amount;
}

struct T9Order
{
	int okey, date;
}

struct T9State
{
	Col p_partkey, p_name, ps_partkey, ps_suppkey, ps_cost, s_suppkey, s_nationkey, n_nationkey, n_name, l_partkey;
	Col l_suppkey, l_orderkey, l_qty, l_ext, l_disc, o_orderkey, o_orderdate;
	Counter ctr;
	List[MAXT] l1, l2;  // listes des fils
	Map part, ps, supp;
	Map[MAXT] agg;
	Bloom fpart;
}

T9State t9;

fn void t9_part_task(int tid)
{
	Scratch* s = scratch[tid];
	t9.l1[tid].init(&arena[tid]);
	for (long b; (b = t9.ctr.take()) >= 0;)
	{
		ulong nbytes = block_lengths(&t9.p_name, b, &s.len);
		uint k = search_block(t9.p_name.aux + t9.p_name.dir[b].aux_off, nbytes, &s.len, "green", 5, &s.rows);
		for (uint i = 0; i < k; i += VEC)
		{
			uint n = k - i < VEC ? k - i : VEC;
			unpack_sel(&t9.p_partkey, b, &s.rows[i], n, &s.a, &s.tmp);
			for (uint j = 0; j < n; j++) t9.l1[tid].push(s.a[j]);
		}
	}
}

// Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans la table, derrière son filtre.
fn uint semi(Bloom* f, Map* m, int* key, uint n, uint st, int* pos, int* out) @inline
{
	uint k = 0;
	for (uint i = 0; i < n; i++)
	{
		ulong h = hash64((ulong)(long)key[i]);
		if (f.test(h) && m.find_h(key[i], h))
		{
			pos[k] = (int)(st + i);
			out[k++] = key[i];
		}
	}
	return k;
}

fn void t9_ps_task(int tid)
{
	Scratch* s = scratch[tid];
	t9.l1[tid].init(&arena[tid]);
	t9.l2[tid].init(&arena[tid]);
	for (long b; (b = t9.ctr.take()) >= 0;)
	{
		uint count = t9.ps_partkey.dir[b].count;
		for (uint st = 0; st < count; st += VEC)
		{
			uint n = count - st < VEC ? count - st : VEC;
			unpack(&t9.ps_partkey, b, st, n, &s.a);
			uint k = semi(&t9.fpart, &t9.part, &s.a, n, st, &s.pos, &s.b);
			if (!k) continue;
			unpack_sel(&t9.ps_suppkey, b, &s.pos, k, &s.c, &s.tmp);
			unpack_sel(&t9.ps_cost, b, &s.pos, k, &s.d, &s.tmp);
			for (uint i = 0; i < k; i++)
			{
				t9.l1[tid].push((long)s.b[i] << 32 | s.c[i]);
				t9.l2[tid].push(s.d[i]);
			}
		}
	}
}

fn void t9_line_task(int tid)
{
	Scratch* s = scratch[tid];
	Parts* p = &parts[tid];
	p.init(&arena[tid], T9Tuple::size);
	for (long b; (b = t9.ctr.take()) >= 0;)
	{
		uint count = t9.l_partkey.dir[b].count;
		for (uint st = 0; st < count; st += VEC)
		{
			uint n = count - st < VEC ? count - st : VEC;
			unpack(&t9.l_partkey, b, st, n, &s.a);
			uint k = semi(&t9.fpart, &t9.part, &s.a, n, st, &s.pos, &s.b);
			if (!k) continue;
			unpack_sel(&t9.l_suppkey, b, &s.pos, k, &s.c, &s.tmp);
			unpack_sel(&t9.l_orderkey, b, &s.pos, k, &s.d, &s.tmp);
			unpack_sel(&t9.l_qty, b, &s.pos, k, &s.e, &s.tmp);
			unpack_sel(&t9.l_ext, b, &s.pos, k, &s.f, &s.tmp);
			unpack_sel(&t9.l_disc, b, &s.pos, k, &s.g, &s.tmp);
			$if SPECIAL:
				for (uint i = 0; i < k; i++)  // les cases des deux tables sont préchargées pour tout le vecteur
				{
					prefetch(&t9.ps.cells[hash64((ulong)((long)s.b[i] << 32 | s.c[i])) & t9.ps.mask]);
					prefetch(&t9.supp.cells[hash64((ulong)(long)s.c[i]) & t9.supp.mask]);
				}
			$endif
			for (uint i = 0; i < k; i++)
			{
				long cost = t9.ps.find((long)s.b[i] << 32 | s.c[i]).val;
				long nation = t9.supp.find(s.c[i]).val;
				T9Tuple* t = p.push(part_of(hash64((ulong)(long)s.d[i])));
				t.okey = s.d[i];
				t.nation = (int)nation;
				t.amount = (long)s.f[i] * (long)(100 - s.g[i]) - cost * (long)s.e[i];
			}
		}
	}
	p.close();
}

fn void t9_orders_task(int tid)
{
	Scratch* s = scratch[tid];
	Parts* p = &parts2[tid];
	p.init(&arena[tid], T9Order::size);
	for (long b; (b = t9.ctr.take()) >= 0;)
	{
		uint count = t9.o_orderkey.dir[b].count;
		for (uint st = 0; st < count; st += VEC)
		{
			uint n = count - st < VEC ? count - st : VEC;
			unpack(&t9.o_orderkey, b, st, n, &s.a);
			unpack(&t9.o_orderdate, b, st, n, &s.b);
			for (uint i = 0; i < n; i++) s.h[i] = hash64((ulong)(long)s.a[i]);
			for (uint i = 0; i < n; i++)
			{
				T9Order* t = p.push(part_of(s.h[i]));
				t.okey = s.a[i];
				t.date = s.b[i];
			}
		}
	}
	p.close();
}

fn void t9_join_task(int tid)
{
	Map* agg = &t9.agg[tid];
	agg.init(&arena[tid], 1024);
	for (long k; (k = t9.ctr.take()) >= 0;)
	{
		ulong n = parts_count(&parts, (uint)k);
		if (!n) continue;
		T9Tuple* tu = arena[tid].alloc(n * T9Tuple::size);
		int* next = arena[tid].alloc(n * int::size);
		Map m;  // commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande
		m.init(&arena[tid], pow2_for(n));
		ulong i = 0;
		@parts_each(T9Tuple, &parts, (uint)k; T9Tuple* t, T9Tuple* e)
		{
			bool fresh;
			Cell* c = m.upsert(t.okey, &fresh);
			tu[i] = *t;
			next[i] = fresh ? -1 : (int)c.val;
			c.val = (long)i++;
		};
		@parts_each(T9Order, &parts2, (uint)k; T9Order* o, T9Order* e)
		{
			$if SPECIAL:
				if (o + AHEAD < e) prefetch(&m.cells[hash64((ulong)(long)o[AHEAD].okey) & m.mask]);
			$endif
			Cell* c = m.find(o.okey);
			if (c)
			{
				long year = year_of(o.date);
				for (int j = (int)c.val; j >= 0; j = next[j])
				{
					agg.put((long)tu[j].nation << 16 | year).val += tu[j].amount;
				}
			}
		};
	}
}

fn void t9_open()
{
	t9.p_partkey = col_open("part", "p_partkey");
	t9.p_name = col_open("part", "p_name");
	t9.ps_partkey = col_open("partsupp", "ps_partkey");
	t9.ps_suppkey = col_open("partsupp", "ps_suppkey");
	t9.ps_cost = col_open("partsupp", "ps_supplycost");
	t9.s_suppkey = col_open("supplier", "s_suppkey");
	t9.s_nationkey = col_open("supplier", "s_nationkey");
	t9.n_nationkey = col_open("nation", "n_nationkey");
	t9.n_name = col_open("nation", "n_name");
	t9.l_partkey = col_open("lineitem", "l_partkey");
	t9.l_suppkey = col_open("lineitem", "l_suppkey");
	t9.l_orderkey = col_open("lineitem", "l_orderkey");
	t9.l_qty = col_open("lineitem", "l_quantity");
	t9.l_ext = col_open("lineitem", "l_extendedprice");
	t9.l_disc = col_open("lineitem", "l_discount");
	t9.o_orderkey = col_open("orders", "o_orderkey");
	t9.o_orderdate = col_open("orders", "o_orderdate");
}

struct T9Row
{
	char* name;
	uint len;
	long year, sum;
}

fn bool t9_before(T9Row* a, T9Row* b)  // nom de la nation, puis année décroissante
{
	uint n = a.len < b.len ? a.len : b.len;
	CInt c = libc::memcmp(a.name, b.name, n);
	if (c) return c < 0;
	if (a.len != b.len) return a.len < b.len;
	return a.year > b.year;
}

fn void t9_run()
{
	Arena* a0 = &arena[0];
	Scratch* s = scratch[0];
	t9.ctr.set(t9.p_name.nblocks);
	run(&t9_part_task);
	ulong n = 0;
	for (int t = 0; t < nt; t++) n += t9.l1[t].n;
	t9.part.init(a0, pow2_for(n));
	t9.fpart.init(a0, n);
	for (int t = 0; t < nt; t++)
	{
		for (ulong i = 0; i < t9.l1[t].n; i++)
		{
			t9.part.put(t9.l1[t].v[i]);
			t9.fpart.add(hash64((ulong)t9.l1[t].v[i]));
		}
	}
	t9.ctr.set(t9.ps_partkey.nblocks);
	run(&t9_ps_task);
	n = 0;
	for (int t = 0; t < nt; t++) n += t9.l1[t].n;
	t9.ps.init(a0, pow2_for(n));
	for (int t = 0; t < nt; t++)
	{
		for (ulong i = 0; i < t9.l1[t].n; i++) t9.ps.put(t9.l1[t].v[i]).val = t9.l2[t].v[i];
	}
	t9.supp.init(a0, pow2_for(t9.s_suppkey.nrows));
	for (long b = 0; b < (long)t9.s_suppkey.nblocks; b++)
	{
		uint count = t9.s_suppkey.dir[b].count;
		for (uint st = 0; st < count; st += VEC)
		{
			uint m = count - st < VEC ? count - st : VEC;
			unpack(&t9.s_suppkey, b, st, m, &s.a);
			unpack(&t9.s_nationkey, b, st, m, &s.b);
			for (uint i = 0; i < m; i++) t9.supp.put(s.a[i]).val = s.b[i];
		}
	}
	t9.ctr.set(t9.l_partkey.nblocks);
	run(&t9_line_task);
	t9.ctr.set(t9.o_orderkey.nblocks);
	run(&t9_orders_task);
	t9.ctr.set(NPART);
	run(&t9_join_task);
	// fusion ; nation -> nom ; tri par nom puis année décroissante
	Map total;
	total.init(a0, 1024);
	for (int t = 0; t < nt; t++)
	{
		for (ulong j = 0; j <= t9.agg[t].mask; j++)
		{
			if (t9.agg[t].cells[j].key != -1) total.put(t9.agg[t].cells[j].key).val += t9.agg[t].cells[j].val;
		}
	}
	Map nat;
	nat.init(a0, 64);
	unpack(&t9.n_nationkey, 0, 0, (uint)t9.n_nationkey.nrows, &s.a);
	unpack(&t9.n_name, 0, 0, (uint)t9.n_name.nrows, &s.b);
	for (uint i = 0; i < t9.n_nationkey.nrows; i++) nat.put(s.a[i]).val = s.b[i];
	T9Row* rows = a0.alloc((total.count + 1) * T9Row::size);
	ulong nr = 0;
	for (ulong j = 0; j <= total.mask; j++)
	{
		if (total.cells[j].key != -1)
		{
			T9Row row;
			row.name = t9.n_name.dict_entry((uint)nat.find(total.cells[j].key >> 16).val, &row.len);
			row.year = total.cells[j].key & 0xFFFF;
			row.sum = total.cells[j].val;
			ulong i = nr++;  // tri par insertion : quelques centaines de lignes
			for (; i > 0 && t9_before(&row, &rows[i - 1]); i--) rows[i] = rows[i - 1];
			rows[i] = row;
		}
	}
	for (ulong i = 0; i < nr; i++)
	{
		out_bytes(rows[i].name, rows[i].len);
		out_str("|");
		out_int(rows[i].year);
		out_str("|");
		out_int(rows[i].sum);
		out_str("\n");
	}
}

// ================================================================================================ T18 (TPC-H Q18)
struct KeyQty
{
	int key, qty;
}

struct T18Row
{
	long okey, cust, date, price, sum;
	char* name;
	uint len;
}

struct T18State
{
	Col l_orderkey, l_qty, o_orderkey, o_custkey, o_orderdate, o_totalprice, c_custkey, c_name;
	Counter ctr;
	List[MAXT] l1, l2, l3, l4;
	Map big, cust;
	Map[MAXT] sums;
	Bloom fbig, fcust;
}

T18State t18;

fn void t18_scatter_task(int tid)  // lineitem réparti par commande
{
	Scratch* s = scratch[tid];
	Parts* p = &parts[tid];
	p.init(&arena[tid], KeyQty::size);
	for (long b; (b = t18.ctr.take()) >= 0;)
	{
		uint count = t18.l_orderkey.dir[b].count;
		for (uint st = 0; st < count; st += VEC)
		{
			uint n = count - st < VEC ? count - st : VEC;
			unpack(&t18.l_orderkey, b, st, n, &s.a);
			unpack(&t18.l_qty, b, st, n, &s.b);
			for (uint i = 0; i < n; i++) s.h[i] = hash64((ulong)(long)s.a[i]);
			for (uint i = 0; i < n; i++)
			{
				KeyQty* t = p.push(part_of(s.h[i]));
				t.key = s.a[i];
				t.qty = s.b[i];
			}
		}
	}
	p.close();
}

fn void t18_agg_task(int tid)  // une partition : somme par commande ; garde celles de plus de 300 unités
{
	t18.l1[tid].init(&arena[tid]);
	for (long k; (k = t18.ctr.take()) >= 0;)
	{
		Map m;
		m.init(&arena[tid], pow2_start(parts_count(&parts, (uint)k)));
		@parts_each(KeyQty, &parts, (uint)k; KeyQty* t, KeyQty* e)
		{
			$if SPECIAL:
				if (t + AHEAD < e) prefetch(&m.cells[hash64((ulong)(long)t[AHEAD].key) & m.mask]);
			$endif
			m.put(t.key).val += t.qty;
		};
		for (ulong j = 0; j <= m.mask; j++)
		{
			if (m.cells[j].key != -1 && m.cells[j].val > 30000) t18.l1[tid].push(m.cells[j].key);
		}
	}
}

fn void t18_orders_task(int tid)  // commandes retenues : client, date, prix
{
	Scratch* s = scratch[tid];
	t18.l1[tid].init(&arena[tid]);
	t18.l2[tid].init(&arena[tid]);
	t18.l3[tid].init(&arena[tid]);
	t18.l4[tid].init(&arena[tid]);
	for (long b; (b = t18.ctr.take()) >= 0;)
	{
		uint count = t18.o_orderkey.dir[b].count;
		for (uint st = 0; st < count; st += VEC)
		{
			uint n = count - st < VEC ? count - st : VEC;
			unpack(&t18.o_orderkey, b, st, n, &s.a);
			uint k = semi(&t18.fbig, &t18.big, &s.a, n, st, &s.pos, &s.b);
			if (!k) continue;
			unpack_sel(&t18.o_custkey, b, &s.pos, k, &s.c, &s.tmp);
			unpack_sel(&t18.o_orderdate, b, &s.pos, k, &s.d, &s.tmp);
			unpack_sel(&t18.o_totalprice, b, &s.pos, k, &s.e, &s.tmp);
			for (uint i = 0; i < k; i++)
			{
				t18.l1[tid].push(s.b[i]);
				t18.l2[tid].push(s.c[i]);
				t18.l3[tid].push(s.d[i]);
				t18.l4[tid].push(s.e[i]);
			}
		}
	}
}

fn void t18_cust_task(int tid)  // clients de ces commandes : position et longueur de leur nom
{
	Scratch* s = scratch[tid];
	t18.l1[tid].init(&arena[tid]);
	t18.l2[tid].init(&arena[tid]);
	t18.l3[tid].init(&arena[tid]);
	for (long b; (b = t18.ctr.take()) >= 0;)
	{
		uint count = t18.c_custkey.dir[b].count;
		ulong pos = t18.c_name.dir[b].aux_off;
		for (uint st = 0; st < count; st += VEC)
		{
			uint n = count - st < VEC ? count - st : VEC;
			unpack(&t18.c_custkey, b, st, n, &s.a);
			unpack(&t18.c_name, b, st, n, &s.b);
			for (uint i = 0; i < n; i++)
			{
				ulong h = hash64((ulong)(long)s.a[i]);
				if (t18.fcust.test(h) && t18.cust.find_h(s.a[i], h))
				{
					t18.l1[tid].push(s.a[i]);
					t18.l2[tid].push((long)pos);
					t18.l3[tid].push(s.b[i]);
				}
				pos += (ulong)s.b[i];
			}
		}
	}
}

fn void t18_sum_task(int tid)  // lineitem des commandes retenues : somme des quantités
{
	Scratch* s = scratch[tid];
	Map* m = &t18.sums[tid];
	m.init(&arena[tid], 1024);
	for (long b; (b = t18.ctr.take()) >= 0;)
	{
		uint count = t18.l_orderkey.dir[b].count;
		for (uint st = 0; st < count; st += VEC)
		{
			uint n = count - st < VEC ? count - st : VEC;
			unpack(&t18.l_orderkey, b, st, n, &s.a);
			uint k = semi(&t18.fbig, &t18.big, &s.a, n, st, &s.pos, &s.b);
			if (!k) continue;
			unpack_sel(&t18.l_qty, b, &s.pos, k, &s.c, &s.tmp);
			for (uint i = 0; i < k; i++) m.put(s.b[i]).val += s.c[i];
		}
	}
}

fn void t18_open()
{
	t18.l_orderkey = col_open("lineitem", "l_orderkey");
	t18.l_qty = col_open("lineitem", "l_quantity");
	t18.o_orderkey = col_open("orders", "o_orderkey");
	t18.o_custkey = col_open("orders", "o_custkey");
	t18.o_orderdate = col_open("orders", "o_orderdate");
	t18.o_totalprice = col_open("orders", "o_totalprice");
	t18.c_custkey = col_open("customer", "c_custkey");
	t18.c_name = col_open("customer", "c_name");
}

fn bool t18_before(T18Row* a, T18Row* b)  // prix décroissant, date, commande
{
	if (a.price != b.price) return a.price > b.price;
	if (a.date != b.date) return a.date < b.date;
	return a.okey < b.okey;
}

fn void t18_run()
{
	Arena* a0 = &arena[0];
	// 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
	t18.ctr.set(t18.l_orderkey.nblocks);
	run(&t18_scatter_task);
	t18.ctr.set(NPART);
	run(&t18_agg_task);
	ulong n = 0;
	for (int t = 0; t < nt; t++) n += t18.l1[t].n;
	t18.big.init(a0, pow2_for(n));
	t18.fbig.init(a0, n);
	for (int t = 0; t < nt; t++)
	{
		for (ulong i = 0; i < t18.l1[t].n; i++)
		{
			t18.big.put(t18.l1[t].v[i]);
			t18.fbig.add(hash64((ulong)t18.l1[t].v[i]));
		}
	}
	// 4. leurs lignes dans orders
	t18.ctr.set(t18.o_orderkey.nblocks);
	run(&t18_orders_task);
	T18Row* rows = a0.alloc((n + 1) * T18Row::size);
	ulong nr = 0;
	t18.cust.init(a0, pow2_for(n));
	t18.fcust.init(a0, n);
	for (int t = 0; t < nt; t++)
	{
		for (ulong i = 0; i < t18.l1[t].n; i++)
		{
			rows[nr++] = { t18.l1[t].v[i], t18.l2[t].v[i], t18.l3[t].v[i], t18.l4[t].v[i], 0, null, 0 };
			t18.cust.put(t18.l2[t].v[i]);
			t18.fcust.add(hash64((ulong)t18.l2[t].v[i]));
		}
	}
	// 5. leurs clients ; 6. leurs lignes dans lineitem
	t18.ctr.set(t18.c_custkey.nblocks);
	run(&t18_cust_task);
	Map name;  // client -> rang dans les listes des fils
	name.init(a0, pow2_for(n));
	List pos, len;
	pos.init(a0);
	len.init(a0);
	for (int t = 0; t < nt; t++)
	{
		for (ulong i = 0; i < t18.l1[t].n; i++)
		{
			name.put(t18.l1[t].v[i]).val = (long)pos.n;
			pos.push(t18.l2[t].v[i]);
			len.push(t18.l3[t].v[i]);
		}
	}
	t18.ctr.set(t18.l_orderkey.nblocks);
	run(&t18_sum_task);
	for (ulong i = 0; i < nr; i++)
	{
		for (int t = 0; t < nt; t++)
		{
			Cell* c = t18.sums[t].find(rows[i].okey);
			if (c) rows[i].sum += c.val;
		}
		long j = name.find(rows[i].cust).val;
		rows[i].name = t18.c_name.aux + pos.v[j];
		rows[i].len = (uint)len.v[j];
	}
	for (ulong i = 1; i < nr; i++)  // tri par insertion : quelques centaines de lignes
	{
		T18Row row = rows[i];
		ulong j = i;
		for (; j > 0 && t18_before(&row, &rows[j - 1]); j--) rows[j] = rows[j - 1];
		rows[j] = row;
	}
	for (ulong i = 0; i < nr && i < 100; i++)
	{
		out_bytes(rows[i].name, rows[i].len);
		long[5] vals = { rows[i].cust, rows[i].okey, rows[i].date, rows[i].price, rows[i].sum };
		for (int j = 0; j < 5; j++)
		{
			out_str("|");
			out_int(vals[j]);
		}
		out_str("\n");
	}
}

// ================================================================================================ TS (tri de orders)
// Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
// bits hauts, date sur les 16 bits bas), puis clé de commande. Le tri est dans le module générique en fin de fichier.
const long TS_RANKS = 10000;  // rangs par ligne du résultat

struct TSTuple
{
	long key, okey;
}

fn bool TSTuple.less(&self, TSTuple* b) @inline => self.key < b.key || (self.key == b.key && self.okey < b.okey);

struct TSState
{
	Col price, date, okey;
	Counter ctr;
	long pmax, total, nblocks;
	uint shift;                    // partition : écart au prix maximal >> shift
	ulong[NPART] base;             // rang de départ de chaque partition
	long*[MAXT] sum, lkey, lokey;  // par fil et par bloc de rangs : somme, dernière ligne
}

TSState ts;

fn void ts_scatter_task(int tid)  // tuples répartis par plages de prix
{
	Scratch* s = scratch[tid];
	Parts* p = &parts[tid];
	p.init(&arena[tid], TSTuple::size);
	for (long b; (b = ts.ctr.take()) >= 0;)
	{
		uint count = ts.price.dir[b].count;
		for (uint st = 0; st < count; st += VEC)
		{
			uint n = count - st < VEC ? count - st : VEC;
			unpack(&ts.price, b, st, n, &s.a);
			unpack(&ts.date, b, st, n, &s.b);
			unpack(&ts.okey, b, st, n, &s.c);
			for (uint i = 0; i < n; i++) s.x[i] = ts.pmax - s.a[i];
			for (uint i = 0; i < n; i++)
			{
				TSTuple* t = p.push((uint)(s.x[i] >> ts.shift));
				t.key = s.x[i] << 16 | s.b[i];
				t.okey = s.c[i];
			}
		}
	}
	p.close();
}

fn void ts_sort_task(int tid)  // une partition : recopiée, triée, puis parcourue avec le rang de chaque ligne
{
	Arena* a = &arena[tid];
	long* sum = ts.sum[tid] = a.alloc((usz)ts.nblocks * 8);
	long* lkey = ts.lkey[tid] = a.alloc((usz)ts.nblocks * 8);
	long* lokey = ts.lokey[tid] = a.alloc((usz)ts.nblocks * 8);
	for (long b = 0; b < ts.nblocks; b++)
	{
		sum[b] = 0;
		lokey[b] = -1;
	}
	for (long k; (k = ts.ctr.take()) >= 0;)
	{
		ulong n = parts_count(&parts, (uint)k);
		if (!n) continue;
		TSTuple* tu = a.alloc(n * TSTuple::size);
		ulong i = 0;
		@parts_each(TSTuple, &parts, (uint)k; TSTuple* t, TSTuple* e)
		{
			tu[i++] = *t;
		};
		qs::quick_sort{TSTuple}(tu, (long)n);
		long r = (long)ts.base[k];  // rang de la ligne qui précède la partition
		for (i = 0; i < n; i++)
		{
			r++;
			long b = (r - 1) / TS_RANKS;
			sum[b] += r * (tu[i].okey % 1000);
			if (r % TS_RANKS == 0 || r == ts.total)
			{
				lkey[b] = tu[i].key;
				lokey[b] = tu[i].okey;
			}
		}
	}
}

fn void ts_open()
{
	ts.price = col_open("orders", "o_totalprice");
	ts.date = col_open("orders", "o_orderdate");
	ts.okey = col_open("orders", "o_orderkey");
	long pmin = long::max;
	ts.pmax = long::min;
	for (ulong b = 0; b < ts.price.nblocks; b++)  // bornes du prix : cartes de zones
	{
		if (ts.price.dir[b].min < pmin) pmin = ts.price.dir[b].min;
		if (ts.price.dir[b].max > ts.pmax) ts.pmax = ts.price.dir[b].max;
	}
	ts.total = (long)ts.price.nrows;
	ts.nblocks = (ts.total + TS_RANKS - 1) / TS_RANKS;
	for (ts.shift = 0; (ts.pmax - pmin) >> ts.shift >= NPART; ts.shift++) {}
}

fn void ts_run()
{
	ts.ctr.set(ts.price.nblocks);
	run(&ts_scatter_task);
	ulong rank = 0;
	for (uint k = 0; k < NPART; k++)
	{
		ts.base[k] = rank;
		rank += parts_count(&parts, k);
	}
	ts.ctr.set(NPART);
	run(&ts_sort_task);
	for (long b = 0; b < ts.nblocks; b++)
	{
		long sum = 0;
		long key = 0;
		long okey = -1;
		for (int t = 0; t < nt; t++)
		{
			sum += ts.sum[t][b];
			if (ts.lokey[t][b] >= 0)
			{
				key = ts.lkey[t][b];
				okey = ts.lokey[t][b];
			}
		}
		long last = (b + 1) * TS_RANKS < ts.total ? (b + 1) * TS_RANKS : ts.total;
		long[4] vals = { last, okey, ts.pmax - (key >> 16), key & 0xFFFF };
		foreach (v : vals)
		{
			out_int(v);
			out_str("|");
		}
		out_int(sum);
		out_str("\n");
	}
}

// ================================================================================================ C4
struct C4State
{
	Col uid;
	Counter ctr;
	ulong[8][MAXT] count;
	int[16][MAXT] minus1;
}

C4State c4;

fn void c4_scatter_task(int tid)
{
	Scratch* s = scratch[tid];
	Parts* p = &parts[tid];
	p.init(&arena[tid], 8);
	for (long b; (b = c4.ctr.take()) >= 0;)
	{
		uint count = c4.uid.dir[b].count;
		long* v = (long*)c4.uid.block_words(b);  // 64 bits : valeurs telles quelles
		for (uint st = 0; st < count; st += VEC)
		{
			uint n = count - st < VEC ? count - st : VEC;
			for (uint i = 0; i < n; i++) s.h[i] = hash64((ulong)v[st + i]);
			for (uint i = 0; i < n; i++) *(long*)p.push(part_of(s.h[i])) = v[st + i];
		}
	}
	p.close();
}

fn void c4_count_task(int tid)
{
	ulong count = 0;
	int minus1 = 0;
	for (long k; (k = c4.ctr.take()) >= 0;)
	{
		Map m;
		m.init(&arena[tid], pow2_start(parts_count(&parts, (uint)k)));
		@parts_each(long, &parts, (uint)k; long* t, long* e)
		{
			$if SPECIAL:
				if (t + AHEAD < e) prefetch(&m.cells[hash64((ulong)t[AHEAD]) & m.mask]);
			$endif
			if (*t == -1)
			{
				minus1 = 1;  // la valeur qui marque les cases vides est comptée à part
			}
			else
			{
				m.put(*t);
			}
		};
		count += m.count;
	}
	c4.count[tid][0] = count;
	c4.minus1[tid][0] = minus1;
}

fn void c4_open()
{
	c4.uid = col_open("hits", "UserID");
}

fn void c4_run()
{
	c4.ctr.set(c4.uid.nblocks);
	run(&c4_scatter_task);
	c4.ctr.set(NPART);
	run(&c4_count_task);
	ulong count = 0;
	int minus1 = 0;
	for (int t = 0; t < nt; t++)
	{
		count += c4.count[t][0];
		minus1 |= c4.minus1[t][0];
	}
	out_int((long)count + minus1);
	out_str("\n");
}

// ================================================================================================ agrégations par chaîne
// C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
// fil garde ses dix premiers groupes.
struct STuple
{
	ulong hash;
	long ikey;
	ulong ref;
	uint len, pad;
}

struct CsState
{
	Col str, uid, counter, date, dch, refresh;
	Counter ctr;
	int mode;  // 12, 16, 33, 36
	int lo, hi;
	Top10[MAXT] top;
}

CsState cs;

fn void cs_scatter_task(int tid)
{
	Scratch* s = scratch[tid];
	Parts* p = &parts[tid];
	p.init(&arena[tid], STuple::size);
	char* bytes = cs.str.aux;
	for (long b; (b = cs.ctr.take()) >= 0;)
	{
		uint count = cs.str.dir[b].count;
		if (cs.mode == 36)  // cartes de zones : compteur et date
		{
			Entry* ec = &cs.counter.dir[b];
			Entry* ed = &cs.date.dir[b];
			if (ec.min > 62 || ec.max < 62 || ed.max < cs.lo || ed.min > cs.hi) continue;
		}
		long* uid = cs.mode == 16 ? (long*)cs.uid.block_words(b) : null;
		ulong pos = cs.str.dir[b].aux_off;
		for (uint st = 0; st < count; st += VEC)
		{
			uint n = count - st < VEC ? count - st : VEC;
			unpack(&cs.str, b, st, n, &s.a);  // longueurs
			for (uint i = 0; i < n; i++)
			{
				s.x[i] = (long)pos;
				pos += (ulong)s.a[i];
			}
			uint k = 0;
			if (cs.mode == 36)
			{
				unpack(&cs.counter, b, st, n, &s.b);
				k = sel_between(&s.b, n, 62, 62, st, &s.pos);
				if (!k) continue;
				unpack_sel(&cs.date, b, &s.pos, k, &s.c, &s.tmp);
				unpack_sel(&cs.dch, b, &s.pos, k, &s.d, &s.tmp);
				unpack_sel(&cs.refresh, b, &s.pos, k, &s.e, &s.tmp);
				uint k2 = 0;
				for (uint i = 0; i < k; i++)
				{
					uint j = (uint)s.pos[i] - st;
					s.sel[k2] = (int)j;
					k2 += (uint)(s.c[i] >= cs.lo) & (uint)(s.c[i] <= cs.hi) & (uint)(s.d[i] == 0) & (uint)(s.e[i] == 0) & (uint)(s.a[j] > 0);
				}
				k = k2;
			}
			else if (cs.mode == 12)
			{
				k = sel_between(&s.a, n, 1, int::max, 0, &s.sel);
			}
			else
			{
				for (uint i = 0; i < n; i++) s.sel[i] = (int)i;
				k = n;
			}
			for (uint j = 0; j < k; j++)
			{
				uint i = (uint)s.sel[j];
				s.h[j] = hash_bytes(bytes + s.x[i], (uint)s.a[i]);
			}
			if (uid)
			{
				for (uint j = 0; j < k; j++)
				{
					ulong h = hash64(s.h[j] ^ ((ulong)uid[st + (uint)s.sel[j]] * K2));
					s.h[j] = h ? h : 1;
				}
			}
			for (uint j = 0; j < k; j++)
			{
				uint i = (uint)s.sel[j];
				STuple* t = p.push(part_of(s.h[j]));
				t.hash = s.h[j];
				t.ikey = uid ? uid[st + i] : 0;
				t.ref = (ulong)s.x[i];
				t.len = (uint)s.a[i];
			}
		}
	}
	p.close();
}

fn void cs_agg_task(int tid)
{
	Top10* top = &cs.top[tid];
	top.n = 0;
	for (long k; (k = cs.ctr.take()) >= 0;)
	{
		SMap m;
		m.init(&arena[tid], pow2_start(parts_count(&parts, (uint)k)), cs.str.aux);
		@parts_each(STuple, &parts, (uint)k; STuple* t, STuple* e)
		{
			$if SPECIAL:
				if (t + AHEAD < e)  // à AHEAD tuples : la case et les octets du tuple ; à mi-distance : les octets de la case
				{
					prefetch(&m.cells[t[AHEAD].hash & m.mask]);
					prefetch(m.bytes + t[AHEAD].ref);
					SCell* c = &m.cells[t[AHEAD / 2].hash & m.mask];
					if (c.hash == t[AHEAD / 2].hash) prefetch(m.bytes + c.ref);
				}
			$endif
			m.add(t.hash, t.ikey, t.ref, t.len);
		};
		for (ulong j = 0; j <= m.mask; j++)
		{
			if (m.cells[j].hash) top.add({ m.cells[j].count, m.cells[j].len, m.cells[j].ikey, m.cells[j].ref });
		}
	}
}

fn void cs_open(int mode)
{
	cs.mode = mode;
	cs.str = col_open("hits", mode == 12 || mode == 16 ? "SearchPhrase" : "URL");
	if (mode == 16) cs.uid = col_open("hits", "UserID");
	if (mode == 36)
	{
		cs.counter = col_open("hits", "CounterID");
		cs.date = col_open("hits", "EventDate");
		cs.dch = col_open("hits", "DontCountHits");
		cs.refresh = col_open("hits", "IsRefresh");
		cs.lo = days_from_civil(2013, 7, 1);
		cs.hi = days_from_civil(2013, 7, 31);
	}
}

fn void cs_run()
{
	cs.ctr.set(cs.str.nblocks);
	run(&cs_scatter_task);
	top_bytes = cs.str.aux;
	cs.ctr.set(NPART);
	run(&cs_agg_task);
	Top10 all;
	for (int t = 0; t < nt; t++)
	{
		for (int i = 0; i < cs.top[t].n; i++) all.add(cs.top[t].t[i]);
	}
	for (int i = 0; i < all.n; i++)
	{
		if (cs.mode == 16)
		{
			out_int(all.t[i].ikey);
			out_str("|");
		}
		out_bytes(cs.str.aux + all.t[i].ref, all.t[i].len);
		out_str("|");
		out_int(all.t[i].count);
		out_str("\n");
	}
}

// ================================================================================================ C20
struct C20State
{
	Col url;
	Counter ctr;
	ulong[8][MAXT] count;
}

C20State c20;

fn void c20_task(int tid)
{
	Scratch* s = scratch[tid];
	ulong count = 0;
	for (long b; (b = c20.ctr.take()) >= 0;)
	{
		ulong nbytes = block_lengths(&c20.url, b, &s.len);
		count += search_block(c20.url.aux + c20.url.dir[b].aux_off, nbytes, &s.len, "google", 6, &s.rows);
	}
	c20.count[tid][0] = count;
}

fn void c20_open()
{
	c20.url = col_open("hits", "URL");
}

fn void c20_run()
{
	c20.ctr.set(c20.url.nblocks);
	run(&c20_task);
	ulong count = 0;
	for (int t = 0; t < nt; t++) count += c20.count[t][0];
	out_int((long)count);
	out_str("\n");
}

// ================================================================================================ VK
// Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
// de la base. Par tranche de VK_TILE vecteurs de base : leurs normes, la tranche transposée (SPEC, 4.9), puis, pour
// VK_FRONT requêtes à la fois, leurs distances aux vecteurs de la tranche (norme de la requête + norme du vecteur -
// 2 x produit). Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par (distance, identifiant).
// La transposition, les distances et leur filtre sont du niveau ; les normes passent par Dots, du niveau aussi :
// annoncées (each), puis demandées une à une (at).
struct Near
{
	float d;
	int id;
}

struct VKState
{
	Col base, query;
	float* bv, qv, qn;
	uint nq;
	Near* best;
	Counter ctr;
}

VKState vk;

fn bool near_before(float d, int id, Near* x) @inline => d < x.d || (d == x.d && id < x.id);

fn void near_insert(Near* b, float d, int id) @inline
{
	int j = VK_K - 1;
	for (; j > 0 && near_before(d, id, &b[j - 1]); j--) b[j] = b[j - 1];
	b[j].d = d;
	b[j].id = id;
}

fn void near_clear(Near* b, usz n)
{
	for (usz i = 0; i < n; i++) b[i] = { float::inf, int::max };
}

// Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id, devant ses dix
// meilleurs. Si toutes dépassent celle du dixième, rien à faire : un compte au niveau portable, le masque d'une
// comparaison au niveau spécialisé. Sinon elles sont présentées dans l'ordre des identifiants, comme si les vecteurs
// étaient venus un par un.
fn void vk_offer(float* dist, uint n, int id, Near* b) @inline
{
	$if SPECIAL:
		ulong m = vk_mask(dist, b[VK_K - 1].d);
		if (n < 64) m &= (1UL << n) - 1;
		for (; m; m &= m - 1)
		{
			uint i = (uint)m.ctz();
			if (near_before(dist[i], id + (int)i, &b[VK_K - 1])) near_insert(b, dist[i], id + (int)i);
		}
	$else
		if (!vk_reach(dist, b[VK_K - 1].d)) return;
		for (uint i = 0; i < n; i++)
		{
			if (near_before(dist[i], id + (int)i, &b[VK_K - 1])) near_insert(b, dist[i], id + (int)i);
		}
	$endif
}

fn void vk_task(int tid)
{
	Near* best = vk.best + (usz)tid * vk.nq * VK_K;
	near_clear(best, (usz)vk.nq * VK_K);
	float[VK_TILE] norm @noinit;
	float[VK_DIM * VK_TILE] tile @align(64) @noinit;  // la tranche transposée : 32 Kio
	float[VK_FRONT * VK_TILE] dist @align(64) @noinit;
	Dots dots @noinit;
	for (long m; (m = vk.ctr.take()) >= 0;)
	{
		ulong row = (ulong)m * VEC;
		uint n = vk.base.nrows - row < VEC ? (uint)(vk.base.nrows - row) : VEC;
		for (uint t = 0; t < n; t += VK_TILE)  // tranche de vecteurs qui tient dans le cache de premier niveau
		{
			uint tn = n - t < VK_TILE ? n - t : VK_TILE;
			float* v = vk.bv + (row + t) * VK_DIM;
			int id = (int)(row + t);
			dots.each(v, tn);  // normes : chaque vecteur avec lui-même ; une tranche incomplète : celles des zéros
			for (uint i = 0; i < VK_TILE; i++) norm[i] = i < tn ? dots.at(i) : 0.0f;
			vk_transpose(v, tn, &tile);
			uint q = 0;
			for (; q + VK_FRONT <= vk.nq; q += VK_FRONT)
			{
				vk_front(&tile, vk.qv + (usz)q * VK_DIM, &norm, vk.qn + q, &dist);
				for (uint z = 0; z < VK_FRONT; z++) vk_offer(&dist[z * VK_TILE], tn, id, best + (usz)(q + z) * VK_K);
			}
			for (; q < vk.nq; q++)
			{
				vk_one(&tile, vk.qv + (usz)q * VK_DIM, &norm, vk.qn + q, &dist);
				vk_offer(&dist, tn, id, best + (usz)q * VK_K);
			}
		}
	}
}

fn void vk_open()
{
	vk.base = col_open("base", "vec");
	vk.query = col_open("query", "vec");
	if (vk.base.kind != 3 || vk.query.kind != 3 || vk.base.aux_count != VK_DIM || vk.query.aux_count != VK_DIM)
	{
		die("vecteurs");
	}
	vk.bv = (float*)vk.base.data;
	vk.qv = (float*)vk.query.data;
	vk.nq = (uint)vk.query.nrows;
	vk.qn = huge_alloc(vk.nq * float::size);
	vk.best = huge_alloc((usz)nt * vk.nq * VK_K * Near::size);
}

fn void vk_run()
{
	Dots dots @noinit;
	for (uint o = 0; o < vk.nq; o += VK_TILE)  // normes des requêtes
	{
		uint m = vk.nq - o < VK_TILE ? vk.nq - o : VK_TILE;
		dots.each(vk.qv + (usz)o * VK_DIM, m);
		for (uint i = 0; i < m; i++) vk.qn[o + i] = dots.at(i);
	}
	vk.ctr.set((vk.base.nrows + VEC - 1) / VEC);
	run(&vk_task);
	for (uint q = 0; q < vk.nq; q++)  // fusion des dix meilleurs de chaque fil
	{
		Near[VK_K] top @noinit;
		near_clear(&top, VK_K);
		for (int t = 0; t < nt; t++)
		{
			Near* b = vk.best + ((usz)t * vk.nq + q) * VK_K;
			for (int j = 0; j < VK_K; j++)
			{
				if (near_before(b[j].d, b[j].id, &top[VK_K - 1])) near_insert(&top, b[j].d, b[j].id);
			}
		}
		for (int j = 0; j < VK_K; j++)
		{
			if (top[j].id == int::max) continue;
			out_int(q);
			out_str("|");
			out_int((long)j + 1);
			out_str("|");
			out_int(top[j].id);
			out_str("|");
			out_int((long)top[j].d);
			out_str("\n");
		}
	}
}

// ================================================================================================ principal
alias RunFn = fn void();

fn int main(String[] args)
{
	if (args.len < 5) die("usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]");
	String q = args[1];
	nt = args[2].to_int()!!;
	int reps = args[3].to_int()!!;
	data_dir = args[4].zstr_tcopy();
	bool print = args.len > 5 && args[5] == "--print";
	if (nt < 1 || nt > MAXT) die("nombre de fils");
	for (int y = 0; y < 200; y++) year_start[y] = days_from_civil(1970 + y, 1, 1);
	level_init();
	for (int t = 0; t < nt; t++) scratch[t] = huge_alloc(Scratch::size);
	RunFn runq = null;
	switch (q)
	{
		case "t1": t1_open(); runq = &t1_run;
		case "t6": t6_open(); runq = &t6_run;
		case "t9": t9_open(); runq = &t9_run;
		case "t18": t18_open(); runq = &t18_run;
		case "ts": ts_open(); runq = &ts_run;
		case "c4": c4_open(); runq = &c4_run;
		case "c12": cs_open(12); runq = &cs_run;
		case "c16": cs_open(16); runq = &cs_run;
		case "c33": cs_open(33); runq = &cs_run;
		case "c36": cs_open(36); runq = &cs_run;
		case "c20": c20_open(); runq = &c20_run;
		case "vk": vk_open(); runq = &vk_run;
		default: die("requête inconnue");
	}
	pool_start(nt);
	ZString qz = q.zstr_tcopy();
	for (int r = 0; r < reps; r++)
	{
		for (int t = 0; t < nt; t++) arena[t].reset();
		res_len = 0;
		Clock t0 = clock::now();
		runq();
		double dt = (double)t0.to_now() * 1e-9;
		libc::printf("RESULT;%s;%s;%d;%d;%.6f;%016llx\n", qz, (ZString)LEVEL, nt, r, dt, fnv1a(res, res_len));
		if (print && r == reps - 1) libc::fwrite(res, 1, res_len, libc::stdout());
		libc::fflush(libc::stdout());
	}
	return 0;
}

// ================================================================================================ tri générique
// Tri d'une partition (SPEC 4.8). Le type porte la comparaison : une méthode `less`, intégrée en ligne.
module olap::qs <Type>;

fn void quick_sort(Type* a, long n)
{
	while (n > 24)
	{
		Type* m = a + n / 2;
		Type* l = a + n - 1;
		Type x;
		if (m.less(a)) { x = *a; *a = *m; *m = x; }
		if (l.less(a)) { x = *a; *a = *l; *l = x; }
		if (l.less(m)) { x = *m; *m = *l; *l = x; }
		Type pivot = *m;
		long i = 0;
		long j = n - 1;
		while (true)
		{
			do { i++; } while (a[i].less(&pivot));
			do { j--; } while (pivot.less(&a[j]));
			if (i >= j) break;
			x = a[i]; a[i] = a[j]; a[j] = x;
		}
		long left = j + 1;  // a[0 .. j] <= pivot <= a[j + 1 .. n - 1]
		if (left < n - left)
		{
			quick_sort(a, left);
			a += left;
			n -= left;
		}
		else
		{
			quick_sort(a + left, n - left);
			n = left;
		}
	}
	for (long i = 1; i < n; i++)
	{
		Type x = a[i];
		long j = i;
		for (; j > 0 && x.less(&a[j - 1]); j--) a[j] = a[j - 1];
		a[j] = x;
	}
}
