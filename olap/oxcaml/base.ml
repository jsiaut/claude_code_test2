(* v7 (docs/V7.md ; olap/SPEC.md) : banc OLAP en OxCaml — ce que tout le programme partage : constantes, primitives
   d'adresse, mémoire et arènes, fils persistants, colonnes. Les primitives qui ont deux niveaux sont dans le module
   Level (portable.ml ou special.ml, que build.sh compile sous ce nom) ; le programme, dans olap.ml.

   Rien des données ne vit sur le tas du ramasse-miettes. Colonnes, arènes, tables et tampons sont de la mémoire du
   système, désignée par son adresse (un entier) et lue par les primitives d'adresse du compilateur ; les vecteurs de
   travail sont des tableaux d'entiers non boxés (int32_u, int64_u). Les entiers de 64 bits des données (hachages, clés,
   sommes) sont des int64_u ; les indices, comptes et adresses sont des int. *)
module I64 = Stdlib_upstream_compatible.Int64_u
module I32 = Stdlib_upstream_compatible.Int32_u
module N = Stdlib_upstream_compatible.Nativeint_u
module F32 = Stdlib_stable.Float32_u

let pbits = 10                 (* bits de partition *)
let vec = 2048                 (* lignes d'un vecteur *)
let chunk = 16384              (* octets utiles d'un morceau de tampon de partition *)
let block = 65536              (* lignes d'un bloc : un morceau *)
let step = 2048                (* lignes entre deux jalons du format ; vec en est un multiple *)
let enc_for = 0                (* encodages : autour du minimum, *)
let enc_dict = 1               (* dictionnaire, *)
let enc_rle = 2                (* plages ; 3 : deltas *)
let vk_dim = 128               (* VK : composantes d'un vecteur *)
let vk_k = 10                  (* VK : voisins gardés *)
let vk_tile = 64               (* VK : vecteurs d'une tranche *)
let npart = 1 lsl pbits        (* partitions des grandes tables *)
let maxt = 64                  (* fils au plus *)
let arena_block = 32 lsl 20    (* octets d'un bloc d'arène *)
let huge_page = 1 lsl 21       (* octets d'une page large *)
let[@inline always] k1 () = #0x9E3779B97F4A7C15L
let[@inline always] k2 () = #0xC2B2AE3D27D4EB4FL

let die msg = prerr_endline ("olap : " ^ msg); exit 2

(* ------------------------------------------------------------------------------------------------ primitives *)
(* Tableaux d'éléments non boxés : les vecteurs de travail. *)
external[@layout_poly] aget : ('a : any mod separable). 'a array -> int -> 'a = "%array_unsafe_get"
external[@layout_poly] aset : ('a : any mod separable). 'a array -> int -> 'a -> unit = "%array_unsafe_set"
external[@layout_poly] amake : ('a : any mod separable). int -> 'a -> 'a array = "%makearray_dynamic"
let[@inline always] geta (a : int32_u array) i = I32.to_int (aget a i)
let[@inline always] seta (a : int32_u array) i v = aset a i (I32.of_int v)

(* Mémoire désignée par son adresse : le compilateur remplace ces fonctions par une instruction ([@@builtin]) ;
   build.sh donne leurs symboles à l'éditeur de liens, sans code C. *)
external ld64 : nativeint_u -> int64_u = "olap_unused" "caml_native_pointer_load_unboxed_int64"
  [@@noalloc] [@@builtin] [@@no_effects]
external st64 : nativeint_u -> int64_u -> unit = "olap_unused" "caml_native_pointer_store_unboxed_int64"
  [@@noalloc] [@@builtin] [@@no_coeffects]
external ld32 : nativeint_u -> int32_u = "olap_unused" "caml_native_pointer_load_unboxed_int32"
  [@@noalloc] [@@builtin] [@@no_effects]
external st32 : nativeint_u -> int32_u -> unit = "olap_unused" "caml_native_pointer_store_unboxed_int32"
  [@@noalloc] [@@builtin] [@@no_coeffects]
external ld8 : nativeint_u -> (int[@untagged]) = "olap_unused" "caml_native_pointer_load_unsigned_int8"
  [@@noalloc] [@@builtin] [@@no_effects]
external ctz : int64_u -> (int[@untagged]) = "olap_unused" "caml_int64_ctz_unboxed_to_untagged"
  [@@noalloc] [@@builtin] [@@no_effects] [@@no_coeffects]
let[@inline always] get64 a = ld64 (N.of_int a)
let[@inline always] set64 a v = st64 (N.of_int a) v
let[@inline always] get32 a = ld32 (N.of_int a)
let[@inline always] set32 a v = st32 (N.of_int a) v
let[@inline always] get8 a = ld8 (N.of_int a)
let[@inline always] geti a = I64.to_int (get64 a)                  (* un mot de 64 bits lu comme un int *)
let[@inline always] seti a v = set64 a (I64.of_int v)
let[@inline always] geti32 a = I32.to_int (get32 a)                (* un mot de 32 bits, signé *)
let[@inline always] seti32 a v = set32 a (I32.of_int v)
(* Un flottant de 32 bits : le compilateur n'a pas de primitive d'adresse pour lui ; ses 32 bits sont lus comme un
   entier, puis vus comme un flottant. *)
let[@inline always] getf a = F32.of_bits (get32 a)
let[@inline always] setf a v = set32 a (F32.to_bits v)

(* Fonctions de la bibliothèque C, appelées directement : arguments et résultats sont des entiers de la machine. *)
external c_aligned_alloc : (int[@untagged]) -> (int[@untagged]) -> (int[@untagged]) = "olap_unused" "aligned_alloc"
  [@@noalloc]
external c_madvise : (int[@untagged]) -> (int[@untagged]) -> (int[@untagged]) -> (int[@untagged])
  = "olap_unused" "madvise" [@@noalloc]
external c_memset : (int[@untagged]) -> (int[@untagged]) -> (int[@untagged]) -> (int[@untagged])
  = "olap_unused" "memset" [@@noalloc]
external c_memcpy : (int[@untagged]) -> (int[@untagged]) -> (int[@untagged]) -> (int[@untagged])
  = "olap_unused" "memcpy" [@@noalloc]
external c_memcmp : (int[@untagged]) -> (int[@untagged]) -> (int[@untagged]) -> (int32[@unboxed])
  = "olap_unused" "memcmp" [@@noalloc]
external c_pread : (int[@untagged]) -> (int[@untagged]) -> (int[@untagged]) -> (int[@untagged]) -> (int[@untagged])
  = "olap_unused" "pread" [@@noalloc]

(* ------------------------------------------------------------------------------------------------ mémoire, arènes *)
(* Toute la mémoire des données (colonnes chargées, arènes) vient du système par zones alignées sur 2 Mio et
   signalées comme pages larges : les accès dispersés (tampons de partition, tables, octets des chaînes) y coûtent
   moins de défauts de TLB. *)
let huge_alloc bytes =
  let n = (bytes + huge_page - 1) land lnot (huge_page - 1) in
  let p = c_aligned_alloc huge_page n in
  if p = 0 then die "mémoire";
  ignore (c_madvise p n 14);  (* MADV_HUGEPAGE *)
  p

(* Une arène par fil : allocation par déplacement d'un pointeur, remise à zéro du pointeur à chaque exécution ; la
   mémoire est gardée d'une répétition à l'autre. Un bloc commence par 64 octets : suivant, capacité, octets pris. *)
type arena = { mutable first : int; mutable acur : int }

let rec arena_alloc a bytes =
  let n = (bytes + 63) land lnot 63 in
  let b = a.acur in
  if b <> 0 && geti (b + 16) + n <= geti (b + 8) then begin
    let used = geti (b + 16) in
    seti (b + 16) (used + n);
    b + 64 + used
  end
  else if b <> 0 && geti b <> 0 && geti (geti b + 8) >= n then begin
    a.acur <- geti b;
    seti (a.acur + 16) 0;
    arena_alloc a bytes
  end
  else begin
    let cap = if n > arena_block - 64 then n else arena_block - 64 in
    let nb = huge_alloc (64 + cap) in
    seti (nb + 8) cap;
    seti (nb + 16) 0;
    if b <> 0 then begin seti nb (geti b); seti b nb end else begin seti nb 0; a.first <- nb end;
    a.acur <- nb;
    arena_alloc a bytes
  end

let arena_reset a =
  a.acur <- a.first;
  if a.acur <> 0 then seti (a.acur + 16) 0

let arenas = Array.init maxt (fun _ -> { first = 0; acur = 0 })  (* une par fil *)

(* ------------------------------------------------------------------------------------------------ fils persistants *)
(* Un domaine par fil ; le fil principal est le fil 0. *)
let pool_mu = Mutex.create ()
let pool_work = Condition.create ()
let pool_done = Condition.create ()
let pool_fn : (int -> unit) ref = ref (fun _ -> ())
let pool_gen = ref 0
let pool_pending = ref 0
let pool_n = ref 1

let worker tid =
  let seen = ref 0 in
  while true do
    Mutex.lock pool_mu;
    while !pool_gen = !seen do Condition.wait pool_work pool_mu done;
    seen := !pool_gen;
    let fn = !pool_fn in
    Mutex.unlock pool_mu;
    fn tid;
    Mutex.lock pool_mu;
    decr pool_pending;
    if !pool_pending = 0 then Condition.signal pool_done;
    Mutex.unlock pool_mu
  done

let pool_start n =
  pool_n := n;
  for i = 1 to n - 1 do ignore (Domain.spawn (fun () -> worker i)) done

(* Exécute fn sur tous les fils et attend la fin de tous. *)
let run fn =
  if !pool_n > 1 then begin
    Mutex.lock pool_mu;
    pool_fn := fn;
    pool_pending := !pool_n - 1;
    incr pool_gen;
    Condition.broadcast pool_work;
    Mutex.unlock pool_mu
  end;
  fn 0;
  if !pool_n > 1 then begin
    Mutex.lock pool_mu;
    while !pool_pending <> 0 do Condition.wait pool_done pool_mu done;
    Mutex.unlock pool_mu
  end

(* Compteur de morceaux partagé. *)
let ctr_next = Atomic.make 0
let ctr_n = ref 0
let counter_set n = Atomic.set ctr_next 0; ctr_n := n
let[@inline always] take () =
  let i = Atomic.fetch_and_add ctr_next 1 in
  if i < !ctr_n then i else -1

(* ------------------------------------------------------------------------------------------------ colonnes *)
(* Une entrée du répertoire des blocs occupe 48 octets : minimum, maximum, position des données, position dans la
   zone annexe, puis largeur, compte, encodage et paramètre de l'encodage (32 bits chacun). *)
type col = { base : int; size : int; kind : int; vtype : int; nrows : int; nblocks : int; aux_count : int;
             dir : int; data : int; aux : int }
let no_col = { base = 0; size = 0; kind = 0; vtype = 0; nrows = 0; nblocks = 0; aux_count = 0; dir = 0; data = 0; aux = 0 }

let data_dir = ref ""  (* répertoire des données *)

let col_open table name =
  let path = Printf.sprintf "%s/%s/%s.msc" !data_dir table name in
  let fd = try Unix.openfile path [ Unix.O_RDONLY ] 0 with Unix.Unix_error (e, _, _) -> die (path ^ " : " ^ Unix.error_message e) in
  let size = (Unix.fstat fd).Unix.st_size in
  (* la colonne est lue en entier : données chaudes, en pages larges ; 64 octets de marge après sa fin, pour les
     lectures par registres entiers du niveau spécialisé *)
  let base = huge_alloc (size + 64) in
  let off = ref 0 in
  while !off < size do
    let r = c_pread (Obj.magic fd : int) (base + !off) (size - !off) !off in
    if r <= 0 then die "lecture";
    off := !off + r
  done;
  Unix.close fd;
  if geti32 base <> 0x3243534D then die "format";  (* « MSC2 » *)
  let h32 i = geti32 (base + 4 + 4 * i) and h64 i = geti (base + 16 + 8 * i) in
  if h32 2 <> block then die "taille de bloc";
  { base; size; kind = h32 0; vtype = h32 1; nrows = h64 0; nblocks = h64 1; dir = base + h64 2; data = base + h64 3;
    aux = base + h64 4; aux_count = h64 5 }

let[@inline always] e_min c b = geti (c.dir + 48 * b)
let[@inline always] e_max c b = geti (c.dir + 48 * b + 8)
let[@inline always] e_data_off c b = geti (c.dir + 48 * b + 16)
let[@inline always] e_aux_off c b = geti (c.dir + 48 * b + 24)
let[@inline always] e_width c b = geti32 (c.dir + 48 * b + 32)
let[@inline always] e_count c b = geti32 (c.dir + 48 * b + 36)
let[@inline always] e_enc c b = geti32 (c.dir + 48 * b + 40)
let[@inline always] e_par c b = geti32 (c.dir + 48 * b + 44)
let[@inline always] block_words c b = c.data + e_data_off c b
(* Octets des chaînes (genre 2) : la zone annexe ; ceux d'une colonne en dictionnaire suivent sa table de positions. *)
let dict_pos c code = c.aux + 4 * (c.aux_count + 1) + geti32 (c.aux + 4 * code)
let dict_len c code = geti32 (c.aux + 4 * code + 4) - geti32 (c.aux + 4 * code)
