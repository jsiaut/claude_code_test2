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

	unpack :: unpack_portable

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
