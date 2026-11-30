(* Code engendré par gen_unpack.ml ; ne pas modifier. *)
module I64 = Stdlib_upstream_compatible.Int64_u
module I32 = Stdlib_upstream_compatible.Int32_u
module N = Stdlib_upstream_compatible.Nativeint_u

external[@layout_poly] aset : ('a : any mod separable). 'a array -> int -> 'a -> unit = "%array_unsafe_set"
external ld64 : nativeint_u -> int64_u = "olap_unused" "caml_native_pointer_load_unboxed_int64"
  [@@noalloc] [@@builtin] [@@no_effects]
external ld32 : nativeint_u -> int32_u = "olap_unused" "caml_native_pointer_load_unboxed_int32"
  [@@noalloc] [@@builtin] [@@no_effects]
external ld16 : nativeint_u -> (int[@untagged]) = "olap_unused" "caml_native_pointer_load_unsigned_int16"
  [@@noalloc] [@@builtin] [@@no_effects]
external ld8 : nativeint_u -> (int[@untagged]) = "olap_unused" "caml_native_pointer_load_unsigned_int8"
  [@@noalloc] [@@builtin] [@@no_effects]

let unpack_1 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x1L)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 1) #0x1L)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 2) #0x1L)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 3) #0x1L)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 4) #0x1L)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 5) #0x1L)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 6) #0x1L)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 7) #0x1L)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 8) #0x1L)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 9) #0x1L)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 10) #0x1L)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 11) #0x1L)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 12) #0x1L)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 13) #0x1L)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 14) #0x1L)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 15) #0x1L)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 16) #0x1L)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 17) #0x1L)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 18) #0x1L)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 19) #0x1L)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 20) #0x1L)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 21) #0x1L)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 22) #0x1L)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 23) #0x1L)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 24) #0x1L)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 25) #0x1L)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 26) #0x1L)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 27) #0x1L)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 28) #0x1L)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 29) #0x1L)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 30) #0x1L)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 31) #0x1L)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 32) #0x1L)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 33) #0x1L)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 34) #0x1L)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 35) #0x1L)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 36) #0x1L)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 37) #0x1L)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 38) #0x1L)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 39) #0x1L)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 40) #0x1L)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 41) #0x1L)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 42) #0x1L)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 43) #0x1L)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 44) #0x1L)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 45) #0x1L)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 46) #0x1L)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 47) #0x1L)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 48) #0x1L)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 49) #0x1L)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 50) #0x1L)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 51) #0x1L)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 52) #0x1L)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 53) #0x1L)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 54) #0x1L)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 55) #0x1L)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 56) #0x1L)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 57) #0x1L)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 58) #0x1L)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 59) #0x1L)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 60) #0x1L)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 61) #0x1L)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 62) #0x1L)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 63) #0x1L)) base);
    i <- i + 8;
    o <- o + 64
  done

let unpack_2 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x3L)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 2) #0x3L)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 4) #0x3L)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 6) #0x3L)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 8) #0x3L)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 10) #0x3L)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 12) #0x3L)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 14) #0x3L)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 16) #0x3L)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 18) #0x3L)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 20) #0x3L)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 22) #0x3L)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 24) #0x3L)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 26) #0x3L)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 28) #0x3L)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 30) #0x3L)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 32) #0x3L)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 34) #0x3L)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 36) #0x3L)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 38) #0x3L)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 40) #0x3L)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 42) #0x3L)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 44) #0x3L)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 46) #0x3L)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 48) #0x3L)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 50) #0x3L)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 52) #0x3L)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 54) #0x3L)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 56) #0x3L)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 58) #0x3L)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 60) #0x3L)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 62) #0x3L)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w1 #0x3L)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 2) #0x3L)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 4) #0x3L)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 6) #0x3L)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 8) #0x3L)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 10) #0x3L)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 12) #0x3L)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 14) #0x3L)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 16) #0x3L)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 18) #0x3L)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 20) #0x3L)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 22) #0x3L)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 24) #0x3L)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 26) #0x3L)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 28) #0x3L)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 30) #0x3L)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 32) #0x3L)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 34) #0x3L)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 36) #0x3L)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 38) #0x3L)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 40) #0x3L)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 42) #0x3L)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 44) #0x3L)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 46) #0x3L)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 48) #0x3L)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 50) #0x3L)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 52) #0x3L)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 54) #0x3L)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 56) #0x3L)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 58) #0x3L)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 60) #0x3L)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 62) #0x3L)) base);
    i <- i + 16;
    o <- o + 64
  done

let unpack_3 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x7L)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 3) #0x7L)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 6) #0x7L)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 9) #0x7L)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 12) #0x7L)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 15) #0x7L)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 18) #0x7L)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 21) #0x7L)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 24) #0x7L)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 27) #0x7L)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 30) #0x7L)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 33) #0x7L)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 36) #0x7L)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 39) #0x7L)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 42) #0x7L)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 45) #0x7L)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 48) #0x7L)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 51) #0x7L)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 54) #0x7L)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 57) #0x7L)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 60) #0x7L)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 63) (I64.shift_left w1 1)) #0x7L)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 2) #0x7L)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 5) #0x7L)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 8) #0x7L)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 11) #0x7L)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 14) #0x7L)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 17) #0x7L)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 20) #0x7L)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 23) #0x7L)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 26) #0x7L)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 29) #0x7L)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 32) #0x7L)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 35) #0x7L)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 38) #0x7L)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 41) #0x7L)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 44) #0x7L)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 47) #0x7L)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 50) #0x7L)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 53) #0x7L)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 56) #0x7L)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 59) #0x7L)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 62) (I64.shift_left w2 2)) #0x7L)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 1) #0x7L)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 4) #0x7L)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 7) #0x7L)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 10) #0x7L)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 13) #0x7L)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 16) #0x7L)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 19) #0x7L)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 22) #0x7L)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 25) #0x7L)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 28) #0x7L)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 31) #0x7L)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 34) #0x7L)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 37) #0x7L)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 40) #0x7L)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 43) #0x7L)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 46) #0x7L)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 49) #0x7L)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 52) #0x7L)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 55) #0x7L)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 58) #0x7L)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 61) #0x7L)) base);
    i <- i + 24;
    o <- o + 64
  done

let unpack_4 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0xfL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 4) #0xfL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 8) #0xfL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 12) #0xfL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 16) #0xfL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 20) #0xfL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 24) #0xfL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 28) #0xfL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 32) #0xfL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 36) #0xfL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 40) #0xfL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 44) #0xfL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 48) #0xfL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 52) #0xfL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 56) #0xfL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 60) #0xfL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand w1 #0xfL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 4) #0xfL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 8) #0xfL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 12) #0xfL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 16) #0xfL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 20) #0xfL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 24) #0xfL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 28) #0xfL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 32) #0xfL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 36) #0xfL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 40) #0xfL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 44) #0xfL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 48) #0xfL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 52) #0xfL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 56) #0xfL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 60) #0xfL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w2 #0xfL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 4) #0xfL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 8) #0xfL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 12) #0xfL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 16) #0xfL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 20) #0xfL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 24) #0xfL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 28) #0xfL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 32) #0xfL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 36) #0xfL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 40) #0xfL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 44) #0xfL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 48) #0xfL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 52) #0xfL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 56) #0xfL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 60) #0xfL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand w3 #0xfL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 4) #0xfL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 8) #0xfL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 12) #0xfL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 16) #0xfL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 20) #0xfL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 24) #0xfL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 28) #0xfL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 32) #0xfL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 36) #0xfL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 40) #0xfL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 44) #0xfL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 48) #0xfL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 52) #0xfL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 56) #0xfL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 60) #0xfL)) base);
    i <- i + 32;
    o <- o + 64
  done

let unpack_5 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x1fL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 5) #0x1fL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 10) #0x1fL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 15) #0x1fL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 20) #0x1fL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 25) #0x1fL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 30) #0x1fL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 35) #0x1fL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 40) #0x1fL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 45) #0x1fL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 50) #0x1fL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 55) #0x1fL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 60) (I64.shift_left w1 4)) #0x1fL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 1) #0x1fL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 6) #0x1fL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 11) #0x1fL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 16) #0x1fL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 21) #0x1fL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 26) #0x1fL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 31) #0x1fL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 36) #0x1fL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 41) #0x1fL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 46) #0x1fL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 51) #0x1fL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 56) #0x1fL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 61) (I64.shift_left w2 3)) #0x1fL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 2) #0x1fL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 7) #0x1fL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 12) #0x1fL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 17) #0x1fL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 22) #0x1fL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 27) #0x1fL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 32) #0x1fL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 37) #0x1fL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 42) #0x1fL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 47) #0x1fL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 52) #0x1fL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 57) #0x1fL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 62) (I64.shift_left w3 2)) #0x1fL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 3) #0x1fL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 8) #0x1fL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 13) #0x1fL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 18) #0x1fL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 23) #0x1fL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 28) #0x1fL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 33) #0x1fL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 38) #0x1fL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 43) #0x1fL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 48) #0x1fL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 53) #0x1fL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 58) #0x1fL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 63) (I64.shift_left w4 1)) #0x1fL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 4) #0x1fL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 9) #0x1fL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 14) #0x1fL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 19) #0x1fL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 24) #0x1fL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 29) #0x1fL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 34) #0x1fL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 39) #0x1fL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 44) #0x1fL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 49) #0x1fL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 54) #0x1fL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 59) #0x1fL)) base);
    i <- i + 40;
    o <- o + 64
  done

let unpack_6 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x3fL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 6) #0x3fL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 12) #0x3fL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 18) #0x3fL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 24) #0x3fL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 30) #0x3fL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 36) #0x3fL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 42) #0x3fL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 48) #0x3fL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 54) #0x3fL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 60) (I64.shift_left w1 4)) #0x3fL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 2) #0x3fL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 8) #0x3fL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 14) #0x3fL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 20) #0x3fL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 26) #0x3fL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 32) #0x3fL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 38) #0x3fL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 44) #0x3fL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 50) #0x3fL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 56) #0x3fL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 62) (I64.shift_left w2 2)) #0x3fL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 4) #0x3fL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 10) #0x3fL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 16) #0x3fL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 22) #0x3fL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 28) #0x3fL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 34) #0x3fL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 40) #0x3fL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 46) #0x3fL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 52) #0x3fL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 58) #0x3fL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w3 #0x3fL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 6) #0x3fL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 12) #0x3fL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 18) #0x3fL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 24) #0x3fL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 30) #0x3fL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 36) #0x3fL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 42) #0x3fL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 48) #0x3fL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 54) #0x3fL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 60) (I64.shift_left w4 4)) #0x3fL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 2) #0x3fL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 8) #0x3fL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 14) #0x3fL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 20) #0x3fL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 26) #0x3fL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 32) #0x3fL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 38) #0x3fL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 44) #0x3fL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 50) #0x3fL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 56) #0x3fL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 62) (I64.shift_left w5 2)) #0x3fL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 4) #0x3fL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 10) #0x3fL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 16) #0x3fL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 22) #0x3fL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 28) #0x3fL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 34) #0x3fL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 40) #0x3fL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 46) #0x3fL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 52) #0x3fL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 58) #0x3fL)) base);
    i <- i + 48;
    o <- o + 64
  done

let unpack_7 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x7fL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 7) #0x7fL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 14) #0x7fL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 21) #0x7fL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 28) #0x7fL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 35) #0x7fL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 42) #0x7fL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 49) #0x7fL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 56) #0x7fL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 63) (I64.shift_left w1 1)) #0x7fL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 6) #0x7fL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 13) #0x7fL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 20) #0x7fL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 27) #0x7fL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 34) #0x7fL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 41) #0x7fL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 48) #0x7fL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 55) #0x7fL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 62) (I64.shift_left w2 2)) #0x7fL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 5) #0x7fL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 12) #0x7fL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 19) #0x7fL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 26) #0x7fL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 33) #0x7fL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 40) #0x7fL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 47) #0x7fL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 54) #0x7fL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 61) (I64.shift_left w3 3)) #0x7fL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 4) #0x7fL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 11) #0x7fL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 18) #0x7fL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 25) #0x7fL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 32) #0x7fL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 39) #0x7fL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 46) #0x7fL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 53) #0x7fL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 60) (I64.shift_left w4 4)) #0x7fL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 3) #0x7fL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 10) #0x7fL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 17) #0x7fL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 24) #0x7fL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 31) #0x7fL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 38) #0x7fL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 45) #0x7fL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 52) #0x7fL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 59) (I64.shift_left w5 5)) #0x7fL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 2) #0x7fL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 9) #0x7fL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 16) #0x7fL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 23) #0x7fL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 30) #0x7fL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 37) #0x7fL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 44) #0x7fL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 51) #0x7fL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 58) (I64.shift_left w6 6)) #0x7fL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 1) #0x7fL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 8) #0x7fL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 15) #0x7fL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 22) #0x7fL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 29) #0x7fL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 36) #0x7fL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 43) #0x7fL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 50) #0x7fL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 57) #0x7fL)) base);
    i <- i + 56;
    o <- o + 64
  done

let unpack_8 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    aset out (o + 0) (I32.add (I32.of_int (ld8 (N.of_int (i + 0)))) base);
    aset out (o + 1) (I32.add (I32.of_int (ld8 (N.of_int (i + 1)))) base);
    aset out (o + 2) (I32.add (I32.of_int (ld8 (N.of_int (i + 2)))) base);
    aset out (o + 3) (I32.add (I32.of_int (ld8 (N.of_int (i + 3)))) base);
    aset out (o + 4) (I32.add (I32.of_int (ld8 (N.of_int (i + 4)))) base);
    aset out (o + 5) (I32.add (I32.of_int (ld8 (N.of_int (i + 5)))) base);
    aset out (o + 6) (I32.add (I32.of_int (ld8 (N.of_int (i + 6)))) base);
    aset out (o + 7) (I32.add (I32.of_int (ld8 (N.of_int (i + 7)))) base);
    aset out (o + 8) (I32.add (I32.of_int (ld8 (N.of_int (i + 8)))) base);
    aset out (o + 9) (I32.add (I32.of_int (ld8 (N.of_int (i + 9)))) base);
    aset out (o + 10) (I32.add (I32.of_int (ld8 (N.of_int (i + 10)))) base);
    aset out (o + 11) (I32.add (I32.of_int (ld8 (N.of_int (i + 11)))) base);
    aset out (o + 12) (I32.add (I32.of_int (ld8 (N.of_int (i + 12)))) base);
    aset out (o + 13) (I32.add (I32.of_int (ld8 (N.of_int (i + 13)))) base);
    aset out (o + 14) (I32.add (I32.of_int (ld8 (N.of_int (i + 14)))) base);
    aset out (o + 15) (I32.add (I32.of_int (ld8 (N.of_int (i + 15)))) base);
    aset out (o + 16) (I32.add (I32.of_int (ld8 (N.of_int (i + 16)))) base);
    aset out (o + 17) (I32.add (I32.of_int (ld8 (N.of_int (i + 17)))) base);
    aset out (o + 18) (I32.add (I32.of_int (ld8 (N.of_int (i + 18)))) base);
    aset out (o + 19) (I32.add (I32.of_int (ld8 (N.of_int (i + 19)))) base);
    aset out (o + 20) (I32.add (I32.of_int (ld8 (N.of_int (i + 20)))) base);
    aset out (o + 21) (I32.add (I32.of_int (ld8 (N.of_int (i + 21)))) base);
    aset out (o + 22) (I32.add (I32.of_int (ld8 (N.of_int (i + 22)))) base);
    aset out (o + 23) (I32.add (I32.of_int (ld8 (N.of_int (i + 23)))) base);
    aset out (o + 24) (I32.add (I32.of_int (ld8 (N.of_int (i + 24)))) base);
    aset out (o + 25) (I32.add (I32.of_int (ld8 (N.of_int (i + 25)))) base);
    aset out (o + 26) (I32.add (I32.of_int (ld8 (N.of_int (i + 26)))) base);
    aset out (o + 27) (I32.add (I32.of_int (ld8 (N.of_int (i + 27)))) base);
    aset out (o + 28) (I32.add (I32.of_int (ld8 (N.of_int (i + 28)))) base);
    aset out (o + 29) (I32.add (I32.of_int (ld8 (N.of_int (i + 29)))) base);
    aset out (o + 30) (I32.add (I32.of_int (ld8 (N.of_int (i + 30)))) base);
    aset out (o + 31) (I32.add (I32.of_int (ld8 (N.of_int (i + 31)))) base);
    aset out (o + 32) (I32.add (I32.of_int (ld8 (N.of_int (i + 32)))) base);
    aset out (o + 33) (I32.add (I32.of_int (ld8 (N.of_int (i + 33)))) base);
    aset out (o + 34) (I32.add (I32.of_int (ld8 (N.of_int (i + 34)))) base);
    aset out (o + 35) (I32.add (I32.of_int (ld8 (N.of_int (i + 35)))) base);
    aset out (o + 36) (I32.add (I32.of_int (ld8 (N.of_int (i + 36)))) base);
    aset out (o + 37) (I32.add (I32.of_int (ld8 (N.of_int (i + 37)))) base);
    aset out (o + 38) (I32.add (I32.of_int (ld8 (N.of_int (i + 38)))) base);
    aset out (o + 39) (I32.add (I32.of_int (ld8 (N.of_int (i + 39)))) base);
    aset out (o + 40) (I32.add (I32.of_int (ld8 (N.of_int (i + 40)))) base);
    aset out (o + 41) (I32.add (I32.of_int (ld8 (N.of_int (i + 41)))) base);
    aset out (o + 42) (I32.add (I32.of_int (ld8 (N.of_int (i + 42)))) base);
    aset out (o + 43) (I32.add (I32.of_int (ld8 (N.of_int (i + 43)))) base);
    aset out (o + 44) (I32.add (I32.of_int (ld8 (N.of_int (i + 44)))) base);
    aset out (o + 45) (I32.add (I32.of_int (ld8 (N.of_int (i + 45)))) base);
    aset out (o + 46) (I32.add (I32.of_int (ld8 (N.of_int (i + 46)))) base);
    aset out (o + 47) (I32.add (I32.of_int (ld8 (N.of_int (i + 47)))) base);
    aset out (o + 48) (I32.add (I32.of_int (ld8 (N.of_int (i + 48)))) base);
    aset out (o + 49) (I32.add (I32.of_int (ld8 (N.of_int (i + 49)))) base);
    aset out (o + 50) (I32.add (I32.of_int (ld8 (N.of_int (i + 50)))) base);
    aset out (o + 51) (I32.add (I32.of_int (ld8 (N.of_int (i + 51)))) base);
    aset out (o + 52) (I32.add (I32.of_int (ld8 (N.of_int (i + 52)))) base);
    aset out (o + 53) (I32.add (I32.of_int (ld8 (N.of_int (i + 53)))) base);
    aset out (o + 54) (I32.add (I32.of_int (ld8 (N.of_int (i + 54)))) base);
    aset out (o + 55) (I32.add (I32.of_int (ld8 (N.of_int (i + 55)))) base);
    aset out (o + 56) (I32.add (I32.of_int (ld8 (N.of_int (i + 56)))) base);
    aset out (o + 57) (I32.add (I32.of_int (ld8 (N.of_int (i + 57)))) base);
    aset out (o + 58) (I32.add (I32.of_int (ld8 (N.of_int (i + 58)))) base);
    aset out (o + 59) (I32.add (I32.of_int (ld8 (N.of_int (i + 59)))) base);
    aset out (o + 60) (I32.add (I32.of_int (ld8 (N.of_int (i + 60)))) base);
    aset out (o + 61) (I32.add (I32.of_int (ld8 (N.of_int (i + 61)))) base);
    aset out (o + 62) (I32.add (I32.of_int (ld8 (N.of_int (i + 62)))) base);
    aset out (o + 63) (I32.add (I32.of_int (ld8 (N.of_int (i + 63)))) base);
    i <- i + 64;
    o <- o + 64
  done

let unpack_9 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x1ffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 9) #0x1ffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 18) #0x1ffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 27) #0x1ffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 36) #0x1ffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 45) #0x1ffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 54) #0x1ffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 63) (I64.shift_left w1 1)) #0x1ffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 8) #0x1ffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 17) #0x1ffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 26) #0x1ffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 35) #0x1ffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 44) #0x1ffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 53) #0x1ffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 62) (I64.shift_left w2 2)) #0x1ffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 7) #0x1ffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 16) #0x1ffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 25) #0x1ffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 34) #0x1ffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 43) #0x1ffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 52) #0x1ffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 61) (I64.shift_left w3 3)) #0x1ffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 6) #0x1ffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 15) #0x1ffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 24) #0x1ffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 33) #0x1ffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 42) #0x1ffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 51) #0x1ffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 60) (I64.shift_left w4 4)) #0x1ffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 5) #0x1ffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 14) #0x1ffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 23) #0x1ffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 32) #0x1ffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 41) #0x1ffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 50) #0x1ffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 59) (I64.shift_left w5 5)) #0x1ffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 4) #0x1ffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 13) #0x1ffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 22) #0x1ffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 31) #0x1ffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 40) #0x1ffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 49) #0x1ffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 58) (I64.shift_left w6 6)) #0x1ffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 3) #0x1ffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 12) #0x1ffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 21) #0x1ffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 30) #0x1ffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 39) #0x1ffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 48) #0x1ffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 57) (I64.shift_left w7 7)) #0x1ffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 2) #0x1ffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 11) #0x1ffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 20) #0x1ffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 29) #0x1ffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 38) #0x1ffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 47) #0x1ffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 56) (I64.shift_left w8 8)) #0x1ffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 1) #0x1ffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 10) #0x1ffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 19) #0x1ffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 28) #0x1ffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 37) #0x1ffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 46) #0x1ffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 55) #0x1ffL)) base);
    i <- i + 72;
    o <- o + 64
  done

let unpack_10 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x3ffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 10) #0x3ffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 20) #0x3ffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 30) #0x3ffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 40) #0x3ffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 50) #0x3ffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 60) (I64.shift_left w1 4)) #0x3ffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 6) #0x3ffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 16) #0x3ffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 26) #0x3ffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 36) #0x3ffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 46) #0x3ffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 56) (I64.shift_left w2 8)) #0x3ffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 2) #0x3ffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 12) #0x3ffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 22) #0x3ffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 32) #0x3ffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 42) #0x3ffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 52) #0x3ffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 62) (I64.shift_left w3 2)) #0x3ffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 8) #0x3ffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 18) #0x3ffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 28) #0x3ffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 38) #0x3ffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 48) #0x3ffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 58) (I64.shift_left w4 6)) #0x3ffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 4) #0x3ffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 14) #0x3ffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 24) #0x3ffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 34) #0x3ffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 44) #0x3ffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 54) #0x3ffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w5 #0x3ffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 10) #0x3ffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 20) #0x3ffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 30) #0x3ffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 40) #0x3ffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 50) #0x3ffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 60) (I64.shift_left w6 4)) #0x3ffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 6) #0x3ffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 16) #0x3ffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 26) #0x3ffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 36) #0x3ffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 46) #0x3ffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 56) (I64.shift_left w7 8)) #0x3ffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 2) #0x3ffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 12) #0x3ffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 22) #0x3ffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 32) #0x3ffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 42) #0x3ffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 52) #0x3ffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 62) (I64.shift_left w8 2)) #0x3ffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 8) #0x3ffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 18) #0x3ffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 28) #0x3ffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 38) #0x3ffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 48) #0x3ffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 58) (I64.shift_left w9 6)) #0x3ffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 4) #0x3ffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 14) #0x3ffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 24) #0x3ffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 34) #0x3ffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 44) #0x3ffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 54) #0x3ffL)) base);
    i <- i + 80;
    o <- o + 64
  done

let unpack_11 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x7ffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 11) #0x7ffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 22) #0x7ffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 33) #0x7ffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 44) #0x7ffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 55) (I64.shift_left w1 9)) #0x7ffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 2) #0x7ffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 13) #0x7ffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 24) #0x7ffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 35) #0x7ffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 46) #0x7ffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 57) (I64.shift_left w2 7)) #0x7ffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 4) #0x7ffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 15) #0x7ffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 26) #0x7ffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 37) #0x7ffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 48) #0x7ffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 59) (I64.shift_left w3 5)) #0x7ffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 6) #0x7ffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 17) #0x7ffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 28) #0x7ffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 39) #0x7ffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 50) #0x7ffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 61) (I64.shift_left w4 3)) #0x7ffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 8) #0x7ffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 19) #0x7ffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 30) #0x7ffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 41) #0x7ffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 52) #0x7ffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 63) (I64.shift_left w5 1)) #0x7ffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 10) #0x7ffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 21) #0x7ffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 32) #0x7ffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 43) #0x7ffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 54) (I64.shift_left w6 10)) #0x7ffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 1) #0x7ffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 12) #0x7ffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 23) #0x7ffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 34) #0x7ffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 45) #0x7ffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 56) (I64.shift_left w7 8)) #0x7ffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 3) #0x7ffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 14) #0x7ffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 25) #0x7ffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 36) #0x7ffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 47) #0x7ffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 58) (I64.shift_left w8 6)) #0x7ffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 5) #0x7ffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 16) #0x7ffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 27) #0x7ffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 38) #0x7ffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 49) #0x7ffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 60) (I64.shift_left w9 4)) #0x7ffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 7) #0x7ffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 18) #0x7ffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 29) #0x7ffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 40) #0x7ffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 51) #0x7ffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 62) (I64.shift_left w10 2)) #0x7ffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 9) #0x7ffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 20) #0x7ffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 31) #0x7ffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 42) #0x7ffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 53) #0x7ffL)) base);
    i <- i + 88;
    o <- o + 64
  done

let unpack_12 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0xfffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 12) #0xfffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 24) #0xfffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 36) #0xfffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 48) #0xfffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 60) (I64.shift_left w1 4)) #0xfffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 8) #0xfffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 20) #0xfffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 32) #0xfffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 44) #0xfffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 56) (I64.shift_left w2 8)) #0xfffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 4) #0xfffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 16) #0xfffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 28) #0xfffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 40) #0xfffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 52) #0xfffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand w3 #0xfffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 12) #0xfffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 24) #0xfffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 36) #0xfffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 48) #0xfffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 60) (I64.shift_left w4 4)) #0xfffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 8) #0xfffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 20) #0xfffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 32) #0xfffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 44) #0xfffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 56) (I64.shift_left w5 8)) #0xfffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 4) #0xfffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 16) #0xfffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 28) #0xfffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 40) #0xfffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 52) #0xfffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w6 #0xfffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 12) #0xfffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 24) #0xfffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 36) #0xfffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 48) #0xfffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 60) (I64.shift_left w7 4)) #0xfffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 8) #0xfffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 20) #0xfffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 32) #0xfffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 44) #0xfffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 56) (I64.shift_left w8 8)) #0xfffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 4) #0xfffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 16) #0xfffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 28) #0xfffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 40) #0xfffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 52) #0xfffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand w9 #0xfffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 12) #0xfffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 24) #0xfffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 36) #0xfffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 48) #0xfffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 60) (I64.shift_left w10 4)) #0xfffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 8) #0xfffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 20) #0xfffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 32) #0xfffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 44) #0xfffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 56) (I64.shift_left w11 8)) #0xfffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 4) #0xfffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 16) #0xfffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 28) #0xfffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 40) #0xfffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 52) #0xfffL)) base);
    i <- i + 96;
    o <- o + 64
  done

let unpack_13 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x1fffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 13) #0x1fffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 26) #0x1fffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 39) #0x1fffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 52) (I64.shift_left w1 12)) #0x1fffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 1) #0x1fffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 14) #0x1fffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 27) #0x1fffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 40) #0x1fffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 53) (I64.shift_left w2 11)) #0x1fffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 2) #0x1fffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 15) #0x1fffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 28) #0x1fffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 41) #0x1fffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 54) (I64.shift_left w3 10)) #0x1fffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 3) #0x1fffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 16) #0x1fffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 29) #0x1fffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 42) #0x1fffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 55) (I64.shift_left w4 9)) #0x1fffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 4) #0x1fffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 17) #0x1fffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 30) #0x1fffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 43) #0x1fffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 56) (I64.shift_left w5 8)) #0x1fffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 5) #0x1fffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 18) #0x1fffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 31) #0x1fffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 44) #0x1fffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 57) (I64.shift_left w6 7)) #0x1fffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 6) #0x1fffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 19) #0x1fffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 32) #0x1fffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 45) #0x1fffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 58) (I64.shift_left w7 6)) #0x1fffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 7) #0x1fffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 20) #0x1fffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 33) #0x1fffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 46) #0x1fffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 59) (I64.shift_left w8 5)) #0x1fffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 8) #0x1fffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 21) #0x1fffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 34) #0x1fffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 47) #0x1fffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 60) (I64.shift_left w9 4)) #0x1fffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 9) #0x1fffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 22) #0x1fffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 35) #0x1fffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 48) #0x1fffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 61) (I64.shift_left w10 3)) #0x1fffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 10) #0x1fffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 23) #0x1fffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 36) #0x1fffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 49) #0x1fffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 62) (I64.shift_left w11 2)) #0x1fffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 11) #0x1fffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 24) #0x1fffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 37) #0x1fffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 50) #0x1fffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 63) (I64.shift_left w12 1)) #0x1fffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 12) #0x1fffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 25) #0x1fffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 38) #0x1fffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 51) #0x1fffL)) base);
    i <- i + 104;
    o <- o + 64
  done

let unpack_14 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x3fffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 14) #0x3fffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 28) #0x3fffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 42) #0x3fffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 56) (I64.shift_left w1 8)) #0x3fffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 6) #0x3fffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 20) #0x3fffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 34) #0x3fffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 48) #0x3fffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 62) (I64.shift_left w2 2)) #0x3fffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 12) #0x3fffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 26) #0x3fffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 40) #0x3fffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 54) (I64.shift_left w3 10)) #0x3fffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 4) #0x3fffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 18) #0x3fffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 32) #0x3fffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 46) #0x3fffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 60) (I64.shift_left w4 4)) #0x3fffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 10) #0x3fffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 24) #0x3fffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 38) #0x3fffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 52) (I64.shift_left w5 12)) #0x3fffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 2) #0x3fffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 16) #0x3fffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 30) #0x3fffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 44) #0x3fffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 58) (I64.shift_left w6 6)) #0x3fffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 8) #0x3fffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 22) #0x3fffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 36) #0x3fffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 50) #0x3fffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w7 #0x3fffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 14) #0x3fffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 28) #0x3fffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 42) #0x3fffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 56) (I64.shift_left w8 8)) #0x3fffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 6) #0x3fffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 20) #0x3fffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 34) #0x3fffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 48) #0x3fffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 62) (I64.shift_left w9 2)) #0x3fffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 12) #0x3fffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 26) #0x3fffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 40) #0x3fffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 54) (I64.shift_left w10 10)) #0x3fffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 4) #0x3fffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 18) #0x3fffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 32) #0x3fffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 46) #0x3fffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 60) (I64.shift_left w11 4)) #0x3fffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 10) #0x3fffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 24) #0x3fffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 38) #0x3fffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 52) (I64.shift_left w12 12)) #0x3fffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 2) #0x3fffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 16) #0x3fffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 30) #0x3fffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 44) #0x3fffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 58) (I64.shift_left w13 6)) #0x3fffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 8) #0x3fffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 22) #0x3fffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 36) #0x3fffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 50) #0x3fffL)) base);
    i <- i + 112;
    o <- o + 64
  done

let unpack_15 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x7fffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 15) #0x7fffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 30) #0x7fffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 45) #0x7fffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 60) (I64.shift_left w1 4)) #0x7fffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 11) #0x7fffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 26) #0x7fffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 41) #0x7fffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 56) (I64.shift_left w2 8)) #0x7fffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 7) #0x7fffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 22) #0x7fffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 37) #0x7fffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 52) (I64.shift_left w3 12)) #0x7fffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 3) #0x7fffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 18) #0x7fffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 33) #0x7fffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 48) #0x7fffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 63) (I64.shift_left w4 1)) #0x7fffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 14) #0x7fffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 29) #0x7fffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 44) #0x7fffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 59) (I64.shift_left w5 5)) #0x7fffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 10) #0x7fffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 25) #0x7fffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 40) #0x7fffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 55) (I64.shift_left w6 9)) #0x7fffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 6) #0x7fffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 21) #0x7fffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 36) #0x7fffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 51) (I64.shift_left w7 13)) #0x7fffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 2) #0x7fffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 17) #0x7fffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 32) #0x7fffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 47) #0x7fffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 62) (I64.shift_left w8 2)) #0x7fffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 13) #0x7fffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 28) #0x7fffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 43) #0x7fffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 58) (I64.shift_left w9 6)) #0x7fffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 9) #0x7fffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 24) #0x7fffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 39) #0x7fffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 54) (I64.shift_left w10 10)) #0x7fffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 5) #0x7fffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 20) #0x7fffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 35) #0x7fffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 50) (I64.shift_left w11 14)) #0x7fffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 1) #0x7fffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 16) #0x7fffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 31) #0x7fffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 46) #0x7fffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 61) (I64.shift_left w12 3)) #0x7fffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 12) #0x7fffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 27) #0x7fffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 42) #0x7fffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 57) (I64.shift_left w13 7)) #0x7fffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 8) #0x7fffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 23) #0x7fffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 38) #0x7fffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 53) (I64.shift_left w14 11)) #0x7fffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 4) #0x7fffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 19) #0x7fffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 34) #0x7fffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 49) #0x7fffL)) base);
    i <- i + 120;
    o <- o + 64
  done

let unpack_16 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    aset out (o + 0) (I32.add (I32.of_int (ld16 (N.of_int (i + 0)))) base);
    aset out (o + 1) (I32.add (I32.of_int (ld16 (N.of_int (i + 2)))) base);
    aset out (o + 2) (I32.add (I32.of_int (ld16 (N.of_int (i + 4)))) base);
    aset out (o + 3) (I32.add (I32.of_int (ld16 (N.of_int (i + 6)))) base);
    aset out (o + 4) (I32.add (I32.of_int (ld16 (N.of_int (i + 8)))) base);
    aset out (o + 5) (I32.add (I32.of_int (ld16 (N.of_int (i + 10)))) base);
    aset out (o + 6) (I32.add (I32.of_int (ld16 (N.of_int (i + 12)))) base);
    aset out (o + 7) (I32.add (I32.of_int (ld16 (N.of_int (i + 14)))) base);
    aset out (o + 8) (I32.add (I32.of_int (ld16 (N.of_int (i + 16)))) base);
    aset out (o + 9) (I32.add (I32.of_int (ld16 (N.of_int (i + 18)))) base);
    aset out (o + 10) (I32.add (I32.of_int (ld16 (N.of_int (i + 20)))) base);
    aset out (o + 11) (I32.add (I32.of_int (ld16 (N.of_int (i + 22)))) base);
    aset out (o + 12) (I32.add (I32.of_int (ld16 (N.of_int (i + 24)))) base);
    aset out (o + 13) (I32.add (I32.of_int (ld16 (N.of_int (i + 26)))) base);
    aset out (o + 14) (I32.add (I32.of_int (ld16 (N.of_int (i + 28)))) base);
    aset out (o + 15) (I32.add (I32.of_int (ld16 (N.of_int (i + 30)))) base);
    aset out (o + 16) (I32.add (I32.of_int (ld16 (N.of_int (i + 32)))) base);
    aset out (o + 17) (I32.add (I32.of_int (ld16 (N.of_int (i + 34)))) base);
    aset out (o + 18) (I32.add (I32.of_int (ld16 (N.of_int (i + 36)))) base);
    aset out (o + 19) (I32.add (I32.of_int (ld16 (N.of_int (i + 38)))) base);
    aset out (o + 20) (I32.add (I32.of_int (ld16 (N.of_int (i + 40)))) base);
    aset out (o + 21) (I32.add (I32.of_int (ld16 (N.of_int (i + 42)))) base);
    aset out (o + 22) (I32.add (I32.of_int (ld16 (N.of_int (i + 44)))) base);
    aset out (o + 23) (I32.add (I32.of_int (ld16 (N.of_int (i + 46)))) base);
    aset out (o + 24) (I32.add (I32.of_int (ld16 (N.of_int (i + 48)))) base);
    aset out (o + 25) (I32.add (I32.of_int (ld16 (N.of_int (i + 50)))) base);
    aset out (o + 26) (I32.add (I32.of_int (ld16 (N.of_int (i + 52)))) base);
    aset out (o + 27) (I32.add (I32.of_int (ld16 (N.of_int (i + 54)))) base);
    aset out (o + 28) (I32.add (I32.of_int (ld16 (N.of_int (i + 56)))) base);
    aset out (o + 29) (I32.add (I32.of_int (ld16 (N.of_int (i + 58)))) base);
    aset out (o + 30) (I32.add (I32.of_int (ld16 (N.of_int (i + 60)))) base);
    aset out (o + 31) (I32.add (I32.of_int (ld16 (N.of_int (i + 62)))) base);
    aset out (o + 32) (I32.add (I32.of_int (ld16 (N.of_int (i + 64)))) base);
    aset out (o + 33) (I32.add (I32.of_int (ld16 (N.of_int (i + 66)))) base);
    aset out (o + 34) (I32.add (I32.of_int (ld16 (N.of_int (i + 68)))) base);
    aset out (o + 35) (I32.add (I32.of_int (ld16 (N.of_int (i + 70)))) base);
    aset out (o + 36) (I32.add (I32.of_int (ld16 (N.of_int (i + 72)))) base);
    aset out (o + 37) (I32.add (I32.of_int (ld16 (N.of_int (i + 74)))) base);
    aset out (o + 38) (I32.add (I32.of_int (ld16 (N.of_int (i + 76)))) base);
    aset out (o + 39) (I32.add (I32.of_int (ld16 (N.of_int (i + 78)))) base);
    aset out (o + 40) (I32.add (I32.of_int (ld16 (N.of_int (i + 80)))) base);
    aset out (o + 41) (I32.add (I32.of_int (ld16 (N.of_int (i + 82)))) base);
    aset out (o + 42) (I32.add (I32.of_int (ld16 (N.of_int (i + 84)))) base);
    aset out (o + 43) (I32.add (I32.of_int (ld16 (N.of_int (i + 86)))) base);
    aset out (o + 44) (I32.add (I32.of_int (ld16 (N.of_int (i + 88)))) base);
    aset out (o + 45) (I32.add (I32.of_int (ld16 (N.of_int (i + 90)))) base);
    aset out (o + 46) (I32.add (I32.of_int (ld16 (N.of_int (i + 92)))) base);
    aset out (o + 47) (I32.add (I32.of_int (ld16 (N.of_int (i + 94)))) base);
    aset out (o + 48) (I32.add (I32.of_int (ld16 (N.of_int (i + 96)))) base);
    aset out (o + 49) (I32.add (I32.of_int (ld16 (N.of_int (i + 98)))) base);
    aset out (o + 50) (I32.add (I32.of_int (ld16 (N.of_int (i + 100)))) base);
    aset out (o + 51) (I32.add (I32.of_int (ld16 (N.of_int (i + 102)))) base);
    aset out (o + 52) (I32.add (I32.of_int (ld16 (N.of_int (i + 104)))) base);
    aset out (o + 53) (I32.add (I32.of_int (ld16 (N.of_int (i + 106)))) base);
    aset out (o + 54) (I32.add (I32.of_int (ld16 (N.of_int (i + 108)))) base);
    aset out (o + 55) (I32.add (I32.of_int (ld16 (N.of_int (i + 110)))) base);
    aset out (o + 56) (I32.add (I32.of_int (ld16 (N.of_int (i + 112)))) base);
    aset out (o + 57) (I32.add (I32.of_int (ld16 (N.of_int (i + 114)))) base);
    aset out (o + 58) (I32.add (I32.of_int (ld16 (N.of_int (i + 116)))) base);
    aset out (o + 59) (I32.add (I32.of_int (ld16 (N.of_int (i + 118)))) base);
    aset out (o + 60) (I32.add (I32.of_int (ld16 (N.of_int (i + 120)))) base);
    aset out (o + 61) (I32.add (I32.of_int (ld16 (N.of_int (i + 122)))) base);
    aset out (o + 62) (I32.add (I32.of_int (ld16 (N.of_int (i + 124)))) base);
    aset out (o + 63) (I32.add (I32.of_int (ld16 (N.of_int (i + 126)))) base);
    i <- i + 128;
    o <- o + 64
  done

let unpack_17 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x1ffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 17) #0x1ffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 34) #0x1ffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 51) (I64.shift_left w1 13)) #0x1ffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 4) #0x1ffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 21) #0x1ffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 38) #0x1ffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 55) (I64.shift_left w2 9)) #0x1ffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 8) #0x1ffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 25) #0x1ffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 42) #0x1ffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 59) (I64.shift_left w3 5)) #0x1ffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 12) #0x1ffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 29) #0x1ffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 46) #0x1ffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 63) (I64.shift_left w4 1)) #0x1ffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 16) #0x1ffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 33) #0x1ffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 50) (I64.shift_left w5 14)) #0x1ffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 3) #0x1ffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 20) #0x1ffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 37) #0x1ffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 54) (I64.shift_left w6 10)) #0x1ffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 7) #0x1ffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 24) #0x1ffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 41) #0x1ffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 58) (I64.shift_left w7 6)) #0x1ffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 11) #0x1ffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 28) #0x1ffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 45) #0x1ffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 62) (I64.shift_left w8 2)) #0x1ffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 15) #0x1ffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 32) #0x1ffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 49) (I64.shift_left w9 15)) #0x1ffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 2) #0x1ffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 19) #0x1ffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 36) #0x1ffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 53) (I64.shift_left w10 11)) #0x1ffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 6) #0x1ffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 23) #0x1ffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 40) #0x1ffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 57) (I64.shift_left w11 7)) #0x1ffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 10) #0x1ffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 27) #0x1ffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 44) #0x1ffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 61) (I64.shift_left w12 3)) #0x1ffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 14) #0x1ffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 31) #0x1ffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 48) (I64.shift_left w13 16)) #0x1ffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 1) #0x1ffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 18) #0x1ffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 35) #0x1ffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 52) (I64.shift_left w14 12)) #0x1ffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 5) #0x1ffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 22) #0x1ffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 39) #0x1ffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 56) (I64.shift_left w15 8)) #0x1ffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 9) #0x1ffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 26) #0x1ffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 43) #0x1ffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 60) (I64.shift_left w16 4)) #0x1ffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 13) #0x1ffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 30) #0x1ffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 47) #0x1ffffL)) base);
    i <- i + 136;
    o <- o + 64
  done

let unpack_18 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x3ffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 18) #0x3ffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 36) #0x3ffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 54) (I64.shift_left w1 10)) #0x3ffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 8) #0x3ffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 26) #0x3ffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 44) #0x3ffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 62) (I64.shift_left w2 2)) #0x3ffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 16) #0x3ffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 34) #0x3ffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 52) (I64.shift_left w3 12)) #0x3ffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 6) #0x3ffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 24) #0x3ffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 42) #0x3ffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 60) (I64.shift_left w4 4)) #0x3ffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 14) #0x3ffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 32) #0x3ffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 50) (I64.shift_left w5 14)) #0x3ffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 4) #0x3ffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 22) #0x3ffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 40) #0x3ffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 58) (I64.shift_left w6 6)) #0x3ffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 12) #0x3ffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 30) #0x3ffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 48) (I64.shift_left w7 16)) #0x3ffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 2) #0x3ffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 20) #0x3ffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 38) #0x3ffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 56) (I64.shift_left w8 8)) #0x3ffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 10) #0x3ffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 28) #0x3ffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 46) #0x3ffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w9 #0x3ffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 18) #0x3ffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 36) #0x3ffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 54) (I64.shift_left w10 10)) #0x3ffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 8) #0x3ffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 26) #0x3ffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 44) #0x3ffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 62) (I64.shift_left w11 2)) #0x3ffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 16) #0x3ffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 34) #0x3ffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 52) (I64.shift_left w12 12)) #0x3ffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 6) #0x3ffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 24) #0x3ffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 42) #0x3ffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 60) (I64.shift_left w13 4)) #0x3ffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 14) #0x3ffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 32) #0x3ffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 50) (I64.shift_left w14 14)) #0x3ffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 4) #0x3ffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 22) #0x3ffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 40) #0x3ffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 58) (I64.shift_left w15 6)) #0x3ffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 12) #0x3ffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 30) #0x3ffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 48) (I64.shift_left w16 16)) #0x3ffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 2) #0x3ffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 20) #0x3ffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 38) #0x3ffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 56) (I64.shift_left w17 8)) #0x3ffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 10) #0x3ffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 28) #0x3ffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 46) #0x3ffffL)) base);
    i <- i + 144;
    o <- o + 64
  done

let unpack_19 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x7ffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 19) #0x7ffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 38) #0x7ffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 57) (I64.shift_left w1 7)) #0x7ffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 12) #0x7ffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 31) #0x7ffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 50) (I64.shift_left w2 14)) #0x7ffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 5) #0x7ffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 24) #0x7ffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 43) #0x7ffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 62) (I64.shift_left w3 2)) #0x7ffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 17) #0x7ffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 36) #0x7ffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 55) (I64.shift_left w4 9)) #0x7ffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 10) #0x7ffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 29) #0x7ffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 48) (I64.shift_left w5 16)) #0x7ffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 3) #0x7ffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 22) #0x7ffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 41) #0x7ffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 60) (I64.shift_left w6 4)) #0x7ffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 15) #0x7ffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 34) #0x7ffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 53) (I64.shift_left w7 11)) #0x7ffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 8) #0x7ffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 27) #0x7ffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 46) (I64.shift_left w8 18)) #0x7ffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 1) #0x7ffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 20) #0x7ffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 39) #0x7ffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 58) (I64.shift_left w9 6)) #0x7ffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 13) #0x7ffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 32) #0x7ffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 51) (I64.shift_left w10 13)) #0x7ffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 6) #0x7ffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 25) #0x7ffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 44) #0x7ffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 63) (I64.shift_left w11 1)) #0x7ffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 18) #0x7ffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 37) #0x7ffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 56) (I64.shift_left w12 8)) #0x7ffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 11) #0x7ffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 30) #0x7ffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 49) (I64.shift_left w13 15)) #0x7ffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 4) #0x7ffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 23) #0x7ffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 42) #0x7ffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 61) (I64.shift_left w14 3)) #0x7ffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 16) #0x7ffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 35) #0x7ffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 54) (I64.shift_left w15 10)) #0x7ffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 9) #0x7ffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 28) #0x7ffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 47) (I64.shift_left w16 17)) #0x7ffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 2) #0x7ffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 21) #0x7ffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 40) #0x7ffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 59) (I64.shift_left w17 5)) #0x7ffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 14) #0x7ffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 33) #0x7ffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 52) (I64.shift_left w18 12)) #0x7ffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 7) #0x7ffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 26) #0x7ffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 45) #0x7ffffL)) base);
    i <- i + 152;
    o <- o + 64
  done

let unpack_20 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0xfffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 20) #0xfffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 40) #0xfffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 60) (I64.shift_left w1 4)) #0xfffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 16) #0xfffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 36) #0xfffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 56) (I64.shift_left w2 8)) #0xfffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 12) #0xfffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 32) #0xfffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 52) (I64.shift_left w3 12)) #0xfffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 8) #0xfffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 28) #0xfffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 48) (I64.shift_left w4 16)) #0xfffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 4) #0xfffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 24) #0xfffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 44) #0xfffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand w5 #0xfffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 20) #0xfffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 40) #0xfffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 60) (I64.shift_left w6 4)) #0xfffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 16) #0xfffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 36) #0xfffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 56) (I64.shift_left w7 8)) #0xfffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 12) #0xfffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 32) #0xfffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 52) (I64.shift_left w8 12)) #0xfffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 8) #0xfffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 28) #0xfffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 48) (I64.shift_left w9 16)) #0xfffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 4) #0xfffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 24) #0xfffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 44) #0xfffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w10 #0xfffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 20) #0xfffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 40) #0xfffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 60) (I64.shift_left w11 4)) #0xfffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 16) #0xfffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 36) #0xfffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 56) (I64.shift_left w12 8)) #0xfffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 12) #0xfffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 32) #0xfffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 52) (I64.shift_left w13 12)) #0xfffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 8) #0xfffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 28) #0xfffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 48) (I64.shift_left w14 16)) #0xfffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 4) #0xfffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 24) #0xfffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 44) #0xfffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand w15 #0xfffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 20) #0xfffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 40) #0xfffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 60) (I64.shift_left w16 4)) #0xfffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 16) #0xfffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 36) #0xfffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 56) (I64.shift_left w17 8)) #0xfffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 12) #0xfffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 32) #0xfffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 52) (I64.shift_left w18 12)) #0xfffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 8) #0xfffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 28) #0xfffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 48) (I64.shift_left w19 16)) #0xfffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 4) #0xfffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 24) #0xfffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 44) #0xfffffL)) base);
    i <- i + 160;
    o <- o + 64
  done

let unpack_21 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x1fffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 21) #0x1fffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 42) #0x1fffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 63) (I64.shift_left w1 1)) #0x1fffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 20) #0x1fffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 41) #0x1fffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 62) (I64.shift_left w2 2)) #0x1fffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 19) #0x1fffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 40) #0x1fffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 61) (I64.shift_left w3 3)) #0x1fffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 18) #0x1fffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 39) #0x1fffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 60) (I64.shift_left w4 4)) #0x1fffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 17) #0x1fffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 38) #0x1fffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 59) (I64.shift_left w5 5)) #0x1fffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 16) #0x1fffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 37) #0x1fffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 58) (I64.shift_left w6 6)) #0x1fffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 15) #0x1fffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 36) #0x1fffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 57) (I64.shift_left w7 7)) #0x1fffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 14) #0x1fffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 35) #0x1fffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 56) (I64.shift_left w8 8)) #0x1fffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 13) #0x1fffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 34) #0x1fffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 55) (I64.shift_left w9 9)) #0x1fffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 12) #0x1fffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 33) #0x1fffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 54) (I64.shift_left w10 10)) #0x1fffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 11) #0x1fffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 32) #0x1fffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 53) (I64.shift_left w11 11)) #0x1fffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 10) #0x1fffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 31) #0x1fffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 52) (I64.shift_left w12 12)) #0x1fffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 9) #0x1fffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 30) #0x1fffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 51) (I64.shift_left w13 13)) #0x1fffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 8) #0x1fffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 29) #0x1fffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 50) (I64.shift_left w14 14)) #0x1fffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 7) #0x1fffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 28) #0x1fffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 49) (I64.shift_left w15 15)) #0x1fffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 6) #0x1fffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 27) #0x1fffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 48) (I64.shift_left w16 16)) #0x1fffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 5) #0x1fffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 26) #0x1fffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 47) (I64.shift_left w17 17)) #0x1fffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 4) #0x1fffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 25) #0x1fffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 46) (I64.shift_left w18 18)) #0x1fffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 3) #0x1fffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 24) #0x1fffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 45) (I64.shift_left w19 19)) #0x1fffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 2) #0x1fffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 23) #0x1fffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 44) (I64.shift_left w20 20)) #0x1fffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 1) #0x1fffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 22) #0x1fffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 43) #0x1fffffL)) base);
    i <- i + 168;
    o <- o + 64
  done

let unpack_22 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    let w21 = ld64 (N.of_int (i + 168)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x3fffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 22) #0x3fffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 44) (I64.shift_left w1 20)) #0x3fffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 2) #0x3fffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 24) #0x3fffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 46) (I64.shift_left w2 18)) #0x3fffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 4) #0x3fffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 26) #0x3fffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 48) (I64.shift_left w3 16)) #0x3fffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 6) #0x3fffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 28) #0x3fffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 50) (I64.shift_left w4 14)) #0x3fffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 8) #0x3fffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 30) #0x3fffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 52) (I64.shift_left w5 12)) #0x3fffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 10) #0x3fffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 32) #0x3fffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 54) (I64.shift_left w6 10)) #0x3fffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 12) #0x3fffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 34) #0x3fffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 56) (I64.shift_left w7 8)) #0x3fffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 14) #0x3fffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 36) #0x3fffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 58) (I64.shift_left w8 6)) #0x3fffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 16) #0x3fffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 38) #0x3fffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 60) (I64.shift_left w9 4)) #0x3fffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 18) #0x3fffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 40) #0x3fffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 62) (I64.shift_left w10 2)) #0x3fffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 20) #0x3fffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 42) #0x3fffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w11 #0x3fffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 22) #0x3fffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 44) (I64.shift_left w12 20)) #0x3fffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 2) #0x3fffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 24) #0x3fffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 46) (I64.shift_left w13 18)) #0x3fffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 4) #0x3fffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 26) #0x3fffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 48) (I64.shift_left w14 16)) #0x3fffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 6) #0x3fffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 28) #0x3fffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 50) (I64.shift_left w15 14)) #0x3fffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 8) #0x3fffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 30) #0x3fffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 52) (I64.shift_left w16 12)) #0x3fffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 10) #0x3fffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 32) #0x3fffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 54) (I64.shift_left w17 10)) #0x3fffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 12) #0x3fffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 34) #0x3fffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 56) (I64.shift_left w18 8)) #0x3fffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 14) #0x3fffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 36) #0x3fffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 58) (I64.shift_left w19 6)) #0x3fffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 16) #0x3fffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 38) #0x3fffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 60) (I64.shift_left w20 4)) #0x3fffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 18) #0x3fffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 40) #0x3fffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w20 62) (I64.shift_left w21 2)) #0x3fffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 20) #0x3fffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 42) #0x3fffffL)) base);
    i <- i + 176;
    o <- o + 64
  done

let unpack_23 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    let w21 = ld64 (N.of_int (i + 168)) in
    let w22 = ld64 (N.of_int (i + 176)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x7fffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 23) #0x7fffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 46) (I64.shift_left w1 18)) #0x7fffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 5) #0x7fffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 28) #0x7fffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 51) (I64.shift_left w2 13)) #0x7fffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 10) #0x7fffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 33) #0x7fffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 56) (I64.shift_left w3 8)) #0x7fffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 15) #0x7fffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 38) #0x7fffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 61) (I64.shift_left w4 3)) #0x7fffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 20) #0x7fffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 43) (I64.shift_left w5 21)) #0x7fffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 2) #0x7fffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 25) #0x7fffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 48) (I64.shift_left w6 16)) #0x7fffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 7) #0x7fffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 30) #0x7fffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 53) (I64.shift_left w7 11)) #0x7fffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 12) #0x7fffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 35) #0x7fffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 58) (I64.shift_left w8 6)) #0x7fffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 17) #0x7fffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 40) #0x7fffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 63) (I64.shift_left w9 1)) #0x7fffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 22) #0x7fffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 45) (I64.shift_left w10 19)) #0x7fffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 4) #0x7fffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 27) #0x7fffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 50) (I64.shift_left w11 14)) #0x7fffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 9) #0x7fffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 32) #0x7fffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 55) (I64.shift_left w12 9)) #0x7fffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 14) #0x7fffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 37) #0x7fffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 60) (I64.shift_left w13 4)) #0x7fffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 19) #0x7fffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 42) (I64.shift_left w14 22)) #0x7fffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 1) #0x7fffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 24) #0x7fffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 47) (I64.shift_left w15 17)) #0x7fffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 6) #0x7fffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 29) #0x7fffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 52) (I64.shift_left w16 12)) #0x7fffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 11) #0x7fffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 34) #0x7fffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 57) (I64.shift_left w17 7)) #0x7fffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 16) #0x7fffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 39) #0x7fffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 62) (I64.shift_left w18 2)) #0x7fffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 21) #0x7fffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 44) (I64.shift_left w19 20)) #0x7fffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 3) #0x7fffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 26) #0x7fffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 49) (I64.shift_left w20 15)) #0x7fffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 8) #0x7fffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 31) #0x7fffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w20 54) (I64.shift_left w21 10)) #0x7fffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 13) #0x7fffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 36) #0x7fffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w21 59) (I64.shift_left w22 5)) #0x7fffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 18) #0x7fffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 41) #0x7fffffL)) base);
    i <- i + 184;
    o <- o + 64
  done

let unpack_24 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    let w21 = ld64 (N.of_int (i + 168)) in
    let w22 = ld64 (N.of_int (i + 176)) in
    let w23 = ld64 (N.of_int (i + 184)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0xffffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 24) #0xffffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 48) (I64.shift_left w1 16)) #0xffffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 8) #0xffffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 32) #0xffffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 56) (I64.shift_left w2 8)) #0xffffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 16) #0xffffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 40) #0xffffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand w3 #0xffffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 24) #0xffffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 48) (I64.shift_left w4 16)) #0xffffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 8) #0xffffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 32) #0xffffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 56) (I64.shift_left w5 8)) #0xffffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 16) #0xffffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 40) #0xffffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand w6 #0xffffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 24) #0xffffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 48) (I64.shift_left w7 16)) #0xffffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 8) #0xffffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 32) #0xffffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 56) (I64.shift_left w8 8)) #0xffffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 16) #0xffffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 40) #0xffffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand w9 #0xffffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 24) #0xffffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 48) (I64.shift_left w10 16)) #0xffffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 8) #0xffffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 32) #0xffffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 56) (I64.shift_left w11 8)) #0xffffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 16) #0xffffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 40) #0xffffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w12 #0xffffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 24) #0xffffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 48) (I64.shift_left w13 16)) #0xffffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 8) #0xffffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 32) #0xffffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 56) (I64.shift_left w14 8)) #0xffffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 16) #0xffffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 40) #0xffffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand w15 #0xffffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 24) #0xffffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 48) (I64.shift_left w16 16)) #0xffffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 8) #0xffffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 32) #0xffffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 56) (I64.shift_left w17 8)) #0xffffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 16) #0xffffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 40) #0xffffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand w18 #0xffffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 24) #0xffffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 48) (I64.shift_left w19 16)) #0xffffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 8) #0xffffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 32) #0xffffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 56) (I64.shift_left w20 8)) #0xffffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 16) #0xffffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 40) #0xffffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand w21 #0xffffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 24) #0xffffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w21 48) (I64.shift_left w22 16)) #0xffffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 8) #0xffffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 32) #0xffffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w22 56) (I64.shift_left w23 8)) #0xffffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 16) #0xffffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 40) #0xffffffL)) base);
    i <- i + 192;
    o <- o + 64
  done

let unpack_25 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    let w21 = ld64 (N.of_int (i + 168)) in
    let w22 = ld64 (N.of_int (i + 176)) in
    let w23 = ld64 (N.of_int (i + 184)) in
    let w24 = ld64 (N.of_int (i + 192)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x1ffffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 25) #0x1ffffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 50) (I64.shift_left w1 14)) #0x1ffffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 11) #0x1ffffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 36) #0x1ffffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 61) (I64.shift_left w2 3)) #0x1ffffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 22) #0x1ffffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 47) (I64.shift_left w3 17)) #0x1ffffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 8) #0x1ffffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 33) #0x1ffffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 58) (I64.shift_left w4 6)) #0x1ffffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 19) #0x1ffffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 44) (I64.shift_left w5 20)) #0x1ffffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 5) #0x1ffffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 30) #0x1ffffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 55) (I64.shift_left w6 9)) #0x1ffffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 16) #0x1ffffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 41) (I64.shift_left w7 23)) #0x1ffffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 2) #0x1ffffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 27) #0x1ffffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 52) (I64.shift_left w8 12)) #0x1ffffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 13) #0x1ffffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 38) #0x1ffffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 63) (I64.shift_left w9 1)) #0x1ffffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 24) #0x1ffffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 49) (I64.shift_left w10 15)) #0x1ffffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 10) #0x1ffffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 35) #0x1ffffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 60) (I64.shift_left w11 4)) #0x1ffffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 21) #0x1ffffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 46) (I64.shift_left w12 18)) #0x1ffffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 7) #0x1ffffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 32) #0x1ffffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 57) (I64.shift_left w13 7)) #0x1ffffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 18) #0x1ffffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 43) (I64.shift_left w14 21)) #0x1ffffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 4) #0x1ffffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 29) #0x1ffffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 54) (I64.shift_left w15 10)) #0x1ffffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 15) #0x1ffffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 40) (I64.shift_left w16 24)) #0x1ffffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 1) #0x1ffffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 26) #0x1ffffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 51) (I64.shift_left w17 13)) #0x1ffffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 12) #0x1ffffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 37) #0x1ffffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 62) (I64.shift_left w18 2)) #0x1ffffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 23) #0x1ffffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 48) (I64.shift_left w19 16)) #0x1ffffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 9) #0x1ffffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 34) #0x1ffffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 59) (I64.shift_left w20 5)) #0x1ffffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 20) #0x1ffffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w20 45) (I64.shift_left w21 19)) #0x1ffffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 6) #0x1ffffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 31) #0x1ffffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w21 56) (I64.shift_left w22 8)) #0x1ffffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 17) #0x1ffffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w22 42) (I64.shift_left w23 22)) #0x1ffffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 3) #0x1ffffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 28) #0x1ffffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w23 53) (I64.shift_left w24 11)) #0x1ffffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 14) #0x1ffffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 39) #0x1ffffffL)) base);
    i <- i + 200;
    o <- o + 64
  done

let unpack_26 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    let w21 = ld64 (N.of_int (i + 168)) in
    let w22 = ld64 (N.of_int (i + 176)) in
    let w23 = ld64 (N.of_int (i + 184)) in
    let w24 = ld64 (N.of_int (i + 192)) in
    let w25 = ld64 (N.of_int (i + 200)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x3ffffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 26) #0x3ffffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 52) (I64.shift_left w1 12)) #0x3ffffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 14) #0x3ffffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 40) (I64.shift_left w2 24)) #0x3ffffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 2) #0x3ffffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 28) #0x3ffffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 54) (I64.shift_left w3 10)) #0x3ffffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 16) #0x3ffffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 42) (I64.shift_left w4 22)) #0x3ffffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 4) #0x3ffffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 30) #0x3ffffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 56) (I64.shift_left w5 8)) #0x3ffffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 18) #0x3ffffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 44) (I64.shift_left w6 20)) #0x3ffffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 6) #0x3ffffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 32) #0x3ffffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 58) (I64.shift_left w7 6)) #0x3ffffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 20) #0x3ffffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 46) (I64.shift_left w8 18)) #0x3ffffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 8) #0x3ffffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 34) #0x3ffffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 60) (I64.shift_left w9 4)) #0x3ffffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 22) #0x3ffffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 48) (I64.shift_left w10 16)) #0x3ffffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 10) #0x3ffffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 36) #0x3ffffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 62) (I64.shift_left w11 2)) #0x3ffffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 24) #0x3ffffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 50) (I64.shift_left w12 14)) #0x3ffffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 12) #0x3ffffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 38) #0x3ffffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w13 #0x3ffffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 26) #0x3ffffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 52) (I64.shift_left w14 12)) #0x3ffffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 14) #0x3ffffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 40) (I64.shift_left w15 24)) #0x3ffffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 2) #0x3ffffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 28) #0x3ffffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 54) (I64.shift_left w16 10)) #0x3ffffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 16) #0x3ffffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 42) (I64.shift_left w17 22)) #0x3ffffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 4) #0x3ffffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 30) #0x3ffffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 56) (I64.shift_left w18 8)) #0x3ffffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 18) #0x3ffffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 44) (I64.shift_left w19 20)) #0x3ffffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 6) #0x3ffffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 32) #0x3ffffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 58) (I64.shift_left w20 6)) #0x3ffffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 20) #0x3ffffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w20 46) (I64.shift_left w21 18)) #0x3ffffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 8) #0x3ffffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 34) #0x3ffffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w21 60) (I64.shift_left w22 4)) #0x3ffffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 22) #0x3ffffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w22 48) (I64.shift_left w23 16)) #0x3ffffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 10) #0x3ffffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 36) #0x3ffffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w23 62) (I64.shift_left w24 2)) #0x3ffffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 24) #0x3ffffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w24 50) (I64.shift_left w25 14)) #0x3ffffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w25 12) #0x3ffffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w25 38) #0x3ffffffL)) base);
    i <- i + 208;
    o <- o + 64
  done

let unpack_27 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    let w21 = ld64 (N.of_int (i + 168)) in
    let w22 = ld64 (N.of_int (i + 176)) in
    let w23 = ld64 (N.of_int (i + 184)) in
    let w24 = ld64 (N.of_int (i + 192)) in
    let w25 = ld64 (N.of_int (i + 200)) in
    let w26 = ld64 (N.of_int (i + 208)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x7ffffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 27) #0x7ffffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 54) (I64.shift_left w1 10)) #0x7ffffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 17) #0x7ffffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 44) (I64.shift_left w2 20)) #0x7ffffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 7) #0x7ffffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 34) #0x7ffffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 61) (I64.shift_left w3 3)) #0x7ffffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 24) #0x7ffffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 51) (I64.shift_left w4 13)) #0x7ffffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 14) #0x7ffffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 41) (I64.shift_left w5 23)) #0x7ffffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 4) #0x7ffffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 31) #0x7ffffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 58) (I64.shift_left w6 6)) #0x7ffffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 21) #0x7ffffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 48) (I64.shift_left w7 16)) #0x7ffffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 11) #0x7ffffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 38) (I64.shift_left w8 26)) #0x7ffffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 1) #0x7ffffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 28) #0x7ffffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 55) (I64.shift_left w9 9)) #0x7ffffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 18) #0x7ffffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 45) (I64.shift_left w10 19)) #0x7ffffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 8) #0x7ffffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 35) #0x7ffffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 62) (I64.shift_left w11 2)) #0x7ffffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 25) #0x7ffffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 52) (I64.shift_left w12 12)) #0x7ffffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 15) #0x7ffffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 42) (I64.shift_left w13 22)) #0x7ffffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 5) #0x7ffffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 32) #0x7ffffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 59) (I64.shift_left w14 5)) #0x7ffffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 22) #0x7ffffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 49) (I64.shift_left w15 15)) #0x7ffffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 12) #0x7ffffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 39) (I64.shift_left w16 25)) #0x7ffffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 2) #0x7ffffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 29) #0x7ffffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 56) (I64.shift_left w17 8)) #0x7ffffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 19) #0x7ffffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 46) (I64.shift_left w18 18)) #0x7ffffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 9) #0x7ffffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 36) #0x7ffffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 63) (I64.shift_left w19 1)) #0x7ffffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 26) #0x7ffffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 53) (I64.shift_left w20 11)) #0x7ffffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 16) #0x7ffffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w20 43) (I64.shift_left w21 21)) #0x7ffffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 6) #0x7ffffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 33) #0x7ffffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w21 60) (I64.shift_left w22 4)) #0x7ffffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 23) #0x7ffffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w22 50) (I64.shift_left w23 14)) #0x7ffffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 13) #0x7ffffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w23 40) (I64.shift_left w24 24)) #0x7ffffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 3) #0x7ffffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 30) #0x7ffffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w24 57) (I64.shift_left w25 7)) #0x7ffffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w25 20) #0x7ffffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w25 47) (I64.shift_left w26 17)) #0x7ffffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w26 10) #0x7ffffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w26 37) #0x7ffffffL)) base);
    i <- i + 216;
    o <- o + 64
  done

let unpack_28 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    let w21 = ld64 (N.of_int (i + 168)) in
    let w22 = ld64 (N.of_int (i + 176)) in
    let w23 = ld64 (N.of_int (i + 184)) in
    let w24 = ld64 (N.of_int (i + 192)) in
    let w25 = ld64 (N.of_int (i + 200)) in
    let w26 = ld64 (N.of_int (i + 208)) in
    let w27 = ld64 (N.of_int (i + 216)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0xfffffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 28) #0xfffffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 56) (I64.shift_left w1 8)) #0xfffffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 20) #0xfffffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 48) (I64.shift_left w2 16)) #0xfffffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 12) #0xfffffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 40) (I64.shift_left w3 24)) #0xfffffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 4) #0xfffffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 32) #0xfffffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 60) (I64.shift_left w4 4)) #0xfffffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 24) #0xfffffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 52) (I64.shift_left w5 12)) #0xfffffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 16) #0xfffffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 44) (I64.shift_left w6 20)) #0xfffffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 8) #0xfffffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 36) #0xfffffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand w7 #0xfffffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 28) #0xfffffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 56) (I64.shift_left w8 8)) #0xfffffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 20) #0xfffffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 48) (I64.shift_left w9 16)) #0xfffffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 12) #0xfffffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 40) (I64.shift_left w10 24)) #0xfffffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 4) #0xfffffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 32) #0xfffffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 60) (I64.shift_left w11 4)) #0xfffffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 24) #0xfffffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 52) (I64.shift_left w12 12)) #0xfffffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 16) #0xfffffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 44) (I64.shift_left w13 20)) #0xfffffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 8) #0xfffffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 36) #0xfffffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w14 #0xfffffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 28) #0xfffffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 56) (I64.shift_left w15 8)) #0xfffffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 20) #0xfffffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 48) (I64.shift_left w16 16)) #0xfffffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 12) #0xfffffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 40) (I64.shift_left w17 24)) #0xfffffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 4) #0xfffffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 32) #0xfffffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 60) (I64.shift_left w18 4)) #0xfffffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 24) #0xfffffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 52) (I64.shift_left w19 12)) #0xfffffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 16) #0xfffffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 44) (I64.shift_left w20 20)) #0xfffffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 8) #0xfffffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 36) #0xfffffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand w21 #0xfffffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 28) #0xfffffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w21 56) (I64.shift_left w22 8)) #0xfffffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 20) #0xfffffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w22 48) (I64.shift_left w23 16)) #0xfffffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 12) #0xfffffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w23 40) (I64.shift_left w24 24)) #0xfffffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 4) #0xfffffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 32) #0xfffffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w24 60) (I64.shift_left w25 4)) #0xfffffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w25 24) #0xfffffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w25 52) (I64.shift_left w26 12)) #0xfffffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w26 16) #0xfffffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w26 44) (I64.shift_left w27 20)) #0xfffffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w27 8) #0xfffffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w27 36) #0xfffffffL)) base);
    i <- i + 224;
    o <- o + 64
  done

let unpack_29 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    let w21 = ld64 (N.of_int (i + 168)) in
    let w22 = ld64 (N.of_int (i + 176)) in
    let w23 = ld64 (N.of_int (i + 184)) in
    let w24 = ld64 (N.of_int (i + 192)) in
    let w25 = ld64 (N.of_int (i + 200)) in
    let w26 = ld64 (N.of_int (i + 208)) in
    let w27 = ld64 (N.of_int (i + 216)) in
    let w28 = ld64 (N.of_int (i + 224)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x1fffffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 29) #0x1fffffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 58) (I64.shift_left w1 6)) #0x1fffffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 23) #0x1fffffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 52) (I64.shift_left w2 12)) #0x1fffffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 17) #0x1fffffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 46) (I64.shift_left w3 18)) #0x1fffffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 11) #0x1fffffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 40) (I64.shift_left w4 24)) #0x1fffffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 5) #0x1fffffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 34) #0x1fffffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 63) (I64.shift_left w5 1)) #0x1fffffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 28) #0x1fffffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 57) (I64.shift_left w6 7)) #0x1fffffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 22) #0x1fffffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 51) (I64.shift_left w7 13)) #0x1fffffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 16) #0x1fffffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 45) (I64.shift_left w8 19)) #0x1fffffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 10) #0x1fffffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 39) (I64.shift_left w9 25)) #0x1fffffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 4) #0x1fffffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 33) #0x1fffffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 62) (I64.shift_left w10 2)) #0x1fffffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 27) #0x1fffffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 56) (I64.shift_left w11 8)) #0x1fffffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 21) #0x1fffffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 50) (I64.shift_left w12 14)) #0x1fffffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 15) #0x1fffffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 44) (I64.shift_left w13 20)) #0x1fffffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 9) #0x1fffffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 38) (I64.shift_left w14 26)) #0x1fffffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 3) #0x1fffffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 32) #0x1fffffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 61) (I64.shift_left w15 3)) #0x1fffffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 26) #0x1fffffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 55) (I64.shift_left w16 9)) #0x1fffffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 20) #0x1fffffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 49) (I64.shift_left w17 15)) #0x1fffffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 14) #0x1fffffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 43) (I64.shift_left w18 21)) #0x1fffffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 8) #0x1fffffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 37) (I64.shift_left w19 27)) #0x1fffffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 2) #0x1fffffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 31) #0x1fffffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 60) (I64.shift_left w20 4)) #0x1fffffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 25) #0x1fffffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w20 54) (I64.shift_left w21 10)) #0x1fffffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 19) #0x1fffffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w21 48) (I64.shift_left w22 16)) #0x1fffffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 13) #0x1fffffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w22 42) (I64.shift_left w23 22)) #0x1fffffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 7) #0x1fffffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w23 36) (I64.shift_left w24 28)) #0x1fffffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 1) #0x1fffffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 30) #0x1fffffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w24 59) (I64.shift_left w25 5)) #0x1fffffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w25 24) #0x1fffffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w25 53) (I64.shift_left w26 11)) #0x1fffffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w26 18) #0x1fffffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w26 47) (I64.shift_left w27 17)) #0x1fffffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w27 12) #0x1fffffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w27 41) (I64.shift_left w28 23)) #0x1fffffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w28 6) #0x1fffffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w28 35) #0x1fffffffL)) base);
    i <- i + 232;
    o <- o + 64
  done

let unpack_30 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    let w21 = ld64 (N.of_int (i + 168)) in
    let w22 = ld64 (N.of_int (i + 176)) in
    let w23 = ld64 (N.of_int (i + 184)) in
    let w24 = ld64 (N.of_int (i + 192)) in
    let w25 = ld64 (N.of_int (i + 200)) in
    let w26 = ld64 (N.of_int (i + 208)) in
    let w27 = ld64 (N.of_int (i + 216)) in
    let w28 = ld64 (N.of_int (i + 224)) in
    let w29 = ld64 (N.of_int (i + 232)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x3fffffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 30) #0x3fffffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 60) (I64.shift_left w1 4)) #0x3fffffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 26) #0x3fffffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 56) (I64.shift_left w2 8)) #0x3fffffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 22) #0x3fffffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 52) (I64.shift_left w3 12)) #0x3fffffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 18) #0x3fffffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 48) (I64.shift_left w4 16)) #0x3fffffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 14) #0x3fffffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 44) (I64.shift_left w5 20)) #0x3fffffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 10) #0x3fffffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 40) (I64.shift_left w6 24)) #0x3fffffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 6) #0x3fffffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 36) (I64.shift_left w7 28)) #0x3fffffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 2) #0x3fffffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 32) #0x3fffffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 62) (I64.shift_left w8 2)) #0x3fffffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 28) #0x3fffffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 58) (I64.shift_left w9 6)) #0x3fffffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 24) #0x3fffffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 54) (I64.shift_left w10 10)) #0x3fffffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 20) #0x3fffffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 50) (I64.shift_left w11 14)) #0x3fffffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 16) #0x3fffffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 46) (I64.shift_left w12 18)) #0x3fffffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 12) #0x3fffffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 42) (I64.shift_left w13 22)) #0x3fffffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 8) #0x3fffffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 38) (I64.shift_left w14 26)) #0x3fffffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 4) #0x3fffffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 34) #0x3fffffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand w15 #0x3fffffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 30) #0x3fffffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 60) (I64.shift_left w16 4)) #0x3fffffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 26) #0x3fffffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 56) (I64.shift_left w17 8)) #0x3fffffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 22) #0x3fffffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 52) (I64.shift_left w18 12)) #0x3fffffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 18) #0x3fffffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 48) (I64.shift_left w19 16)) #0x3fffffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 14) #0x3fffffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 44) (I64.shift_left w20 20)) #0x3fffffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 10) #0x3fffffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w20 40) (I64.shift_left w21 24)) #0x3fffffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 6) #0x3fffffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w21 36) (I64.shift_left w22 28)) #0x3fffffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 2) #0x3fffffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 32) #0x3fffffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w22 62) (I64.shift_left w23 2)) #0x3fffffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 28) #0x3fffffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w23 58) (I64.shift_left w24 6)) #0x3fffffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 24) #0x3fffffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w24 54) (I64.shift_left w25 10)) #0x3fffffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w25 20) #0x3fffffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w25 50) (I64.shift_left w26 14)) #0x3fffffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w26 16) #0x3fffffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w26 46) (I64.shift_left w27 18)) #0x3fffffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w27 12) #0x3fffffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w27 42) (I64.shift_left w28 22)) #0x3fffffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w28 8) #0x3fffffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w28 38) (I64.shift_left w29 26)) #0x3fffffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w29 4) #0x3fffffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w29 34) #0x3fffffffL)) base);
    i <- i + 240;
    o <- o + 64
  done

let unpack_31 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    let w0 = ld64 (N.of_int (i + 0)) in
    let w1 = ld64 (N.of_int (i + 8)) in
    let w2 = ld64 (N.of_int (i + 16)) in
    let w3 = ld64 (N.of_int (i + 24)) in
    let w4 = ld64 (N.of_int (i + 32)) in
    let w5 = ld64 (N.of_int (i + 40)) in
    let w6 = ld64 (N.of_int (i + 48)) in
    let w7 = ld64 (N.of_int (i + 56)) in
    let w8 = ld64 (N.of_int (i + 64)) in
    let w9 = ld64 (N.of_int (i + 72)) in
    let w10 = ld64 (N.of_int (i + 80)) in
    let w11 = ld64 (N.of_int (i + 88)) in
    let w12 = ld64 (N.of_int (i + 96)) in
    let w13 = ld64 (N.of_int (i + 104)) in
    let w14 = ld64 (N.of_int (i + 112)) in
    let w15 = ld64 (N.of_int (i + 120)) in
    let w16 = ld64 (N.of_int (i + 128)) in
    let w17 = ld64 (N.of_int (i + 136)) in
    let w18 = ld64 (N.of_int (i + 144)) in
    let w19 = ld64 (N.of_int (i + 152)) in
    let w20 = ld64 (N.of_int (i + 160)) in
    let w21 = ld64 (N.of_int (i + 168)) in
    let w22 = ld64 (N.of_int (i + 176)) in
    let w23 = ld64 (N.of_int (i + 184)) in
    let w24 = ld64 (N.of_int (i + 192)) in
    let w25 = ld64 (N.of_int (i + 200)) in
    let w26 = ld64 (N.of_int (i + 208)) in
    let w27 = ld64 (N.of_int (i + 216)) in
    let w28 = ld64 (N.of_int (i + 224)) in
    let w29 = ld64 (N.of_int (i + 232)) in
    let w30 = ld64 (N.of_int (i + 240)) in
    aset out (o + 0) (I32.add (I64.to_int32_u (I64.logand w0 #0x7fffffffL)) base);
    aset out (o + 1) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w0 31) #0x7fffffffL)) base);
    aset out (o + 2) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w0 62) (I64.shift_left w1 2)) #0x7fffffffL)) base);
    aset out (o + 3) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w1 29) #0x7fffffffL)) base);
    aset out (o + 4) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w1 60) (I64.shift_left w2 4)) #0x7fffffffL)) base);
    aset out (o + 5) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w2 27) #0x7fffffffL)) base);
    aset out (o + 6) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w2 58) (I64.shift_left w3 6)) #0x7fffffffL)) base);
    aset out (o + 7) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w3 25) #0x7fffffffL)) base);
    aset out (o + 8) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w3 56) (I64.shift_left w4 8)) #0x7fffffffL)) base);
    aset out (o + 9) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w4 23) #0x7fffffffL)) base);
    aset out (o + 10) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w4 54) (I64.shift_left w5 10)) #0x7fffffffL)) base);
    aset out (o + 11) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w5 21) #0x7fffffffL)) base);
    aset out (o + 12) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w5 52) (I64.shift_left w6 12)) #0x7fffffffL)) base);
    aset out (o + 13) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w6 19) #0x7fffffffL)) base);
    aset out (o + 14) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w6 50) (I64.shift_left w7 14)) #0x7fffffffL)) base);
    aset out (o + 15) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w7 17) #0x7fffffffL)) base);
    aset out (o + 16) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w7 48) (I64.shift_left w8 16)) #0x7fffffffL)) base);
    aset out (o + 17) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w8 15) #0x7fffffffL)) base);
    aset out (o + 18) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w8 46) (I64.shift_left w9 18)) #0x7fffffffL)) base);
    aset out (o + 19) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w9 13) #0x7fffffffL)) base);
    aset out (o + 20) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w9 44) (I64.shift_left w10 20)) #0x7fffffffL)) base);
    aset out (o + 21) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w10 11) #0x7fffffffL)) base);
    aset out (o + 22) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w10 42) (I64.shift_left w11 22)) #0x7fffffffL)) base);
    aset out (o + 23) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w11 9) #0x7fffffffL)) base);
    aset out (o + 24) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w11 40) (I64.shift_left w12 24)) #0x7fffffffL)) base);
    aset out (o + 25) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w12 7) #0x7fffffffL)) base);
    aset out (o + 26) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w12 38) (I64.shift_left w13 26)) #0x7fffffffL)) base);
    aset out (o + 27) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w13 5) #0x7fffffffL)) base);
    aset out (o + 28) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w13 36) (I64.shift_left w14 28)) #0x7fffffffL)) base);
    aset out (o + 29) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w14 3) #0x7fffffffL)) base);
    aset out (o + 30) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w14 34) (I64.shift_left w15 30)) #0x7fffffffL)) base);
    aset out (o + 31) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 1) #0x7fffffffL)) base);
    aset out (o + 32) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w15 32) #0x7fffffffL)) base);
    aset out (o + 33) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w15 63) (I64.shift_left w16 1)) #0x7fffffffL)) base);
    aset out (o + 34) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w16 30) #0x7fffffffL)) base);
    aset out (o + 35) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w16 61) (I64.shift_left w17 3)) #0x7fffffffL)) base);
    aset out (o + 36) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w17 28) #0x7fffffffL)) base);
    aset out (o + 37) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w17 59) (I64.shift_left w18 5)) #0x7fffffffL)) base);
    aset out (o + 38) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w18 26) #0x7fffffffL)) base);
    aset out (o + 39) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w18 57) (I64.shift_left w19 7)) #0x7fffffffL)) base);
    aset out (o + 40) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w19 24) #0x7fffffffL)) base);
    aset out (o + 41) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w19 55) (I64.shift_left w20 9)) #0x7fffffffL)) base);
    aset out (o + 42) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w20 22) #0x7fffffffL)) base);
    aset out (o + 43) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w20 53) (I64.shift_left w21 11)) #0x7fffffffL)) base);
    aset out (o + 44) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w21 20) #0x7fffffffL)) base);
    aset out (o + 45) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w21 51) (I64.shift_left w22 13)) #0x7fffffffL)) base);
    aset out (o + 46) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w22 18) #0x7fffffffL)) base);
    aset out (o + 47) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w22 49) (I64.shift_left w23 15)) #0x7fffffffL)) base);
    aset out (o + 48) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w23 16) #0x7fffffffL)) base);
    aset out (o + 49) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w23 47) (I64.shift_left w24 17)) #0x7fffffffL)) base);
    aset out (o + 50) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w24 14) #0x7fffffffL)) base);
    aset out (o + 51) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w24 45) (I64.shift_left w25 19)) #0x7fffffffL)) base);
    aset out (o + 52) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w25 12) #0x7fffffffL)) base);
    aset out (o + 53) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w25 43) (I64.shift_left w26 21)) #0x7fffffffL)) base);
    aset out (o + 54) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w26 10) #0x7fffffffL)) base);
    aset out (o + 55) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w26 41) (I64.shift_left w27 23)) #0x7fffffffL)) base);
    aset out (o + 56) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w27 8) #0x7fffffffL)) base);
    aset out (o + 57) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w27 39) (I64.shift_left w28 25)) #0x7fffffffL)) base);
    aset out (o + 58) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w28 6) #0x7fffffffL)) base);
    aset out (o + 59) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w28 37) (I64.shift_left w29 27)) #0x7fffffffL)) base);
    aset out (o + 60) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w29 4) #0x7fffffffL)) base);
    aset out (o + 61) (I32.add (I64.to_int32_u (I64.logand (I64.logor (I64.shift_right_logical w29 35) (I64.shift_left w30 29)) #0x7fffffffL)) base);
    aset out (o + 62) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w30 2) #0x7fffffffL)) base);
    aset out (o + 63) (I32.add (I64.to_int32_u (I64.logand (I64.shift_right_logical w30 33) #0x7fffffffL)) base);
    i <- i + 248;
    o <- o + 64
  done

let unpack_32 inp (out : int32_u array) off n (base : int32_u) =
  let mutable i = inp in
  let mutable o = off in
  while o < off + n do
    aset out (o + 0) (I32.add (ld32 (N.of_int (i + 0))) base);
    aset out (o + 1) (I32.add (ld32 (N.of_int (i + 4))) base);
    aset out (o + 2) (I32.add (ld32 (N.of_int (i + 8))) base);
    aset out (o + 3) (I32.add (ld32 (N.of_int (i + 12))) base);
    aset out (o + 4) (I32.add (ld32 (N.of_int (i + 16))) base);
    aset out (o + 5) (I32.add (ld32 (N.of_int (i + 20))) base);
    aset out (o + 6) (I32.add (ld32 (N.of_int (i + 24))) base);
    aset out (o + 7) (I32.add (ld32 (N.of_int (i + 28))) base);
    aset out (o + 8) (I32.add (ld32 (N.of_int (i + 32))) base);
    aset out (o + 9) (I32.add (ld32 (N.of_int (i + 36))) base);
    aset out (o + 10) (I32.add (ld32 (N.of_int (i + 40))) base);
    aset out (o + 11) (I32.add (ld32 (N.of_int (i + 44))) base);
    aset out (o + 12) (I32.add (ld32 (N.of_int (i + 48))) base);
    aset out (o + 13) (I32.add (ld32 (N.of_int (i + 52))) base);
    aset out (o + 14) (I32.add (ld32 (N.of_int (i + 56))) base);
    aset out (o + 15) (I32.add (ld32 (N.of_int (i + 60))) base);
    aset out (o + 16) (I32.add (ld32 (N.of_int (i + 64))) base);
    aset out (o + 17) (I32.add (ld32 (N.of_int (i + 68))) base);
    aset out (o + 18) (I32.add (ld32 (N.of_int (i + 72))) base);
    aset out (o + 19) (I32.add (ld32 (N.of_int (i + 76))) base);
    aset out (o + 20) (I32.add (ld32 (N.of_int (i + 80))) base);
    aset out (o + 21) (I32.add (ld32 (N.of_int (i + 84))) base);
    aset out (o + 22) (I32.add (ld32 (N.of_int (i + 88))) base);
    aset out (o + 23) (I32.add (ld32 (N.of_int (i + 92))) base);
    aset out (o + 24) (I32.add (ld32 (N.of_int (i + 96))) base);
    aset out (o + 25) (I32.add (ld32 (N.of_int (i + 100))) base);
    aset out (o + 26) (I32.add (ld32 (N.of_int (i + 104))) base);
    aset out (o + 27) (I32.add (ld32 (N.of_int (i + 108))) base);
    aset out (o + 28) (I32.add (ld32 (N.of_int (i + 112))) base);
    aset out (o + 29) (I32.add (ld32 (N.of_int (i + 116))) base);
    aset out (o + 30) (I32.add (ld32 (N.of_int (i + 120))) base);
    aset out (o + 31) (I32.add (ld32 (N.of_int (i + 124))) base);
    aset out (o + 32) (I32.add (ld32 (N.of_int (i + 128))) base);
    aset out (o + 33) (I32.add (ld32 (N.of_int (i + 132))) base);
    aset out (o + 34) (I32.add (ld32 (N.of_int (i + 136))) base);
    aset out (o + 35) (I32.add (ld32 (N.of_int (i + 140))) base);
    aset out (o + 36) (I32.add (ld32 (N.of_int (i + 144))) base);
    aset out (o + 37) (I32.add (ld32 (N.of_int (i + 148))) base);
    aset out (o + 38) (I32.add (ld32 (N.of_int (i + 152))) base);
    aset out (o + 39) (I32.add (ld32 (N.of_int (i + 156))) base);
    aset out (o + 40) (I32.add (ld32 (N.of_int (i + 160))) base);
    aset out (o + 41) (I32.add (ld32 (N.of_int (i + 164))) base);
    aset out (o + 42) (I32.add (ld32 (N.of_int (i + 168))) base);
    aset out (o + 43) (I32.add (ld32 (N.of_int (i + 172))) base);
    aset out (o + 44) (I32.add (ld32 (N.of_int (i + 176))) base);
    aset out (o + 45) (I32.add (ld32 (N.of_int (i + 180))) base);
    aset out (o + 46) (I32.add (ld32 (N.of_int (i + 184))) base);
    aset out (o + 47) (I32.add (ld32 (N.of_int (i + 188))) base);
    aset out (o + 48) (I32.add (ld32 (N.of_int (i + 192))) base);
    aset out (o + 49) (I32.add (ld32 (N.of_int (i + 196))) base);
    aset out (o + 50) (I32.add (ld32 (N.of_int (i + 200))) base);
    aset out (o + 51) (I32.add (ld32 (N.of_int (i + 204))) base);
    aset out (o + 52) (I32.add (ld32 (N.of_int (i + 208))) base);
    aset out (o + 53) (I32.add (ld32 (N.of_int (i + 212))) base);
    aset out (o + 54) (I32.add (ld32 (N.of_int (i + 216))) base);
    aset out (o + 55) (I32.add (ld32 (N.of_int (i + 220))) base);
    aset out (o + 56) (I32.add (ld32 (N.of_int (i + 224))) base);
    aset out (o + 57) (I32.add (ld32 (N.of_int (i + 228))) base);
    aset out (o + 58) (I32.add (ld32 (N.of_int (i + 232))) base);
    aset out (o + 59) (I32.add (ld32 (N.of_int (i + 236))) base);
    aset out (o + 60) (I32.add (ld32 (N.of_int (i + 240))) base);
    aset out (o + 61) (I32.add (ld32 (N.of_int (i + 244))) base);
    aset out (o + 62) (I32.add (ld32 (N.of_int (i + 248))) base);
    aset out (o + 63) (I32.add (ld32 (N.of_int (i + 252))) base);
    i <- i + 256;
    o <- o + 64
  done

let unpack w inp (out : int32_u array) off n (base : int32_u) =
  match w with
  | 1 -> unpack_1 inp out off n base
  | 2 -> unpack_2 inp out off n base
  | 3 -> unpack_3 inp out off n base
  | 4 -> unpack_4 inp out off n base
  | 5 -> unpack_5 inp out off n base
  | 6 -> unpack_6 inp out off n base
  | 7 -> unpack_7 inp out off n base
  | 8 -> unpack_8 inp out off n base
  | 9 -> unpack_9 inp out off n base
  | 10 -> unpack_10 inp out off n base
  | 11 -> unpack_11 inp out off n base
  | 12 -> unpack_12 inp out off n base
  | 13 -> unpack_13 inp out off n base
  | 14 -> unpack_14 inp out off n base
  | 15 -> unpack_15 inp out off n base
  | 16 -> unpack_16 inp out off n base
  | 17 -> unpack_17 inp out off n base
  | 18 -> unpack_18 inp out off n base
  | 19 -> unpack_19 inp out off n base
  | 20 -> unpack_20 inp out off n base
  | 21 -> unpack_21 inp out off n base
  | 22 -> unpack_22 inp out off n base
  | 23 -> unpack_23 inp out off n base
  | 24 -> unpack_24 inp out off n base
  | 25 -> unpack_25 inp out off n base
  | 26 -> unpack_26 inp out off n base
  | 27 -> unpack_27 inp out off n base
  | 28 -> unpack_28 inp out off n base
  | 29 -> unpack_29 inp out off n base
  | 30 -> unpack_30 inp out off n base
  | 31 -> unpack_31 inp out off n base
  | 32 -> unpack_32 inp out off n base
  | _ -> ()
