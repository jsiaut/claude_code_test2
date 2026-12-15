// v7 (docs/V7.md ; olap/SPEC.md) : le banc OLAP en Odin. Les primitives qui dépendent du niveau sont dans
// portable.odin (aucune vectorisation explicite) et special.odin (-define:SPECIAL=true).
//
// Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
//   requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
//   sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
//              le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
package olap

import "base:intrinsics"
import "base:runtime"
import "core:c"
import "core:c/libc"
import "core:math/bits"
import "core:slice"
import "core:sync"
import "core:thread"
import "core:time"

SPECIAL :: #config(SPECIAL, false)

PBITS :: 10              // bits de partition
VEC :: 2048              // lignes d'un vecteur
CHUNK :: 16384           // octets utiles d'un morceau de tampon de partition
BLOCK :: 65536           // lignes d'un bloc : un morceau
STEP :: 2048             // lignes entre deux jalons du format ; VEC en est un multiple
ENC_FOR :: 0             // encodage d'un bloc : autour du minimum,
ENC_DICT :: 1            // dictionnaire,
ENC_RLE :: 2             // plages ; 3 : deltas
VK_DIM :: 128            // VK : composantes d'un vecteur
VK_K :: 10               // VK : voisins gardés
VK_TILE :: 64            // VK : vecteurs de base d'une tranche (32 Kio)
NPART :: 1 << PBITS      // partitions des grandes tables
MAXT :: 64               // fils au plus
ARENA_BLOCK :: 32 << 20  // octets d'un bloc d'arène
HUGE_PAGE :: 1 << 21     // octets d'une page large
AHEAD :: 16              // tuples d'avance pour le préchargement (niveau spécialisé)
K1: u64 : 0x9E3779B97F4A7C15
K2: u64 : 0xC2B2AE3D27D4EB4F

foreign import system "system:c"

@(default_calling_convention = "c")
foreign system {
	posix_memalign :: proc(p: ^rawptr, align, size: c.size_t) -> c.int ---
	madvise :: proc(addr: rawptr, len: c.size_t, advice: c.int) -> c.int ---
	open :: proc(path: cstring, flags: c.int, #c_vararg args: ..any) -> c.int ---
	pread :: proc(fd: c.int, buf: rawptr, n: c.size_t, off: i64) -> c.ssize_t ---
	lseek :: proc(fd: c.int, off: i64, whence: c.int) -> i64 ---
	close :: proc(fd: c.int) -> c.int ---
	snprintf :: proc(buf: [^]u8, n: c.size_t, format: cstring, #c_vararg args: ..any) -> c.int ---
}

die :: proc "contextless" (msg: cstring) -> ! {
	libc.fprintf(libc.stderr, "olap : %s\n", msg)
	libc.exit(2)
}

// ------------------------------------------------------------------------------------------------ mémoire, arènes
// Toute la mémoire du programme (colonnes chargées, arènes, vecteurs de travail) vient du système par zones alignées
// sur 2 Mio et signalées comme pages larges.
huge_alloc :: proc "contextless" (n: uint) -> rawptr {
	size := (n + HUGE_PAGE - 1) &~ uint(HUGE_PAGE - 1)
	p: rawptr
	if posix_memalign(&p, HUGE_PAGE, c.size_t(size)) != 0 {
		die("mémoire")
	}
	madvise(p, c.size_t(size), 14) // MADV_HUGEPAGE
	return p
}

// Une arène par fil : allocation par déplacement d'un pointeur, remise à zéro du pointeur à chaque exécution ; la
// mémoire est gardée d'une répétition à l'autre.
Arena_Block :: struct { // 64 octets
	next:      ^Arena_Block,
	cap, used: uint,
	pad:       [40]u8,
}

Arena :: struct {
	first, cur: ^Arena_Block,
}

arena_alloc :: proc "contextless" (a: ^Arena, n0: uint) -> rawptr {
	n := (n0 + 63) &~ uint(63)
	for {
		b := a.cur
		if b != nil && b.used + n <= b.cap {
			p := rawptr(uintptr(b) + size_of(Arena_Block) + uintptr(b.used))
			b.used += n
			return p
		}
		if b != nil && b.next != nil && b.next.cap >= n {
			a.cur = b.next
			a.cur.used = 0
			continue
		}
		cap := max(n, ARENA_BLOCK - size_of(Arena_Block))
		nb := (^Arena_Block)(huge_alloc(size_of(Arena_Block) + cap))
		nb.cap = cap
		nb.used = 0
		if b != nil {
			nb.next = b.next
			b.next = nb
		} else {
			nb.next = nil
			a.first = nb
		}
		a.cur = nb
	}
}

arena_make :: #force_inline proc "contextless" (a: ^Arena, $T: typeid, count: u64) -> [^]T {
	return ([^]T)(arena_alloc(a, uint(count) * size_of(T)))
}

arena_reset :: proc "contextless" (a: ^Arena) {
	a.cur = a.first
	if a.cur != nil {
		a.cur.used = 0
	}
}

// ------------------------------------------------------------------------------------------------ fils persistants
// Les fils sont créés une fois ; entre deux phases, ils attendent, bloqués, sur une condition. Le fil principal est
// le fil 0.
Task_Fn :: #type proc "contextless" (tid: int)

Pool :: struct {
	n:          int,
	mu:         sync.Mutex,
	work, done: sync.Cond,
	fn:         Task_Fn,
	gen:        u64,
	pending:    int,
}

pool: Pool

worker :: proc(tid: int) {
	seen: u64 = 0
	for {
		sync.mutex_lock(&pool.mu)
		for pool.gen == seen {
			sync.cond_wait(&pool.work, &pool.mu)
		}
		seen = pool.gen
		fn := pool.fn
		sync.mutex_unlock(&pool.mu)
		fn(tid)
		sync.mutex_lock(&pool.mu)
		pool.pending -= 1
		if pool.pending == 0 {
			sync.cond_signal(&pool.done)
		}
		sync.mutex_unlock(&pool.mu)
	}
}

pool_start :: proc(n: int) {
	pool.n = n
	for i in 1 ..< n {
		thread.create_and_start_with_poly_data(i, worker)
	}
}

// Exécute fn sur tous les fils et attend la fin de tous.
run :: proc "contextless" (fn: Task_Fn) {
	if pool.n > 1 {
		sync.mutex_lock(&pool.mu)
		pool.fn = fn
		pool.pending = pool.n - 1
		pool.gen += 1
		sync.cond_broadcast(&pool.work)
		sync.mutex_unlock(&pool.mu)
	}
	fn(0)
	if pool.n > 1 {
		sync.mutex_lock(&pool.mu)
		for pool.pending != 0 {
			sync.cond_wait(&pool.done, &pool.mu)
		}
		sync.mutex_unlock(&pool.mu)
	}
}

// Compteur de morceaux partagé : la seule opération atomique.
Counter :: struct {
	next: u64,
	n:    u64,
}

counter_set :: proc "contextless" (ctr: ^Counter, n: u64) {
	intrinsics.atomic_store(&ctr.next, 0)
	ctr.n = n
}

take :: #force_inline proc "contextless" (ctr: ^Counter) -> i64 {
	i := intrinsics.atomic_add_explicit(&ctr.next, 1, .Relaxed)
	return i < ctr.n ? i64(i) : -1
}

// ------------------------------------------------------------------------------------------------ colonnes
Entry :: struct { // une entrée du répertoire des blocs : 48 octets
	min, max:               i64,
	data_off, aux_off:      u64,
	width, count, enc, par: u32,
}

Col :: struct {
	base:                       [^]u8,
	size:                       u64,
	kind, vtype:                u32,
	nrows, nblocks, aux_count:  u64,
	dir:                        [^]Entry,
	data:                       [^]u64,
	aux:                        [^]u8,
}

data_dir: cstring

col_open :: proc "contextless" (table, name: cstring) -> Col {
	path: [4096]u8
	snprintf(&path[0], len(path), "%s/%s/%s.msc", data_dir, table, name)
	fd := open(cstring(&path[0]), 0)
	if fd < 0 {
		libc.fprintf(libc.stderr, "olap : ouverture de %s\n", cstring(&path[0]))
		libc.exit(2)
	}
	col: Col
	col.size = u64(lseek(fd, 0, 2))
	base := ([^]u8)(huge_alloc(uint(col.size) + 64)) // la colonne est lue en entier : données chaudes, en pages larges
	for off: u64 = 0; off < col.size; {
		r := pread(fd, &base[off], c.size_t(col.size - off), i64(off))
		if r <= 0 {
			die("lecture")
		}
		off += u64(r)
	}
	intrinsics.mem_zero(&base[col.size], 64)
	close(fd)
	col.base = base
	if base[0] != 'M' || base[1] != 'S' || base[2] != 'C' || base[3] != '2' {
		die("format")
	}
	col.kind = intrinsics.unaligned_load((^u32)(&base[4]))
	col.vtype = intrinsics.unaligned_load((^u32)(&base[8]))
	if intrinsics.unaligned_load((^u32)(&base[12])) != BLOCK {
		die("taille de bloc")
	}
	h := ([^]u64)(&base[16])
	col.nrows = h[0]
	col.nblocks = h[1]
	col.dir = ([^]Entry)(&base[h[2]])
	col.data = ([^]u64)(&base[h[3]])
	col.aux = ([^]u8)(&base[h[4]])
	col.aux_count = h[5]
	return col
}

block_words :: #force_inline proc "contextless" (col: ^Col, b: i64) -> [^]u64 {
	return col.data[col.dir[b].data_off / 8:]
}

// Octets d'une entrée de dictionnaire : ils suivent la table des positions.
dict_entry :: proc "contextless" (col: ^Col, code: u64) -> (p: [^]u8, n: u32) {
	pos := ([^]u32)(&col.aux[4 * code])
	n = pos[1] - pos[0]
	p = col.aux[4 * (col.aux_count + 1) + u64(pos[0]):]
	return
}

// ------------------------------------------------------------------------------------------------ décodage
// Une routine par largeur, instance d'une procédure paramétrée par une constante : un groupe de 64 valeurs occupe
// « largeur » mots ; les positions sont des constantes. Deux formes, comme la référence : quand la largeur divise 64,
// chaque valeur tient dans un mot ; sinon, deux mots voisins sont toujours combinés, et le groupe est déroulé à la
// compilation.
unpack_w :: #force_inline proc "contextless" ($W: u32, #no_alias inp0: [^]u64, #no_alias out0: [^]i32, n, base: u32) {
	MASK :: (u64(1) << W) - 1
	inp, out := inp0, out0
	for g: u32 = 0; g < n; g += 64 {
		when 64 % W == 0 {
			for j in u32(0) ..< 64 {
				bit := j * W
				out[j] = i32(u32((inp[bit >> 6] >> (bit & 63)) & MASK) + base)
			}
		} else {
			#unroll for j in 0 ..< 64 {
				idx := (u32(j) * W) >> 6
				sh := (u32(j) * W) & 63
				v := (inp[idx] >> sh) | (inp[idx + 1] << 1 << (63 - sh))
				out[j] = i32(u32(v & MASK) + base)
			}
		}
		inp = inp[W:]
		out = out[64:]
	}
}

Unpack_Fn :: #type proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32)

unpack_1 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(1, inp, out, n, base)}
unpack_2 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(2, inp, out, n, base)}
unpack_3 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(3, inp, out, n, base)}
unpack_4 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(4, inp, out, n, base)}
unpack_5 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(5, inp, out, n, base)}
unpack_6 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(6, inp, out, n, base)}
unpack_7 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(7, inp, out, n, base)}
unpack_8 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(8, inp, out, n, base)}
unpack_9 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(9, inp, out, n, base)}
unpack_10 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(10, inp, out, n, base)}
unpack_11 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(11, inp, out, n, base)}
unpack_12 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(12, inp, out, n, base)}
unpack_13 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(13, inp, out, n, base)}
unpack_14 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(14, inp, out, n, base)}
unpack_15 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(15, inp, out, n, base)}
unpack_16 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(16, inp, out, n, base)}
unpack_17 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(17, inp, out, n, base)}
unpack_18 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(18, inp, out, n, base)}
unpack_19 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(19, inp, out, n, base)}
unpack_20 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(20, inp, out, n, base)}
unpack_21 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(21, inp, out, n, base)}
unpack_22 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(22, inp, out, n, base)}
unpack_23 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(23, inp, out, n, base)}
unpack_24 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(24, inp, out, n, base)}
unpack_25 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(25, inp, out, n, base)}
unpack_26 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(26, inp, out, n, base)}
unpack_27 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(27, inp, out, n, base)}
unpack_28 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(28, inp, out, n, base)}
unpack_29 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(29, inp, out, n, base)}
unpack_30 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(30, inp, out, n, base)}
unpack_31 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(31, inp, out, n, base)}
unpack_32 :: proc "contextless" (inp: [^]u64, out: [^]i32, n, base: u32) {unpack_w(32, inp, out, n, base)}

@(rodata)
UNPACK_FN := [33]Unpack_Fn {
	nil,
	unpack_1,
	unpack_2,
	unpack_3,
	unpack_4,
	unpack_5,
	unpack_6,
	unpack_7,
	unpack_8,
	unpack_9,
	unpack_10,
	unpack_11,
	unpack_12,
	unpack_13,
	unpack_14,
	unpack_15,
	unpack_16,
	unpack_17,
	unpack_18,
	unpack_19,
	unpack_20,
	unpack_21,
	unpack_22,
	unpack_23,
	unpack_24,
	unpack_25,
	unpack_26,
	unpack_27,
	unpack_28,
	unpack_29,
	unpack_30,
	unpack_31,
	unpack_32,
}

// Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute base ; écrit des groupes entiers de 64.
unpack_bits_portable :: #force_inline proc "contextless" (inp: [^]u64, w, n, base: u32, out: [^]i32) {
	if w == 0 {
		for i in 0 ..< n {
			out[i] = i32(base)
		}
		return
	}
	UNPACK_FN[w](inp, out, n, base)
}

// Les mêmes valeurs aux positions pos (rangs à partir du mot inp), dans l'ordre : out[i] est celle de pos[i].
sel_bits :: #force_inline proc "contextless" (inp: [^]u64, w, base: u32, #no_alias pos: [^]i32, n: u32, #no_alias out: [^]i32) {
	if w == 0 {
		for i in 0 ..< n {
			out[i] = i32(base)
		}
		return
	}
	mask := (u64(1) << w) - 1
	for i in 0 ..< n {
		bit := u64(pos[i]) * u64(w)
		idx := bit >> 6
		sh := bit & 63
		v := (inp[idx] >> sh) | (inp[idx + 1] << 1 << (63 - sh))
		out[i] = i32(u32(v & mask) + base)
	}
}

// ------------------------------------------------------------------------------------------------ encodages
// Dictionnaire : chaque code devient sa valeur.
dict_map :: #force_inline proc "contextless" (dict, out: [^]i32, n: u32) {
	for i in 0 ..< n {
		out[i] = dict[u32(out[i])]
	}
}

// Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon.
fill_runs :: #force_inline proc "contextless" (marks: [^]u32, val: [^]i32, end: [^]u32, start, n: u32, out: [^]i32) {
	stop := start + n
	row := start
	for r := marks[start / STEP]; row < stop; r += 1 {
		e := min(end[r], stop)
		v := val[r]
		for ; row < e; row += 1 {
			out[row - start] = v
		}
	}
}

// Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de STEP si le bloc est en plages ou en
// deltas). Hors plages, écrit des groupes entiers de 64 (de 16 au niveau spécialisé).
unpack :: proc "contextless" (col: ^Col, b: i64, start, n: u32, out: [^]i32) {
	e := &col.dir[b]
	inp := block_words(col, b)
	w := e.width
	switch e.enc {
	case ENC_FOR:
		unpack_bits(inp[u64(start / 64) * u64(w):], w, n, u32(e.min), out)
	case ENC_DICT: // le dictionnaire, complété à un mot, puis les codes
		unpack_bits(inp[u64((e.par + 1) / 2) + u64(start / 64) * u64(w):], w, n, 0, out)
		dict_map(([^]i32)(inp), out, n)
	case ENC_RLE: // jalons, valeurs, fins
		marks := ([^]u32)(inp)
		fill_runs(marks, ([^]i32)(marks[BLOCK / STEP:]), marks[BLOCK / STEP + e.par:], start, n, out)
	case: // deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts
		first := ([^]i32)(inp)
		dmin := u32(first[BLOCK / STEP])
		deltas := inp[(BLOCK / STEP + 2) / 2:]
		for o: u32 = 0; o < n; o += STEP { // vecteur par vecteur : chacun repart de son jalon
			m := min(n - o, STEP)
			unpack_bits(deltas[u64((start + o) / 64) * u64(w):], w, m, dmin, out[o:])
			prefix_sum(out[o:], m, first[(start + o) / STEP])
		}
	}
}

// Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : out[i] est celle de pos[i].
// Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp.
unpack_sel :: proc "contextless" (col: ^Col, b: i64, #no_alias pos: [^]i32, n: u32, #no_alias out: [^]i32, tmp: [^]i32) {
	e := &col.dir[b]
	inp := block_words(col, b)
	if e.enc == ENC_FOR {
		sel_bits(inp, e.width, u32(e.min), pos, n, out)
	} else if e.enc == ENC_DICT {
		sel_bits(inp[(e.par + 1) / 2:], e.width, 0, pos, n, out)
		dict_map(([^]i32)(inp), out, n)
	} else {
		cur := max(u32)
		for i in 0 ..< n {
			p := u32(pos[i])
			v := p / STEP
			if v != cur {
				cur = v
				unpack(col, b, v * STEP, min(e.count - v * STEP, STEP), tmp)
			}
			out[i] = tmp[p % STEP]
		}
	}
}

// ------------------------------------------------------------------------------------------------ hachage
load64 :: #force_inline proc "contextless" (p: rawptr) -> u64 {
	return intrinsics.unaligned_load((^u64)(p))
}

hash64 :: #force_inline proc "contextless" (k: u64) -> u64 {
	x := k * K1
	return x ~ (x >> 32)
}

hash_key :: #force_inline proc "contextless" (k: i64) -> u64 {
	return hash64(u64(k))
}

// Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
hash_bytes :: #force_inline proc "contextless" (p0: [^]u8, n0: u32) -> u64 {
	p, n := p0, n0
	h1 := K1 ~ u64(n)
	h2 := K2
	for n >= 16 {
		h1 = (bits.rotate_left64(h1, 5) ~ load64(p)) * K1
		h2 = (bits.rotate_left64(h2, 5) ~ load64(p[8:])) * K2
		p = p[16:]
		n -= 16
	}
	if n >= 8 {
		h1 = (bits.rotate_left64(h1, 5) ~ load64(p)) * K1
		p = p[8:]
		n -= 8
	}
	if n > 0 {
		h2 = (bits.rotate_left64(h2, 5) ~ (load64(p) & ((u64(1) << (8 * n)) - 1))) * K2
	}
	h := (h1 ~ bits.rotate_left64(h2, 32)) * K1
	h ~= h >> 32
	return h != 0 ? h : 1 // 0 marque une case vide
}

part_of :: #force_inline proc "contextless" (h: u64) -> u32 {
	return u32(h >> (64 - PBITS))
}

// ------------------------------------------------------------------------------------------------ table de hachage
// Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case ; doublement
// quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide.
Cell :: struct {
	key, val: i64,
}

Map :: struct {
	cells:       [^]Cell,
	mask, count: u64,
	arena:       ^Arena,
}

map_init :: proc "contextless" (m: ^Map, a: ^Arena, cap: u64) {
	m.arena = a
	m.mask = cap - 1
	m.count = 0
	m.cells = arena_make(a, Cell, cap)
	libc.memset(m.cells, 0xFF, c.size_t(cap * size_of(Cell)))
}

pow2_for :: proc "contextless" (n: u64) -> u64 { // capacité pour n clés : au moins le double, 16 au moins
	cap: u64 = 16
	for cap < 2 * n {
		cap *= 2
	}
	return cap
}

// Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés.
pow2_start :: proc "contextless" (n: u64) -> u64 {
	return pow2_for(n / 8)
}

map_find_h :: #force_inline proc "contextless" (m: ^Map, key: i64, h: u64) -> ^Cell { // h : hachage de la clé
	for i := h & m.mask;; i = (i + 1) & m.mask {
		cell := &m.cells[i]
		if cell.key == key {
			return cell
		}
		if cell.key == -1 {
			return nil
		}
	}
}

map_find :: #force_inline proc "contextless" (m: ^Map, key: i64) -> ^Cell {
	return map_find_h(m, key, hash_key(key))
}

map_grow :: proc "contextless" (m: ^Map) {
	old := m^
	map_init(m, old.arena, 2 * (old.mask + 1))
	for j in 0 ..= old.mask {
		if old.cells[j].key != -1 {
			i := hash_key(old.cells[j].key) & m.mask
			for m.cells[i].key != -1 {
				i = (i + 1) & m.mask
			}
			m.cells[i] = old.cells[j]
		}
	}
	m.count = old.count
}

// Rend la case de la clé, créée avec la valeur 0 si elle manquait (fresh le dit).
map_upsert :: #force_inline proc "contextless" (m: ^Map, key: i64) -> (cell: ^Cell, fresh: bool) {
	if (m.count + 1) * 2 > m.mask + 1 {
		map_grow(m)
	}
	for i := hash_key(key) & m.mask;; i = (i + 1) & m.mask {
		cell = &m.cells[i]
		if cell.key == key {
			return cell, false
		}
		if cell.key == -1 {
			cell.key = key
			cell.val = 0
			m.count += 1
			return cell, true
		}
	}
}

// Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
// 64 bits. Un refus est sûr ; une acceptation se confirme dans la table.
Bloom :: struct {
	bits: [^]u64,
	mask: u64,
}

bloom_init :: proc "contextless" (f: ^Bloom, a: ^Arena, nkeys: u64) {
	words: u64 = 64
	for words * 4 < nkeys {
		words *= 2
	}
	f.bits = arena_make(a, u64, words)
	libc.memset(f.bits, 0, c.size_t(words * 8))
	f.mask = words - 1
}

bloom_bits :: #force_inline proc "contextless" (h: u64) -> u64 {
	return u64(1) << (h & 63) | u64(1) << ((h >> 6) & 63)
}

bloom_add :: #force_inline proc "contextless" (f: ^Bloom, h: u64) {
	f.bits[(h >> 12) & f.mask] |= bloom_bits(h)
}

bloom_test :: #force_inline proc "contextless" (f: ^Bloom, h: u64) -> bool {
	m := bloom_bits(h)
	return f.bits[(h >> 12) & f.mask] & m == m
}

// Même table pour des clés faites d'un entier et d'une chaîne : la case garde le hachage, l'entier, la position et
// la longueur de la chaîne, et un compte. Hachage nul : case vide.
SCell :: struct {
	hash:       u64,
	ikey:       i64,
	ref:        u64,
	len, count: u32,
}

SMap :: struct {
	cells:   [^]SCell,
	mask, n: u64,
	arena:   ^Arena,
	bytes:   [^]u8,
}

smap_init :: proc "contextless" (m: ^SMap, a: ^Arena, cap: u64, bytes: [^]u8) {
	m.arena = a
	m.mask = cap - 1
	m.n = 0
	m.bytes = bytes
	m.cells = arena_make(a, SCell, cap)
	libc.memset(m.cells, 0, c.size_t(cap * size_of(SCell)))
}

smap_grow :: proc "contextless" (m: ^SMap) {
	old := m^
	smap_init(m, old.arena, 2 * (old.mask + 1), old.bytes)
	for j in 0 ..= old.mask {
		if old.cells[j].hash != 0 {
			i := old.cells[j].hash & m.mask
			for m.cells[i].hash != 0 {
				i = (i + 1) & m.mask
			}
			m.cells[i] = old.cells[j]
		}
	}
	m.n = old.n
}

smap_add :: #force_inline proc "contextless" (m: ^SMap, hash: u64, ikey: i64, ref: u64, length: u32) {
	if (m.n + 1) * 2 > m.mask + 1 {
		smap_grow(m)
	}
	for i := hash & m.mask;; i = (i + 1) & m.mask {
		cell := &m.cells[i]
		if cell.hash == hash && cell.ikey == ikey && cell.len == length &&
		   libc.memcmp(&m.bytes[cell.ref], &m.bytes[ref], c.size_t(length)) == 0 {
			cell.count += 1
			return
		}
		if cell.hash == 0 {
			cell^ = SCell{hash, ikey, ref, length, 1}
			m.n += 1
			return
		}
	}
}

// ------------------------------------------------------------------------------------------------ partitions
// En-tête d'un morceau de tampon de partition : 64 octets, suivis de CHUNK octets de tuples. Les tampons eux-mêmes
// (Parts) dépendent du niveau.
PChunk :: struct {
	next:      ^PChunk,
	used, pad: u32,
	fill:      [48]u8,
}

chunk_data :: #force_inline proc "contextless" (ch: ^PChunk, $T: typeid) -> [^]T {
	return ([^]T)(rawptr(uintptr(ch) + size_of(PChunk)))
}

parts_count :: proc "contextless" (p: [^]Parts, k: u32) -> u64 {
	n: u64 = 0
	for t in 0 ..< nt {
		for ch := p[t].head[k]; ch != nil; ch = ch.next {
			n += u64(ch.used / p[t].tsize)
		}
	}
	return n
}

// ------------------------------------------------------------------------------------------------ état des fils
Scratch :: struct {
	a, b, c, d, e, f, g, sel, sel2, sel3, pos, tmp: [VEC + 16]i32,
	x, y:                                           [VEC + 16]i64,
	h:                                              [VEC + 16]u64,
	len, rows:                                      [BLOCK + 64]i32,
}

Agg1 :: struct { // un groupe de T1
	qty, base, disc_price, charge, disc, count: i64,
	pad:                                        [2]i64,
}

nt: int
arena: [MAXT]Arena
scratch: [MAXT]^Scratch
parts, parts2: [MAXT]Parts

mp :: #force_inline proc "contextless" (a: ^[$N]$T) -> [^]T {
	return ([^]T)(a)
}

// Liste d'entiers de 64 bits dans une arène.
List :: struct {
	v:      [^]i64,
	n, cap: u64,
	a:      ^Arena,
}

list_init :: proc "contextless" (l: ^List, a: ^Arena) {
	l.v = nil
	l.n = 0
	l.cap = 0
	l.a = a
}

list_push :: #force_inline proc "contextless" (l: ^List, x: i64) {
	if l.n == l.cap {
		cap: u64 = l.cap > 0 ? 2 * l.cap : 1024
		v := arena_make(l.a, i64, cap)
		if l.n > 0 {
			intrinsics.mem_copy_non_overlapping(v, l.v, int(l.n * 8))
		}
		l.v = v
		l.cap = cap
	}
	l.v[l.n] = x
	l.n += 1
}

// ------------------------------------------------------------------------------------------------ résultat
res: [^]u8
res_len, res_cap: uint

out_bytes :: proc "contextless" (p: rawptr, n: uint) {
	if res_len + n > res_cap {
		res_cap = 2 * (res_len + n) + 4096
		res = ([^]u8)(libc.realloc(res, c.size_t(res_cap)))
	}
	intrinsics.mem_copy_non_overlapping(&res[res_len], p, int(n))
	res_len += n
}

out_str :: proc "contextless" (s: string) {
	out_bytes(raw_data(s), uint(len(s)))
}

out_int :: proc "contextless" (v: i64) {
	buf: [32]u8
	n := snprintf(&buf[0], len(buf), "%lld", v)
	out_bytes(&buf[0], uint(n))
}

fnv1a :: proc "contextless" (p: [^]u8, n: uint) -> u64 {
	h: u64 = 0xCBF29CE484222325
	for i in 0 ..< n {
		h ~= u64(p[i])
		h *= 0x100000001B3
	}
	return h
}

// ------------------------------------------------------------------------------------------------ dates
days_from_civil :: proc "contextless" (y0, m, d: int) -> i32 { // jours depuis le 1er janvier 1970
	y := m <= 2 ? y0 - 1 : y0
	era := (y >= 0 ? y : y - 399) / 400
	yoe := y - era * 400
	doy := (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1
	doe := yoe * 365 + yoe / 4 - yoe / 100 + doy
	return i32(era * 146097 + doe - 719468)
}

year_start: [200]i32 // premier jour de chaque année à partir de 1970

year_of :: #force_inline proc "contextless" (days: i32) -> i64 {
	y := int(days) / 366
	for year_start[y + 1] <= days {
		y += 1
	}
	return i64(1970 + y)
}

// ------------------------------------------------------------------------------------------------ sous-chaînes
// Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
// d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
// l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans
// une ligne, et une ligne compte une fois.
ONES: u64 : 0x0101010101010101
HIGHS: u64 : 0x8080808080808080

zero_bytes :: #force_inline proc "contextless" (x: u64) -> u64 { // bit de poids fort de chaque octet nul de x, exactement
	return ~(((x &~ HIGHS) + ~HIGHS) | x) & HIGHS
}

search_block :: proc "contextless" (buf: [^]u8, nbytes: u64, lens: [^]i32, needle: string, rows: [^]i32) -> u32 {
	m := u64(len(needle))
	c0, c1 := needle[0], needle[m - 1]
	r, k: u32
	row_end: u64 = nbytes > 0 ? u64(lens[0]) : 0
	first, last := ONES * u64(c0), ONES * u64(c1)
	stop: u64 = nbytes >= m ? nbytes - m + 1 : 0 // positions de départ possibles : [0, stop)
	for i: u64 = 0; i < stop; {
		cand: u64 = 0
		step: u64 = 8
		shift: u64 = 3 // un bit candidat par octet du mot : rang du bit / 8
		when SEARCH_STEP > 0 {
			// plusieurs positions d'un coup, un bit candidat par position ; la boucle ne s'arrête qu'à une candidate
			for i + SEARCH_STEP + m - 1 <= nbytes {
				cand = search_candidates(buf[i:], m, c0, c1)
				if cand != 0 {
					break
				}
				i += SEARCH_STEP
			}
		}
		if cand != 0 {
			step = SEARCH_STEP
			shift = 0
		} else {
			for i + 8 <= stop { // boucle serrée sur les mots sans candidate
				cand = zero_bytes((load64(buf[i:]) ~ first) | (load64(buf[i + m - 1:]) ~ last))
				if cand != 0 {
					break
				}
				i += 8
			}
			if cand == 0 { // fin du bloc : moins de 8 positions, octet par octet
				for j := i; j < stop; j += 1 {
					if buf[j] == c0 && buf[j + m - 1] == c1 {
						cand |= u64(0x80) << (8 * (j - i))
					}
				}
			}
		}
		next := i + step
		for ; cand != 0; cand &= cand - 1 {
			at := i + (intrinsics.count_trailing_zeros(cand) >> shift)
			if libc.memcmp(&buf[at + 1], raw_data(needle)[1:], c.size_t(m - 2)) != 0 {
				continue
			}
			for row_end <= at {
				r += 1
				row_end += u64(lens[r])
			}
			if at + m <= row_end { // la suite de la ligne est sautée
				rows[k] = i32(r)
				k += 1
				next = row_end
				break
			}
		}
		i = next
	}
	return k
}

// Longueurs d'un bloc de chaînes (dans lens) ; rend le nombre de ses octets.
block_lengths :: proc "contextless" (col: ^Col, b: i64, lens: [^]i32) -> u64 {
	n := col.dir[b].count
	unpack(col, b, 0, n, lens)
	total: u64 = 0
	for i in 0 ..< n {
		total += u64(lens[i])
	}
	return total
}

// ------------------------------------------------------------------------------------------------ dix premiers
Top :: struct {
	count, len: u32,
	ikey:       i64,
	ref:        u64,
}

Top10 :: struct {
	t: [10]Top,
	n: int,
}

top_bytes: [^]u8

top_before :: proc "contextless" (a, b: ^Top) -> bool { // ordre : compte décroissant, entier croissant, chaîne croissante
	if a.count != b.count {
		return a.count > b.count
	}
	if a.ikey != b.ikey {
		return a.ikey < b.ikey
	}
	cmp := libc.memcmp(&top_bytes[a.ref], &top_bytes[b.ref], c.size_t(min(a.len, b.len)))
	return cmp != 0 ? cmp < 0 : a.len < b.len
}

top_add :: proc "contextless" (t: ^Top10, x0: Top) {
	x := x0
	if t.n == 10 && !top_before(&x, &t.t[9]) {
		return
	}
	i := 9
	if t.n < 10 {
		i = t.n
		t.n += 1
	}
	for ; i > 0 && top_before(&x, &t.t[i - 1]); i -= 1 {
		t.t[i] = t.t[i - 1]
	}
	t.t[i] = x
}

// ================================================================================================ T1 (TPC-H Q1)
T1 :: struct {
	ship, rf, ls, qty, ext, disc, tax: Col,
	ctr:                               Counter,
	cut:                               i32,
	agg:                               [MAXT][6]Agg1,
}

t1: T1

t1_task :: proc "contextless" (tid: int) {
	s := scratch[tid]
	agg: [6]Agg1
	for {
		b := take(&t1.ctr)
		if b < 0 {
			break
		}
		e := &t1.ship.dir[b]
		if e.min > i64(t1.cut) {
			continue // bloc exclu par sa carte de zones
		}
		all := e.max <= i64(t1.cut) // bloc retenu en entier : le filtre n'est pas évalué
		for st: u32 = 0; st < e.count; st += VEC {
			n := min(e.count - st, VEC)
			unpack(&t1.rf, b, st, n, mp(&s.a))
			unpack(&t1.ls, b, st, n, mp(&s.b))
			unpack(&t1.qty, b, st, n, mp(&s.c))
			unpack(&t1.ext, b, st, n, mp(&s.d))
			unpack(&t1.disc, b, st, n, mp(&s.e))
			unpack(&t1.tax, b, st, n, mp(&s.f))
			for i in 0 ..< n {
				s.x[i] = i64(s.d[i]) * i64(100 - s.e[i])
			}
			for i in 0 ..< n {
				s.y[i] = s.x[i] * i64(100 + s.f[i])
			}
			for i in 0 ..< n {
				s.g[i] = s.a[i] * 2 + s.b[i]
			}
			ship: [^]i32 = nil
			if !all {
				unpack(&t1.ship, b, st, n, mp(&s.pos))
				ship = mp(&s.pos)
			}
			t1_aggregate(&agg[0], mp(&s.g), mp(&s.c), mp(&s.d), mp(&s.e), mp(&s.x), mp(&s.y), ship, t1.cut, n, mp(&s.sel))
		}
	}
	t1.agg[tid] = agg
}

t1_open :: proc "contextless" () {
	t1.ship = col_open("lineitem", "l_shipdate")
	t1.rf = col_open("lineitem", "l_returnflag")
	t1.ls = col_open("lineitem", "l_linestatus")
	t1.qty = col_open("lineitem", "l_quantity")
	t1.ext = col_open("lineitem", "l_extendedprice")
	t1.disc = col_open("lineitem", "l_discount")
	t1.tax = col_open("lineitem", "l_tax")
	t1.cut = days_from_civil(1998, 9, 2)
}

t1_run :: proc "contextless" () {
	counter_set(&t1.ctr, t1.ship.nblocks)
	run(t1_task)
	for g in 0 ..< 6 {
		a: Agg1
		for t in 0 ..< nt {
			x := &t1.agg[t][g]
			a.qty += x.qty
			a.base += x.base
			a.disc_price += x.disc_price
			a.charge += x.charge
			a.disc += x.disc
			a.count += x.count
		}
		if a.count == 0 {
			continue
		}
		rf, n1 := dict_entry(&t1.rf, u64(g / 2))
		ls, n2 := dict_entry(&t1.ls, u64(g % 2))
		out_bytes(rf, uint(n1))
		out_str("|")
		out_bytes(ls, uint(n2))
		for v in ([6]i64{a.qty, a.base, a.disc_price, a.charge, a.disc, a.count}) {
			out_str("|")
			out_int(v)
		}
		out_str("\n")
	}
}

// ================================================================================================ T6 (TPC-H Q6)
T6 :: struct {
	ship, disc, qty, ext: Col,
	ctr:                  Counter,
	lo, hi:               i32,
	sum:                  [MAXT][8]i64,
}

t6: T6

t6_task :: proc "contextless" (tid: int) {
	s := scratch[tid]
	sum: i64 = 0
	for {
		b := take(&t6.ctr)
		if b < 0 {
			break
		}
		e := &t6.ship.dir[b]
		if e.max < i64(t6.lo) || e.min >= i64(t6.hi) {
			continue
		}
		for st: u32 = 0; st < e.count; st += VEC {
			n := min(e.count - st, VEC)
			unpack(&t6.ship, b, st, n, mp(&s.a))
			k := sel_between(mp(&s.a), n, t6.lo, t6.hi - 1, st, mp(&s.pos))
			if k == 0 {
				continue
			}
			unpack_sel(&t6.disc, b, mp(&s.pos), k, mp(&s.b), mp(&s.tmp))
			k2 := keep_between(mp(&s.b), mp(&s.pos), mp(&s.b), k, 5, 7, mp(&s.sel), mp(&s.c))
			if k2 == 0 {
				continue
			}
			unpack_sel(&t6.qty, b, mp(&s.sel), k2, mp(&s.d), mp(&s.tmp))
			k3 := keep_between(mp(&s.d), mp(&s.sel), mp(&s.c), k2, min(i32), 2399, mp(&s.sel2), mp(&s.e))
			if k3 == 0 {
				continue
			}
			unpack_sel(&t6.ext, b, mp(&s.sel2), k3, mp(&s.f), mp(&s.tmp))
			for i in 0 ..< k3 {
				sum += i64(s.f[i]) * i64(s.e[i])
			}
		}
	}
	t6.sum[tid][0] = sum
}

t6_open :: proc "contextless" () {
	t6.ship = col_open("lineitem", "l_shipdate")
	t6.disc = col_open("lineitem", "l_discount")
	t6.qty = col_open("lineitem", "l_quantity")
	t6.ext = col_open("lineitem", "l_extendedprice")
	t6.lo = days_from_civil(1994, 1, 1)
	t6.hi = days_from_civil(1995, 1, 1)
}

t6_run :: proc "contextless" () {
	counter_set(&t6.ctr, t6.ship.nblocks)
	run(t6_task)
	sum: i64 = 0
	for t in 0 ..< nt {
		sum += t6.sum[t][0]
	}
	out_int(sum)
	out_str("\n")
}

// ================================================================================================ T9 (TPC-H Q9)
// 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
// 2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
// 4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
// 5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
//    commandes ; agrégat par nation et année.
T9_Tuple :: struct {
	okey, nation: i32,
	amount:       i64,
}

T9_Order :: struct {
	okey, date: i32,
}

T9 :: struct {
	p_partkey, p_name, ps_partkey, ps_suppkey, ps_cost, s_suppkey, s_nationkey, n_nationkey, n_name, l_partkey,
	l_suppkey, l_orderkey, l_qty, l_ext, l_disc, o_orderkey, o_orderdate: Col,
	ctr:            Counter,
	l1, l2:         [MAXT]List, // listes des fils
	part, ps, supp: Map,
	agg:            [MAXT]Map,
	fpart:          Bloom,
}

t9: T9

t9_part_task :: proc "contextless" (tid: int) {
	s := scratch[tid]
	list_init(&t9.l1[tid], &arena[tid])
	for {
		b := take(&t9.ctr)
		if b < 0 {
			break
		}
		nbytes := block_lengths(&t9.p_name, b, mp(&s.len))
		k := search_block(t9.p_name.aux[t9.p_name.dir[b].aux_off:], nbytes, mp(&s.len), "green", mp(&s.rows))
		for i: u32 = 0; i < k; i += VEC {
			n := min(k - i, VEC)
			unpack_sel(&t9.p_partkey, b, mp(&s.rows)[i:], n, mp(&s.a), mp(&s.tmp))
			for j in 0 ..< n {
				list_push(&t9.l1[tid], i64(s.a[j]))
			}
		}
	}
}

// Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans la table, derrière son filtre.
semi :: #force_inline proc "contextless" (f: ^Bloom, m: ^Map, key: [^]i32, n, st: u32, pos, out: [^]i32) -> u32 {
	k: u32 = 0
	for i in 0 ..< n {
		h := hash_key(i64(key[i]))
		if bloom_test(f, h) && map_find_h(m, i64(key[i]), h) != nil {
			pos[k] = i32(st + i)
			out[k] = key[i]
			k += 1
		}
	}
	return k
}

t9_ps_task :: proc "contextless" (tid: int) {
	s := scratch[tid]
	list_init(&t9.l1[tid], &arena[tid])
	list_init(&t9.l2[tid], &arena[tid])
	for {
		b := take(&t9.ctr)
		if b < 0 {
			break
		}
		count := t9.ps_partkey.dir[b].count
		for st: u32 = 0; st < count; st += VEC {
			n := min(count - st, VEC)
			unpack(&t9.ps_partkey, b, st, n, mp(&s.a))
			k := semi(&t9.fpart, &t9.part, mp(&s.a), n, st, mp(&s.pos), mp(&s.b))
			if k == 0 {
				continue
			}
			unpack_sel(&t9.ps_suppkey, b, mp(&s.pos), k, mp(&s.c), mp(&s.tmp))
			unpack_sel(&t9.ps_cost, b, mp(&s.pos), k, mp(&s.d), mp(&s.tmp))
			for i in 0 ..< k {
				list_push(&t9.l1[tid], i64(s.b[i]) << 32 | i64(s.c[i]))
				list_push(&t9.l2[tid], i64(s.d[i]))
			}
		}
	}
}

t9_line_task :: proc "contextless" (tid: int) {
	s := scratch[tid]
	p := &parts[tid]
	parts_init(p, &arena[tid], size_of(T9_Tuple))
	for {
		b := take(&t9.ctr)
		if b < 0 {
			break
		}
		count := t9.l_partkey.dir[b].count
		for st: u32 = 0; st < count; st += VEC {
			n := min(count - st, VEC)
			unpack(&t9.l_partkey, b, st, n, mp(&s.a))
			k := semi(&t9.fpart, &t9.part, mp(&s.a), n, st, mp(&s.pos), mp(&s.b))
			if k == 0 {
				continue
			}
			unpack_sel(&t9.l_suppkey, b, mp(&s.pos), k, mp(&s.c), mp(&s.tmp))
			unpack_sel(&t9.l_orderkey, b, mp(&s.pos), k, mp(&s.d), mp(&s.tmp))
			unpack_sel(&t9.l_qty, b, mp(&s.pos), k, mp(&s.e), mp(&s.tmp))
			unpack_sel(&t9.l_ext, b, mp(&s.pos), k, mp(&s.f), mp(&s.tmp))
			unpack_sel(&t9.l_disc, b, mp(&s.pos), k, mp(&s.g), mp(&s.tmp))
			when SPECIAL {
				for i in 0 ..< k { // les cases des deux tables sont préchargées pour tout le vecteur
					prefetch(&t9.ps.cells[hash_key(i64(s.b[i]) << 32 | i64(s.c[i])) & t9.ps.mask])
					prefetch(&t9.supp.cells[hash_key(i64(s.c[i])) & t9.supp.mask])
				}
			}
			for i in 0 ..< k {
				cost := map_find(&t9.ps, i64(s.b[i]) << 32 | i64(s.c[i])).val
				nation := map_find(&t9.supp, i64(s.c[i])).val
				t := (^T9_Tuple)(parts_push(p, part_of(hash_key(i64(s.d[i])))))
				t.okey = s.d[i]
				t.nation = i32(nation)
				t.amount = i64(s.f[i]) * i64(100 - s.g[i]) - cost * i64(s.e[i])
			}
		}
	}
	parts_close(p)
}

t9_orders_task :: proc "contextless" (tid: int) {
	s := scratch[tid]
	p := &parts2[tid]
	parts_init(p, &arena[tid], size_of(T9_Order))
	for {
		b := take(&t9.ctr)
		if b < 0 {
			break
		}
		count := t9.o_orderkey.dir[b].count
		for st: u32 = 0; st < count; st += VEC {
			n := min(count - st, VEC)
			unpack(&t9.o_orderkey, b, st, n, mp(&s.a))
			unpack(&t9.o_orderdate, b, st, n, mp(&s.b))
			for i in 0 ..< n {
				s.h[i] = hash_key(i64(s.a[i]))
			}
			for i in 0 ..< n {
				t := (^T9_Order)(parts_push(p, part_of(s.h[i])))
				t.okey = s.a[i]
				t.date = s.b[i]
			}
		}
	}
	parts_close(p)
}

t9_join_task :: proc "contextless" (tid: int) {
	agg := &t9.agg[tid]
	map_init(agg, &arena[tid], 1024)
	for {
		k := take(&t9.ctr)
		if k < 0 {
			break
		}
		n := parts_count(&parts[0], u32(k))
		if n == 0 {
			continue
		}
		tu := arena_make(&arena[tid], T9_Tuple, n)
		next := arena_make(&arena[tid], i32, n)
		m: Map // commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande
		map_init(&m, &arena[tid], pow2_for(n))
		i: u64 = 0
		for th in 0 ..< nt {
			for ch := parts[th].head[k]; ch != nil; ch = ch.next {
				src := chunk_data(ch, T9_Tuple)
				for q in 0 ..< ch.used / size_of(T9_Tuple) {
					cell, fresh := map_upsert(&m, i64(src[q].okey))
					tu[i] = src[q]
					next[i] = fresh ? -1 : i32(cell.val)
					cell.val = i64(i)
					i += 1
				}
			}
		}
		for th in 0 ..< nt {
			for ch := parts2[th].head[k]; ch != nil; ch = ch.next {
				ord := chunk_data(ch, T9_Order)
				cnt := ch.used / size_of(T9_Order)
				for q in 0 ..< cnt {
					when SPECIAL {
						if q + AHEAD < cnt {
							prefetch(&m.cells[hash_key(i64(ord[q + AHEAD].okey)) & m.mask])
						}
					}
					cell := map_find(&m, i64(ord[q].okey))
					if cell == nil {
						continue
					}
					year := year_of(ord[q].date)
					for j := i32(cell.val); j >= 0; j = next[j] {
						a, _ := map_upsert(agg, i64(tu[j].nation) << 16 | year)
						a.val += tu[j].amount
					}
				}
			}
		}
	}
}

t9_open :: proc "contextless" () {
	t9.p_partkey = col_open("part", "p_partkey")
	t9.p_name = col_open("part", "p_name")
	t9.ps_partkey = col_open("partsupp", "ps_partkey")
	t9.ps_suppkey = col_open("partsupp", "ps_suppkey")
	t9.ps_cost = col_open("partsupp", "ps_supplycost")
	t9.s_suppkey = col_open("supplier", "s_suppkey")
	t9.s_nationkey = col_open("supplier", "s_nationkey")
	t9.n_nationkey = col_open("nation", "n_nationkey")
	t9.n_name = col_open("nation", "n_name")
	t9.l_partkey = col_open("lineitem", "l_partkey")
	t9.l_suppkey = col_open("lineitem", "l_suppkey")
	t9.l_orderkey = col_open("lineitem", "l_orderkey")
	t9.l_qty = col_open("lineitem", "l_quantity")
	t9.l_ext = col_open("lineitem", "l_extendedprice")
	t9.l_disc = col_open("lineitem", "l_discount")
	t9.o_orderkey = col_open("orders", "o_orderkey")
	t9.o_orderdate = col_open("orders", "o_orderdate")
}

T9_Row :: struct {
	name:      [^]u8,
	len:       u32,
	year, sum: i64,
}

t9_before :: proc(a, b: T9_Row) -> bool { // nom de la nation, puis année décroissante
	cmp := libc.memcmp(a.name, b.name, c.size_t(min(a.len, b.len)))
	if cmp != 0 {
		return cmp < 0
	}
	if a.len != b.len {
		return a.len < b.len
	}
	return a.year > b.year
}

t9_run :: proc() {
	a0 := &arena[0]
	s := scratch[0]
	counter_set(&t9.ctr, t9.p_name.nblocks)
	run(t9_part_task)
	n: u64 = 0
	for t in 0 ..< nt {
		n += t9.l1[t].n
	}
	map_init(&t9.part, a0, pow2_for(n))
	bloom_init(&t9.fpart, a0, n)
	for t in 0 ..< nt {
		for i in 0 ..< t9.l1[t].n {
			map_upsert(&t9.part, t9.l1[t].v[i])
			bloom_add(&t9.fpart, hash_key(t9.l1[t].v[i]))
		}
	}
	counter_set(&t9.ctr, t9.ps_partkey.nblocks)
	run(t9_ps_task)
	n = 0
	for t in 0 ..< nt {
		n += t9.l1[t].n
	}
	map_init(&t9.ps, a0, pow2_for(n))
	for t in 0 ..< nt {
		for i in 0 ..< t9.l1[t].n {
			cell, _ := map_upsert(&t9.ps, t9.l1[t].v[i])
			cell.val = t9.l2[t].v[i]
		}
	}
	map_init(&t9.supp, a0, pow2_for(t9.s_suppkey.nrows))
	for b in 0 ..< i64(t9.s_suppkey.nblocks) {
		count := t9.s_suppkey.dir[b].count
		for st: u32 = 0; st < count; st += VEC {
			m := min(count - st, VEC)
			unpack(&t9.s_suppkey, b, st, m, mp(&s.a))
			unpack(&t9.s_nationkey, b, st, m, mp(&s.b))
			for i in 0 ..< m {
				cell, _ := map_upsert(&t9.supp, i64(s.a[i]))
				cell.val = i64(s.b[i])
			}
		}
	}
	counter_set(&t9.ctr, t9.l_partkey.nblocks)
	run(t9_line_task)
	counter_set(&t9.ctr, t9.o_orderkey.nblocks)
	run(t9_orders_task)
	counter_set(&t9.ctr, NPART)
	run(t9_join_task)
	// fusion ; nation -> nom ; tri par nom puis année décroissante
	total: Map
	map_init(&total, a0, 1024)
	for t in 0 ..< nt {
		for j in 0 ..= t9.agg[t].mask {
			if t9.agg[t].cells[j].key != -1 {
				cell, _ := map_upsert(&total, t9.agg[t].cells[j].key)
				cell.val += t9.agg[t].cells[j].val
			}
		}
	}
	nat: Map
	map_init(&nat, a0, 64)
	unpack(&t9.n_nationkey, 0, 0, u32(t9.n_nationkey.nrows), mp(&s.a))
	unpack(&t9.n_name, 0, 0, u32(t9.n_name.nrows), mp(&s.b))
	for i in 0 ..< t9.n_nationkey.nrows {
		cell, _ := map_upsert(&nat, i64(s.a[i]))
		cell.val = i64(s.b[i])
	}
	rows := arena_make(a0, T9_Row, total.count + 1)
	nr := 0
	for j in 0 ..= total.mask {
		if total.cells[j].key != -1 {
			r := &rows[nr]
			nr += 1
			r.name, r.len = dict_entry(&t9.n_name, u64(map_find(&nat, total.cells[j].key >> 16).val))
			r.year = total.cells[j].key & 0xFFFF
			r.sum = total.cells[j].val
		}
	}
	slice.sort_by(rows[:nr], t9_before)
	for i in 0 ..< nr {
		out_bytes(rows[i].name, uint(rows[i].len))
		out_str("|")
		out_int(rows[i].year)
		out_str("|")
		out_int(rows[i].sum)
		out_str("\n")
	}
}

// ================================================================================================ T18 (TPC-H Q18)
KQ :: struct {
	key, qty: i32,
}

T18_Row :: struct {
	okey, cust, date, price, sum: i64,
	name:                         [^]u8,
	len:                          u32,
}

T18 :: struct {
	l_orderkey, l_qty, o_orderkey, o_custkey, o_orderdate, o_totalprice, c_custkey, c_name: Col,
	ctr:            Counter,
	l1, l2, l3, l4: [MAXT]List,
	big, cust:      Map,
	sums:           [MAXT]Map,
	fbig, fcust:    Bloom,
}

t18: T18

t18_scatter_task :: proc "contextless" (tid: int) { // lineitem réparti par commande
	s := scratch[tid]
	p := &parts[tid]
	parts_init(p, &arena[tid], size_of(KQ))
	for {
		b := take(&t18.ctr)
		if b < 0 {
			break
		}
		count := t18.l_orderkey.dir[b].count
		for st: u32 = 0; st < count; st += VEC {
			n := min(count - st, VEC)
			unpack(&t18.l_orderkey, b, st, n, mp(&s.a))
			unpack(&t18.l_qty, b, st, n, mp(&s.b))
			for i in 0 ..< n {
				s.h[i] = hash_key(i64(s.a[i]))
			}
			for i in 0 ..< n {
				t := (^KQ)(parts_push(p, part_of(s.h[i])))
				t.key = s.a[i]
				t.qty = s.b[i]
			}
		}
	}
	parts_close(p)
}

t18_agg_task :: proc "contextless" (tid: int) { // une partition : somme par commande ; garde celles de plus de 300
	list_init(&t18.l1[tid], &arena[tid])
	for {
		k := take(&t18.ctr)
		if k < 0 {
			break
		}
		m: Map
		map_init(&m, &arena[tid], pow2_start(parts_count(&parts[0], u32(k))))
		for th in 0 ..< nt {
			for ch := parts[th].head[k]; ch != nil; ch = ch.next {
				tu := chunk_data(ch, KQ)
				cnt := ch.used / size_of(KQ)
				for q in 0 ..< cnt {
					when SPECIAL {
						if q + AHEAD < cnt {
							prefetch(&m.cells[hash_key(i64(tu[q + AHEAD].key)) & m.mask])
						}
					}
					cell, _ := map_upsert(&m, i64(tu[q].key))
					cell.val += i64(tu[q].qty)
				}
			}
		}
		for j in 0 ..= m.mask {
			if m.cells[j].key != -1 && m.cells[j].val > 30000 {
				list_push(&t18.l1[tid], m.cells[j].key)
			}
		}
	}
}

t18_orders_task :: proc "contextless" (tid: int) { // commandes retenues : client, date, prix
	s := scratch[tid]
	list_init(&t18.l1[tid], &arena[tid])
	list_init(&t18.l2[tid], &arena[tid])
	list_init(&t18.l3[tid], &arena[tid])
	list_init(&t18.l4[tid], &arena[tid])
	for {
		b := take(&t18.ctr)
		if b < 0 {
			break
		}
		count := t18.o_orderkey.dir[b].count
		for st: u32 = 0; st < count; st += VEC {
			n := min(count - st, VEC)
			unpack(&t18.o_orderkey, b, st, n, mp(&s.a))
			k := semi(&t18.fbig, &t18.big, mp(&s.a), n, st, mp(&s.pos), mp(&s.b))
			if k == 0 {
				continue
			}
			unpack_sel(&t18.o_custkey, b, mp(&s.pos), k, mp(&s.c), mp(&s.tmp))
			unpack_sel(&t18.o_orderdate, b, mp(&s.pos), k, mp(&s.d), mp(&s.tmp))
			unpack_sel(&t18.o_totalprice, b, mp(&s.pos), k, mp(&s.e), mp(&s.tmp))
			for i in 0 ..< k {
				list_push(&t18.l1[tid], i64(s.b[i]))
				list_push(&t18.l2[tid], i64(s.c[i]))
				list_push(&t18.l3[tid], i64(s.d[i]))
				list_push(&t18.l4[tid], i64(s.e[i]))
			}
		}
	}
}

t18_cust_task :: proc "contextless" (tid: int) { // clients de ces commandes : position et longueur de leur nom
	s := scratch[tid]
	list_init(&t18.l1[tid], &arena[tid])
	list_init(&t18.l2[tid], &arena[tid])
	list_init(&t18.l3[tid], &arena[tid])
	for {
		b := take(&t18.ctr)
		if b < 0 {
			break
		}
		count := t18.c_custkey.dir[b].count
		pos := t18.c_name.dir[b].aux_off
		for st: u32 = 0; st < count; st += VEC {
			n := min(count - st, VEC)
			unpack(&t18.c_custkey, b, st, n, mp(&s.a))
			unpack(&t18.c_name, b, st, n, mp(&s.b))
			for i in 0 ..< n {
				h := hash_key(i64(s.a[i]))
				if bloom_test(&t18.fcust, h) && map_find_h(&t18.cust, i64(s.a[i]), h) != nil {
					list_push(&t18.l1[tid], i64(s.a[i]))
					list_push(&t18.l2[tid], i64(pos))
					list_push(&t18.l3[tid], i64(s.b[i]))
				}
				pos += u64(s.b[i])
			}
		}
	}
}

t18_sum_task :: proc "contextless" (tid: int) { // lineitem des commandes retenues : somme des quantités
	s := scratch[tid]
	m := &t18.sums[tid]
	map_init(m, &arena[tid], 1024)
	for {
		b := take(&t18.ctr)
		if b < 0 {
			break
		}
		count := t18.l_orderkey.dir[b].count
		for st: u32 = 0; st < count; st += VEC {
			n := min(count - st, VEC)
			unpack(&t18.l_orderkey, b, st, n, mp(&s.a))
			k := semi(&t18.fbig, &t18.big, mp(&s.a), n, st, mp(&s.pos), mp(&s.b))
			if k == 0 {
				continue
			}
			unpack_sel(&t18.l_qty, b, mp(&s.pos), k, mp(&s.c), mp(&s.tmp))
			for i in 0 ..< k {
				cell, _ := map_upsert(m, i64(s.b[i]))
				cell.val += i64(s.c[i])
			}
		}
	}
}

t18_open :: proc "contextless" () {
	t18.l_orderkey = col_open("lineitem", "l_orderkey")
	t18.l_qty = col_open("lineitem", "l_quantity")
	t18.o_orderkey = col_open("orders", "o_orderkey")
	t18.o_custkey = col_open("orders", "o_custkey")
	t18.o_orderdate = col_open("orders", "o_orderdate")
	t18.o_totalprice = col_open("orders", "o_totalprice")
	t18.c_custkey = col_open("customer", "c_custkey")
	t18.c_name = col_open("customer", "c_name")
}

t18_before :: proc(a, b: T18_Row) -> bool { // prix décroissant, date, commande
	if a.price != b.price {
		return a.price > b.price
	}
	if a.date != b.date {
		return a.date < b.date
	}
	return a.okey < b.okey
}

t18_run :: proc() {
	a0 := &arena[0]
	// 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
	counter_set(&t18.ctr, t18.l_orderkey.nblocks)
	run(t18_scatter_task)
	counter_set(&t18.ctr, NPART)
	run(t18_agg_task)
	n: u64 = 0
	for t in 0 ..< nt {
		n += t18.l1[t].n
	}
	map_init(&t18.big, a0, pow2_for(n))
	bloom_init(&t18.fbig, a0, n)
	for t in 0 ..< nt {
		for i in 0 ..< t18.l1[t].n {
			map_upsert(&t18.big, t18.l1[t].v[i])
			bloom_add(&t18.fbig, hash_key(t18.l1[t].v[i]))
		}
	}
	// 4. leurs lignes dans orders
	counter_set(&t18.ctr, t18.o_orderkey.nblocks)
	run(t18_orders_task)
	rows := arena_make(a0, T18_Row, n + 1)
	nr := 0
	map_init(&t18.cust, a0, pow2_for(n))
	bloom_init(&t18.fcust, a0, n)
	for t in 0 ..< nt {
		for i in 0 ..< t18.l1[t].n {
			rows[nr] = T18_Row{t18.l1[t].v[i], t18.l2[t].v[i], t18.l3[t].v[i], t18.l4[t].v[i], 0, nil, 0}
			nr += 1
			map_upsert(&t18.cust, t18.l2[t].v[i])
			bloom_add(&t18.fcust, hash_key(t18.l2[t].v[i]))
		}
	}
	// 5. leurs clients ; 6. leurs lignes dans lineitem
	counter_set(&t18.ctr, t18.c_custkey.nblocks)
	run(t18_cust_task)
	name: Map // client -> rang dans les listes des fils
	map_init(&name, a0, pow2_for(n))
	pos, lens: List
	list_init(&pos, a0)
	list_init(&lens, a0)
	for t in 0 ..< nt {
		for i in 0 ..< t18.l1[t].n {
			cell, _ := map_upsert(&name, t18.l1[t].v[i])
			cell.val = i64(pos.n)
			list_push(&pos, t18.l2[t].v[i])
			list_push(&lens, t18.l3[t].v[i])
		}
	}
	counter_set(&t18.ctr, t18.l_orderkey.nblocks)
	run(t18_sum_task)
	for i in 0 ..< nr {
		for t in 0 ..< nt {
			cell := map_find(&t18.sums[t], rows[i].okey)
			if cell != nil {
				rows[i].sum += cell.val
			}
		}
		j := map_find(&name, rows[i].cust).val
		rows[i].name = t18.c_name.aux[pos.v[j]:]
		rows[i].len = u32(lens.v[j])
	}
	slice.sort_by(rows[:nr], t18_before)
	for i in 0 ..< min(nr, 100) {
		out_bytes(rows[i].name, uint(rows[i].len))
		for v in ([5]i64{rows[i].cust, rows[i].okey, rows[i].date, rows[i].price, rows[i].sum}) {
			out_str("|")
			out_int(v)
		}
		out_str("\n")
	}
}

// ================================================================================================ TS (tri de orders)
// Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
// bits hauts, date sur les 16 bits bas), puis clé de commande.
TS_RANKS :: 10_000 // rangs par ligne du résultat

TS_Tuple :: struct {
	key, okey: i64,
}

TS :: struct {
	price, date, okey: Col,
	ctr:               Counter,
	pmax, total:       i64,
	nblocks:           i64,
	shift:             uint, // partition : écart au prix maximal >> shift
	base:              [NPART]u64, // rang de départ de chaque partition
	sum, lkey, lokey:  [MAXT][^]i64, // par fil et par bloc de rangs : somme, dernière ligne
}

ts: TS

ts_scatter_task :: proc "contextless" (tid: int) { // tuples répartis par plages de prix
	s := scratch[tid]
	p := &parts[tid]
	parts_init(p, &arena[tid], size_of(TS_Tuple))
	for {
		b := take(&ts.ctr)
		if b < 0 {
			break
		}
		count := ts.price.dir[b].count
		for st: u32 = 0; st < count; st += VEC {
			n := min(count - st, VEC)
			unpack(&ts.price, b, st, n, mp(&s.a))
			unpack(&ts.date, b, st, n, mp(&s.b))
			unpack(&ts.okey, b, st, n, mp(&s.c))
			for i in 0 ..< n {
				s.x[i] = ts.pmax - i64(s.a[i])
			}
			for i in 0 ..< n {
				t := (^TS_Tuple)(parts_push(p, u32(s.x[i] >> ts.shift)))
				t.key = s.x[i] << 16 | i64(s.b[i])
				t.okey = i64(s.c[i])
			}
		}
	}
	parts_close(p)
}

ts_less :: #force_inline proc "contextless" (a, b: TS_Tuple) -> bool {
	return a.key < b.key || (a.key == b.key && a.okey < b.okey)
}

// Tri d'une partition (SPEC 4.8), paramétré par le type et par la comparaison, connue à la compilation.
quick_sort :: proc "contextless" ($T: typeid, $less: proc "contextless" (a, b: T) -> bool, first: [^]T, count: int) {
	a := first
	n := count
	for n > 24 {
		m, l := n / 2, n - 1
		if less(a[m], a[0]) {
			a[0], a[m] = a[m], a[0]
		}
		if less(a[l], a[0]) {
			a[0], a[l] = a[l], a[0]
		}
		if less(a[l], a[m]) {
			a[m], a[l] = a[l], a[m]
		}
		pivot := a[m]
		i, j := 0, n - 1
		for {
			for i += 1; less(a[i], pivot); i += 1 {}
			for j -= 1; less(pivot, a[j]); j -= 1 {}
			if i >= j {
				break
			}
			a[i], a[j] = a[j], a[i]
		}
		left := j + 1 // a[:left] <= pivot <= a[left:n]
		if left < n - left {
			quick_sort(T, less, a, left)
			a = a[left:]
			n -= left
		} else {
			quick_sort(T, less, a[left:], n - left)
			n = left
		}
	}
	for i in 1 ..< n {
		x := a[i]
		j := i
		for ; j > 0 && less(x, a[j - 1]); j -= 1 {
			a[j] = a[j - 1]
		}
		a[j] = x
	}
}

ts_sort_task :: proc "contextless" (tid: int) { // une partition : recopiée, triée, puis parcourue avec ses rangs
	a := &arena[tid]
	sum := arena_make(a, i64, u64(ts.nblocks))
	lkey := arena_make(a, i64, u64(ts.nblocks))
	lokey := arena_make(a, i64, u64(ts.nblocks))
	ts.sum[tid], ts.lkey[tid], ts.lokey[tid] = sum, lkey, lokey
	for b in 0 ..< ts.nblocks {
		sum[b] = 0
		lokey[b] = -1
	}
	for {
		k := take(&ts.ctr)
		if k < 0 {
			break
		}
		n := int(parts_count(&parts[0], u32(k)))
		if n == 0 {
			continue
		}
		tu := arena_make(a, TS_Tuple, u64(n))
		i := 0
		for th in 0 ..< nt {
			for ch := parts[th].head[k]; ch != nil; ch = ch.next {
				v := chunk_data(ch, TS_Tuple)
				for q in 0 ..< int(ch.used / size_of(TS_Tuple)) {
					tu[i] = v[q]
					i += 1
				}
			}
		}
		quick_sort(TS_Tuple, ts_less, tu, n)
		r := i64(ts.base[k]) // rang de la ligne qui précède la partition
		for q in 0 ..< n {
			r += 1
			b := (r - 1) / TS_RANKS
			sum[b] += r * (tu[q].okey % 1000)
			if r % TS_RANKS == 0 || r == ts.total {
				lkey[b] = tu[q].key
				lokey[b] = tu[q].okey
			}
		}
	}
}

ts_open :: proc "contextless" () {
	ts.price = col_open("orders", "o_totalprice")
	ts.date = col_open("orders", "o_orderdate")
	ts.okey = col_open("orders", "o_orderkey")
	pmin := max(i64)
	ts.pmax = min(i64)
	for b in 0 ..< ts.price.nblocks { // bornes du prix : cartes de zones
		pmin = min(pmin, ts.price.dir[b].min)
		ts.pmax = max(ts.pmax, ts.price.dir[b].max)
	}
	ts.total = i64(ts.price.nrows)
	ts.nblocks = (ts.total + TS_RANKS - 1) / TS_RANKS
	for ts.shift = 0; (ts.pmax - pmin) >> ts.shift >= NPART; ts.shift += 1 {}
}

ts_run :: proc "contextless" () {
	counter_set(&ts.ctr, ts.price.nblocks)
	run(ts_scatter_task)
	rank: u64 = 0
	for k in 0 ..< u32(NPART) {
		ts.base[k] = rank
		rank += parts_count(&parts[0], k)
	}
	counter_set(&ts.ctr, NPART)
	run(ts_sort_task)
	for b in 0 ..< ts.nblocks {
		sum, key, okey: i64 = 0, 0, -1
		for t in 0 ..< nt {
			sum += ts.sum[t][b]
			if ts.lokey[t][b] >= 0 {
				key = ts.lkey[t][b]
				okey = ts.lokey[t][b]
			}
		}
		for v in ([4]i64{min((b + 1) * TS_RANKS, ts.total), okey, ts.pmax - (key >> 16), key & 0xFFFF}) {
			out_int(v)
			out_str("|")
		}
		out_int(sum)
		out_str("\n")
	}
}

// ================================================================================================ C4
C4 :: struct {
	uid:    Col,
	ctr:    Counter,
	count:  [MAXT][8]u64,
	minus1: [MAXT][16]i32,
}

c4: C4

c4_scatter_task :: proc "contextless" (tid: int) {
	s := scratch[tid]
	p := &parts[tid]
	parts_init(p, &arena[tid], 8)
	for {
		b := take(&c4.ctr)
		if b < 0 {
			break
		}
		count := c4.uid.dir[b].count
		v := ([^]i64)(block_words(&c4.uid, b)) // 64 bits : valeurs telles quelles
		for st: u32 = 0; st < count; st += VEC {
			n := min(count - st, VEC)
			for i in 0 ..< n {
				s.h[i] = hash_key(v[st + i])
			}
			for i in 0 ..< n {
				(^i64)(parts_push(p, part_of(s.h[i])))^ = v[st + i]
			}
		}
	}
	parts_close(p)
}

c4_count_task :: proc "contextless" (tid: int) {
	count: u64 = 0
	minus1: i32 = 0
	for {
		k := take(&c4.ctr)
		if k < 0 {
			break
		}
		m: Map
		map_init(&m, &arena[tid], pow2_start(parts_count(&parts[0], u32(k))))
		for th in 0 ..< nt {
			for ch := parts[th].head[k]; ch != nil; ch = ch.next {
				v := chunk_data(ch, i64)
				cnt := ch.used / 8
				for q in 0 ..< cnt {
					when SPECIAL {
						if q + AHEAD < cnt {
							prefetch(&m.cells[hash_key(v[q + AHEAD]) & m.mask])
						}
					}
					if v[q] == -1 {
						minus1 = 1 // la valeur qui marque les cases vides est comptée à part
					} else {
						map_upsert(&m, v[q])
					}
				}
			}
		}
		count += m.count
	}
	c4.count[tid][0] = count
	c4.minus1[tid][0] = minus1
}

c4_open :: proc "contextless" () {
	c4.uid = col_open("hits", "UserID")
}

c4_run :: proc "contextless" () {
	counter_set(&c4.ctr, c4.uid.nblocks)
	run(c4_scatter_task)
	counter_set(&c4.ctr, NPART)
	run(c4_count_task)
	count: u64 = 0
	minus1: i32 = 0
	for t in 0 ..< nt {
		count += c4.count[t][0]
		minus1 |= c4.minus1[t][0]
	}
	out_int(i64(count) + i64(minus1))
	out_str("\n")
}

// ================================================================================================ agrégations par chaîne
// C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
// fil garde ses dix premiers groupes.
STuple :: struct {
	hash:     u64,
	ikey:     i64,
	ref:      u64,
	len, pad: u32,
}

CS :: struct {
	str, uid, counter, date, dch, refresh: Col,
	ctr:    Counter,
	mode:   int, // 12, 16, 33, 36
	lo, hi: i32,
	top:    [MAXT]Top10,
}

cs: CS

cs_scatter_task :: proc "contextless" (tid: int) {
	s := scratch[tid]
	p := &parts[tid]
	parts_init(p, &arena[tid], size_of(STuple))
	bytes := cs.str.aux
	for {
		b := take(&cs.ctr)
		if b < 0 {
			break
		}
		count := cs.str.dir[b].count
		if cs.mode == 36 { // cartes de zones : compteur et date
			ec, ed := &cs.counter.dir[b], &cs.date.dir[b]
			if ec.min > 62 || ec.max < 62 || ed.max < i64(cs.lo) || ed.min > i64(cs.hi) {
				continue
			}
		}
		uid: [^]i64 = cs.mode == 16 ? ([^]i64)(block_words(&cs.uid, b)) : nil
		pos := cs.str.dir[b].aux_off
		for st: u32 = 0; st < count; st += VEC {
			n := min(count - st, VEC)
			unpack(&cs.str, b, st, n, mp(&s.a)) // longueurs
			for i in 0 ..< n {
				s.x[i] = i64(pos)
				pos += u64(s.a[i])
			}
			k: u32 = 0
			if cs.mode == 36 {
				unpack(&cs.counter, b, st, n, mp(&s.b))
				k = sel_between(mp(&s.b), n, 62, 62, st, mp(&s.pos))
				if k == 0 {
					continue
				}
				unpack_sel(&cs.date, b, mp(&s.pos), k, mp(&s.c), mp(&s.tmp))
				unpack_sel(&cs.dch, b, mp(&s.pos), k, mp(&s.d), mp(&s.tmp))
				unpack_sel(&cs.refresh, b, mp(&s.pos), k, mp(&s.e), mp(&s.tmp))
				k2: u32 = 0
				for i in 0 ..< k {
					j := u32(s.pos[i]) - st
					s.sel[k2] = i32(j)
					k2 += u32(s.c[i] >= cs.lo) & u32(s.c[i] <= cs.hi) & u32(s.d[i] == 0) & u32(s.e[i] == 0) & u32(s.a[j] > 0)
				}
				k = k2
			} else if cs.mode == 12 {
				k = sel_between(mp(&s.a), n, 1, max(i32), 0, mp(&s.sel))
			} else {
				for i in 0 ..< n {
					s.sel[i] = i32(i)
				}
				k = n
			}
			for j in 0 ..< k {
				i := s.sel[j]
				s.h[j] = hash_bytes(bytes[s.x[i]:], u32(s.a[i]))
			}
			if uid != nil {
				for j in 0 ..< k {
					h := hash64(s.h[j] ~ (u64(uid[st + u32(s.sel[j])]) * K2))
					s.h[j] = h != 0 ? h : 1
				}
			}
			for j in 0 ..< k {
				i := u32(s.sel[j])
				t := (^STuple)(parts_push(p, part_of(s.h[j])))
				t.hash = s.h[j]
				t.ikey = uid != nil ? uid[st + i] : 0
				t.ref = u64(s.x[i])
				t.len = u32(s.a[i])
			}
		}
	}
	parts_close(p)
}

cs_agg_task :: proc "contextless" (tid: int) {
	top := &cs.top[tid]
	top.n = 0
	for {
		k := take(&cs.ctr)
		if k < 0 {
			break
		}
		m: SMap
		smap_init(&m, &arena[tid], pow2_start(parts_count(&parts[0], u32(k))), cs.str.aux)
		for th in 0 ..< nt {
			for ch := parts[th].head[k]; ch != nil; ch = ch.next {
				tu := chunk_data(ch, STuple)
				cnt := ch.used / size_of(STuple)
				for q in 0 ..< cnt {
					when SPECIAL {
						if q + AHEAD < cnt {
							// à AHEAD tuples : la case et les octets du tuple ; à mi-distance : les octets de la case
							prefetch(&m.cells[tu[q + AHEAD].hash & m.mask])
							prefetch(&m.bytes[tu[q + AHEAD].ref])
							cell := &m.cells[tu[q + AHEAD / 2].hash & m.mask]
							if cell.hash == tu[q + AHEAD / 2].hash {
								prefetch(&m.bytes[cell.ref])
							}
						}
					}
					smap_add(&m, tu[q].hash, tu[q].ikey, tu[q].ref, tu[q].len)
				}
			}
		}
		for j in 0 ..= m.mask {
			if m.cells[j].hash != 0 {
				top_add(top, Top{m.cells[j].count, m.cells[j].len, m.cells[j].ikey, m.cells[j].ref})
			}
		}
	}
}

cs_open :: proc "contextless" (mode: int) {
	cs.mode = mode
	cs.str = col_open("hits", mode == 12 || mode == 16 ? "SearchPhrase" : "URL")
	if mode == 16 {
		cs.uid = col_open("hits", "UserID")
	}
	if mode == 36 {
		cs.counter = col_open("hits", "CounterID")
		cs.date = col_open("hits", "EventDate")
		cs.dch = col_open("hits", "DontCountHits")
		cs.refresh = col_open("hits", "IsRefresh")
		cs.lo = days_from_civil(2013, 7, 1)
		cs.hi = days_from_civil(2013, 7, 31)
	}
}

cs_run :: proc "contextless" () {
	counter_set(&cs.ctr, cs.str.nblocks)
	run(cs_scatter_task)
	top_bytes = cs.str.aux
	counter_set(&cs.ctr, NPART)
	run(cs_agg_task)
	all: Top10
	for t in 0 ..< nt {
		for i in 0 ..< cs.top[t].n {
			top_add(&all, cs.top[t].t[i])
		}
	}
	for i in 0 ..< all.n {
		if cs.mode == 16 {
			out_int(all.t[i].ikey)
			out_str("|")
		}
		out_bytes(&cs.str.aux[all.t[i].ref], uint(all.t[i].len))
		out_str("|")
		out_int(i64(all.t[i].count))
		out_str("\n")
	}
}

// ================================================================================================ C20
C20 :: struct {
	url:   Col,
	ctr:   Counter,
	count: [MAXT][8]u64,
}

c20: C20

c20_task :: proc "contextless" (tid: int) {
	s := scratch[tid]
	count: u64 = 0
	for {
		b := take(&c20.ctr)
		if b < 0 {
			break
		}
		nbytes := block_lengths(&c20.url, b, mp(&s.len))
		count += u64(search_block(c20.url.aux[c20.url.dir[b].aux_off:], nbytes, mp(&s.len), "google", mp(&s.rows)))
	}
	c20.count[tid][0] = count
}

c20_open :: proc "contextless" () {
	c20.url = col_open("hits", "URL")
}

c20_run :: proc "contextless" () {
	counter_set(&c20.ctr, c20.url.nblocks)
	run(c20_task)
	count: u64 = 0
	for t in 0 ..< nt {
		count += c20.count[t][0]
	}
	out_int(i64(count))
	out_str("\n")
}

// ================================================================================================ VK
// Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
// de la base. Morceaux de VEC vecteurs de base, par tranches de VK_TILE vecteurs : les normes de la tranche, puis la
// tranche, transposée une fois (SPEC, 4.9), et les distances de chaque requête à ses vecteurs : norme de la requête +
// norme du vecteur - 2 x produit. Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par
// (distance, identifiant). Les normes passent par Dots, du niveau : produits annoncés (dots_prepare), puis demandés
// un à un (dots_at).
Near :: struct {
	d:  f32,
	id: i32,
}

VK :: struct {
	base, query: Col,
	bv, qv, qn:  [^]f32,
	nq:          int,
	best:        [^]Near,
	ctr:         Counter,
}

vk: VK

near_before :: #force_inline proc "contextless" (d: f32, id: i32, x: ^Near) -> bool {
	return d < x.d || (d == x.d && id < x.id)
}

near_insert :: #force_inline proc "contextless" (b: [^]Near, d: f32, id: i32) {
	j := VK_K - 1
	for ; j > 0 && near_before(d, id, &b[j - 1]); j -= 1 {
		b[j] = b[j - 1]
	}
	b[j] = Near{d, id}
}

near_clear :: proc "contextless" (b: [^]Near, n: int) {
	for i in 0 ..< n {
		b[i] = Near{max(f32), max(i32)}
	}
}

// Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id, devant ses dix
// meilleurs. Si toutes dépassent celle du dixième, rien à faire : un compte au niveau portable, le masque d'une
// comparaison au niveau spécialisé. Sinon elles sont présentées dans l'ordre des identifiants, comme si les vecteurs
// étaient venus un par un.
vk_offer :: #force_inline proc "contextless" (#no_alias dist: [^]f32, n: int, id: i32, #no_alias b: [^]Near) {
	when SPECIAL {
		m := vk_mask(dist, b[VK_K - 1].d)
		if n < 64 {
			m &= (u64(1) << uint(n)) - 1
		}
		for ; m != 0; m &= m - 1 {
			i := int(intrinsics.count_trailing_zeros(m))
			if near_before(dist[i], id + i32(i), &b[VK_K - 1]) {
				near_insert(b, dist[i], id + i32(i))
			}
		}
	} else {
		if vk_reach(dist, b[VK_K - 1].d) == 0 {
			return
		}
		for i in 0 ..< n {
			if near_before(dist[i], id + i32(i), &b[VK_K - 1]) {
				near_insert(b, dist[i], id + i32(i))
			}
		}
	}
}

vk_task :: proc "contextless" (tid: int) {
	best := vk.best[tid * vk.nq * VK_K:]
	near_clear(best, vk.nq * VK_K)
	// Dans l'arène, alignées sur 64 octets : en variables locales elles ne le sont pas, et une lecture sur deux du
	// noyau était à cheval sur deux lignes de cache (docs/V7.md, 52).
	norm := arena_make(&arena[tid], f32, VK_TILE)
	tile := arena_make(&arena[tid], f32, VK_DIM * VK_TILE) // la tranche transposée : 32 Kio
	dist := arena_make(&arena[tid], f32, VK_FRONT * VK_TILE)
	dots: Dots = ---
	for {
		m := take(&vk.ctr)
		if m < 0 {
			break
		}
		row := int(m) * VEC
		n := min(int(vk.base.nrows) - row, VEC)
		for t := 0; t < n; t += VK_TILE { // tranche de vecteurs qui tient dans le cache de premier niveau
			tn := min(n - t, VK_TILE)
			v := vk.bv[(row + t) * VK_DIM:]
			id := i32(row + t)
			dots_prepare(&dots, v, VK_DIM, v, tn) // normes : chaque vecteur avec lui-même
			for i in 0 ..< tn {
				norm[i] = dots_at(&dots, i)
			}
			for i in tn ..< VK_TILE { // tranche incomplète : normes des zéros
				norm[i] = 0
			}
			vk_transpose(v, tn, &tile[0])
			q := 0
			for ; q + VK_FRONT <= vk.nq; q += VK_FRONT {
				vk_front(&tile[0], vk.qv[q * VK_DIM:], &norm[0], vk.qn[q:], &dist[0])
				for z in 0 ..< VK_FRONT {
					vk_offer(&dist[z * VK_TILE], tn, id, best[(q + z) * VK_K:])
				}
			}
			for ; q < vk.nq; q += 1 {
				vk_one(&tile[0], vk.qv[q * VK_DIM:], &norm[0], vk.qn[q:], &dist[0])
				vk_offer(&dist[0], tn, id, best[q * VK_K:])
			}
		}
	}
}

vk_open :: proc "contextless" () {
	vk.base = col_open("base", "vec")
	vk.query = col_open("query", "vec")
	if vk.base.kind != 3 || vk.query.kind != 3 || vk.base.aux_count != VK_DIM || vk.query.aux_count != VK_DIM {
		die("vecteurs")
	}
	vk.bv = ([^]f32)(vk.base.data)
	vk.qv = ([^]f32)(vk.query.data)
	vk.nq = int(vk.query.nrows)
	vk.qn = ([^]f32)(huge_alloc(uint(vk.nq) * size_of(f32)))
	vk.best = ([^]Near)(huge_alloc(uint(nt * vk.nq * VK_K) * size_of(Near)))
}

vk_run :: proc "contextless" () {
	dots: Dots = ---
	for o := 0; o < vk.nq; o += VK_TILE { // normes des requêtes
		m := min(vk.nq - o, VK_TILE)
		x := vk.qv[o * VK_DIM:]
		dots_prepare(&dots, x, VK_DIM, x, m)
		for i in 0 ..< m {
			vk.qn[o + i] = dots_at(&dots, i)
		}
	}
	counter_set(&vk.ctr, (vk.base.nrows + VEC - 1) / VEC)
	run(vk_task)
	for q in 0 ..< vk.nq { // fusion des dix meilleurs de chaque fil
		top: [VK_K]Near
		near_clear(&top[0], VK_K)
		for t in 0 ..< nt {
			b := vk.best[(t * vk.nq + q) * VK_K:]
			for j in 0 ..< VK_K {
				if near_before(b[j].d, b[j].id, &top[VK_K - 1]) {
					near_insert(&top[0], b[j].d, b[j].id)
				}
			}
		}
		for j in 0 ..< VK_K {
			if top[j].id != max(i32) {
				out_int(i64(q))
				out_str("|")
				out_int(i64(j + 1))
				out_str("|")
				out_int(i64(top[j].id))
				out_str("|")
				out_int(i64(top[j].d))
				out_str("\n")
			}
		}
	}
}

// ================================================================================================ principal
main :: proc() {
	args := runtime.args__
	if len(args) < 5 {
		die("usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]")
	}
	q := args[1]
	nt = int(libc.atoi(args[2]))
	reps := int(libc.atoi(args[3]))
	data_dir = args[4]
	print := len(args) > 5 && string(args[5]) == "--print"
	if nt < 1 || nt > MAXT {
		die("nombre de fils")
	}
	for y in 0 ..< 200 {
		year_start[y] = days_from_civil(1970 + y, 1, 1)
	}
	level_init()
	for t in 0 ..< nt {
		scratch[t] = (^Scratch)(huge_alloc(size_of(Scratch)))
	}
	runq: proc()
	switch string(q) {
	case "t1":
		t1_open()
		runq = proc() {t1_run()}
	case "t6":
		t6_open()
		runq = proc() {t6_run()}
	case "t9":
		t9_open()
		runq = t9_run
	case "t18":
		t18_open()
		runq = t18_run
	case "ts":
		ts_open()
		runq = proc() {ts_run()}
	case "c4":
		c4_open()
		runq = proc() {c4_run()}
	case "c12":
		cs_open(12)
		runq = proc() {cs_run()}
	case "c16":
		cs_open(16)
		runq = proc() {cs_run()}
	case "c33":
		cs_open(33)
		runq = proc() {cs_run()}
	case "c36":
		cs_open(36)
		runq = proc() {cs_run()}
	case "c20":
		c20_open()
		runq = proc() {c20_run()}
	case "vk":
		vk_open()
		runq = proc() {vk_run()}
	case:
		die("requête inconnue")
	}
	pool_start(nt)
	for r in 0 ..< reps {
		for t in 0 ..< nt {
			arena_reset(&arena[t])
		}
		res_len = 0
		t0 := time.tick_now()
		runq()
		dt := time.duration_seconds(time.tick_since(t0))
		libc.printf("RESULT;%s;%s;%d;%d;%.6f;%016llx\n", q, cstring(LEVEL), c.int(nt), c.int(r), dt, fnv1a(res, res_len))
		if print && r == reps - 1 {
			libc.fwrite(res, 1, c.size_t(res_len), libc.stdout)
		}
		libc.fflush(libc.stdout)
	}
}
