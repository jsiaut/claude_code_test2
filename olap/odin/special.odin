// v7 : niveau spécialisé des primitives du banc OLAP en Odin (olap/SPEC.md, 7), compilé sous -define:SPECIAL=true à
// la place de portable.odin. Même plan, mêmes structures, mêmes fonctions de hachage ; AVX-512 (F, BW, DQ, VL).
//
//   0. décodage : seize valeurs à la fois, par permutation d'octets et décalages variables ;
//   1. sélection : comparaison de 16 valeurs et compression des positions retenues ;
//   2. agrégation de T1 : sommes masquées par groupe, huit lignes à la fois ;
//   3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois ;
//   4. répartition : un tampon de 64 octets par partition, vidé par une écriture non temporelle ;
//   5. préchargement des cases et des octets à venir (dans olap.odin, sous SPECIAL) ;
//   6. produit scalaire de VK : seize voies dans un registre, multiplication et addition fusionnées ;
//   7. somme préfixe des deltas : seize valeurs à la fois, par additions du registre décalé.
//
// Tout est écrit avec les vecteurs du langage (#simd[N]T, core:simd) et ses intrinsèques (compression, écriture non
// temporelle, préchargement). Une seule chose manque : la permutation d'octets sur 512 bits entiers (vpermb). Celle
// du langage (runtime_swizzle) opère par tranche de 128 bits ; le décodage charge donc quatre fenêtres de 16 octets,
// une par tranche, au lieu d'un seul bloc de 64.
package olap

import "base:intrinsics"
import "core:simd"
import "core:simd/x86"

when SPECIAL {

	LEVEL :: "s"
	SEARCH_STEP :: 64

	I16 :: #simd[16]i32
	U16 :: #simd[16]u32
	I8 :: #simd[8]i32
	U8 :: #simd[8]u32
	L8 :: #simd[8]i64
	W8 :: #simd[8]u64
	B16 :: #simd[16]u8
	B32 :: #simd[32]u8
	B64 :: #simd[64]u8
	F16 :: #simd[16]f32

	prefetch :: #force_inline proc "contextless" (p: rawptr) {
		intrinsics.prefetch_read_data(p, 3)
	}

	load :: #force_inline proc "contextless" ($T: typeid, p: rawptr) -> T {
		return intrinsics.unaligned_load((^T)(p))
	}

	// ------------------------------------------------------------------------------------------------ 0. décodage
	// Seize valeurs à la fois (largeur de 25 bits au plus) : quatre par tranche de 128 bits. La tranche t lit 16
	// octets à partir de l'octet où commence sa première valeur ; une permutation d'octets amène dans chaque voie de
	// 32 bits les 4 octets où commence sa valeur, un décalage variable la cale, un masque la borne. Au-delà de 25
	// bits : huit valeurs à la fois, deux par tranche, dans des voies de 64 bits.
	Unpack_Tab :: struct {
		idx:  B64, // rang, dans la fenêtre de sa tranche, de chaque octet à amener
		sh32: U16,
		sh64: W8,
		off:  [4]u32, // début de la fenêtre de chaque tranche, en octets
	}

	unpack_tab: [33]Unpack_Tab

	level_init :: proc "contextless" () {
		for w in u32(1) ..= 32 {
			idx: [64]u8
			sh32: [16]u32
			sh64: [8]u64
			t := &unpack_tab[w]
			if w <= 25 {
				for j in u32(0) ..< 16 {
					first := (j / 4 * 4 * w) >> 3
					t.off[j / 4] = first
					for k in u32(0) ..< 4 {
						idx[4 * j + k] = u8((j * w >> 3) - first + k)
					}
					sh32[j] = j * w & 7
				}
			} else {
				for j in u32(0) ..< 8 {
					first := (j / 2 * 2 * w) >> 3
					t.off[j / 2] = first
					for k in u32(0) ..< 8 {
						idx[8 * j + k] = u8((j * w >> 3) - first + k)
					}
					sh64[j] = u64(j * w & 7)
				}
			}
			t.idx = simd.from_array(idx)
			t.sh32 = simd.from_array(sh32)
			t.sh64 = simd.from_array(sh64)
		}
	}

	// Quatre fenêtres de 16 octets, réunies en un vecteur de 64.
	windows :: #force_inline proc "contextless" (p: [^]u8, off: ^[4]u32) -> B64 {
		a := simd.shuffle(load(B16, &p[off[0]]), load(B16, &p[off[1]]),
			0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31)
		b := simd.shuffle(load(B16, &p[off[2]]), load(B16, &p[off[3]]),
			0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31)
		return simd.shuffle(a, b,
			0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31,
			32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63)
	}

	// Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute min ; écrit des groupes entiers de
	// 16.
	unpack_bits :: #force_inline proc "contextless" (inp: [^]u64, w, n, min: u32, out: [^]i32) {
		if w == 0 {
			base := I16(i32(min))
			for i: u32 = 0; i < n; i += 16 {
				intrinsics.unaligned_store((^I16)(&out[i]), base)
			}
			return
		}
		p := ([^]u8)(inp)
		t := &unpack_tab[w]
		idx := t.idx
		if w <= 25 {
			sh, mask, base := t.sh32, U16(u32(1) << w - 1), U16(min)
			for i: u32 = 0; i < n; i += 16 {
				x := transmute(U16)simd.runtime_swizzle(windows(p, &t.off), idx)
				intrinsics.unaligned_store((^U16)(&out[i]), (simd.shr_masked(x, sh) & mask) + base)
				p = p[2 * w:]
			}
		} else {
			sh, mask, base := t.sh64, W8(u64(1) << w - 1), U8(min)
			for i: u32 = 0; i < n; i += 8 {
				x := transmute(W8)simd.runtime_swizzle(windows(p, &t.off), idx)
				intrinsics.unaligned_store((^U8)(&out[i]), cast(U8)(simd.shr_masked(x, sh) & mask) + base)
				p = p[w:]
			}
		}
	}

	// ------------------------------------------------------------------------------------------------ 7. somme préfixe
	// Deltas : out porte les écarts d'un vecteur ; il reçoit ses valeurs, la première étant celle du jalon. Seize
	// valeurs à la fois : quatre additions du registre décalé de 1, 2, 4 puis 8 voies, plus la dernière valeur du
	// registre d'avant. Écrit des groupes entiers de 16.
	prefix_sum :: #force_inline proc "contextless" (out: [^]i32, n: u32, first: i32) {
		out[0] = first
		zero, carry: I16
		for i: u32 = 0; i < n; i += 16 {
			x := load(I16, &out[i])
			x += simd.shuffle(x, zero, 16, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14)
			x += simd.shuffle(x, zero, 16, 16, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13)
			x += simd.shuffle(x, zero, 16, 16, 16, 16, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11)
			x += simd.shuffle(x, zero, 16, 16, 16, 16, 16, 16, 16, 16, 0, 1, 2, 3, 4, 5, 6, 7)
			x += carry
			intrinsics.unaligned_store((^I16)(&out[i]), x)
			carry = I16(simd.extract(x, 15))
		}
	}

	// ------------------------------------------------------------------------------------------------ 6. produit scalaire
	dot :: #force_inline proc "contextless" (a, b: [^]f32) -> f32 {
		s: F16
		for k := 0; k < VK_DIM; k += 16 {
			s = simd.fused_mul_add(load(F16, &a[k]), load(F16, &b[k]), s)
		}
		return simd.reduce_add_bisect(s)
	}

	// Produits scalaires d'une tranche de VK : ceux de a + i x astep et de b + i x VK_DIM (astep nul : un même vecteur
	// devant chacun de ceux de b). Rien n'est calculé d'avance : chaque produit est fait au moment où il est demandé,
	// comme dans la référence.
	Dots :: struct {
		a, b:  [^]f32,
		astep: int,
	}

	dots_prepare :: #force_inline proc "contextless" (d: ^Dots, a: [^]f32, astep: int, b: [^]f32, n: int) {
		d.a, d.astep, d.b = a, astep, b
	}

	dots_at :: #force_inline proc "contextless" (d: ^Dots, i: int) -> f32 {
		return dot(d.a[i * d.astep:], d.b[i * VK_DIM:])
	}

	// ------------------------------------------------------------------------------------------------ 1. sélection
	// Les vecteurs lus ont seize cases de marge : la dernière lecture est entière, et le masque écarte ce qui dépasse.
	live16 :: #force_inline proc "contextless" (left: u32) -> U16 {
		return simd.lanes_lt(simd.indices(U16), U16(left))
	}

	count16 :: #force_inline proc "contextless" (m: U16) -> u32 {
		return u32(intrinsics.count_ones(transmute(u16)simd.extract_msbs(m)))
	}

	// Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises.
	sel_between :: #force_inline proc "contextless" (v: [^]i32, n: u32, lo, hi: i32, base: u32, pos: [^]i32) -> u32 {
		vlo, vhi := I16(lo), I16(hi)
		idx := simd.indices(I16) + I16(i32(base))
		k: u32 = 0
		for i: u32 = 0; i < n; i += 16 {
			x := load(I16, &v[i])
			m := simd.lanes_ge(x, vlo) & simd.lanes_le(x, vhi) & live16(n - i)
			simd.masked_compress_store(&pos[k], idx, m)
			k += count16(m)
			idx += I16(16)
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
		vlo, vhi := I16(lo), I16(hi)
		k: u32 = 0
		for i: u32 = 0; i < n; i += 16 {
			x := load(I16, &v[i])
			m := simd.lanes_ge(x, vlo) & simd.lanes_le(x, vhi) & live16(n - i)
			simd.masked_compress_store(&pos_out[k], load(I16, &pos_in[i]), m)
			simd.masked_compress_store(&pay_out[k], load(I16, &pay_in[i]), m)
			k += count16(m)
		}
		return k
	}

	// ------------------------------------------------------------------------------------------------ 2. agrégation de T1
	// Huit lignes à la fois : pour chacun des six groupes, un masque et cinq additions masquées.
	// La boucle des groupes est déroulée à la compilation (#unroll) : sans cela, les trente accumulateurs restent en
	// mémoire.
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
		acc: [6][5]L8
		cnt: [6]i64
		vcut := I8(cut)
		for i: u32 = 0; i < n; i += 8 {
			live := simd.lanes_lt(simd.indices(U8), U8(n - i))
			if ship != nil {
				live &= simd.lanes_le(load(I8, &ship[i]), vcut)
			}
			g8 := load(I8, &grp[i])
			q := cast(L8)load(I8, &qty[i])
			e := cast(L8)load(I8, &ext[i])
			d := cast(L8)load(I8, &disc[i])
			x, y := load(L8, &dp[i]), load(L8, &ch[i])
			#unroll for g in 0 ..< 6 {
				m := simd.lanes_eq(g8, I8(i32(g))) & live
				wide := cast(L8)transmute(I8)m // le masque sur 64 bits : tout à un ou tout à zéro
				acc[g][0] += q & wide
				acc[g][1] += e & wide
				acc[g][2] += x & wide
				acc[g][3] += y & wide
				acc[g][4] += d & wide
				cnt[g] += i64(intrinsics.count_ones(transmute(u8)simd.extract_msbs(m)))
			}
		}
		#unroll for g in 0 ..< 6 {
			groups[g].qty += simd.reduce_add_ordered(acc[g][0])
			groups[g].base += simd.reduce_add_ordered(acc[g][1])
			groups[g].disc_price += simd.reduce_add_ordered(acc[g][2])
			groups[g].charge += simd.reduce_add_ordered(acc[g][3])
			groups[g].disc += simd.reduce_add_ordered(acc[g][4])
			groups[g].count += cnt[g]
		}
	}

	// ------------------------------------------------------------------------------------------------ 3. sous-chaînes
	// Candidates parmi les 64 positions qui partent de p : premier octet de l'aiguille en p + i, dernier en
	// p + i + m - 1.
	search_candidates :: #force_inline proc "contextless" (p: [^]u8, m: u64, c0, c1: u8) -> u64 {
		a, b := load(B64, p), load(B64, &p[m - 1])
		return transmute(u64)simd.extract_msbs(simd.lanes_eq(a, B64(c0)) & simd.lanes_eq(b, B64(c1)))
	}

	// ------------------------------------------------------------------------------------------------ 4. répartition
	// Chaque partition a un tampon de 64 octets ; plein, il part d'un trait dans le morceau, sans passer par le cache.
	Parts :: struct {
		dst, end:   [NPART][^]u8,
		head, tail: [NPART]^PChunk,
		fill:       [NPART]u8,
		tsize:      u32,
		arena:      ^Arena,
		wc:         [^]W8, // NPART tampons de 64 octets
	}

	parts_init :: proc "contextless" (p: ^Parts, a: ^Arena, tsize: u32) {
		wc := p.wc
		if wc == nil {
			wc = ([^]W8)(huge_alloc(NPART * 64))
		}
		intrinsics.mem_zero(p, size_of(Parts))
		p.tsize = tsize
		p.arena = a
		p.wc = wc
	}

	parts_chunk :: proc "contextless" (p: ^Parts, k: u32) {
		ch := (^PChunk)(arena_alloc(p.arena, size_of(PChunk) + CHUNK))
		ch.next = nil
		ch.used = 0
		if p.tail[k] != nil {
			p.tail[k].used = u32(uintptr(p.dst[k]) - uintptr(p.tail[k]) - size_of(PChunk))
			p.tail[k].next = ch
		} else {
			p.head[k] = ch
		}
		p.tail[k] = ch
		p.dst[k] = chunk_data(ch, u8)
		p.end[k] = p.dst[k][CHUNK:]
	}

	parts_push :: #force_inline proc "contextless" (p: ^Parts, k: u32) -> rawptr {
		f := u32(p.fill[k])
		if f == 64 { 	// tampon plein : il est vidé avant de resservir
			if p.dst[k] == p.end[k] {
				parts_chunk(p, k)
			}
			intrinsics.non_temporal_store((^W8)(p.dst[k]), p.wc[k])
			p.dst[k] = p.dst[k][64:]
			f = 0
		}
		p.fill[k] = u8(f + p.tsize)
		return &([^]u8)(&p.wc[k])[f]
	}

	@(enable_target_feature = "sse")
	parts_close :: proc "contextless" (p: ^Parts) {
		for k in u32(0) ..< NPART {
			if p.fill[k] != 0 {
				if p.dst[k] == p.end[k] {
					parts_chunk(p, k)
				}
				intrinsics.mem_copy_non_overlapping(p.dst[k], &p.wc[k], int(p.fill[k]))
				p.dst[k] = p.dst[k][p.fill[k]:]
				p.fill[k] = 0
			}
			if p.tail[k] != nil {
				p.tail[k].used = u32(uintptr(p.dst[k]) - uintptr(p.tail[k]) - size_of(PChunk))
			}
		}
		x86._mm_sfence()
	}

}
