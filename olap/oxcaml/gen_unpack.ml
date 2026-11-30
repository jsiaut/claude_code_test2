(* Engendre unpack_gen.ml : une routine de décodage par largeur (voir build.sh). Le compilateur ne déroule pas de
   boucle à la compilation et ne spécialise pas une fonction sur une constante : le texte des routines est écrit par ce
   programme. Un groupe de 64 valeurs occupe W mots ; la routine lit ses mots, puis écrit ses 64 valeurs, dont les
   positions sont des constantes. Largeurs de 8, 16 et 32 bits : chaque valeur est lue telle quelle. *)
let () =
  let p = Printf.printf in
  p "(* Code engendré par gen_unpack.ml ; ne pas modifier. *)\n";
  p "module I64 = Stdlib_upstream_compatible.Int64_u\n";
  p "module I32 = Stdlib_upstream_compatible.Int32_u\n";
  p "module N = Stdlib_upstream_compatible.Nativeint_u\n\n";
  p "external[@layout_poly] aset : ('a : any mod separable). 'a array -> int -> 'a -> unit = \"%%array_unsafe_set\"\n";
  let ext name ty prim =
    p "external %s : nativeint_u -> %s = \"olap_unused\" \"caml_native_pointer_load_%s\"\n  [@@noalloc] [@@builtin] [@@no_effects]\n"
      name ty prim in
  ext "ld64" "int64_u" "unboxed_int64";
  ext "ld32" "int32_u" "unboxed_int32";
  ext "ld16" "(int[@untagged])" "unsigned_int16";
  ext "ld8" "(int[@untagged])" "unsigned_int8";
  for w = 1 to 32 do
    p "\nlet unpack_%d inp (out : int32_u array) off n (base : int32_u) =\n" w;
    p "  let mutable i = inp in\n  let mutable o = off in\n  while o < off + n do\n";
    if w = 8 || w = 16 then
      for j = 0 to 63 do
        p "    aset out (o + %d) (I32.add (I32.of_int (ld%d (N.of_int (i + %d)))) base);\n" j w (j * w / 8)
      done
    else if w = 32 then
      for j = 0 to 63 do p "    aset out (o + %d) (I32.add (ld32 (N.of_int (i + %d))) base);\n" j (4 * j) done
    else begin
      for k = 0 to w - 1 do p "    let w%d = ld64 (N.of_int (i + %d)) in\n" k (8 * k) done;
      for j = 0 to 63 do
        let idx = (j * w) lsr 6 and sh = (j * w) land 63 in
        let v =
          if sh = 0 then Printf.sprintf "w%d" idx
          else if sh + w <= 64 then Printf.sprintf "(I64.shift_right_logical w%d %d)" idx sh
          else Printf.sprintf "(I64.logor (I64.shift_right_logical w%d %d) (I64.shift_left w%d %d))" idx sh (idx + 1) (64 - sh)
        in
        p "    aset out (o + %d) (I32.add (I64.to_int32_u (I64.logand %s #0x%xL)) base);\n" j v ((1 lsl w) - 1)
      done
    end;
    p "    i <- i + %d;\n    o <- o + 64\n  done\n" (8 * w)
  done;
  p "\nlet unpack w inp (out : int32_u array) off n (base : int32_u) =\n  match w with\n";
  for w = 1 to 32 do p "  | %d -> unpack_%d inp out off n base\n" w w done;
  p "  | _ -> ()\n"
