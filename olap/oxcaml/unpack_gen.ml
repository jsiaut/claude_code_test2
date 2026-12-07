(* Code engendré par gen_unpack.ml ; ne pas modifier. *)
module I64 = Stdlib_upstream_compatible.Int64_u
module N = Stdlib_upstream_compatible.Nativeint_u

external[@layout_poly] aset : ('a : any mod separable). 'a array -> int -> 'a -> unit = "%array_unsafe_set"
external ld64 : nativeint_u -> int64_u = "olap_unused" "caml_native_pointer_load_unboxed_int64"
  [@@noalloc] [@@builtin] [@@no_effects]
external ld8 : nativeint_u -> (int[@untagged]) = "olap_unused" "caml_native_pointer_load_unsigned_int8"
  [@@noalloc] [@@builtin] [@@no_effects]
external st64 : nativeint_u -> int64_u -> unit = "olap_unused" "caml_native_pointer_store_unboxed_int64"
  [@@noalloc] [@@builtin] [@@no_coeffects]
external c_aligned_alloc : (int[@untagged]) -> (int[@untagged]) -> (int[@untagged])
  = "olap_unused" "aligned_alloc" [@@noalloc]

(* Tables des petites largeurs, dans la mémoire du système : pour chaque octet, ses valeurs, une par entier de
   32 bits, deux par mot. *)
let table w =
  let words = 4 / w and m = (1 lsl w) - 1 in
  let t = c_aligned_alloc 64 (256 * words * 8) in
  for v = 0 to 255 do
    for j = 0 to words - 1 do
      let lo = (v lsr (2 * j * w)) land m and hi = (v lsr ((2 * j + 1) * w)) land m in
      st64 (N.of_int (t + 8 * (v * words + j))) (I64.of_int (lo lor (hi lsl 32)))
    done
  done;
  N.of_int t
let tab1 = table 1
let tab2 = table 2
let tab4 = table 4

let unpack_1 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let t = N.add tab1 (N.of_int (32 * ld8 p)) in
    aset out o (I64.add (ld64 t) bb);
    aset out (o + 1) (I64.add (ld64 (N.add t #8n)) bb);
    aset out (o + 2) (I64.add (ld64 (N.add t #16n)) bb);
    aset out (o + 3) (I64.add (ld64 (N.add t #24n)) bb);
    let t = N.add tab1 (N.of_int (32 * ld8 (N.add p #1n))) in
    aset out (o + 4) (I64.add (ld64 t) bb);
    aset out (o + 5) (I64.add (ld64 (N.add t #8n)) bb);
    aset out (o + 6) (I64.add (ld64 (N.add t #16n)) bb);
    aset out (o + 7) (I64.add (ld64 (N.add t #24n)) bb);
    let t = N.add tab1 (N.of_int (32 * ld8 (N.add p #2n))) in
    aset out (o + 8) (I64.add (ld64 t) bb);
    aset out (o + 9) (I64.add (ld64 (N.add t #8n)) bb);
    aset out (o + 10) (I64.add (ld64 (N.add t #16n)) bb);
    aset out (o + 11) (I64.add (ld64 (N.add t #24n)) bb);
    let t = N.add tab1 (N.of_int (32 * ld8 (N.add p #3n))) in
    aset out (o + 12) (I64.add (ld64 t) bb);
    aset out (o + 13) (I64.add (ld64 (N.add t #8n)) bb);
    aset out (o + 14) (I64.add (ld64 (N.add t #16n)) bb);
    aset out (o + 15) (I64.add (ld64 (N.add t #24n)) bb);
    let t = N.add tab1 (N.of_int (32 * ld8 (N.add p #4n))) in
    aset out (o + 16) (I64.add (ld64 t) bb);
    aset out (o + 17) (I64.add (ld64 (N.add t #8n)) bb);
    aset out (o + 18) (I64.add (ld64 (N.add t #16n)) bb);
    aset out (o + 19) (I64.add (ld64 (N.add t #24n)) bb);
    let t = N.add tab1 (N.of_int (32 * ld8 (N.add p #5n))) in
    aset out (o + 20) (I64.add (ld64 t) bb);
    aset out (o + 21) (I64.add (ld64 (N.add t #8n)) bb);
    aset out (o + 22) (I64.add (ld64 (N.add t #16n)) bb);
    aset out (o + 23) (I64.add (ld64 (N.add t #24n)) bb);
    let t = N.add tab1 (N.of_int (32 * ld8 (N.add p #6n))) in
    aset out (o + 24) (I64.add (ld64 t) bb);
    aset out (o + 25) (I64.add (ld64 (N.add t #8n)) bb);
    aset out (o + 26) (I64.add (ld64 (N.add t #16n)) bb);
    aset out (o + 27) (I64.add (ld64 (N.add t #24n)) bb);
    let t = N.add tab1 (N.of_int (32 * ld8 (N.add p #7n))) in
    aset out (o + 28) (I64.add (ld64 t) bb);
    aset out (o + 29) (I64.add (ld64 (N.add t #8n)) bb);
    aset out (o + 30) (I64.add (ld64 (N.add t #16n)) bb);
    aset out (o + 31) (I64.add (ld64 (N.add t #24n)) bb);
    p <- N.add p #8n;
    o <- o + 32
  done

let unpack_2 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let t = N.add tab2 (N.of_int (16 * ld8 p)) in
    aset out o (I64.add (ld64 t) bb);
    aset out (o + 1) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #1n))) in
    aset out (o + 2) (I64.add (ld64 t) bb);
    aset out (o + 3) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #2n))) in
    aset out (o + 4) (I64.add (ld64 t) bb);
    aset out (o + 5) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #3n))) in
    aset out (o + 6) (I64.add (ld64 t) bb);
    aset out (o + 7) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #4n))) in
    aset out (o + 8) (I64.add (ld64 t) bb);
    aset out (o + 9) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #5n))) in
    aset out (o + 10) (I64.add (ld64 t) bb);
    aset out (o + 11) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #6n))) in
    aset out (o + 12) (I64.add (ld64 t) bb);
    aset out (o + 13) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #7n))) in
    aset out (o + 14) (I64.add (ld64 t) bb);
    aset out (o + 15) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #8n))) in
    aset out (o + 16) (I64.add (ld64 t) bb);
    aset out (o + 17) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #9n))) in
    aset out (o + 18) (I64.add (ld64 t) bb);
    aset out (o + 19) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #10n))) in
    aset out (o + 20) (I64.add (ld64 t) bb);
    aset out (o + 21) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #11n))) in
    aset out (o + 22) (I64.add (ld64 t) bb);
    aset out (o + 23) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #12n))) in
    aset out (o + 24) (I64.add (ld64 t) bb);
    aset out (o + 25) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #13n))) in
    aset out (o + 26) (I64.add (ld64 t) bb);
    aset out (o + 27) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #14n))) in
    aset out (o + 28) (I64.add (ld64 t) bb);
    aset out (o + 29) (I64.add (ld64 (N.add t #8n)) bb);
    let t = N.add tab2 (N.of_int (16 * ld8 (N.add p #15n))) in
    aset out (o + 30) (I64.add (ld64 t) bb);
    aset out (o + 31) (I64.add (ld64 (N.add t #8n)) bb);
    p <- N.add p #16n;
    o <- o + 32
  done

let unpack_3 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 6 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 12 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 18 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 24 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 30 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 36 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 42 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 48 in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 54 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 60) (I64.shift_left (ld64 (N.add p #8n)) 4) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 2 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 8 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 14 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 20 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 26 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 32 in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 38 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 44 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 50 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 56 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 62) (I64.shift_left (ld64 (N.add p #16n)) 2) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 4 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 10 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 16 in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 22 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 28 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 34 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 40 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 46 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 52 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 58 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x7L) (I64.logand (I64.shift_left x 29) #0x700000000L)) bb);
    p <- N.add p #24n;
    o <- o + 32
  done

let unpack_4 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let t = N.add tab4 (N.of_int (8 * ld8 p)) in
    aset out o (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #1n))) in
    aset out (o + 1) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #2n))) in
    aset out (o + 2) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #3n))) in
    aset out (o + 3) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #4n))) in
    aset out (o + 4) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #5n))) in
    aset out (o + 5) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #6n))) in
    aset out (o + 6) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #7n))) in
    aset out (o + 7) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #8n))) in
    aset out (o + 8) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #9n))) in
    aset out (o + 9) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #10n))) in
    aset out (o + 10) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #11n))) in
    aset out (o + 11) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #12n))) in
    aset out (o + 12) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #13n))) in
    aset out (o + 13) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #14n))) in
    aset out (o + 14) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #15n))) in
    aset out (o + 15) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #16n))) in
    aset out (o + 16) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #17n))) in
    aset out (o + 17) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #18n))) in
    aset out (o + 18) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #19n))) in
    aset out (o + 19) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #20n))) in
    aset out (o + 20) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #21n))) in
    aset out (o + 21) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #22n))) in
    aset out (o + 22) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #23n))) in
    aset out (o + 23) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #24n))) in
    aset out (o + 24) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #25n))) in
    aset out (o + 25) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #26n))) in
    aset out (o + 26) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #27n))) in
    aset out (o + 27) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #28n))) in
    aset out (o + 28) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #29n))) in
    aset out (o + 29) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #30n))) in
    aset out (o + 30) (I64.add (ld64 t) bb);
    let t = N.add tab4 (N.of_int (8 * ld8 (N.add p #31n))) in
    aset out (o + 31) (I64.add (ld64 t) bb);
    p <- N.add p #32n;
    o <- o + 32
  done

let unpack_5 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 10 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 20 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 30 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 40 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 50 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 60) (I64.shift_left (ld64 (N.add p #8n)) 4) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 6 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 16 in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 26 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 36 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 46 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 56) (I64.shift_left (ld64 (N.add p #16n)) 8) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 2 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 12 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 22 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 32 in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 42 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 52 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 62) (I64.shift_left (ld64 (N.add p #24n)) 2) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 8 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 18 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 28 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 38 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 48 in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 58) (I64.shift_left (ld64 (N.add p #32n)) 6) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 4 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 14 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 24 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 34 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 44 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 54 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x1fL) (I64.logand (I64.shift_left x 27) #0x1f00000000L)) bb);
    p <- N.add p #40n;
    o <- o + 32
  done

let unpack_6 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 12 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 24 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 36 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 48 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 60) (I64.shift_left (ld64 (N.add p #8n)) 4) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 8 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 20 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 32 in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 44 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 56) (I64.shift_left (ld64 (N.add p #16n)) 8) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 4 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 16 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 28 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 40 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 52 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = ld64 (N.add p #24n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 12 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 24 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 36 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 48 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 60) (I64.shift_left (ld64 (N.add p #32n)) 4) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 8 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 20 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 32 in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 44 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 56) (I64.shift_left (ld64 (N.add p #40n)) 8) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 4 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 16 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 28 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 40 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 52 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x3fL) (I64.logand (I64.shift_left x 26) #0x3f00000000L)) bb);
    p <- N.add p #48n;
    o <- o + 32
  done

let unpack_7 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 14 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 28 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 42 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 56) (I64.shift_left (ld64 (N.add p #8n)) 8) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 6 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 20 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 34 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 48 in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 62) (I64.shift_left (ld64 (N.add p #16n)) 2) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 12 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 26 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 40 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 54) (I64.shift_left (ld64 (N.add p #24n)) 10) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 4 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 18 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 32 in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 46 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 60) (I64.shift_left (ld64 (N.add p #32n)) 4) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 10 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 24 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 38 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 52) (I64.shift_left (ld64 (N.add p #40n)) 12) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 2 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 16 in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 30 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 44 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 58) (I64.shift_left (ld64 (N.add p #48n)) 6) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 8 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 22 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 36 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 50 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x7fL) (I64.logand (I64.shift_left x 25) #0x7f00000000L)) bb);
    p <- N.add p #56n;
    o <- o + 32
  done

let unpack_8 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 16 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 32 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 48 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = ld64 (N.add p #8n) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 16 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 32 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 48 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = ld64 (N.add p #16n) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 16 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 32 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 48 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = ld64 (N.add p #24n) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 16 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 32 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 48 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = ld64 (N.add p #32n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 16 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 32 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 48 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = ld64 (N.add p #40n) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 16 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 32 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 48 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = ld64 (N.add p #48n) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 16 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 32 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 48 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = ld64 (N.add p #56n) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 16 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 32 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 48 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0xffL) (I64.logand (I64.shift_left x 24) #0xff00000000L)) bb);
    p <- N.add p #64n;
    o <- o + 32
  done

let unpack_9 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 18 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 36 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 54) (I64.shift_left (ld64 (N.add p #8n)) 10) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 8 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 26 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 44 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 62) (I64.shift_left (ld64 (N.add p #16n)) 2) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 16 in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 34 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 52) (I64.shift_left (ld64 (N.add p #24n)) 12) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 6 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 24 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 42 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 60) (I64.shift_left (ld64 (N.add p #32n)) 4) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 14 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 32 in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 50) (I64.shift_left (ld64 (N.add p #40n)) 14) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 4 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 22 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 40 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 58) (I64.shift_left (ld64 (N.add p #48n)) 6) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 12 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 30 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 48) (I64.shift_left (ld64 (N.add p #56n)) 16) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 2 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 20 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 38 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 56) (I64.shift_left (ld64 (N.add p #64n)) 8) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 10 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 28 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 46 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x1ffL) (I64.logand (I64.shift_left x 23) #0x1ff00000000L)) bb);
    p <- N.add p #72n;
    o <- o + 32
  done

let unpack_10 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 20 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 40 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 60) (I64.shift_left (ld64 (N.add p #8n)) 4) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 16 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 36 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 56) (I64.shift_left (ld64 (N.add p #16n)) 8) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 12 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 32 in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 52) (I64.shift_left (ld64 (N.add p #24n)) 12) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 8 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 28 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 48) (I64.shift_left (ld64 (N.add p #32n)) 16) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 4 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 24 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 44 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = ld64 (N.add p #40n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 20 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 40 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 60) (I64.shift_left (ld64 (N.add p #48n)) 4) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 16 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 36 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 56) (I64.shift_left (ld64 (N.add p #56n)) 8) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 12 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 32 in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 52) (I64.shift_left (ld64 (N.add p #64n)) 12) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 8 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 28 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 48) (I64.shift_left (ld64 (N.add p #72n)) 16) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 4 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 24 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 44 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x3ffL) (I64.logand (I64.shift_left x 22) #0x3ff00000000L)) bb);
    p <- N.add p #80n;
    o <- o + 32
  done

let unpack_11 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 22 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 44) (I64.shift_left (ld64 (N.add p #8n)) 20) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 2 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 24 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 46) (I64.shift_left (ld64 (N.add p #16n)) 18) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 4 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 26 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 48) (I64.shift_left (ld64 (N.add p #24n)) 16) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 6 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 28 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 50) (I64.shift_left (ld64 (N.add p #32n)) 14) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 8 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 30 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 52) (I64.shift_left (ld64 (N.add p #40n)) 12) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 10 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 32 in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 54) (I64.shift_left (ld64 (N.add p #48n)) 10) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 12 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 34 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 56) (I64.shift_left (ld64 (N.add p #56n)) 8) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 14 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 36 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 58) (I64.shift_left (ld64 (N.add p #64n)) 6) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 16 in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 38 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 60) (I64.shift_left (ld64 (N.add p #72n)) 4) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 18 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 40 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 62) (I64.shift_left (ld64 (N.add p #80n)) 2) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 20 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 42 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x7ffL) (I64.logand (I64.shift_left x 21) #0x7ff00000000L)) bb);
    p <- N.add p #88n;
    o <- o + 32
  done

let unpack_12 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 24 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 48) (I64.shift_left (ld64 (N.add p #8n)) 16) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 8 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 32 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 56) (I64.shift_left (ld64 (N.add p #16n)) 8) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 16 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 40 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = ld64 (N.add p #24n) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 24 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 48) (I64.shift_left (ld64 (N.add p #32n)) 16) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 8 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 32 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 56) (I64.shift_left (ld64 (N.add p #40n)) 8) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 16 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 40 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = ld64 (N.add p #48n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 24 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 48) (I64.shift_left (ld64 (N.add p #56n)) 16) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 8 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 32 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 56) (I64.shift_left (ld64 (N.add p #64n)) 8) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 16 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 40 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = ld64 (N.add p #72n) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 24 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 48) (I64.shift_left (ld64 (N.add p #80n)) 16) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 8 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 32 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 56) (I64.shift_left (ld64 (N.add p #88n)) 8) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 16 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 40 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0xfffL) (I64.logand (I64.shift_left x 20) #0xfff00000000L)) bb);
    p <- N.add p #96n;
    o <- o + 32
  done

let unpack_13 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 26 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 52) (I64.shift_left (ld64 (N.add p #8n)) 12) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 14 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 40) (I64.shift_left (ld64 (N.add p #16n)) 24) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 2 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 28 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 54) (I64.shift_left (ld64 (N.add p #24n)) 10) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 16 in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 42) (I64.shift_left (ld64 (N.add p #32n)) 22) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 4 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 30 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 56) (I64.shift_left (ld64 (N.add p #40n)) 8) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 18 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 44) (I64.shift_left (ld64 (N.add p #48n)) 20) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 6 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 32 in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 58) (I64.shift_left (ld64 (N.add p #56n)) 6) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 20 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 46) (I64.shift_left (ld64 (N.add p #64n)) 18) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 8 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 34 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 60) (I64.shift_left (ld64 (N.add p #72n)) 4) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 22 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 48) (I64.shift_left (ld64 (N.add p #80n)) 16) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 10 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 36 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 62) (I64.shift_left (ld64 (N.add p #88n)) 2) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 24 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 50) (I64.shift_left (ld64 (N.add p #96n)) 14) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #96n)) 12 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #96n)) 38 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x1fffL) (I64.logand (I64.shift_left x 19) #0x1fff00000000L)) bb);
    p <- N.add p #104n;
    o <- o + 32
  done

let unpack_14 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 28 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 56) (I64.shift_left (ld64 (N.add p #8n)) 8) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 20 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 48) (I64.shift_left (ld64 (N.add p #16n)) 16) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 12 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 40) (I64.shift_left (ld64 (N.add p #24n)) 24) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 4 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 32 in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 60) (I64.shift_left (ld64 (N.add p #32n)) 4) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 24 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 52) (I64.shift_left (ld64 (N.add p #40n)) 12) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 16 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 44) (I64.shift_left (ld64 (N.add p #48n)) 20) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 8 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 36 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = ld64 (N.add p #56n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 28 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 56) (I64.shift_left (ld64 (N.add p #64n)) 8) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 20 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 48) (I64.shift_left (ld64 (N.add p #72n)) 16) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 12 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 40) (I64.shift_left (ld64 (N.add p #80n)) 24) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 4 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 32 in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 60) (I64.shift_left (ld64 (N.add p #88n)) 4) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 24 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 52) (I64.shift_left (ld64 (N.add p #96n)) 12) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #96n)) 16 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 44) (I64.shift_left (ld64 (N.add p #104n)) 20) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #104n)) 8 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #104n)) 36 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x3fffL) (I64.logand (I64.shift_left x 18) #0x3fff00000000L)) bb);
    p <- N.add p #112n;
    o <- o + 32
  done

let unpack_15 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 30 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 60) (I64.shift_left (ld64 (N.add p #8n)) 4) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 26 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 56) (I64.shift_left (ld64 (N.add p #16n)) 8) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 22 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 52) (I64.shift_left (ld64 (N.add p #24n)) 12) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 18 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 48) (I64.shift_left (ld64 (N.add p #32n)) 16) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 14 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 44) (I64.shift_left (ld64 (N.add p #40n)) 20) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 10 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 40) (I64.shift_left (ld64 (N.add p #48n)) 24) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 6 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 36) (I64.shift_left (ld64 (N.add p #56n)) 28) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 2 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 32 in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 62) (I64.shift_left (ld64 (N.add p #64n)) 2) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 28 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 58) (I64.shift_left (ld64 (N.add p #72n)) 6) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 24 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 54) (I64.shift_left (ld64 (N.add p #80n)) 10) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 20 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 50) (I64.shift_left (ld64 (N.add p #88n)) 14) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 16 in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 46) (I64.shift_left (ld64 (N.add p #96n)) 18) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #96n)) 12 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 42) (I64.shift_left (ld64 (N.add p #104n)) 22) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #104n)) 8 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 38) (I64.shift_left (ld64 (N.add p #112n)) 26) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #112n)) 4 in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #112n)) 34 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x7fffL) (I64.logand (I64.shift_left x 17) #0x7fff00000000L)) bb);
    p <- N.add p #120n;
    o <- o + 32
  done

let unpack_16 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 p) 32 in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #8n) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 32 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #16n) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 32 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #24n) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 32 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #32n) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 32 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #40n) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 32 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #48n) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 32 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #56n) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 32 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #64n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 32 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #72n) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 32 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #80n) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 32 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #88n) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 32 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #96n) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #96n)) 32 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #104n) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #104n)) 32 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #112n) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #112n)) 32 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = ld64 (N.add p #120n) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #120n)) 32 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0xffffL) (I64.logand (I64.shift_left x 16) #0xffff00000000L)) bb);
    p <- N.add p #128n;
    o <- o + 32
  done

let unpack_17 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 34) (I64.shift_left (ld64 (N.add p #8n)) 30) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 4 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 38) (I64.shift_left (ld64 (N.add p #16n)) 26) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 8 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 42) (I64.shift_left (ld64 (N.add p #24n)) 22) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 12 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 46) (I64.shift_left (ld64 (N.add p #32n)) 18) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 16 in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 50) (I64.shift_left (ld64 (N.add p #40n)) 14) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 20 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 54) (I64.shift_left (ld64 (N.add p #48n)) 10) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 24 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 58) (I64.shift_left (ld64 (N.add p #56n)) 6) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 28 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 62) (I64.shift_left (ld64 (N.add p #64n)) 2) in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 32) (I64.shift_left (ld64 (N.add p #72n)) 32) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 2 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 36) (I64.shift_left (ld64 (N.add p #80n)) 28) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 6 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 40) (I64.shift_left (ld64 (N.add p #88n)) 24) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 10 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 44) (I64.shift_left (ld64 (N.add p #96n)) 20) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #96n)) 14 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 48) (I64.shift_left (ld64 (N.add p #104n)) 16) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #104n)) 18 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 52) (I64.shift_left (ld64 (N.add p #112n)) 12) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #112n)) 22 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 56) (I64.shift_left (ld64 (N.add p #120n)) 8) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #120n)) 26 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 60) (I64.shift_left (ld64 (N.add p #128n)) 4) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #128n)) 30 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x1ffffL) (I64.logand (I64.shift_left x 15) #0x1ffff00000000L)) bb);
    p <- N.add p #136n;
    o <- o + 32
  done

let unpack_18 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 36) (I64.shift_left (ld64 (N.add p #8n)) 28) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 8 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 44) (I64.shift_left (ld64 (N.add p #16n)) 20) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 16 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 52) (I64.shift_left (ld64 (N.add p #24n)) 12) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 24 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 60) (I64.shift_left (ld64 (N.add p #32n)) 4) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 32) (I64.shift_left (ld64 (N.add p #40n)) 32) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 4 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 40) (I64.shift_left (ld64 (N.add p #48n)) 24) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 12 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 48) (I64.shift_left (ld64 (N.add p #56n)) 16) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 20 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 56) (I64.shift_left (ld64 (N.add p #64n)) 8) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 28 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = ld64 (N.add p #72n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 36) (I64.shift_left (ld64 (N.add p #80n)) 28) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 8 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 44) (I64.shift_left (ld64 (N.add p #88n)) 20) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 16 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 52) (I64.shift_left (ld64 (N.add p #96n)) 12) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #96n)) 24 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 60) (I64.shift_left (ld64 (N.add p #104n)) 4) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 32) (I64.shift_left (ld64 (N.add p #112n)) 32) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #112n)) 4 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 40) (I64.shift_left (ld64 (N.add p #120n)) 24) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #120n)) 12 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 48) (I64.shift_left (ld64 (N.add p #128n)) 16) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #128n)) 20 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 56) (I64.shift_left (ld64 (N.add p #136n)) 8) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #136n)) 28 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x3ffffL) (I64.logand (I64.shift_left x 14) #0x3ffff00000000L)) bb);
    p <- N.add p #144n;
    o <- o + 32
  done

let unpack_19 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 38) (I64.shift_left (ld64 (N.add p #8n)) 26) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 12 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 50) (I64.shift_left (ld64 (N.add p #16n)) 14) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 24 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 62) (I64.shift_left (ld64 (N.add p #24n)) 2) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 36) (I64.shift_left (ld64 (N.add p #32n)) 28) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 10 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 48) (I64.shift_left (ld64 (N.add p #40n)) 16) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 22 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 60) (I64.shift_left (ld64 (N.add p #48n)) 4) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 34) (I64.shift_left (ld64 (N.add p #56n)) 30) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 8 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 46) (I64.shift_left (ld64 (N.add p #64n)) 18) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 20 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 58) (I64.shift_left (ld64 (N.add p #72n)) 6) in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 32) (I64.shift_left (ld64 (N.add p #80n)) 32) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 6 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 44) (I64.shift_left (ld64 (N.add p #88n)) 20) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 18 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 56) (I64.shift_left (ld64 (N.add p #96n)) 8) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 30) (I64.shift_left (ld64 (N.add p #104n)) 34) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #104n)) 4 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 42) (I64.shift_left (ld64 (N.add p #112n)) 22) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #112n)) 16 in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 54) (I64.shift_left (ld64 (N.add p #120n)) 10) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 28) (I64.shift_left (ld64 (N.add p #128n)) 36) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #128n)) 2 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 40) (I64.shift_left (ld64 (N.add p #136n)) 24) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #136n)) 14 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 52) (I64.shift_left (ld64 (N.add p #144n)) 12) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #144n)) 26 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x7ffffL) (I64.logand (I64.shift_left x 13) #0x7ffff00000000L)) bb);
    p <- N.add p #152n;
    o <- o + 32
  done

let unpack_20 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 40) (I64.shift_left (ld64 (N.add p #8n)) 24) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 16 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 56) (I64.shift_left (ld64 (N.add p #16n)) 8) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 32) (I64.shift_left (ld64 (N.add p #24n)) 32) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 8 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 48) (I64.shift_left (ld64 (N.add p #32n)) 16) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 24 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = ld64 (N.add p #40n) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 40) (I64.shift_left (ld64 (N.add p #48n)) 24) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 16 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 56) (I64.shift_left (ld64 (N.add p #56n)) 8) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 32) (I64.shift_left (ld64 (N.add p #64n)) 32) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 8 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 48) (I64.shift_left (ld64 (N.add p #72n)) 16) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 24 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = ld64 (N.add p #80n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 40) (I64.shift_left (ld64 (N.add p #88n)) 24) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 16 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 56) (I64.shift_left (ld64 (N.add p #96n)) 8) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 32) (I64.shift_left (ld64 (N.add p #104n)) 32) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #104n)) 8 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 48) (I64.shift_left (ld64 (N.add p #112n)) 16) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #112n)) 24 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = ld64 (N.add p #120n) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 40) (I64.shift_left (ld64 (N.add p #128n)) 24) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #128n)) 16 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 56) (I64.shift_left (ld64 (N.add p #136n)) 8) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 32) (I64.shift_left (ld64 (N.add p #144n)) 32) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #144n)) 8 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 48) (I64.shift_left (ld64 (N.add p #152n)) 16) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #152n)) 24 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0xfffffL) (I64.logand (I64.shift_left x 12) #0xfffff00000000L)) bb);
    p <- N.add p #160n;
    o <- o + 32
  done

let unpack_21 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 42) (I64.shift_left (ld64 (N.add p #8n)) 22) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #8n)) 20 in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 62) (I64.shift_left (ld64 (N.add p #16n)) 2) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 40) (I64.shift_left (ld64 (N.add p #24n)) 24) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 18 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 60) (I64.shift_left (ld64 (N.add p #32n)) 4) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 38) (I64.shift_left (ld64 (N.add p #40n)) 26) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 16 in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 58) (I64.shift_left (ld64 (N.add p #48n)) 6) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 36) (I64.shift_left (ld64 (N.add p #56n)) 28) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 14 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 56) (I64.shift_left (ld64 (N.add p #64n)) 8) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 34) (I64.shift_left (ld64 (N.add p #72n)) 30) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 12 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 54) (I64.shift_left (ld64 (N.add p #80n)) 10) in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 32) (I64.shift_left (ld64 (N.add p #88n)) 32) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 10 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 52) (I64.shift_left (ld64 (N.add p #96n)) 12) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 30) (I64.shift_left (ld64 (N.add p #104n)) 34) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #104n)) 8 in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 50) (I64.shift_left (ld64 (N.add p #112n)) 14) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 28) (I64.shift_left (ld64 (N.add p #120n)) 36) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #120n)) 6 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 48) (I64.shift_left (ld64 (N.add p #128n)) 16) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 26) (I64.shift_left (ld64 (N.add p #136n)) 38) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #136n)) 4 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 46) (I64.shift_left (ld64 (N.add p #144n)) 18) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 24) (I64.shift_left (ld64 (N.add p #152n)) 40) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #152n)) 2 in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 44) (I64.shift_left (ld64 (N.add p #160n)) 20) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #160n)) 22 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x1fffffL) (I64.logand (I64.shift_left x 11) #0x1fffff00000000L)) bb);
    p <- N.add p #168n;
    o <- o + 32
  done

let unpack_22 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 44) (I64.shift_left (ld64 (N.add p #8n)) 20) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 24) (I64.shift_left (ld64 (N.add p #16n)) 40) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 4 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 48) (I64.shift_left (ld64 (N.add p #24n)) 16) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 28) (I64.shift_left (ld64 (N.add p #32n)) 36) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 8 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 52) (I64.shift_left (ld64 (N.add p #40n)) 12) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 32) (I64.shift_left (ld64 (N.add p #48n)) 32) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 12 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 56) (I64.shift_left (ld64 (N.add p #56n)) 8) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 36) (I64.shift_left (ld64 (N.add p #64n)) 28) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 16 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 60) (I64.shift_left (ld64 (N.add p #72n)) 4) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 40) (I64.shift_left (ld64 (N.add p #80n)) 24) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 20 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = ld64 (N.add p #88n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 44) (I64.shift_left (ld64 (N.add p #96n)) 20) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 24) (I64.shift_left (ld64 (N.add p #104n)) 40) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #104n)) 4 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 48) (I64.shift_left (ld64 (N.add p #112n)) 16) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 28) (I64.shift_left (ld64 (N.add p #120n)) 36) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #120n)) 8 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 52) (I64.shift_left (ld64 (N.add p #128n)) 12) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 32) (I64.shift_left (ld64 (N.add p #136n)) 32) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #136n)) 12 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 56) (I64.shift_left (ld64 (N.add p #144n)) 8) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 36) (I64.shift_left (ld64 (N.add p #152n)) 28) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #152n)) 16 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 60) (I64.shift_left (ld64 (N.add p #160n)) 4) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #160n)) 40) (I64.shift_left (ld64 (N.add p #168n)) 24) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #168n)) 20 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x3fffffL) (I64.logand (I64.shift_left x 10) #0x3fffff00000000L)) bb);
    p <- N.add p #176n;
    o <- o + 32
  done

let unpack_23 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 46) (I64.shift_left (ld64 (N.add p #8n)) 18) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 28) (I64.shift_left (ld64 (N.add p #16n)) 36) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 10 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 56) (I64.shift_left (ld64 (N.add p #24n)) 8) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 38) (I64.shift_left (ld64 (N.add p #32n)) 26) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 20) (I64.shift_left (ld64 (N.add p #40n)) 44) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 2 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 48) (I64.shift_left (ld64 (N.add p #48n)) 16) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 30) (I64.shift_left (ld64 (N.add p #56n)) 34) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 12 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 58) (I64.shift_left (ld64 (N.add p #64n)) 6) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 40) (I64.shift_left (ld64 (N.add p #72n)) 24) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 22) (I64.shift_left (ld64 (N.add p #80n)) 42) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 4 in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 50) (I64.shift_left (ld64 (N.add p #88n)) 14) in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 32) (I64.shift_left (ld64 (N.add p #96n)) 32) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #96n)) 14 in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 60) (I64.shift_left (ld64 (N.add p #104n)) 4) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 42) (I64.shift_left (ld64 (N.add p #112n)) 22) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 24) (I64.shift_left (ld64 (N.add p #120n)) 40) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #120n)) 6 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 52) (I64.shift_left (ld64 (N.add p #128n)) 12) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 34) (I64.shift_left (ld64 (N.add p #136n)) 30) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #136n)) 16 in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 62) (I64.shift_left (ld64 (N.add p #144n)) 2) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 44) (I64.shift_left (ld64 (N.add p #152n)) 20) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 26) (I64.shift_left (ld64 (N.add p #160n)) 38) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #160n)) 8 in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #160n)) 54) (I64.shift_left (ld64 (N.add p #168n)) 10) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #168n)) 36) (I64.shift_left (ld64 (N.add p #176n)) 28) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #176n)) 18 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x7fffffL) (I64.logand (I64.shift_left x 9) #0x7fffff00000000L)) bb);
    p <- N.add p #184n;
    o <- o + 32
  done

let unpack_24 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 48) (I64.shift_left (ld64 (N.add p #8n)) 16) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 32) (I64.shift_left (ld64 (N.add p #16n)) 32) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #16n)) 16 in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = ld64 (N.add p #24n) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 48) (I64.shift_left (ld64 (N.add p #32n)) 16) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 32) (I64.shift_left (ld64 (N.add p #40n)) 32) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 16 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = ld64 (N.add p #48n) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 48) (I64.shift_left (ld64 (N.add p #56n)) 16) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 32) (I64.shift_left (ld64 (N.add p #64n)) 32) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 16 in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = ld64 (N.add p #72n) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 48) (I64.shift_left (ld64 (N.add p #80n)) 16) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 32) (I64.shift_left (ld64 (N.add p #88n)) 32) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #88n)) 16 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = ld64 (N.add p #96n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 48) (I64.shift_left (ld64 (N.add p #104n)) 16) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 32) (I64.shift_left (ld64 (N.add p #112n)) 32) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #112n)) 16 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = ld64 (N.add p #120n) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 48) (I64.shift_left (ld64 (N.add p #128n)) 16) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 32) (I64.shift_left (ld64 (N.add p #136n)) 32) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #136n)) 16 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = ld64 (N.add p #144n) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 48) (I64.shift_left (ld64 (N.add p #152n)) 16) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 32) (I64.shift_left (ld64 (N.add p #160n)) 32) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #160n)) 16 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = ld64 (N.add p #168n) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #168n)) 48) (I64.shift_left (ld64 (N.add p #176n)) 16) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #176n)) 32) (I64.shift_left (ld64 (N.add p #184n)) 32) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #184n)) 16 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0xffffffL) (I64.logand (I64.shift_left x 8) #0xffffff00000000L)) bb);
    p <- N.add p #192n;
    o <- o + 32
  done

let unpack_25 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 50) (I64.shift_left (ld64 (N.add p #8n)) 14) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 36) (I64.shift_left (ld64 (N.add p #16n)) 28) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 22) (I64.shift_left (ld64 (N.add p #24n)) 42) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #24n)) 8 in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 58) (I64.shift_left (ld64 (N.add p #32n)) 6) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 44) (I64.shift_left (ld64 (N.add p #40n)) 20) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 30) (I64.shift_left (ld64 (N.add p #48n)) 34) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 16) (I64.shift_left (ld64 (N.add p #56n)) 48) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #56n)) 2 in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 52) (I64.shift_left (ld64 (N.add p #64n)) 12) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 38) (I64.shift_left (ld64 (N.add p #72n)) 26) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 24) (I64.shift_left (ld64 (N.add p #80n)) 40) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 10 in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 60) (I64.shift_left (ld64 (N.add p #88n)) 4) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 46) (I64.shift_left (ld64 (N.add p #96n)) 18) in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 32) (I64.shift_left (ld64 (N.add p #104n)) 32) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 18) (I64.shift_left (ld64 (N.add p #112n)) 46) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #112n)) 4 in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 54) (I64.shift_left (ld64 (N.add p #120n)) 10) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 40) (I64.shift_left (ld64 (N.add p #128n)) 24) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 26) (I64.shift_left (ld64 (N.add p #136n)) 38) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #136n)) 12 in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 62) (I64.shift_left (ld64 (N.add p #144n)) 2) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 48) (I64.shift_left (ld64 (N.add p #152n)) 16) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 34) (I64.shift_left (ld64 (N.add p #160n)) 30) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #160n)) 20) (I64.shift_left (ld64 (N.add p #168n)) 44) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #168n)) 6 in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #168n)) 56) (I64.shift_left (ld64 (N.add p #176n)) 8) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #176n)) 42) (I64.shift_left (ld64 (N.add p #184n)) 22) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #184n)) 28) (I64.shift_left (ld64 (N.add p #192n)) 36) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #192n)) 14 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x1ffffffL) (I64.logand (I64.shift_left x 7) #0x1ffffff00000000L)) bb);
    p <- N.add p #200n;
    o <- o + 32
  done

let unpack_26 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 52) (I64.shift_left (ld64 (N.add p #8n)) 12) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 40) (I64.shift_left (ld64 (N.add p #16n)) 24) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 28) (I64.shift_left (ld64 (N.add p #24n)) 36) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 16) (I64.shift_left (ld64 (N.add p #32n)) 48) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #32n)) 4 in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 56) (I64.shift_left (ld64 (N.add p #40n)) 8) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 44) (I64.shift_left (ld64 (N.add p #48n)) 20) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 32) (I64.shift_left (ld64 (N.add p #56n)) 32) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 20) (I64.shift_left (ld64 (N.add p #64n)) 44) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #64n)) 8 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 60) (I64.shift_left (ld64 (N.add p #72n)) 4) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 48) (I64.shift_left (ld64 (N.add p #80n)) 16) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 36) (I64.shift_left (ld64 (N.add p #88n)) 28) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 24) (I64.shift_left (ld64 (N.add p #96n)) 40) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #96n)) 12 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = ld64 (N.add p #104n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 52) (I64.shift_left (ld64 (N.add p #112n)) 12) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 40) (I64.shift_left (ld64 (N.add p #120n)) 24) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 28) (I64.shift_left (ld64 (N.add p #128n)) 36) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 16) (I64.shift_left (ld64 (N.add p #136n)) 48) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #136n)) 4 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 56) (I64.shift_left (ld64 (N.add p #144n)) 8) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 44) (I64.shift_left (ld64 (N.add p #152n)) 20) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 32) (I64.shift_left (ld64 (N.add p #160n)) 32) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #160n)) 20) (I64.shift_left (ld64 (N.add p #168n)) 44) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #168n)) 8 in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #168n)) 60) (I64.shift_left (ld64 (N.add p #176n)) 4) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #176n)) 48) (I64.shift_left (ld64 (N.add p #184n)) 16) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #184n)) 36) (I64.shift_left (ld64 (N.add p #192n)) 28) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #192n)) 24) (I64.shift_left (ld64 (N.add p #200n)) 40) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #200n)) 12 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x3ffffffL) (I64.logand (I64.shift_left x 6) #0x3ffffff00000000L)) bb);
    p <- N.add p #208n;
    o <- o + 32
  done

let unpack_27 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 54) (I64.shift_left (ld64 (N.add p #8n)) 10) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 44) (I64.shift_left (ld64 (N.add p #16n)) 20) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 34) (I64.shift_left (ld64 (N.add p #24n)) 30) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 24) (I64.shift_left (ld64 (N.add p #32n)) 40) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 14) (I64.shift_left (ld64 (N.add p #40n)) 50) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #40n)) 4 in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 58) (I64.shift_left (ld64 (N.add p #48n)) 6) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 48) (I64.shift_left (ld64 (N.add p #56n)) 16) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 38) (I64.shift_left (ld64 (N.add p #64n)) 26) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 28) (I64.shift_left (ld64 (N.add p #72n)) 36) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 18) (I64.shift_left (ld64 (N.add p #80n)) 46) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #80n)) 8 in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 62) (I64.shift_left (ld64 (N.add p #88n)) 2) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 52) (I64.shift_left (ld64 (N.add p #96n)) 12) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 42) (I64.shift_left (ld64 (N.add p #104n)) 22) in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 32) (I64.shift_left (ld64 (N.add p #112n)) 32) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 22) (I64.shift_left (ld64 (N.add p #120n)) 42) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 12) (I64.shift_left (ld64 (N.add p #128n)) 52) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #128n)) 2 in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 56) (I64.shift_left (ld64 (N.add p #136n)) 8) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 46) (I64.shift_left (ld64 (N.add p #144n)) 18) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 36) (I64.shift_left (ld64 (N.add p #152n)) 28) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 26) (I64.shift_left (ld64 (N.add p #160n)) 38) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #160n)) 16) (I64.shift_left (ld64 (N.add p #168n)) 48) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #168n)) 6 in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #168n)) 60) (I64.shift_left (ld64 (N.add p #176n)) 4) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #176n)) 50) (I64.shift_left (ld64 (N.add p #184n)) 14) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #184n)) 40) (I64.shift_left (ld64 (N.add p #192n)) 24) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #192n)) 30) (I64.shift_left (ld64 (N.add p #200n)) 34) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #200n)) 20) (I64.shift_left (ld64 (N.add p #208n)) 44) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #208n)) 10 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x7ffffffL) (I64.logand (I64.shift_left x 5) #0x7ffffff00000000L)) bb);
    p <- N.add p #216n;
    o <- o + 32
  done

let unpack_28 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 56) (I64.shift_left (ld64 (N.add p #8n)) 8) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 48) (I64.shift_left (ld64 (N.add p #16n)) 16) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 40) (I64.shift_left (ld64 (N.add p #24n)) 24) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 32) (I64.shift_left (ld64 (N.add p #32n)) 32) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 24) (I64.shift_left (ld64 (N.add p #40n)) 40) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 16) (I64.shift_left (ld64 (N.add p #48n)) 48) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #48n)) 8 in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = ld64 (N.add p #56n) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 56) (I64.shift_left (ld64 (N.add p #64n)) 8) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 48) (I64.shift_left (ld64 (N.add p #72n)) 16) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 40) (I64.shift_left (ld64 (N.add p #80n)) 24) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 32) (I64.shift_left (ld64 (N.add p #88n)) 32) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 24) (I64.shift_left (ld64 (N.add p #96n)) 40) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 16) (I64.shift_left (ld64 (N.add p #104n)) 48) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #104n)) 8 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = ld64 (N.add p #112n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 56) (I64.shift_left (ld64 (N.add p #120n)) 8) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 48) (I64.shift_left (ld64 (N.add p #128n)) 16) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 40) (I64.shift_left (ld64 (N.add p #136n)) 24) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 32) (I64.shift_left (ld64 (N.add p #144n)) 32) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 24) (I64.shift_left (ld64 (N.add p #152n)) 40) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 16) (I64.shift_left (ld64 (N.add p #160n)) 48) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #160n)) 8 in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = ld64 (N.add p #168n) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #168n)) 56) (I64.shift_left (ld64 (N.add p #176n)) 8) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #176n)) 48) (I64.shift_left (ld64 (N.add p #184n)) 16) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #184n)) 40) (I64.shift_left (ld64 (N.add p #192n)) 24) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #192n)) 32) (I64.shift_left (ld64 (N.add p #200n)) 32) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #200n)) 24) (I64.shift_left (ld64 (N.add p #208n)) 40) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #208n)) 16) (I64.shift_left (ld64 (N.add p #216n)) 48) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #216n)) 8 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0xfffffffL) (I64.logand (I64.shift_left x 4) #0xfffffff00000000L)) bb);
    p <- N.add p #224n;
    o <- o + 32
  done

let unpack_29 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 58) (I64.shift_left (ld64 (N.add p #8n)) 6) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 52) (I64.shift_left (ld64 (N.add p #16n)) 12) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 46) (I64.shift_left (ld64 (N.add p #24n)) 18) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 40) (I64.shift_left (ld64 (N.add p #32n)) 24) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 34) (I64.shift_left (ld64 (N.add p #40n)) 30) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 28) (I64.shift_left (ld64 (N.add p #48n)) 36) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 22) (I64.shift_left (ld64 (N.add p #56n)) 42) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 16) (I64.shift_left (ld64 (N.add p #64n)) 48) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 10) (I64.shift_left (ld64 (N.add p #72n)) 54) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #72n)) 4 in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 62) (I64.shift_left (ld64 (N.add p #80n)) 2) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 56) (I64.shift_left (ld64 (N.add p #88n)) 8) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 50) (I64.shift_left (ld64 (N.add p #96n)) 14) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 44) (I64.shift_left (ld64 (N.add p #104n)) 20) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 38) (I64.shift_left (ld64 (N.add p #112n)) 26) in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 32) (I64.shift_left (ld64 (N.add p #120n)) 32) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 26) (I64.shift_left (ld64 (N.add p #128n)) 38) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 20) (I64.shift_left (ld64 (N.add p #136n)) 44) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 14) (I64.shift_left (ld64 (N.add p #144n)) 50) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 8) (I64.shift_left (ld64 (N.add p #152n)) 56) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #152n)) 2 in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 60) (I64.shift_left (ld64 (N.add p #160n)) 4) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #160n)) 54) (I64.shift_left (ld64 (N.add p #168n)) 10) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #168n)) 48) (I64.shift_left (ld64 (N.add p #176n)) 16) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #176n)) 42) (I64.shift_left (ld64 (N.add p #184n)) 22) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #184n)) 36) (I64.shift_left (ld64 (N.add p #192n)) 28) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #192n)) 30) (I64.shift_left (ld64 (N.add p #200n)) 34) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #200n)) 24) (I64.shift_left (ld64 (N.add p #208n)) 40) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #208n)) 18) (I64.shift_left (ld64 (N.add p #216n)) 46) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #216n)) 12) (I64.shift_left (ld64 (N.add p #224n)) 52) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #224n)) 6 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x1fffffffL) (I64.logand (I64.shift_left x 3) #0x1fffffff00000000L)) bb);
    p <- N.add p #232n;
    o <- o + 32
  done

let unpack_30 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 60) (I64.shift_left (ld64 (N.add p #8n)) 4) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 56) (I64.shift_left (ld64 (N.add p #16n)) 8) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 52) (I64.shift_left (ld64 (N.add p #24n)) 12) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 48) (I64.shift_left (ld64 (N.add p #32n)) 16) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 44) (I64.shift_left (ld64 (N.add p #40n)) 20) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 40) (I64.shift_left (ld64 (N.add p #48n)) 24) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 36) (I64.shift_left (ld64 (N.add p #56n)) 28) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 32) (I64.shift_left (ld64 (N.add p #64n)) 32) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 28) (I64.shift_left (ld64 (N.add p #72n)) 36) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 24) (I64.shift_left (ld64 (N.add p #80n)) 40) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 20) (I64.shift_left (ld64 (N.add p #88n)) 44) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 16) (I64.shift_left (ld64 (N.add p #96n)) 48) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 12) (I64.shift_left (ld64 (N.add p #104n)) 52) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 8) (I64.shift_left (ld64 (N.add p #112n)) 56) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #112n)) 4 in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = ld64 (N.add p #120n) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 60) (I64.shift_left (ld64 (N.add p #128n)) 4) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 56) (I64.shift_left (ld64 (N.add p #136n)) 8) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 52) (I64.shift_left (ld64 (N.add p #144n)) 12) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 48) (I64.shift_left (ld64 (N.add p #152n)) 16) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 44) (I64.shift_left (ld64 (N.add p #160n)) 20) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #160n)) 40) (I64.shift_left (ld64 (N.add p #168n)) 24) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #168n)) 36) (I64.shift_left (ld64 (N.add p #176n)) 28) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #176n)) 32) (I64.shift_left (ld64 (N.add p #184n)) 32) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #184n)) 28) (I64.shift_left (ld64 (N.add p #192n)) 36) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #192n)) 24) (I64.shift_left (ld64 (N.add p #200n)) 40) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #200n)) 20) (I64.shift_left (ld64 (N.add p #208n)) 44) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #208n)) 16) (I64.shift_left (ld64 (N.add p #216n)) 48) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #216n)) 12) (I64.shift_left (ld64 (N.add p #224n)) 52) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #224n)) 8) (I64.shift_left (ld64 (N.add p #232n)) 56) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #232n)) 4 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x3fffffffL) (I64.logand (I64.shift_left x 2) #0x3fffffff00000000L)) bb);
    p <- N.add p #240n;
    o <- o + 32
  done

let unpack_31 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    let x = ld64 p in
    aset out o (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 p) 62) (I64.shift_left (ld64 (N.add p #8n)) 2) in
    aset out (o + 1) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #8n)) 60) (I64.shift_left (ld64 (N.add p #16n)) 4) in
    aset out (o + 2) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #16n)) 58) (I64.shift_left (ld64 (N.add p #24n)) 6) in
    aset out (o + 3) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #24n)) 56) (I64.shift_left (ld64 (N.add p #32n)) 8) in
    aset out (o + 4) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #32n)) 54) (I64.shift_left (ld64 (N.add p #40n)) 10) in
    aset out (o + 5) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #40n)) 52) (I64.shift_left (ld64 (N.add p #48n)) 12) in
    aset out (o + 6) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #48n)) 50) (I64.shift_left (ld64 (N.add p #56n)) 14) in
    aset out (o + 7) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #56n)) 48) (I64.shift_left (ld64 (N.add p #64n)) 16) in
    aset out (o + 8) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #64n)) 46) (I64.shift_left (ld64 (N.add p #72n)) 18) in
    aset out (o + 9) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #72n)) 44) (I64.shift_left (ld64 (N.add p #80n)) 20) in
    aset out (o + 10) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #80n)) 42) (I64.shift_left (ld64 (N.add p #88n)) 22) in
    aset out (o + 11) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #88n)) 40) (I64.shift_left (ld64 (N.add p #96n)) 24) in
    aset out (o + 12) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #96n)) 38) (I64.shift_left (ld64 (N.add p #104n)) 26) in
    aset out (o + 13) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #104n)) 36) (I64.shift_left (ld64 (N.add p #112n)) 28) in
    aset out (o + 14) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #112n)) 34) (I64.shift_left (ld64 (N.add p #120n)) 30) in
    aset out (o + 15) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #120n)) 32) (I64.shift_left (ld64 (N.add p #128n)) 32) in
    aset out (o + 16) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #128n)) 30) (I64.shift_left (ld64 (N.add p #136n)) 34) in
    aset out (o + 17) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #136n)) 28) (I64.shift_left (ld64 (N.add p #144n)) 36) in
    aset out (o + 18) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #144n)) 26) (I64.shift_left (ld64 (N.add p #152n)) 38) in
    aset out (o + 19) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #152n)) 24) (I64.shift_left (ld64 (N.add p #160n)) 40) in
    aset out (o + 20) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #160n)) 22) (I64.shift_left (ld64 (N.add p #168n)) 42) in
    aset out (o + 21) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #168n)) 20) (I64.shift_left (ld64 (N.add p #176n)) 44) in
    aset out (o + 22) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #176n)) 18) (I64.shift_left (ld64 (N.add p #184n)) 46) in
    aset out (o + 23) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #184n)) 16) (I64.shift_left (ld64 (N.add p #192n)) 48) in
    aset out (o + 24) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #192n)) 14) (I64.shift_left (ld64 (N.add p #200n)) 50) in
    aset out (o + 25) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #200n)) 12) (I64.shift_left (ld64 (N.add p #208n)) 52) in
    aset out (o + 26) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #208n)) 10) (I64.shift_left (ld64 (N.add p #216n)) 54) in
    aset out (o + 27) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #216n)) 8) (I64.shift_left (ld64 (N.add p #224n)) 56) in
    aset out (o + 28) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #224n)) 6) (I64.shift_left (ld64 (N.add p #232n)) 58) in
    aset out (o + 29) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.logor (I64.shift_right_logical (ld64 (N.add p #232n)) 4) (I64.shift_left (ld64 (N.add p #240n)) 60) in
    aset out (o + 30) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    let x = I64.shift_right_logical (ld64 (N.add p #240n)) 2 in
    aset out (o + 31) (I64.add (I64.logor (I64.logand x #0x7fffffffL) (I64.logand (I64.shift_left x 1) #0x7fffffff00000000L)) bb);
    p <- N.add p #248n;
    o <- o + 32
  done

let unpack_32 (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =
  let mutable p = inp in
  let mutable o = off in
  while o < last do
    aset out o (I64.add (ld64 p) bb);
    aset out (o + 1) (I64.add (ld64 (N.add p #8n)) bb);
    aset out (o + 2) (I64.add (ld64 (N.add p #16n)) bb);
    aset out (o + 3) (I64.add (ld64 (N.add p #24n)) bb);
    aset out (o + 4) (I64.add (ld64 (N.add p #32n)) bb);
    aset out (o + 5) (I64.add (ld64 (N.add p #40n)) bb);
    aset out (o + 6) (I64.add (ld64 (N.add p #48n)) bb);
    aset out (o + 7) (I64.add (ld64 (N.add p #56n)) bb);
    aset out (o + 8) (I64.add (ld64 (N.add p #64n)) bb);
    aset out (o + 9) (I64.add (ld64 (N.add p #72n)) bb);
    aset out (o + 10) (I64.add (ld64 (N.add p #80n)) bb);
    aset out (o + 11) (I64.add (ld64 (N.add p #88n)) bb);
    aset out (o + 12) (I64.add (ld64 (N.add p #96n)) bb);
    aset out (o + 13) (I64.add (ld64 (N.add p #104n)) bb);
    aset out (o + 14) (I64.add (ld64 (N.add p #112n)) bb);
    aset out (o + 15) (I64.add (ld64 (N.add p #120n)) bb);
    aset out (o + 16) (I64.add (ld64 (N.add p #128n)) bb);
    aset out (o + 17) (I64.add (ld64 (N.add p #136n)) bb);
    aset out (o + 18) (I64.add (ld64 (N.add p #144n)) bb);
    aset out (o + 19) (I64.add (ld64 (N.add p #152n)) bb);
    aset out (o + 20) (I64.add (ld64 (N.add p #160n)) bb);
    aset out (o + 21) (I64.add (ld64 (N.add p #168n)) bb);
    aset out (o + 22) (I64.add (ld64 (N.add p #176n)) bb);
    aset out (o + 23) (I64.add (ld64 (N.add p #184n)) bb);
    aset out (o + 24) (I64.add (ld64 (N.add p #192n)) bb);
    aset out (o + 25) (I64.add (ld64 (N.add p #200n)) bb);
    aset out (o + 26) (I64.add (ld64 (N.add p #208n)) bb);
    aset out (o + 27) (I64.add (ld64 (N.add p #216n)) bb);
    aset out (o + 28) (I64.add (ld64 (N.add p #224n)) bb);
    aset out (o + 29) (I64.add (ld64 (N.add p #232n)) bb);
    aset out (o + 30) (I64.add (ld64 (N.add p #240n)) bb);
    aset out (o + 31) (I64.add (ld64 (N.add p #248n)) bb);
    p <- N.add p #256n;
    o <- o + 32
  done

(* Des valeurs de w bits lues à l'adresse inp, écrites par paires dans out, du mot off au mot last exclu, par
   groupes entiers de 32 mots ; bb : la base dans les deux moitiés d'un mot. *)
let unpack w inp (out : int64_u array) off last (bb : int64_u) =
  let p = N.of_int inp in
  match w with
  | 1 -> unpack_1 p out off last bb
  | 2 -> unpack_2 p out off last bb
  | 3 -> unpack_3 p out off last bb
  | 4 -> unpack_4 p out off last bb
  | 5 -> unpack_5 p out off last bb
  | 6 -> unpack_6 p out off last bb
  | 7 -> unpack_7 p out off last bb
  | 8 -> unpack_8 p out off last bb
  | 9 -> unpack_9 p out off last bb
  | 10 -> unpack_10 p out off last bb
  | 11 -> unpack_11 p out off last bb
  | 12 -> unpack_12 p out off last bb
  | 13 -> unpack_13 p out off last bb
  | 14 -> unpack_14 p out off last bb
  | 15 -> unpack_15 p out off last bb
  | 16 -> unpack_16 p out off last bb
  | 17 -> unpack_17 p out off last bb
  | 18 -> unpack_18 p out off last bb
  | 19 -> unpack_19 p out off last bb
  | 20 -> unpack_20 p out off last bb
  | 21 -> unpack_21 p out off last bb
  | 22 -> unpack_22 p out off last bb
  | 23 -> unpack_23 p out off last bb
  | 24 -> unpack_24 p out off last bb
  | 25 -> unpack_25 p out off last bb
  | 26 -> unpack_26 p out off last bb
  | 27 -> unpack_27 p out off last bb
  | 28 -> unpack_28 p out off last bb
  | 29 -> unpack_29 p out off last bb
  | 30 -> unpack_30 p out off last bb
  | 31 -> unpack_31 p out off last bb
  | 32 -> unpack_32 p out off last bb
  | _ -> ()
