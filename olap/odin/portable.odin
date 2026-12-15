// v7 : niveau portable des primitives du banc OLAP en Odin (olap/SPEC.md, 7) : aucune vectorisation explicite, aucune
// construction propre à une famille de processeurs.
package olap

import "base:intrinsics"

when !SPECIAL {

	LEVEL :: "p"
	SEARCH_STEP :: 0

	level_init :: proc "contextless" () {}

	prefetch :: #force_inline proc "contextless" (p: rawptr) {}

	search_candidates :: proc "contextless" (p: [^]u8, m: u64, c0, c1: u8) -> u64 {
		return 0
	}

	unpack_bits :: unpack_bits_portable

	// Deltas : out porte les écarts d'un vecteur ; il reçoit ses valeurs, la première étant celle du jalon.
	prefix_sum :: #force_inline proc "contextless" (out: [^]i32, n: u32, first: i32) {
		v := u32(first)
		out[0] = first
		for i in 1 ..< n {
			v += u32(out[i])
			out[i] = i32(v)
		}
	}

	// Produits scalaires d'une tranche de VK, en simple précision, en deux temps : les seize voies de chaque produit,
	// écrites en mémoire (dots_prepare), puis leur réduction au moment où le produit est demandé (dots_at). Écrits
	// ensemble, comme dans la référence, les deux temps sont vus d'un bloc par le compilateur, qui part alors de la
	// dernière addition et n'assemble que des registres de deux voies (VK : 2,1 s).
	Dots :: struct {
		lanes: [16 * VK_TILE]f32,
	}

	// Les voies des n produits de a + i x astep et de b + i x VK_DIM (astep nul : un même vecteur devant chacun de
	// ceux de b). La composante k va à l'accumulateur k mod 16 ; la multiplication et l'addition sont fusionnées.
	// Les voies sont écrites sans recouvrir les vecteurs lus, et la procédure est intégrée à son appelant : quand
	// astep y est nul, le compilateur garde le vecteur a dans des registres d'un produit à l'autre.
	dot_lanes :: #force_inline proc "contextless" (a: [^]f32, astep: int, b: [^]f32, n: int, #no_alias lanes: [^]f32) {
		for i in 0 ..< n {
			x := a[i * astep:]
			y := b[i * VK_DIM:]
			s: [16]f32
			for k := 0; k < VK_DIM; k += 16 {
				for j in 0 ..< 16 {
					s[j] = intrinsics.fused_mul_add(x[k + j], y[k + j], s[j])
				}
			}
			(^[16]f32)(&lanes[i * 16])^ = s
		}
	}

	// n <= VK_TILE.
	dots_prepare :: #force_inline proc "contextless" (d: ^Dots, a: [^]f32, astep: int, b: [^]f32, n: int) {
		dot_lanes(a, astep, b, n, &d.lanes[0])
	}

	// Le produit de rang i : réduction par moitiés de ses seize voies (les voies j et j + h s'additionnent).
	dots_at :: #force_inline proc "contextless" (d: ^Dots, i: int) -> f32 {
		s := (^[16]f32)(&d.lanes[i * 16])^
		for h := 8; h >= 1; h /= 2 {
			for j in 0 ..< h {
				s[j] += s[j + h]
			}
		}
		return s[0]
	}

	// Tranche transposée de VK (SPEC, 4.9) : t porte les VK_TILE vecteurs d'une tranche composante par composante, la
	// ligne k étant la composante k des vecteurs. Une tranche de n vecteurs seulement est complétée par des zéros. La
	// copie va ligne par ligne, écritures à la suite, comme dans la référence.
	VK_FRONT :: 2 // requêtes menées de front devant une tranche

	vk_transpose :: proc "contextless" (#no_alias v: [^]f32, n: int, #no_alias t: [^]f32) {
		if n == VK_TILE { // tranche complète, sans test par valeur : le test fait prendre des masques de 512 bits
			for k in 0 ..< VK_DIM {
				for j in 0 ..< VK_TILE {
					t[k * VK_TILE + j] = v[j * VK_DIM + k]
				}
			}
			return
		}
		for k in 0 ..< VK_DIM {
			for j in 0 ..< VK_TILE {
				t[k * VK_TILE + j] = v[j * VK_DIM + k] if j < n else 0
			}
		}
	}

	// Distances d'une requête, puis de deux menées de front, aux vecteurs de la tranche. Chaque composante de la
	// requête multiplie une ligne de t ; les accumulateurs sont les produits scalaires : ni voies ni réduction, et la
	// boucle sur j se vectorise sans réordonner d'additions. À deux requêtes, chaque ligne, lue une fois, sert les deux.
	vk_one :: proc "contextless" (#no_alias t, q, norm, qn, dist: [^]f32) {
		a: [VK_TILE]f32
		for k in 0 ..< VK_DIM {
			x := q[k]
			for j in 0 ..< VK_TILE {
				a[j] = intrinsics.fused_mul_add(x, t[k * VK_TILE + j], a[j])
			}
		}
		for j in 0 ..< VK_TILE {
			dist[j] = qn[0] + norm[j] - 2 * a[j]
		}
	}

	vk_front :: proc "contextless" (#no_alias t, q, norm, qn, dist: [^]f32) {
		a, b: [VK_TILE]f32
		for k in 0 ..< VK_DIM {
			x, y := q[k], q[VK_DIM + k]
			for j in 0 ..< VK_TILE {
				a[j] = intrinsics.fused_mul_add(x, t[k * VK_TILE + j], a[j])
				b[j] = intrinsics.fused_mul_add(y, t[k * VK_TILE + j], b[j])
			}
		}
		for j in 0 ..< VK_TILE {
			dist[j] = qn[0] + norm[j] - 2 * a[j]
			dist[VK_TILE + j] = qn[1] + norm[j] - 2 * b[j]
		}
	}

	// Nombre de distances de la tranche qui ne dépassent pas w : nul presque toujours, et la boucle se vectorise.
	vk_reach :: #force_inline proc "contextless" (dist: [^]f32, w: f32) -> (c: u32) {
		for j in 0 ..< VK_TILE {
			c += u32(dist[j] <= w)
		}
		return
	}

	// Sélection. Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises ; sans branchement.
	sel_between :: #force_inline proc "contextless" (v: [^]i32, n: u32, lo, hi: i32, base: u32, pos: [^]i32) -> u32 {
		k: u32 = 0
		for i in 0 ..< n {
			pos[k] = i32(base + i)
			k += u32(v[i] >= lo) & u32(v[i] <= hi)
		}
		return k
	}

	// Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
	keep_between :: #force_inline proc "contextless" (
		v, pos_in, pay_in: [^]i32,
		n: u32,
		lo, hi: i32,
		pos_out, pay_out: [^]i32,
	) -> u32 {
		k: u32 = 0
		for i in 0 ..< n {
			pos_out[k] = pos_in[i]
			pay_out[k] = pay_in[i]
			k += u32(v[i] >= lo) & u32(v[i] <= hi)
		}
		return k
	}

	// Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes ; ship non nul : seules comptent les
	// lignes dont la date ne dépasse pas cut (vecteur de sélection dans sel).
	t1_aggregate :: #force_inline proc "contextless" (
		agg: ^Agg1,
		grp, qty, ext, disc: [^]i32,
		dp, ch: [^]i64,
		ship: [^]i32,
		cut: i32,
		n: u32,
		sel: [^]i32,
	) {
		groups := ([^]Agg1)(agg)
		add :: #force_inline proc "contextless" (groups: [^]Agg1, grp, qty, ext, disc: [^]i32, dp, ch: [^]i64, i: u32) {
			g := &groups[grp[i]]
			g.qty += i64(qty[i])
			g.base += i64(ext[i])
			g.disc_price += dp[i]
			g.charge += ch[i]
			g.disc += i64(disc[i])
			g.count += 1
		}
		if ship == nil {
			for i in 0 ..< n {
				add(groups, grp, qty, ext, disc, dp, ch, i)
			}
		} else {
			k := sel_between(ship, n, min(i32), cut, 0, sel)
			for j in 0 ..< k {
				add(groups, grp, qty, ext, disc, dp, ch, u32(sel[j]))
			}
		}
	}

	// Partitions. Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène.
	Parts :: struct {
		cur, end:   [NPART][^]u8,
		head, tail: [NPART]^PChunk,
		tsize:      u32,
		arena:      ^Arena,
	}

	parts_init :: proc "contextless" (p: ^Parts, a: ^Arena, tsize: u32) {
		intrinsics.mem_zero(p, size_of(Parts))
		p.tsize = tsize
		p.arena = a
	}

	parts_chunk :: proc "contextless" (p: ^Parts, k: u32) -> [^]u8 {
		ch := (^PChunk)(arena_alloc(p.arena, size_of(PChunk) + CHUNK))
		ch.next = nil
		ch.used = 0
		if p.tail[k] != nil {
			p.tail[k].used = u32(uintptr(p.cur[k]) - uintptr(p.tail[k]) - size_of(PChunk))
			p.tail[k].next = ch
		} else {
			p.head[k] = ch
		}
		p.tail[k] = ch
		p.cur[k] = chunk_data(ch, u8)
		p.end[k] = p.cur[k][CHUNK / p.tsize * p.tsize:]
		return p.cur[k]
	}

	parts_push :: #force_inline proc "contextless" (p: ^Parts, k: u32) -> rawptr {
		t := p.cur[k]
		if t == p.end[k] {
			t = parts_chunk(p, k)
		}
		p.cur[k] = t[p.tsize:]
		return t
	}

	parts_close :: proc "contextless" (p: ^Parts) {
		for k in 0 ..< NPART {
			if p.tail[k] != nil {
				p.tail[k].used = u32(uintptr(p.cur[k]) - uintptr(p.tail[k]) - size_of(PChunk))
			}
		}
	}

}
