(* Engendre unpack_gen.ml : une routine de décodage par largeur (voir build.sh). Le compilateur ne déroule pas de
   boucle à la compilation et ne spécialise pas une fonction sur une constante : le texte des routines est écrit par ce
   programme. Un groupe de 64 valeurs occupe W mots, et les positions de ses valeurs sont des constantes.

   Le code est scalaire : chaque routine écrit deux valeurs à la fois, par un mot de 64 bits. La paire est prise d'un
   seul décalage, ses deux valeurs écartées à 32 bits l'une de l'autre, la base ajoutée aux deux d'une addition, puis
   le mot écrit. Largeurs 1, 2 et 4 : un octet d'entrée porte 8, 4 ou 2 valeurs, lues toutes faites dans une table.
   Mesuré à un fil : 0,30 ns par valeur en moyenne au lieu de 0,45 ; de 0,13 à 0,18 aux largeurs 1, 2 et 4. Le vecteur
   de sortie est reçu comme un tableau de mots de 64 bits (portable.ml) ; l'appelant ne donne la base, dans les deux
   moitiés du mot bb, que si aucune retenue ne peut passer d'une valeur à sa voisine. *)
let () =
  let p = Printf.printf in
  p "(* Code engendré par gen_unpack.ml ; ne pas modifier. *)\n";
  p "module I64 = Stdlib_upstream_compatible.Int64_u\n";
  p "module N = Stdlib_upstream_compatible.Nativeint_u\n\n";
  p "external[@layout_poly] aset : ('a : any mod separable). 'a array -> int -> 'a -> unit = \"%%array_unsafe_set\"\n";
  let ext name ty prim attrs =
    p "external %s : nativeint_u -> %s = \"olap_unused\" \"caml_native_pointer_%s\"\n" name ty prim;
    p "  [@@noalloc] [@@builtin] %s\n" attrs in
  ext "ld64" "int64_u" "load_unboxed_int64" "[@@no_effects]";
  ext "ld8" "(int[@untagged])" "load_unsigned_int8" "[@@no_effects]";
  ext "st64" "int64_u -> unit" "store_unboxed_int64" "[@@no_coeffects]";
  p "external c_aligned_alloc : (int[@untagged]) -> (int[@untagged]) -> (int[@untagged])\n";
  p "  = \"olap_unused\" \"aligned_alloc\" [@@noalloc]\n\n";
  p "(* Tables des petites largeurs, dans la mémoire du système : pour chaque octet, ses valeurs, une par entier de\n";
  p "   32 bits, deux par mot. *)\n";
  p "let table w =\n  let words = 4 / w and m = (1 lsl w) - 1 in\n  let t = c_aligned_alloc 64 (256 * words * 8) in\n";
  p "  for v = 0 to 255 do\n    for j = 0 to words - 1 do\n";
  p "      let lo = (v lsr (2 * j * w)) land m and hi = (v lsr ((2 * j + 1) * w)) land m in\n";
  p "      st64 (N.of_int (t + 8 * (v * words + j))) (I64.of_int (lo lor (hi lsl 32)))\n";
  p "    done\n  done;\n  N.of_int t\n";
  p "let tab1 = table 1\nlet tab2 = table 2\nlet tab4 = table 4\n";
  let store k v = if k = 0 then p "    aset out o (%s);\n" v else p "    aset out (o + %d) (%s);\n" k v in
  let at base k = if k = 0 then base else Printf.sprintf "(N.add %s #%dn)" base k in
  for w = 1 to 32 do
    p "\nlet unpack_%d (inp : nativeint_u) (out : int64_u array) off last (bb : int64_u) =\n" w;
    p "  let mutable p = inp in\n  let mutable o = off in\n  while o < last do\n";
    if w = 1 || w = 2 || w = 4 then begin  (* par table : un octet d'entrée donne 8 / w valeurs, écrites par mots *)
      let words = 4 / w in
      for k = 0 to 8 * w - 1 do
        p "    let t = N.add tab%d (N.of_int (%d * ld8 %s)) in\n" w (8 * words) (at "p" k);
        for j = 0 to words - 1 do store (k * words + j) (Printf.sprintf "I64.add (ld64 %s) bb" (at "t" (8 * j))) done
      done
    end else
      for j = 0 to 31 do  (* la paire j occupe les bits 2jw à 2jw + 2w - 1 du groupe *)
        let idx = (2 * j * w) lsr 6 and sh = (2 * j * w) land 63 in
        let word k = "ld64 " ^ at "p" (8 * k) in
        let x =
          if sh = 0 then word idx
          else if sh + 2 * w <= 64 then Printf.sprintf "I64.shift_right_logical (%s) %d" (word idx) sh
          else Printf.sprintf "I64.logor (I64.shift_right_logical (%s) %d) (I64.shift_left (%s) %d)" (word idx) sh
                 (word (idx + 1)) (64 - sh) in
        if w = 32 then store j (Printf.sprintf "I64.add (%s) bb" x)
        else begin
          p "    let x = %s in\n" x;
          let m = (1 lsl w) - 1 in
          store j (Printf.sprintf "I64.add (I64.logor (I64.logand x #0x%xL) (I64.logand (I64.shift_left x %d) #0x%xL)) bb"
                     m (32 - w) (m lsl 32))
        end
      done;
    p "    p <- N.add p #%dn;\n    o <- o + 32\n  done\n" (8 * w)
  done;
  p "\n(* Des valeurs de w bits lues à l'adresse inp, écrites par paires dans out, du mot off au mot last exclu, par\n";
  p "   groupes entiers de 32 mots ; bb : la base dans les deux moitiés d'un mot. *)\n";
  p "let unpack w inp (out : int64_u array) off last (bb : int64_u) =\n  let p = N.of_int inp in\n  match w with\n";
  for w = 1 to 32 do p "  | %d -> unpack_%d p out off last bb\n" w w done;
  p "  | _ -> ()\n"
