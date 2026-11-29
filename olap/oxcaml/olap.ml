(* v7 (docs/V7.md ; olap/SPEC.md) : banc OLAP en OxCaml, porté de la référence C (olap/c/olap.c), même architecture.
   Niveau portable : aucune vectorisation explicite, aucune construction propre à une famille de processeurs.

   Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
     requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench)
     sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
                le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.

   Rien des données ne vit sur le tas du ramasse-miettes. Colonnes, arènes, tables et tampons sont de la mémoire du
   système, désignée par son adresse (un entier) et lue par les primitives d'adresse du compilateur ; les vecteurs de
   travail sont des tableaux d'entiers non boxés (int32_u, int64_u). Les entiers de 64 bits des données (hachages, clés,
   sommes) sont des int64_u ; les indices, comptes et adresses sont des int. *)
module I64 = Stdlib_upstream_compatible.Int64_u
module I32 = Stdlib_upstream_compatible.Int32_u
module N = Stdlib_upstream_compatible.Nativeint_u

let pbits = 10                 (* bits de partition *)
let vec = 2048                 (* lignes d'un vecteur *)
let chunk = 16384              (* octets utiles d'un morceau de tampon de partition *)
let block = 65536              (* lignes d'un bloc : un morceau *)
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
(* Une entrée du répertoire des blocs occupe 40 octets : minimum, maximum, position des données, position dans la
   zone annexe, largeur et compte (32 bits chacun). *)
type col = { base : int; size : int; kind : int; vtype : int; nrows : int; nblocks : int; aux_count : int;
             dir : int; data : int; aux : int }
let no_col = { base = 0; size = 0; kind = 0; vtype = 0; nrows = 0; nblocks = 0; aux_count = 0; dir = 0; data = 0; aux = 0 }

let data_dir = ref ""  (* répertoire des données *)

let col_open table name =
  let path = Printf.sprintf "%s/%s/%s.msc" !data_dir table name in
  let fd = try Unix.openfile path [ Unix.O_RDONLY ] 0 with Unix.Unix_error (e, _, _) -> die (path ^ " : " ^ Unix.error_message e) in
  let size = (Unix.fstat fd).Unix.st_size in
  let base = huge_alloc size in  (* la colonne est lue en entier : données chaudes, en pages larges *)
  let off = ref 0 in
  while !off < size do
    let r = c_pread (Obj.magic fd : int) (base + !off) (size - !off) !off in
    if r <= 0 then die "lecture";
    off := !off + r
  done;
  Unix.close fd;
  if geti32 base <> 0x3143534D then die "format";  (* « MSC1 » *)
  let h32 i = geti32 (base + 4 + 4 * i) and h64 i = geti (base + 16 + 8 * i) in
  if h32 2 <> block then die "taille de bloc";
  { base; size; kind = h32 0; vtype = h32 1; nrows = h64 0; nblocks = h64 1; dir = base + h64 2; data = base + h64 3;
    aux = base + h64 4; aux_count = h64 5 }

let[@inline always] e_min c b = geti (c.dir + 40 * b)
let[@inline always] e_max c b = geti (c.dir + 40 * b + 8)
let[@inline always] e_data_off c b = geti (c.dir + 40 * b + 16)
let[@inline always] e_aux_off c b = geti (c.dir + 40 * b + 24)
let[@inline always] e_width c b = geti32 (c.dir + 40 * b + 32)
let[@inline always] e_count c b = geti32 (c.dir + 40 * b + 36)
let[@inline always] block_words c b = c.data + e_data_off c b
(* Octets des chaînes (genre 2) : la zone annexe ; ceux d'une colonne en dictionnaire suivent sa table de positions. *)
let dict_pos c code = c.aux + 4 * (c.aux_count + 1) + geti32 (c.aux + 4 * code)
let dict_len c code = geti32 (c.aux + 4 * code + 4) - geti32 (c.aux + 4 * code)

(* ------------------------------------------------------------------------------------------------ décodage *)
(* Les routines par largeur sont dans unpack_gen.ml. Décode n valeurs du bloc b à partir de la ligne start (multiple
   de 64) ; écrit des groupes entiers de 64. *)
let unpack c b start n (out : int32_u array) =
  let w = e_width c b in
  let base = I32.of_int (e_min c b) in
  if w = 0 then for i = 0 to n - 1 do aset out i base done
  else Unpack_gen.unpack w (block_words c b + 8 * (start / 64 * w)) out n base

(* Décode les valeurs du bloc b aux positions pos (lignes dans le bloc, à partir du rang p0 du vecteur), dans
   l'ordre : out[i] est celle de pos[p0 + i]. *)
let[@inline always] unpack_sel c b (pos : int32_u array) p0 n (out : int32_u array) =
  let w = e_width c b in
  let base = I32.of_int (e_min c b) in
  if w = 0 then for i = 0 to n - 1 do aset out i base done
  else begin
    let inp = block_words c b in
    let mask = I64.sub (I64.shift_left #1L w) #1L in
    for i = 0 to n - 1 do
      let bit = geta pos (p0 + i) * w in
      let a = inp + 8 * (bit lsr 6) and sh = bit land 63 in
      let v = I64.logor (I64.shift_right_logical (get64 a) sh) (I64.shift_left (I64.shift_left (get64 (a + 8)) 1) (63 - sh)) in
      aset out i (I32.add (I64.to_int32_u (I64.logand v mask)) base)
    done
  end

(* ------------------------------------------------------------------------------------------------ hachage *)
let[@inline always] rotl x r = I64.logor (I64.shift_left x r) (I64.shift_right_logical x (64 - r))
let[@inline always] hash64 k =
  let m = I64.mul k (k1 ()) in
  I64.logxor m (I64.shift_right_logical m 32)
let[@inline always] hash_int k = hash64 (I64.of_int k)
(* Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin). *)
let[@inline always] hash_bytes bytes len =
  let mutable p = bytes in
  let mutable n = len in
  let mutable h1 = I64.logxor (k1 ()) (I64.of_int len) in
  let mutable h2 = k2 () in
  while n >= 16 do
    h1 <- I64.mul (I64.logxor (rotl h1 5) (get64 p)) (k1 ());
    h2 <- I64.mul (I64.logxor (rotl h2 5) (get64 (p + 8))) (k2 ());
    p <- p + 16;
    n <- n - 16
  done;
  if n >= 8 then begin
    h1 <- I64.mul (I64.logxor (rotl h1 5) (get64 p)) (k1 ());
    p <- p + 8;
    n <- n - 8
  end;
  if n <> 0 then
    h2 <- I64.mul (I64.logxor (rotl h2 5) (I64.logand (get64 p) (I64.sub (I64.shift_left #1L (8 * n)) #1L))) (k2 ());
  let h = I64.mul (I64.logxor h1 (rotl h2 32)) (k1 ()) in
  let h = I64.logxor h (I64.shift_right_logical h 32) in
  if I64.equal h #0L then #1L else h  (* 0 marque une case vide *)
let[@inline always] part_of h = I64.to_int (I64.shift_right_logical h (64 - pbits))
let[@inline always] slot h mask = I64.to_int h land mask

(* ------------------------------------------------------------------------------------------------ table de hachage *)
(* Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case de 16 octets ;
   doublement quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide. Une
   case est désignée par son adresse ; la valeur est à 8 octets de la clé. *)
type map = { mutable cells : int; mutable mask : int; mutable count : int; marena : arena }

let map_init m cap =
  m.mask <- cap - 1;
  m.count <- 0;
  m.cells <- arena_alloc m.marena (cap * 16);
  ignore (c_memset m.cells 0xFF (cap * 16))

let pow2_for n =  (* capacité pour n clés : au moins le double, 16 au moins *)
  let cap = ref 16 in
  while !cap < 2 * n do cap := 2 * !cap done;
  !cap
(* Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés ; elle double
   ensuite à la demande. *)
let pow2_start n = pow2_for (n / 8)

(* Rend l'adresse de la case de la clé, ou 0 ; h est le hachage de la clé. *)
let[@inline always] map_find_h m key h =
  let cells = m.cells and mask = m.mask in
  let mutable i = slot h mask in
  let mutable r = -1 in
  while r < 0 do
    let c = cells + 16 * i in
    let k = get64 c in
    if I64.equal k key then r <- c else if I64.equal k (-#1L) then r <- 0 else i <- (i + 1) land mask
  done;
  r
let[@inline always] map_find m key = map_find_h m key (hash64 key)

let map_grow m =
  let old = m.cells and old_mask = m.mask and count = m.count in
  map_init m (2 * (old_mask + 1));
  let cells = m.cells and mask = m.mask in
  for j = 0 to old_mask do
    let k = get64 (old + 16 * j) in
    if not (I64.equal k (-#1L)) then begin
      let mutable i = slot (hash64 k) mask in
      while not (I64.equal (get64 (cells + 16 * i)) (-#1L)) do i <- (i + 1) land mask done;
      set64 (cells + 16 * i) k;
      set64 (cells + 16 * i + 8) (get64 (old + 16 * j + 8))
    end
  done;
  m.count <- count

(* Rend l'adresse de la case de la clé, créée avec la valeur 0 si elle manquait (le compte de la table le dit). *)
let[@inline always] map_upsert m key =
  if (m.count + 1) * 2 > m.mask + 1 then map_grow m;
  let cells = m.cells and mask = m.mask in
  let mutable i = slot (hash64 key) mask in
  let mutable r = 0 in
  while r = 0 do
    let c = cells + 16 * i in
    let k = get64 c in
    if I64.equal k key then r <- c
    else if I64.equal k (-#1L) then begin
      set64 c key;
      set64 (c + 8) #0L;
      m.count <- m.count + 1;
      r <- c
    end
    else i <- (i + 1) land mask
  done;
  r

(* Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
   64 bits. Un refus est sûr ; une acceptation se confirme dans la table. *)
type bloom = { mutable bits : int; mutable bmask : int }
let bloom_init f a nkeys =
  let words = ref 64 in
  while !words * 4 < nkeys do words := 2 * !words done;
  f.bits <- arena_alloc a (!words * 8);
  ignore (c_memset f.bits 0 (!words * 8));
  f.bmask <- !words - 1
let[@inline always] bloom_bits h =
  I64.logor (I64.shift_left #1L (I64.to_int h land 63)) (I64.shift_left #1L (I64.to_int (I64.shift_right_logical h 6) land 63))
let[@inline always] bloom_word f h = f.bits + 8 * (I64.to_int (I64.shift_right_logical h 12) land f.bmask)
let[@inline always] bloom_add f h =
  let a = bloom_word f h in
  set64 a (I64.logor (get64 a) (bloom_bits h))
let[@inline always] bloom_test f h =
  let m = bloom_bits h in
  I64.equal (I64.logand (get64 (bloom_word f h)) m) m

(* Octets égaux. Chaînes courtes : comparées ici par mots de 8 octets, le dernier masqué (8 octets lisibles après la
   fin) ; à partir de 32 octets, par la fonction de la bibliothèque C, qui compare 64 octets à la fois. *)
let[@inline always] same a b n =
  if n >= 32 then Int32.equal (c_memcmp a b n) 0l
  else begin
    let mutable i = 0 in
    while i + 8 <= n && I64.equal (get64 (a + i)) (get64 (b + i)) do i <- i + 8 done;
    if i + 8 <= n then false
    else if i = n then true
    else I64.equal (I64.logand (I64.logxor (get64 (a + i)) (get64 (b + i))) (I64.sub (I64.shift_left #1L (8 * (n - i))) #1L)) #0L
  end

(* Même table pour des clés faites d'un entier et d'une chaîne : la case de 32 octets garde le hachage, l'entier, la
   position et la longueur de la chaîne, et un compte (32 bits chacun). Hachage nul : case vide. *)
type smap = { mutable scells : int; mutable smask : int; mutable sn : int; sarena : arena; mutable sbytes : int }

let smap_init m cap bytes =
  m.smask <- cap - 1;
  m.sn <- 0;
  m.sbytes <- bytes;
  m.scells <- arena_alloc m.sarena (cap * 32);
  ignore (c_memset m.scells 0 (cap * 32))

let smap_grow m =
  let old = m.scells and old_mask = m.smask and n = m.sn in
  smap_init m (2 * (old_mask + 1)) m.sbytes;
  let cells = m.scells and mask = m.smask in
  for j = 0 to old_mask do
    let h = get64 (old + 32 * j) in
    if not (I64.equal h #0L) then begin
      let mutable i = slot h mask in
      while not (I64.equal (get64 (cells + 32 * i)) #0L) do i <- (i + 1) land mask done;
      ignore (c_memcpy (cells + 32 * i) (old + 32 * j) 32)
    end
  done;
  m.sn <- n

let[@inline always] smap_add m hash ikey ref len =
  if (m.sn + 1) * 2 > m.smask + 1 then smap_grow m;
  let cells = m.scells and mask = m.smask and bytes = m.sbytes in
  let mutable i = slot hash mask in
  let mutable fin = false in
  while not fin do
    let c = cells + 32 * i in
    let h = get64 c in
    if I64.equal h hash && I64.equal (get64 (c + 8)) ikey && geti32 (c + 24) = len && same (bytes + geti (c + 16)) (bytes + ref) len
    then begin
      set32 (c + 28) (I32.add (get32 (c + 28)) #1l);
      fin <- true
    end
    else if I64.equal h #0L then begin
      set64 c hash;
      set64 (c + 8) ikey;
      seti (c + 16) ref;
      seti32 (c + 24) len;
      seti32 (c + 28) 1;
      m.sn <- m.sn + 1;
      fin <- true
    end
    else i <- (i + 1) land mask
  done

(* ------------------------------------------------------------------------------------------------ sélection, T1 *)
(* Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises ; sans branchement. *)
let[@inline always] sel_between (v : int32_u array) n lo hi base (pos : int32_u array) =
  let mutable k = 0 in
  for i = 0 to n - 1 do
    let x = geta v i in
    seta pos k (base + i);
    k <- k + (Bool.to_int (x >= lo) land Bool.to_int (x <= hi))
  done;
  k

(* Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi. *)
let[@inline always] keep_between (v : int32_u array) (pos_in : int32_u array) (pay_in : int32_u array) n lo hi
    (pos_out : int32_u array) (pay_out : int32_u array) =
  let mutable k = 0 in
  for i = 0 to n - 1 do
    let x = geta v i in
    aset pos_out k (aget pos_in i);
    aset pay_out k (aget pay_in i);
    k <- k + (Bool.to_int (x >= lo) land Bool.to_int (x <= hi))
  done;
  k

(* Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes (8 mots par groupe : quantité, prix,
   prix remisé, prix taxé, remise, compte) ; filter : seules comptent les lignes dont la date (ship) ne dépasse pas
   cut (vecteur de sélection dans sel). *)
let[@inline always] t1_add (agg : int64_u array) (grp : int32_u array) (qty : int32_u array) (ext : int32_u array)
    (disc : int32_u array) (dp : int64_u array) (ch : int64_u array) i =
  let g = 8 * geta grp i in
  aset agg g (I64.add (aget agg g) (I64.of_int32_u (aget qty i)));
  aset agg (g + 1) (I64.add (aget agg (g + 1)) (I64.of_int32_u (aget ext i)));
  aset agg (g + 2) (I64.add (aget agg (g + 2)) (aget dp i));
  aset agg (g + 3) (I64.add (aget agg (g + 3)) (aget ch i));
  aset agg (g + 4) (I64.add (aget agg (g + 4)) (I64.of_int32_u (aget disc i)));
  aset agg (g + 5) (I64.add (aget agg (g + 5)) #1L)

let t1_aggregate agg grp qty ext disc dp ch filter (ship : int32_u array) cut n (sel : int32_u array) =
  if not filter then for i = 0 to n - 1 do t1_add agg grp qty ext disc dp ch i done
  else begin
    let k = sel_between ship n min_int cut 0 sel in
    for j = 0 to k - 1 do t1_add agg grp qty ext disc dp ch (geta sel j) done
  end

(* ------------------------------------------------------------------------------------------------ partitions *)
(* Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène. Un morceau
   commence par 64 octets : suivant, octets pris (32 bits). *)
type parts = { pcur : int array; plim : int array; phead : int array; ptail : int array; mutable tsize : int; parena : arena }

let parts_init p tsize =
  Array.fill p.pcur 0 npart 0;
  Array.fill p.plim 0 npart 0;
  Array.fill p.phead 0 npart 0;
  Array.fill p.ptail 0 npart 0;
  p.tsize <- tsize

let parts_chunk p k =
  let c = arena_alloc p.parena (64 + chunk) in
  seti c 0;
  seti32 (c + 8) 0;
  let t = Array.unsafe_get p.ptail k in
  if t <> 0 then begin
    seti32 (t + 8) (Array.unsafe_get p.pcur k - (t + 64));
    seti t c
  end
  else Array.unsafe_set p.phead k c;
  Array.unsafe_set p.ptail k c;
  Array.unsafe_set p.pcur k (c + 64);
  Array.unsafe_set p.plim k (c + 64 + chunk / p.tsize * p.tsize);
  c + 64

(* Rend l'adresse du prochain tuple de la partition k. *)
let[@inline always] parts_push p (cur : int array) (lim : int array) tsize k =
  let t = Array.unsafe_get cur k in
  let t = if t = Array.unsafe_get lim k then parts_chunk p k else t in
  Array.unsafe_set cur k (t + tsize);
  t

let parts_close p =
  for k = 0 to npart - 1 do
    let t = Array.unsafe_get p.ptail k in
    if t <> 0 then seti32 (t + 8) (Array.unsafe_get p.pcur k - (t + 64))
  done

let parts_count (ps : parts array) nt k =
  let n = ref 0 in
  for t = 0 to nt - 1 do
    let c = ref (Array.unsafe_get ps.(t).phead k) in
    while !c <> 0 do
      n := !n + geti32 (!c + 8) / ps.(t).tsize;
      c := geti !c
    done
  done;
  !n

(* ------------------------------------------------------------------------------------------------ état des fils *)
type scratch = { a : int32_u array; b : int32_u array; c : int32_u array; d : int32_u array; e : int32_u array;
                 f : int32_u array; g : int32_u array; sel : int32_u array; sel2 : int32_u array; sel3 : int32_u array;
                 pos : int32_u array; x : int64_u array; y : int64_u array; h : int64_u array; len : int32_u array;
                 rows : int32_u array }
let make_scratch n nb =
  let v () = amake n #0l and w () = amake n #0L in
  { a = v (); b = v (); c = v (); d = v (); e = v (); f = v (); g = v (); sel = v (); sel2 = v (); sel3 = v (); pos = v ();
    x = w (); y = w (); h = w (); len = amake nb #0l; rows = amake nb #0l }

let nt = ref 1
let arenas = Array.init maxt (fun _ -> { first = 0; acur = 0 })
let scratch = Array.make maxt (make_scratch 0 0)
let make_parts t =
  { pcur = Array.make npart 0; plim = Array.make npart 0; phead = Array.make npart 0; ptail = Array.make npart 0;
    tsize = 0; parena = arenas.(t) }
let parts = Array.init maxt make_parts
let parts2 = Array.init maxt make_parts
(* Les enregistrements modifiables d'un fil (table, liste, dix premiers) sont créés par sa tâche : alloués d'avance
   côte à côte, ceux de fils voisins partageraient des lignes de cache, et chaque insertion les ferait voyager. *)
let make_map t = { cells = 0; mask = 0; count = 0; marena = arenas.(t) }

(* Liste d'entiers de 64 bits dans une arène. *)
type ilist = { mutable lv : int; mutable ln : int; mutable lcap : int; larena : arena }
let make_list t = { lv = 0; ln = 0; lcap = 0; larena = arenas.(t) }
let list_grow l =
  let cap = if l.lcap <> 0 then 2 * l.lcap else 1024 in
  let v = arena_alloc l.larena (cap * 8) in
  if l.ln <> 0 then ignore (c_memcpy v l.lv (l.ln * 8));
  l.lv <- v;
  l.lcap <- cap
let[@inline always] list_push l x =
  if l.ln = l.lcap then list_grow l;
  seti (l.lv + 8 * l.ln) x;
  l.ln <- l.ln + 1
let[@inline always] list_get l i = geti (l.lv + 8 * i)

(* ------------------------------------------------------------------------------------------------ résultat *)
let res = Buffer.create 65536
let out_bytes p n = for i = 0 to n - 1 do Buffer.add_char res (Char.unsafe_chr (get8 (p + i))) done
let out fmt = Printf.bprintf res fmt
let fnv1a s =
  let mutable h = #0xCBF29CE484222325L in
  for i = 0 to String.length s - 1 do
    h <- I64.mul (I64.logxor h (I64.of_int (Char.code (String.unsafe_get s i)))) #0x100000001B3L
  done;
  h

(* ------------------------------------------------------------------------------------------------ dates *)
let days_from_civil year m d =  (* jours depuis le 1er janvier 1970 *)
  let y = if m <= 2 then year - 1 else year in
  let era = (if y >= 0 then y else y - 399) / 400 in
  let yoe = y - era * 400 in
  let doy = (153 * (m + (if m > 2 then -3 else 9)) + 2) / 5 + d - 1 in
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy in
  era * 146097 + doe - 719468
let year_start = Array.init 200 (fun y -> days_from_civil (1970 + y) 1 1)  (* premier jour de chaque année *)
let[@inline always] year_of days =
  let mutable y = days / 366 in
  while Array.unsafe_get year_start (y + 1) <= days do y <- y + 1 done;
  1970 + y

(* ------------------------------------------------------------------------------------------------ sous-chaînes *)
(* Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
   d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
   l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans
   une ligne, et une ligne compte une fois. *)
let[@inline always] ones () = #0x0101010101010101L
let[@inline always] highs () = #0x8080808080808080L
let[@inline always] zero_bytes x =  (* bit de poids fort de chaque octet nul de x, exactement *)
  let low = I64.lognot (highs ()) in
  I64.logand (I64.lognot (I64.logor (I64.add (I64.logand x low) low) x)) (highs ())

let search_block buf nbytes (len : int32_u array) needle (rows : int32_u array) =
  let m = String.length needle in
  let n0 = Char.code needle.[0] and n1 = Char.code needle.[m - 1] in
  let first = I64.mul (ones ()) (I64.of_int n0) and last = I64.mul (ones ()) (I64.of_int n1) in
  let stop = if nbytes >= m then nbytes - m + 1 else 0 in  (* positions de départ possibles : [0, stop) *)
  let mutable r = 0 in
  let mutable k = 0 in
  let mutable row_end = if nbytes <> 0 then geta len 0 else 0 in
  let mutable i = 0 in
  while i < stop do
    let mutable cand = #0L in
    (* boucle serrée sur les mots sans candidate *)
    while i + 8 <= stop
          && (cand <- zero_bytes (I64.logor (I64.logxor (get64 (buf + i)) first) (I64.logxor (get64 (buf + i + m - 1)) last));
              I64.equal cand #0L)
    do i <- i + 8 done;
    if I64.equal cand #0L then  (* fin du bloc : moins de 8 positions, octet par octet *)
      for j = i to stop - 1 do
        if get8 (buf + j) = n0 && get8 (buf + j + m - 1) = n1 then cand <- I64.logor cand (I64.shift_left #0x80L (8 * (j - i)))
      done;
    let mutable next = i + 8 in
    while not (I64.equal cand #0L) do
      let at = i + (ctz cand) lsr 3 in  (* un bit candidat par octet du mot : rang du bit / 8 *)
      cand <- I64.logand cand (I64.sub cand #1L);
      let mutable eq = true in
      for j = 1 to m - 2 do if get8 (buf + at + j) <> Char.code (String.unsafe_get needle j) then eq <- false done;
      if eq then begin
        while row_end <= at do
          r <- r + 1;
          row_end <- row_end + geta len r
        done;
        if at + m <= row_end then begin  (* la suite de la ligne est sautée *)
          seta rows k r;
          k <- k + 1;
          next <- row_end;
          cand <- #0L
        end
      end
    done;
    i <- next
  done;
  k

(* Longueurs d'un bloc de chaînes (dans len) ; rend le nombre de ses octets. *)
let block_lengths c b (len : int32_u array) =
  let n = e_count c b in
  unpack c b 0 n len;
  let mutable total = 0 in
  for i = 0 to n - 1 do total <- total + geta len i done;
  total

(* ------------------------------------------------------------------------------------------------ dix premiers *)
type top = { tcount : int array; tlen : int array; tikey : int64_u array; tref : int array; mutable tn : int }
let make_top () = { tcount = Array.make 10 0; tlen = Array.make 10 0; tikey = amake 10 #0L; tref = Array.make 10 0; tn = 0 }

(* Ordre : compte décroissant, entier croissant, chaîne croissante. Le groupe (count, ikey, len, ref) vient-il avant
   l'entrée i ? *)
let top_before bytes t count ikey len ref i =
  if count <> t.tcount.(i) then count > t.tcount.(i)
  else if not (I64.equal ikey (aget t.tikey i)) then I64.compare ikey (aget t.tikey i) < 0
  else begin
    let n = if len < t.tlen.(i) then len else t.tlen.(i) in
    let mutable j = 0 in
    let mutable c = 0 in
    while c = 0 && j < n do
      c <- get8 (bytes + ref + j) - get8 (bytes + t.tref.(i) + j);
      j <- j + 1
    done;
    if c <> 0 then c < 0 else len < t.tlen.(i)
  end

let top_add bytes t count ikey len ref =
  if not (t.tn = 10 && not (top_before bytes t count ikey len ref 9)) then begin
    let mutable i = 9 in
    if t.tn < 10 then begin i <- t.tn; t.tn <- t.tn + 1 end;
    while i > 0 && top_before bytes t count ikey len ref (i - 1) do
      t.tcount.(i) <- t.tcount.(i - 1);
      t.tlen.(i) <- t.tlen.(i - 1);
      aset t.tikey i (aget t.tikey (i - 1));
      t.tref.(i) <- t.tref.(i - 1);
      i <- i - 1
    done;
    t.tcount.(i) <- count;
    t.tlen.(i) <- len;
    aset t.tikey i ikey;
    t.tref.(i) <- ref
  end

let[@inline always] vec_n count st = if count - st < vec then count - st else vec

(* ================================================================================================ T1 (TPC-H Q1) *)
type t1_state = { mutable q1_ship : col; mutable q1_rf : col; mutable q1_ls : col; mutable q1_qty : col;
                  mutable q1_ext : col; mutable q1_disc : col; mutable q1_tax : col; mutable q1_cut : int;
                  q1_agg : int64_u array }
let t1 = { q1_ship = no_col; q1_rf = no_col; q1_ls = no_col; q1_qty = no_col; q1_ext = no_col; q1_disc = no_col;
           q1_tax = no_col; q1_cut = 0; q1_agg = amake (48 * maxt) #0L }

let t1_task tid =
  let s = scratch.(tid) in
  let ship = t1.q1_ship and rf = t1.q1_rf and ls = t1.q1_ls and qty = t1.q1_qty and ext = t1.q1_ext and disc = t1.q1_disc
  and tax = t1.q1_tax and cut = t1.q1_cut in
  let agg = amake 48 #0L in
  let va = s.a and vb = s.b and vd = s.d and ve = s.e and vf = s.f and vg = s.g and vx = s.x and vy = s.y in
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else if e_min ship b <= cut then begin  (* sinon : bloc exclu par sa carte de zones *)
      let all = e_max ship b <= cut in      (* bloc retenu en entier : le filtre n'est pas évalué *)
      let count = e_count ship b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack rf b st n va;
        unpack ls b st n vb;
        unpack qty b st n s.c;
        unpack ext b st n vd;
        unpack disc b st n ve;
        unpack tax b st n vf;
        for i = 0 to n - 1 do aset vx i (I64.mul (I64.of_int32_u (aget vd i)) (I64.of_int (100 - geta ve i))) done;
        for i = 0 to n - 1 do aset vy i (I64.mul (aget vx i) (I64.of_int (100 + geta vf i))) done;
        for i = 0 to n - 1 do seta vg i ((geta va i * 2) + geta vb i) done;
        if not all then unpack ship b st n s.pos;
        t1_aggregate agg vg s.c vd ve vx vy (not all) s.pos cut n s.sel;
        st <- st + vec
      done
    end
  done;
  for i = 0 to 47 do aset t1.q1_agg ((48 * tid) + i) (aget agg i) done

let t1_open () =
  t1.q1_ship <- col_open "lineitem" "l_shipdate";
  t1.q1_rf <- col_open "lineitem" "l_returnflag";
  t1.q1_ls <- col_open "lineitem" "l_linestatus";
  t1.q1_qty <- col_open "lineitem" "l_quantity";
  t1.q1_ext <- col_open "lineitem" "l_extendedprice";
  t1.q1_disc <- col_open "lineitem" "l_discount";
  t1.q1_tax <- col_open "lineitem" "l_tax";
  t1.q1_cut <- days_from_civil 1998 9 2

let t1_run () =
  counter_set t1.q1_ship.nblocks;
  run t1_task;
  for g = 0 to 5 do
    let sum j =
      let mutable v = #0L in
      for t = 0 to !nt - 1 do v <- I64.add v (aget t1.q1_agg ((48 * t) + (8 * g) + j)) done;
      I64.to_int64 v
    in
    if sum 5 <> 0L then begin
      out_bytes (dict_pos t1.q1_rf (g / 2)) (dict_len t1.q1_rf (g / 2));
      out "|";
      out_bytes (dict_pos t1.q1_ls (g mod 2)) (dict_len t1.q1_ls (g mod 2));
      out "|%Ld|%Ld|%Ld|%Ld|%Ld|%Ld\n" (sum 0) (sum 1) (sum 2) (sum 3) (sum 4) (sum 5)
    end
  done

(* ================================================================================================ T6 (TPC-H Q6) *)
type t6_state = { mutable q6_ship : col; mutable q6_disc : col; mutable q6_qty : col; mutable q6_ext : col;
                  mutable q6_lo : int; mutable q6_hi : int; q6_sum : int64_u array }
let t6 = { q6_ship = no_col; q6_disc = no_col; q6_qty = no_col; q6_ext = no_col; q6_lo = 0; q6_hi = 0;
           q6_sum = amake (8 * maxt) #0L }

let t6_task tid =
  let s = scratch.(tid) in
  let ship = t6.q6_ship and disc = t6.q6_disc and qty = t6.q6_qty and ext = t6.q6_ext and lo = t6.q6_lo and hi = t6.q6_hi in
  let ve = s.e and vf = s.f in
  let mutable sum = #0L in
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else if e_max ship b >= lo && e_min ship b < hi then begin
      let count = e_count ship b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack ship b st n s.a;
        let k = sel_between s.a n lo (hi - 1) st s.pos in
        if k > 0 then begin
          unpack_sel disc b s.pos 0 k s.b;
          let k2 = keep_between s.b s.pos s.b k 5 7 s.sel s.c in
          if k2 > 0 then begin
            unpack_sel qty b s.sel 0 k2 s.d;
            let k3 = keep_between s.d s.sel s.c k2 min_int 2399 s.sel2 ve in
            if k3 > 0 then begin
              unpack_sel ext b s.sel2 0 k3 vf;
              for i = 0 to k3 - 1 do
                sum <- I64.add sum (I64.mul (I64.of_int32_u (aget vf i)) (I64.of_int32_u (aget ve i)))
              done
            end
          end
        end;
        st <- st + vec
      done
    end
  done;
  aset t6.q6_sum (8 * tid) sum

let t6_open () =
  t6.q6_ship <- col_open "lineitem" "l_shipdate";
  t6.q6_disc <- col_open "lineitem" "l_discount";
  t6.q6_qty <- col_open "lineitem" "l_quantity";
  t6.q6_ext <- col_open "lineitem" "l_extendedprice";
  t6.q6_lo <- days_from_civil 1994 1 1;
  t6.q6_hi <- days_from_civil 1995 1 1

let t6_run () =
  counter_set t6.q6_ship.nblocks;
  run t6_task;
  let mutable sum = #0L in
  for t = 0 to !nt - 1 do sum <- I64.add sum (aget t6.q6_sum (8 * t)) done;
  out "%Ld\n" (I64.to_int64 sum)

(* ================================================================================================ T9 (TPC-H Q9) *)
(* 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
   2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
   4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
   5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
      commandes ; agrégat par nation et année.
   Tuple de lineitem, 16 octets : commande, nation (32 bits chacune), montant. Tuple de orders, 8 octets : commande,
   date. *)
type t9_state = { mutable p_partkey : col; mutable p_name : col; mutable ps_partkey : col; mutable ps_suppkey : col;
                  mutable ps_cost : col; mutable s_suppkey : col; mutable s_nationkey : col; mutable n_nationkey : col;
                  mutable n_name : col; mutable l_partkey : col; mutable l_suppkey : col; mutable l_orderkey : col;
                  mutable l_qty : col; mutable l_ext : col; mutable l_disc : col; mutable o_orderkey : col;
                  mutable o_orderdate : col;
                  l1 : ilist array; l2 : ilist array;  (* listes des fils *)
                  part : map; ps : map; supp : map; agg : map array; fpart : bloom }
let t9 = { p_partkey = no_col; p_name = no_col; ps_partkey = no_col; ps_suppkey = no_col; ps_cost = no_col;
           s_suppkey = no_col; s_nationkey = no_col; n_nationkey = no_col; n_name = no_col; l_partkey = no_col;
           l_suppkey = no_col; l_orderkey = no_col; l_qty = no_col; l_ext = no_col; l_disc = no_col; o_orderkey = no_col;
           o_orderdate = no_col; l1 = Array.init maxt make_list; l2 = Array.init maxt make_list; part = make_map 0;
           ps = make_map 0; supp = make_map 0; agg = Array.init maxt make_map;
           fpart = { bits = 0; bmask = 0 } }

let t9_part_task tid =
  let s = scratch.(tid) in
  let name = t9.p_name and partkey = t9.p_partkey in
  let l1 = make_list tid in
  t9.l1.(tid) <- l1;
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let nbytes = block_lengths name b s.len in
      let k = search_block (name.aux + e_aux_off name b) nbytes s.len "green" s.rows in
      let mutable i = 0 in
      while i < k do
        let n = vec_n k i in
        unpack_sel partkey b s.rows i n s.a;
        for j = 0 to n - 1 do list_push l1 (geta s.a j) done;
        i <- i + vec
      done
    end
  done

(* Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans un ensemble (table et filtre). *)
let[@inline always] semi set filter (key : int32_u array) n st (pos : int32_u array) (keys : int32_u array) =
  let mutable k = 0 in
  for i = 0 to n - 1 do
    let x = aget key i in
    let kx = I64.of_int32_u x in
    let h = hash64 kx in
    if bloom_test filter h && map_find_h set kx h <> 0 then begin
      seta pos k (st + i);
      aset keys k x;
      k <- k + 1
    end
  done;
  k

let t9_ps_task tid =
  let s = scratch.(tid) in
  let ps_partkey = t9.ps_partkey and ps_suppkey = t9.ps_suppkey and ps_cost = t9.ps_cost in
  let l1 = make_list tid and l2 = make_list tid in
  t9.l1.(tid) <- l1;
  t9.l2.(tid) <- l2;
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let count = e_count ps_partkey b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack ps_partkey b st n s.a;
        let k = semi t9.part t9.fpart s.a n st s.pos s.b in
        if k > 0 then begin
          unpack_sel ps_suppkey b s.pos 0 k s.c;
          unpack_sel ps_cost b s.pos 0 k s.d;
          for i = 0 to k - 1 do
            list_push l1 ((geta s.b i lsl 32) lor geta s.c i);
            list_push l2 (geta s.d i)
          done
        end;
        st <- st + vec
      done
    end
  done

let t9_line_task tid =
  let s = scratch.(tid) in
  let l_partkey = t9.l_partkey and l_suppkey = t9.l_suppkey and l_orderkey = t9.l_orderkey and l_qty = t9.l_qty
  and l_ext = t9.l_ext and l_disc = t9.l_disc in
  let p = parts.(tid) in
  parts_init p 16;
  let cur = p.pcur and lim = p.plim in
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let count = e_count l_partkey b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack l_partkey b st n s.a;
        let k = semi t9.part t9.fpart s.a n st s.pos s.b in
        if k > 0 then begin
          unpack_sel l_suppkey b s.pos 0 k s.c;
          unpack_sel l_orderkey b s.pos 0 k s.d;
          unpack_sel l_qty b s.pos 0 k s.e;
          unpack_sel l_ext b s.pos 0 k s.f;
          unpack_sel l_disc b s.pos 0 k s.g;
          for i = 0 to k - 1 do
            let supp = geta s.c i and okey = aget s.d i in
            let cost = geti (map_find t9.ps (I64.of_int ((geta s.b i lsl 32) lor supp)) + 8) in
            let nation = get64 (map_find t9.supp (I64.of_int supp) + 8) in
            let t = parts_push p cur lim 16 (part_of (hash64 (I64.of_int32_u okey))) in
            set32 t okey;
            set32 (t + 4) (I64.to_int32_u nation);
            seti (t + 8) ((geta s.f i * (100 - geta s.g i)) - (cost * geta s.e i))
          done
        end;
        st <- st + vec
      done
    end
  done;
  parts_close p

let t9_orders_task tid =
  let s = scratch.(tid) in
  let o_orderkey = t9.o_orderkey and o_orderdate = t9.o_orderdate in
  let p = parts2.(tid) in
  parts_init p 8;
  let cur = p.pcur and lim = p.plim in
  let va = s.a and vb = s.b and vh = s.h in
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let count = e_count o_orderkey b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack o_orderkey b st n va;
        unpack o_orderdate b st n vb;
        for i = 0 to n - 1 do aset vh i (hash64 (I64.of_int32_u (aget va i))) done;
        for i = 0 to n - 1 do
          let t = parts_push p cur lim 8 (part_of (aget vh i)) in
          set32 t (aget va i);
          set32 (t + 4) (aget vb i)
        done;
        st <- st + vec
      done
    end
  done;
  parts_close p

let t9_join_task tid =
  let a = arenas.(tid) and nt = !nt in
  let agg = make_map tid and m = make_map tid in
  t9.agg.(tid) <- agg;
  map_init agg 1024;
  let mutable fin = false in
  while not fin do
    let k = take () in
    if k < 0 then fin <- true
    else begin
      let n = parts_count parts nt k in
      if n > 0 then begin
        let tu = arena_alloc a (n * 16) and next = arena_alloc a (n * 4) in
        (* commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande *)
        map_init m (pow2_for n);
        let mutable i = 0 in
        for t = 0 to nt - 1 do
          let mutable c = Array.unsafe_get parts.(t).phead k in
          while c <> 0 do
            let mutable p = c + 64 in
            let e = c + 64 + geti32 (c + 8) in
            while p < e do
              let before = m.count in
              let cell = map_upsert m (I64.of_int32_u (get32 p)) in
              set64 (tu + 16 * i) (get64 p);
              set64 (tu + 16 * i + 8) (get64 (p + 8));
              seti32 (next + 4 * i) (if m.count <> before then -1 else geti (cell + 8));
              seti (cell + 8) i;
              i <- i + 1;
              p <- p + 16
            done;
            c <- geti c
          done
        done;
        for t = 0 to nt - 1 do
          let mutable c = Array.unsafe_get parts2.(t).phead k in
          while c <> 0 do
            let mutable p = c + 64 in
            let e = c + 64 + geti32 (c + 8) in
            while p < e do
              let cell = map_find m (I64.of_int32_u (get32 p)) in
              if cell <> 0 then begin
                let year = year_of (geti32 (p + 4)) in
                let mutable j = geti (cell + 8) in
                while j >= 0 do
                  let sum = map_upsert agg (I64.of_int ((geti32 (tu + 16 * j + 4) lsl 16) lor year)) + 8 in
                  set64 sum (I64.add (get64 sum) (get64 (tu + 16 * j + 8)));
                  j <- geti32 (next + 4 * j)
                done
              end;
              p <- p + 8
            done;
            c <- geti c
          done
        done
      end
    end
  done

let t9_open () =
  t9.p_partkey <- col_open "part" "p_partkey";
  t9.p_name <- col_open "part" "p_name";
  t9.ps_partkey <- col_open "partsupp" "ps_partkey";
  t9.ps_suppkey <- col_open "partsupp" "ps_suppkey";
  t9.ps_cost <- col_open "partsupp" "ps_supplycost";
  t9.s_suppkey <- col_open "supplier" "s_suppkey";
  t9.s_nationkey <- col_open "supplier" "s_nationkey";
  t9.n_nationkey <- col_open "nation" "n_nationkey";
  t9.n_name <- col_open "nation" "n_name";
  t9.l_partkey <- col_open "lineitem" "l_partkey";
  t9.l_suppkey <- col_open "lineitem" "l_suppkey";
  t9.l_orderkey <- col_open "lineitem" "l_orderkey";
  t9.l_qty <- col_open "lineitem" "l_quantity";
  t9.l_ext <- col_open "lineitem" "l_extendedprice";
  t9.l_disc <- col_open "lineitem" "l_discount";
  t9.o_orderkey <- col_open "orders" "o_orderkey";
  t9.o_orderdate <- col_open "orders" "o_orderdate"

let bytes_at p n = String.init n (fun i -> Char.unsafe_chr (get8 (p + i)))

let t9_run () =
  let s = scratch.(0) and nt = !nt in
  counter_set t9.p_name.nblocks;
  run t9_part_task;
  let n = ref 0 in
  for t = 0 to nt - 1 do n := !n + t9.l1.(t).ln done;
  map_init t9.part (pow2_for !n);
  bloom_init t9.fpart arenas.(0) !n;
  for t = 0 to nt - 1 do
    let l = t9.l1.(t) in
    for i = 0 to l.ln - 1 do
      let key = I64.of_int (list_get l i) in
      ignore (map_upsert t9.part key);
      bloom_add t9.fpart (hash64 key)
    done
  done;
  counter_set t9.ps_partkey.nblocks;
  run t9_ps_task;
  n := 0;
  for t = 0 to nt - 1 do n := !n + t9.l1.(t).ln done;
  map_init t9.ps (pow2_for !n);
  for t = 0 to nt - 1 do
    let l1 = t9.l1.(t) and l2 = t9.l2.(t) in
    for i = 0 to l1.ln - 1 do seti (map_upsert t9.ps (I64.of_int (list_get l1 i)) + 8) (list_get l2 i) done
  done;
  map_init t9.supp (pow2_for t9.s_suppkey.nrows);
  for b = 0 to t9.s_suppkey.nblocks - 1 do
    let count = e_count t9.s_suppkey b in
    let st = ref 0 in
    while !st < count do
      let m = vec_n count !st in
      unpack t9.s_suppkey b !st m s.a;
      unpack t9.s_nationkey b !st m s.b;
      for i = 0 to m - 1 do seti (map_upsert t9.supp (I64.of_int (geta s.a i)) + 8) (geta s.b i) done;
      st := !st + vec
    done
  done;
  counter_set t9.l_partkey.nblocks;
  run t9_line_task;
  counter_set t9.o_orderkey.nblocks;
  run t9_orders_task;
  counter_set npart;
  run t9_join_task;
  (* fusion ; nation -> nom ; tri par nom puis année décroissante *)
  let total = make_map 0 in
  map_init total 1024;
  for t = 0 to nt - 1 do
    let m = t9.agg.(t) in
    for j = 0 to m.mask do
      let c = m.cells + 16 * j in
      if not (I64.equal (get64 c) (-#1L)) then begin
        let sum = map_upsert total (get64 c) + 8 in
        set64 sum (I64.add (get64 sum) (get64 (c + 8)))
      end
    done
  done;
  let nat = make_map 0 in
  map_init nat 64;
  unpack t9.n_nationkey 0 0 t9.n_nationkey.nrows s.a;
  unpack t9.n_name 0 0 t9.n_name.nrows s.b;
  for i = 0 to t9.n_nationkey.nrows - 1 do seti (map_upsert nat (I64.of_int (geta s.a i)) + 8) (geta s.b i) done;
  let rows = ref [] in
  for j = 0 to total.mask do
    let c = total.cells + 16 * j in
    if not (I64.equal (get64 c) (-#1L)) then begin
      let key = geti c in
      let code = geti (map_find nat (I64.of_int (key asr 16)) + 8) in
      rows := (bytes_at (dict_pos t9.n_name code) (dict_len t9.n_name code), key land 0xFFFF, geti (c + 8)) :: !rows
    end
  done;
  let rows = List.sort (fun (n1, y1, _) (n2, y2, _) -> if n1 <> n2 then compare n1 n2 else compare y2 y1) !rows in
  List.iter (fun (name, year, sum) -> out "%s|%d|%d\n" name year sum) rows

(* ================================================================================================ T18 (TPC-H Q18) *)
(* Tuple de lineitem, 8 octets : commande, quantité (32 bits chacune). *)
type t18_row = { okey : int; cust : int; date : int; price : int; mutable sum : int; mutable name : int; mutable nlen : int }
type t18_state = { mutable l_orderkey8 : col; mutable l_qty8 : col; mutable o_orderkey8 : col; mutable o_custkey : col;
                   mutable o_orderdate8 : col; mutable o_totalprice : col; mutable c_custkey : col; mutable c_name : col;
                   k1 : ilist array; k2 : ilist array; k3 : ilist array; k4 : ilist array;
                   big : map; custs : map; sums : map array; fbig : bloom; fcust : bloom }
let t18 = { l_orderkey8 = no_col; l_qty8 = no_col; o_orderkey8 = no_col; o_custkey = no_col; o_orderdate8 = no_col;
            o_totalprice = no_col; c_custkey = no_col; c_name = no_col; k1 = Array.init maxt make_list;
            k2 = Array.init maxt make_list; k3 = Array.init maxt make_list; k4 = Array.init maxt make_list;
            big = make_map 0; custs = make_map 0; sums = Array.init maxt make_map;
            fbig = { bits = 0; bmask = 0 }; fcust = { bits = 0; bmask = 0 } }

let t18_scatter_task tid =  (* lineitem réparti par commande *)
  let s = scratch.(tid) in
  let l_orderkey = t18.l_orderkey8 and l_qty = t18.l_qty8 in
  let p = parts.(tid) in
  parts_init p 8;
  let cur = p.pcur and lim = p.plim in
  let va = s.a and vb = s.b and vh = s.h in
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let count = e_count l_orderkey b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack l_orderkey b st n va;
        unpack l_qty b st n vb;
        for i = 0 to n - 1 do aset vh i (hash64 (I64.of_int32_u (aget va i))) done;
        for i = 0 to n - 1 do
          let t = parts_push p cur lim 8 (part_of (aget vh i)) in
          set32 t (aget va i);
          set32 (t + 4) (aget vb i)
        done;
        st <- st + vec
      done
    end
  done;
  parts_close p

let t18_agg_task tid =  (* une partition : somme par commande ; garde celles de plus de 300 unités *)
  let nt = !nt in
  let l1 = make_list tid and m = make_map tid in
  t18.k1.(tid) <- l1;
  let mutable fin = false in
  while not fin do
    let k = take () in
    if k < 0 then fin <- true
    else begin
      map_init m (pow2_start (parts_count parts nt k));
      for t = 0 to nt - 1 do
        let mutable c = Array.unsafe_get parts.(t).phead k in
        while c <> 0 do
          let mutable p = c + 64 in
          let e = c + 64 + geti32 (c + 8) in
          while p < e do
            let sum = map_upsert m (I64.of_int32_u (get32 p)) + 8 in
            set64 sum (I64.add (get64 sum) (I64.of_int32_u (get32 (p + 4))));
            p <- p + 8
          done;
          c <- geti c
        done
      done;
      for j = 0 to m.mask do
        let c = m.cells + 16 * j in
        if geti c <> -1 && geti (c + 8) > 30000 then list_push l1 (geti c)
      done
    end
  done

let t18_orders_task tid =  (* commandes retenues : client, date, prix *)
  let s = scratch.(tid) in
  let o_orderkey = t18.o_orderkey8 and o_custkey = t18.o_custkey and o_orderdate = t18.o_orderdate8
  and o_totalprice = t18.o_totalprice in
  let l1 = make_list tid and l2 = make_list tid and l3 = make_list tid and l4 = make_list tid in
  t18.k1.(tid) <- l1;
  t18.k2.(tid) <- l2;
  t18.k3.(tid) <- l3;
  t18.k4.(tid) <- l4;
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let count = e_count o_orderkey b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack o_orderkey b st n s.a;
        let k = semi t18.big t18.fbig s.a n st s.pos s.b in
        if k > 0 then begin
          unpack_sel o_custkey b s.pos 0 k s.c;
          unpack_sel o_orderdate b s.pos 0 k s.d;
          unpack_sel o_totalprice b s.pos 0 k s.e;
          for i = 0 to k - 1 do
            list_push l1 (geta s.b i);
            list_push l2 (geta s.c i);
            list_push l3 (geta s.d i);
            list_push l4 (geta s.e i)
          done
        end;
        st <- st + vec
      done
    end
  done

let t18_cust_task tid =  (* clients de ces commandes : position et longueur de leur nom *)
  let s = scratch.(tid) in
  let c_custkey = t18.c_custkey and c_name = t18.c_name in
  let l1 = make_list tid and l2 = make_list tid and l3 = make_list tid in
  t18.k1.(tid) <- l1;
  t18.k2.(tid) <- l2;
  t18.k3.(tid) <- l3;
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let count = e_count c_custkey b in
      let mutable pos = e_aux_off c_name b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack c_custkey b st n s.a;
        unpack c_name b st n s.b;
        for i = 0 to n - 1 do
          let key = geta s.a i and len = geta s.b i in
          let kx = I64.of_int key in
          let h = hash64 kx in
          if bloom_test t18.fcust h && map_find_h t18.custs kx h <> 0 then begin
            list_push l1 key;
            list_push l2 pos;
            list_push l3 len
          end;
          pos <- pos + len
        done;
        st <- st + vec
      done
    end
  done

let t18_sum_task tid =  (* lineitem des commandes retenues : somme des quantités *)
  let s = scratch.(tid) in
  let l_orderkey = t18.l_orderkey8 and l_qty = t18.l_qty8 in
  let m = make_map tid in
  t18.sums.(tid) <- m;
  map_init m 1024;
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let count = e_count l_orderkey b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack l_orderkey b st n s.a;
        let k = semi t18.big t18.fbig s.a n st s.pos s.b in
        if k > 0 then begin
          unpack_sel l_qty b s.pos 0 k s.c;
          for i = 0 to k - 1 do
            let sum = map_upsert m (I64.of_int32_u (aget s.b i)) + 8 in
            set64 sum (I64.add (get64 sum) (I64.of_int32_u (aget s.c i)))
          done
        end;
        st <- st + vec
      done
    end
  done

let t18_open () =
  t18.l_orderkey8 <- col_open "lineitem" "l_orderkey";
  t18.l_qty8 <- col_open "lineitem" "l_quantity";
  t18.o_orderkey8 <- col_open "orders" "o_orderkey";
  t18.o_custkey <- col_open "orders" "o_custkey";
  t18.o_orderdate8 <- col_open "orders" "o_orderdate";
  t18.o_totalprice <- col_open "orders" "o_totalprice";
  t18.c_custkey <- col_open "customer" "c_custkey";
  t18.c_name <- col_open "customer" "c_name"

let t18_run () =
  let nt = !nt and a0 = arenas.(0) in
  (* 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités *)
  counter_set t18.l_orderkey8.nblocks;
  run t18_scatter_task;
  counter_set npart;
  run t18_agg_task;
  let n = ref 0 in
  for t = 0 to nt - 1 do n := !n + t18.k1.(t).ln done;
  map_init t18.big (pow2_for !n);
  bloom_init t18.fbig a0 !n;
  for t = 0 to nt - 1 do
    let l = t18.k1.(t) in
    for i = 0 to l.ln - 1 do
      let key = I64.of_int (list_get l i) in
      ignore (map_upsert t18.big key);
      bloom_add t18.fbig (hash64 key)
    done
  done;
  (* 4. leurs lignes dans orders *)
  counter_set t18.o_orderkey8.nblocks;
  run t18_orders_task;
  let rows = ref [] in
  map_init t18.custs (pow2_for !n);
  bloom_init t18.fcust a0 !n;
  for t = 0 to nt - 1 do
    let l1 = t18.k1.(t) and l2 = t18.k2.(t) and l3 = t18.k3.(t) and l4 = t18.k4.(t) in
    for i = 0 to l1.ln - 1 do
      rows := { okey = list_get l1 i; cust = list_get l2 i; date = list_get l3 i; price = list_get l4 i; sum = 0;
                name = 0; nlen = 0 } :: !rows;
      let key = I64.of_int (list_get l2 i) in
      ignore (map_upsert t18.custs key);
      bloom_add t18.fcust (hash64 key)
    done
  done;
  (* 5. leurs clients ; 6. leurs lignes dans lineitem *)
  counter_set t18.c_custkey.nblocks;
  run t18_cust_task;
  let name = make_map 0 in  (* client -> position de son nom ; sa longueur est dans une seconde table *)
  let nlen = make_map 0 in
  map_init name (pow2_for !n);
  map_init nlen (pow2_for !n);
  for t = 0 to nt - 1 do
    let l1 = t18.k1.(t) and l2 = t18.k2.(t) and l3 = t18.k3.(t) in
    for i = 0 to l1.ln - 1 do
      let key = I64.of_int (list_get l1 i) in
      seti (map_upsert name key + 8) (list_get l2 i);
      seti (map_upsert nlen key + 8) (list_get l3 i)
    done
  done;
  counter_set t18.l_orderkey8.nblocks;
  run t18_sum_task;
  let rows = Array.of_list !rows in
  Array.iter
    (fun r ->
      for t = 0 to nt - 1 do
        let c = map_find t18.sums.(t) (I64.of_int r.okey) in
        if c <> 0 then r.sum <- r.sum + geti (c + 8)
      done;
      r.name <- t18.c_name.aux + geti (map_find name (I64.of_int r.cust) + 8);
      r.nlen <- geti (map_find nlen (I64.of_int r.cust) + 8))
    rows;
  (* prix décroissant, date, commande *)
  Array.sort
    (fun x y -> if x.price <> y.price then compare y.price x.price else if x.date <> y.date then compare x.date y.date
      else compare x.okey y.okey)
    rows;
  for i = 0 to min (Array.length rows) 100 - 1 do
    let r = rows.(i) in
    out_bytes r.name r.nlen;
    out "|%d|%d|%d|%d|%d\n" r.cust r.okey r.date r.price r.sum
  done

(* ================================================================================================ TS (tri de orders) *)
(* Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets hors tas : clé de tri (écart au prix maximal sur
   les bits hauts, date sur les 16 bits bas), puis clé de commande. Le tri compare les deux champs en int64_u ; hors du
   tri, champs et sommes tiennent sur 62 bits et sont lus comme des int. *)
let ts_ranks = 10_000  (* rangs par ligne du résultat *)
type ts_state = { mutable ts_price : col; mutable ts_date : col; mutable ts_okey : col; mutable ts_pmax : int;
                  mutable ts_total : int; mutable ts_nb : int;
                  mutable ts_shift : int;  (* partition : écart au prix maximal lsr ts_shift *)
                  ts_base : int array;     (* rang de départ de chaque partition *)
                  (* par fil, l'adresse d'un tableau par bloc de rangs : somme, dernière ligne *)
                  ts_sum : int array; ts_lkey : int array; ts_lokey : int array }
let ts = { ts_price = no_col; ts_date = no_col; ts_okey = no_col; ts_pmax = 0; ts_total = 0; ts_nb = 0; ts_shift = 0;
           ts_base = Array.make npart 0; ts_sum = Array.make maxt 0; ts_lkey = Array.make maxt 0;
           ts_lokey = Array.make maxt 0 }

let ts_scatter_task tid =  (* tuples répartis par plages de prix *)
  let s = scratch.(tid) in
  let price = ts.ts_price and date = ts.ts_date and okey = ts.ts_okey in
  let pmax = ts.ts_pmax and shift = ts.ts_shift in
  let p = parts.(tid) in
  parts_init p 16;
  let cur = p.pcur and lim = p.plim in
  let va = s.a and vb = s.b and vc = s.c in
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let count = e_count price b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack price b st n va;
        unpack date b st n vb;
        unpack okey b st n vc;
        for i = 0 to n - 1 do
          let gap = pmax - geta va i in
          let t = parts_push p cur lim 16 (gap lsr shift) in
          seti t ((gap lsl 16) lor geta vb i);
          seti (t + 8) (geta vc i)
        done;
        st <- st + vec
      done
    end
  done;
  parts_close p

let[@inline always] ts_less ka oa kb ob = I64.compare ka kb < 0 || (I64.equal ka kb && I64.compare oa ob < 0)
let[@inline always] ts_before a b = ts_less (get64 a) (get64 (a + 8)) (get64 b) (get64 (b + 8))
let[@inline always] ts_swap a b =
  let k = get64 a and o = get64 (a + 8) in
  set64 a (get64 b);
  set64 (a + 8) (get64 (b + 8));
  set64 b k;
  set64 (b + 8) o

(* Tri d'une partition (SPEC 4.8) : n tuples à l'adresse a. La plus petite part est triée par un appel, la plus grande
   par l'appel terminal, qui est un saut. *)
let rec ts_sort a n =
  if n > 24 then begin
    let m = a + 16 * (n / 2) and l = a + 16 * (n - 1) in
    if ts_before m a then ts_swap a m;
    if ts_before l a then ts_swap a l;
    if ts_before l m then ts_swap m l;
    let pk = get64 m and po = get64 (m + 8) in
    let mutable i = a in
    let mutable j = l in
    let mutable fin = false in
    while not fin do
      i <- i + 16;
      while ts_less (get64 i) (get64 (i + 8)) pk po do i <- i + 16 done;
      j <- j - 16;
      while ts_less pk po (get64 j) (get64 (j + 8)) do j <- j - 16 done;
      if i >= j then fin <- true else ts_swap i j
    done;
    let left = (j - a) / 16 + 1 in  (* les left premiers tuples sont avant le pivot ou égaux, les autres après ou égaux *)
    if left < n - left then begin ts_sort a left; ts_sort (a + 16 * left) (n - left) end
    else begin ts_sort (a + 16 * left) (n - left); ts_sort a left end
  end
  else begin
    let last = a + 16 * n in
    let mutable p = a + 16 in
    while p < last do
      let xk = get64 p and xo = get64 (p + 8) in
      let mutable q = p in
      while q > a && ts_less xk xo (get64 (q - 16)) (get64 (q - 8)) do
        set64 q (get64 (q - 16));
        set64 (q + 8) (get64 (q - 8));
        q <- q - 16
      done;
      set64 q xk;
      set64 (q + 8) xo;
      p <- p + 16
    done
  end

let ts_sort_task tid =  (* une partition : recopiée, triée, puis parcourue avec le rang de chaque ligne *)
  let nt = !nt in
  let a = arenas.(tid) in
  let nb = ts.ts_nb and total = ts.ts_total in
  let sum = arena_alloc a (8 * nb) in
  let lkey = arena_alloc a (8 * nb) in
  let lokey = arena_alloc a (8 * nb) in
  ts.ts_sum.(tid) <- sum;
  ts.ts_lkey.(tid) <- lkey;
  ts.ts_lokey.(tid) <- lokey;
  for b = 0 to nb - 1 do
    seti (sum + 8 * b) 0;
    seti (lokey + 8 * b) (-1)
  done;
  let mutable fin = false in
  while not fin do
    let k = take () in
    if k < 0 then fin <- true
    else begin
      let n = parts_count parts nt k in
      if n > 0 then begin
        let tu = arena_alloc a (16 * n) in
        let mutable w = tu in
        for t = 0 to nt - 1 do
          let mutable c = Array.unsafe_get parts.(t).phead k in
          while c <> 0 do
            let used = geti32 (c + 8) in
            ignore (c_memcpy w (c + 64) used);
            w <- w + used;
            c <- geti c
          done
        done;
        ts_sort tu n;
        let mutable r = Array.unsafe_get ts.ts_base k in  (* rang de la ligne qui précède la partition *)
        let mutable p = tu in
        while p < w do
          r <- r + 1;
          let b = (r - 1) / ts_ranks in
          let okey = geti (p + 8) in
          seti (sum + 8 * b) (geti (sum + 8 * b) + r * (okey mod 1000));
          if r mod ts_ranks = 0 || r = total then begin
            set64 (lkey + 8 * b) (get64 p);
            seti (lokey + 8 * b) okey
          end;
          p <- p + 16
        done
      end
    end
  done

let ts_open () =
  ts.ts_price <- col_open "orders" "o_totalprice";
  ts.ts_date <- col_open "orders" "o_orderdate";
  ts.ts_okey <- col_open "orders" "o_orderkey";
  let pmin = ref max_int and pmax = ref min_int in
  for b = 0 to ts.ts_price.nblocks - 1 do  (* bornes du prix : cartes de zones *)
    pmin := Int.min !pmin (e_min ts.ts_price b);
    pmax := Int.max !pmax (e_max ts.ts_price b)
  done;
  ts.ts_pmax <- !pmax;
  ts.ts_total <- ts.ts_price.nrows;
  ts.ts_nb <- (ts.ts_total + ts_ranks - 1) / ts_ranks;
  ts.ts_shift <- 0;
  while (!pmax - !pmin) lsr ts.ts_shift >= npart do ts.ts_shift <- ts.ts_shift + 1 done

let ts_run () =
  counter_set ts.ts_price.nblocks;
  run ts_scatter_task;
  let rank = ref 0 in
  for k = 0 to npart - 1 do
    ts.ts_base.(k) <- !rank;
    rank := !rank + parts_count parts !nt k
  done;
  counter_set npart;
  run ts_sort_task;
  for b = 0 to ts.ts_nb - 1 do
    let sum = ref 0 and key = ref 0 and okey = ref (-1) in
    for t = 0 to !nt - 1 do
      sum := !sum + geti (ts.ts_sum.(t) + 8 * b);
      if geti (ts.ts_lokey.(t) + 8 * b) >= 0 then begin
        key := geti (ts.ts_lkey.(t) + 8 * b);
        okey := geti (ts.ts_lokey.(t) + 8 * b)
      end
    done;
    out "%d|%d|%d|%d|%d\n" (Int.min ((b + 1) * ts_ranks) ts.ts_total) !okey (ts.ts_pmax - (!key lsr 16)) (!key land 0xFFFF)
      !sum
  done

(* ================================================================================================ C4 *)
type c4_state = { mutable uid : col; c4_count : int array; c4_minus1 : int array }
let c4 = { uid = no_col; c4_count = Array.make (8 * maxt) 0; c4_minus1 = Array.make (8 * maxt) 0 }

let c4_scatter_task tid =
  let s = scratch.(tid) in
  let uid = c4.uid in
  let p = parts.(tid) in
  parts_init p 8;
  let cur = p.pcur and lim = p.plim in
  let vh = s.h in
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let count = e_count uid b in
      let v = block_words uid b in  (* 64 bits : valeurs telles quelles *)
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        let v = v + 8 * st in
        for i = 0 to n - 1 do aset vh i (hash64 (get64 (v + 8 * i))) done;
        for i = 0 to n - 1 do set64 (parts_push p cur lim 8 (part_of (aget vh i))) (get64 (v + 8 * i)) done;
        st <- st + vec
      done
    end
  done;
  parts_close p

let c4_count_task tid =
  let nt = !nt in
  let m = make_map tid in
  let mutable count = 0 in
  let mutable minus1 = 0 in
  let mutable fin = false in
  while not fin do
    let k = take () in
    if k < 0 then fin <- true
    else begin
      map_init m (pow2_start (parts_count parts nt k));
      for t = 0 to nt - 1 do
        let mutable c = Array.unsafe_get parts.(t).phead k in
        while c <> 0 do
          let mutable p = c + 64 in
          let e = c + 64 + geti32 (c + 8) in
          while p < e do
            let key = get64 p in
            (* la valeur qui marque les cases vides est comptée à part *)
            if I64.equal key (-#1L) then minus1 <- 1 else ignore (map_upsert m key);
            p <- p + 8
          done;
          c <- geti c
        done
      done;
      count <- count + m.count
    end
  done;
  c4.c4_count.(8 * tid) <- count;
  c4.c4_minus1.(8 * tid) <- minus1

let c4_open () = c4.uid <- col_open "hits" "UserID"

let c4_run () =
  counter_set c4.uid.nblocks;
  run c4_scatter_task;
  counter_set npart;
  run c4_count_task;
  let count = ref 0 and minus1 = ref 0 in
  for t = 0 to !nt - 1 do
    count := !count + c4.c4_count.(8 * t);
    minus1 := !minus1 lor c4.c4_minus1.(8 * t)
  done;
  out "%d\n" (!count + !minus1)

(* ================================================================================================ agrégations par chaîne *)
(* C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
   fil garde ses dix premiers groupes. Tuple de 32 octets : hachage, entier, position, longueur (32 bits). *)
type cs_state = { mutable str : col; mutable cuid : col; mutable counter : col; mutable cdate : col; mutable dch : col;
                  mutable refresh : col; mutable mode : int;  (* 12, 16, 33, 36 *)
                  mutable clo : int; mutable chi : int; tops : top array }
let cs = { str = no_col; cuid = no_col; counter = no_col; cdate = no_col; dch = no_col; refresh = no_col; mode = 0;
           clo = 0; chi = 0; tops = Array.init maxt (fun _ -> make_top ()) }

let cs_scatter_task tid =
  let s = scratch.(tid) in
  let str = cs.str and mode = cs.mode and lo = cs.clo and hi = cs.chi in
  let p = parts.(tid) in
  parts_init p 32;
  let cur = p.pcur and lim = p.plim in
  let bytes = str.aux in
  let va = s.a and vx = s.x and vh = s.h and vsel = s.sel in
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else if
      (* cartes de zones : compteur et date *)
      mode <> 36
      || not (e_min cs.counter b > 62 || e_max cs.counter b < 62 || e_max cs.cdate b < lo || e_min cs.cdate b > hi)
    then begin
      let count = e_count str b in
      let uid = if mode = 16 then block_words cs.cuid b else 0 in
      let mutable pos = bytes + e_aux_off str b in
      let mutable st = 0 in
      while st < count do
        let n = vec_n count st in
        unpack str b st n va;  (* longueurs *)
        for i = 0 to n - 1 do
          aset vx i (I64.of_int pos);
          pos <- pos + geta va i
        done;
        let mutable k = 0 in
        if mode = 36 then begin
          unpack cs.counter b st n s.b;
          k <- sel_between s.b n 62 62 st s.pos;
          if k > 0 then begin
            unpack_sel cs.cdate b s.pos 0 k s.c;
            unpack_sel cs.dch b s.pos 0 k s.d;
            unpack_sel cs.refresh b s.pos 0 k s.e;
            let mutable k2 = 0 in
            for i = 0 to k - 1 do
              let j = geta s.pos i - st in
              let date = geta s.c i in
              seta vsel k2 j;
              k2 <- k2 + (Bool.to_int (date >= lo) land Bool.to_int (date <= hi) land Bool.to_int (geta s.d i = 0)
                          land Bool.to_int (geta s.e i = 0) land Bool.to_int (geta va j > 0))
            done;
            k <- k2
          end
        end
        else if mode = 12 then k <- sel_between va n 1 max_int 0 vsel
        else begin
          for i = 0 to n - 1 do seta vsel i i done;
          k <- n
        end;
        for j = 0 to k - 1 do
          let i = geta vsel j in
          aset vh j (hash_bytes (I64.to_int (aget vx i)) (geta va i))
        done;
        if uid <> 0 then
          for j = 0 to k - 1 do
            let h = hash64 (I64.logxor (aget vh j) (I64.mul (get64 (uid + 8 * (st + geta vsel j))) (k2 ()))) in
            aset vh j (if I64.equal h #0L then #1L else h)
          done;
        for j = 0 to k - 1 do
          let i = geta vsel j in
          let t = parts_push p cur lim 32 (part_of (aget vh j)) in
          set64 t (aget vh j);
          set64 (t + 8) (if uid <> 0 then get64 (uid + 8 * (st + i)) else #0L);
          seti (t + 16) (I64.to_int (aget vx i) - bytes);
          set32 (t + 24) (aget va i)
        done;
        st <- st + vec
      done
    end
  done;
  parts_close p

let cs_agg_task tid =
  let nt = !nt in
  let top = make_top () and m = { scells = 0; smask = 0; sn = 0; sarena = arenas.(tid); sbytes = 0 } in
  cs.tops.(tid) <- top;
  let bytes = cs.str.aux in
  let mutable fin = false in
  while not fin do
    let k = take () in
    if k < 0 then fin <- true
    else begin
      smap_init m (pow2_start (parts_count parts nt k)) bytes;
      for t = 0 to nt - 1 do
        let mutable c = Array.unsafe_get parts.(t).phead k in
        while c <> 0 do
          let mutable p = c + 64 in
          let e = c + 64 + geti32 (c + 8) in
          while p < e do
            smap_add m (get64 p) (get64 (p + 8)) (geti (p + 16)) (geti32 (p + 24));
            p <- p + 32
          done;
          c <- geti c
        done
      done;
      for j = 0 to m.smask do
        let c = m.scells + 32 * j in
        if not (I64.equal (get64 c) #0L) then top_add bytes top (geti32 (c + 28)) (get64 (c + 8)) (geti32 (c + 24)) (geti (c + 16))
      done
    end
  done

let cs_open mode =
  cs.mode <- mode;
  cs.str <- col_open "hits" (if mode = 12 || mode = 16 then "SearchPhrase" else "URL");
  if mode = 16 then cs.cuid <- col_open "hits" "UserID";
  if mode = 36 then begin
    cs.counter <- col_open "hits" "CounterID";
    cs.cdate <- col_open "hits" "EventDate";
    cs.dch <- col_open "hits" "DontCountHits";
    cs.refresh <- col_open "hits" "IsRefresh";
    cs.clo <- days_from_civil 2013 7 1;
    cs.chi <- days_from_civil 2013 7 31
  end

let cs_run () =
  counter_set cs.str.nblocks;
  run cs_scatter_task;
  counter_set npart;
  run cs_agg_task;
  let bytes = cs.str.aux in
  let all = make_top () in
  for t = 0 to !nt - 1 do
    let top = cs.tops.(t) in
    for i = 0 to top.tn - 1 do top_add bytes all top.tcount.(i) (aget top.tikey i) top.tlen.(i) top.tref.(i) done
  done;
  for i = 0 to all.tn - 1 do
    if cs.mode = 16 then out "%Ld|" (I64.to_int64 (aget all.tikey i));
    out_bytes (bytes + all.tref.(i)) all.tlen.(i);
    out "|%d\n" all.tcount.(i)
  done

(* ================================================================================================ C20 *)
type c20_state = { mutable url : col; c20_count : int array }
let c20 = { url = no_col; c20_count = Array.make (8 * maxt) 0 }

let c20_task tid =
  let s = scratch.(tid) in
  let url = c20.url in
  let mutable count = 0 in
  let mutable fin = false in
  while not fin do
    let b = take () in
    if b < 0 then fin <- true
    else begin
      let nbytes = block_lengths url b s.len in
      count <- count + search_block (url.aux + e_aux_off url b) nbytes s.len "google" s.rows
    end
  done;
  c20.c20_count.(8 * tid) <- count

let c20_open () = c20.url <- col_open "hits" "URL"

let c20_run () =
  counter_set c20.url.nblocks;
  run c20_task;
  let count = ref 0 in
  for t = 0 to !nt - 1 do count := !count + c20.c20_count.(8 * t) done;
  out "%d\n" !count

(* ================================================================================================ principal *)
let () =
  let args = Sys.argv in
  if Array.length args < 5 then die "usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]";
  let q = args.(1) in
  nt := (try int_of_string args.(2) with Failure _ -> 0);
  let reps = try int_of_string args.(3) with Failure _ -> 0 in
  data_dir := args.(4);
  let print = Array.length args > 5 && args.(5) = "--print" in
  if !nt < 1 || !nt > maxt then die "nombre de fils";
  for t = 0 to !nt - 1 do scratch.(t) <- make_scratch vec block done;
  let run_query =
    match q with
    | "t1" -> t1_open (); t1_run
    | "t6" -> t6_open (); t6_run
    | "t9" -> t9_open (); t9_run
    | "t18" -> t18_open (); t18_run
    | "ts" -> ts_open (); ts_run
    | "c4" -> c4_open (); c4_run
    | "c12" -> cs_open 12; cs_run
    | "c16" -> cs_open 16; cs_run
    | "c33" -> cs_open 33; cs_run
    | "c36" -> cs_open 36; cs_run
    | "c20" -> c20_open (); c20_run
    | _ -> die "requête inconnue"
  in
  pool_start !nt;
  for r = 0 to reps - 1 do
    for t = 0 to !nt - 1 do arena_reset arenas.(t) done;
    Buffer.clear res;
    let t0 = Unix.gettimeofday () in
    run_query ();
    let dt = Unix.gettimeofday () -. t0 in
    let text = Buffer.contents res in
    Printf.printf "RESULT;%s;p;%d;%d;%.6f;%016Lx\n" q !nt r dt (I64.to_int64 (fnv1a text));
    if print && r = reps - 1 then print_string text;
    flush stdout
  done;
  exit 0
