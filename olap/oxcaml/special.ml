(* v7 : niveau spécialisé du banc OLAP en OxCaml (olap/SPEC.md, 7), compilé sous le nom Level à la place de
   portable.ml. Même plan, mêmes structures, mêmes fonctions de hachage ; AVX2 : les primitives vectorielles du
   compilateur s'arrêtent à 256 bits, sans masque d'un bit par voie ni compression.

     0. décodage : huit valeurs à la fois, par permutation d'octets dans chaque moitié du registre et décalages
        variables ; aux positions retenues, quatre valeurs à la fois, leurs mots lus par rassemblement ;
     1. sélection : comparaison de 8 valeurs, puis tassement des positions retenues par une permutation lue dans une
        table (une entrée par masque de 8 bits) ;
     2. agrégation de T1 : non spécialisée (les trente accumulateurs de la référence ne tiennent pas dans seize
        registres) ; sa sélection l'est, et ses expressions, que le compilateur ne vectorise pas de lui-même ;
     3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 32 positions à la fois, pour
        sauter d'un trait celles d'où ne part aucune candidate ;
     4. répartition : un tampon de 64 octets par partition, vidé par deux écritures non temporelles ;
     5. préchargement des cases et des octets à venir dans les agrégations et les sondes (dans olap.ml, sous special).

   Chaque opération vectorielle est une primitive du compilateur ([@@builtin]) déclarée ici : il remplace l'appel par
   une instruction. Les vecteurs sont des valeurs non boxées ; un seul type par taille sert à toutes les largeurs de
   voie, la primitive disant comment les lire. Lectures et écritures : par indice dans les tableaux non boxés
   (vecteurs de travail), par adresse dans la mémoire du système. *)
open Base

let level = "s"
let special = true

type v = int64x4#  (* 256 bits *)
type h = int64x2#  (* 128 bits *)

external get256 : int32_u array -> int -> v = "%caml_unboxed_int32_array_get256u#"
external set256 : int32_u array -> int -> v -> unit = "%caml_unboxed_int32_array_set256u#"
external get128 : int32_u array -> int -> h = "%caml_unboxed_int32_array_get128u#"
external set128 : int32_u array -> int -> h -> unit = "%caml_unboxed_int32_array_set128u#"
external set256q : int64_u array -> int -> v -> unit = "%caml_unboxed_int64_array_set256u#"
external load256 : nativeint_u -> v = "olap_unused" "caml_avx_vec256_load_unaligned" [@@noalloc] [@@builtin]
external load128 : nativeint_u -> h = "olap_unused" "caml_sse_vec128_load_unaligned" [@@noalloc] [@@builtin]
(* Écriture non temporelle de 32 octets à une adresse alignée ; une écriture par adresse ne rend rien (unit#). *)
external store_nt : nativeint_u -> v -> unit# = "olap_unused" "caml_avx_vec256_store_aligned_uncached"
  [@@noalloc] [@@builtin]
external st8 : nativeint_u -> (int[@untagged]) -> unit = "olap_unused" "caml_native_pointer_store_unsigned_int8"
  [@@noalloc] [@@builtin] [@@no_coeffects]
external prefetch_addr : nativeint_u -> unit = "olap_unused" "caml_prefetch_read_high" [@@noalloc] [@@builtin]
external popcnt : int64_u -> (int[@untagged]) = "olap_unused" "caml_popcnt_int64" [@@noalloc] [@@builtin]

external low32 : int32_u -> h = "olap_unused" "caml_int32x4_low_of_int32" [@@noalloc] [@@builtin]
external low64 : int64_u -> h = "olap_unused" "caml_int64x2_low_of_int64" [@@noalloc] [@@builtin]
external low8 : (int[@untagged]) -> h = "olap_unused" "caml_int8x16_low_of_int8" [@@noalloc] [@@builtin]
external broadcast32 : h -> v = "olap_unused" "caml_avx_vec256_broadcast_32" [@@noalloc] [@@builtin]
external broadcast64 : h -> v = "olap_unused" "caml_avx_vec256_broadcast_64" [@@noalloc] [@@builtin]
external broadcast8 : h -> v = "olap_unused" "caml_avx2_vec256_broadcast_8" [@@noalloc] [@@builtin]
external const32 : int32_u -> int32_u -> int32_u -> int32_u -> int32_u -> int32_u -> int32_u -> int32_u -> v
  = "olap_unused" "caml_int32x8_const8" [@@noalloc] [@@builtin]
external const64 : int64_u -> int64_u -> int64_u -> int64_u -> v = "olap_unused" "caml_int64x4_const4"
  [@@noalloc] [@@builtin]
external wide : h -> v = "olap_unused" "caml_vec256_low_of_vec128" [@@noalloc] [@@builtin]
external low : v -> h = "olap_unused" "caml_vec256_low_to_vec128" [@@noalloc] [@@builtin]
external insert : (int[@untagged]) -> v -> h -> v = "olap_unused" "caml_avx_vec256_insert_128" [@@noalloc] [@@builtin]
external shuffle8 : v -> v -> v = "olap_unused" "caml_avx2_vec128x2_shuffle_8" [@@noalloc] [@@builtin]
external permute32 : v -> v -> v = "olap_unused" "caml_avx2_vec256_permutev_32" [@@noalloc] [@@builtin]
external and256 : v -> v -> v = "olap_unused" "caml_avx_vec256_and" [@@noalloc] [@@builtin]
external or256 : v -> v -> v = "olap_unused" "caml_avx_vec256_or" [@@noalloc] [@@builtin]
external add32 : v -> v -> v = "olap_unused" "caml_avx2_int32x8_add" [@@noalloc] [@@builtin]
external add32h : h -> h -> h = "olap_unused" "caml_sse2_int32x4_add" [@@noalloc] [@@builtin]
external add64 : v -> v -> v = "olap_unused" "caml_avx2_int64x4_add" [@@noalloc] [@@builtin]
external sub64 : v -> v -> v = "olap_unused" "caml_avx2_int64x4_sub" [@@noalloc] [@@builtin]
(* Produits sur 64 bits des moitiés basses (32 bits, signées ou non) de chaque voie de 64 bits. *)
external mul_even : v -> v -> v = "olap_unused" "caml_avx2_int32x8_mul_even" [@@noalloc] [@@builtin]
external mul_even_u : v -> v -> v = "olap_unused" "caml_avx2_int32x8_mul_even_unsigned" [@@noalloc] [@@builtin]
external srlv32 : v -> v -> v = "olap_unused" "caml_avx2_int32x8_srlv" [@@noalloc] [@@builtin]
external srlv64 : v -> v -> v = "olap_unused" "caml_avx2_int64x4_srlv" [@@noalloc] [@@builtin]
external sllv64 : v -> v -> v = "olap_unused" "caml_avx2_int64x4_sllv" [@@noalloc] [@@builtin]
external srli64 : (int[@untagged]) -> v -> v = "olap_unused" "caml_avx2_int64x4_srli" [@@noalloc] [@@builtin]
external slli64 : (int[@untagged]) -> v -> v = "olap_unused" "caml_avx2_int64x4_slli" [@@noalloc] [@@builtin]
external cmpgt32 : v -> v -> v = "olap_unused" "caml_avx2_int32x8_cmpgt" [@@noalloc] [@@builtin]
external cmpgt64 : v -> v -> v = "olap_unused" "caml_avx2_int64x4_cmpgt" [@@noalloc] [@@builtin]
external cmpeq8 : v -> v -> v = "olap_unused" "caml_avx2_int8x32_cmpeq" [@@noalloc] [@@builtin]
external movemask32 : v -> (int[@untagged]) = "olap_unused" "caml_avx_vec256_movemask_32" [@@noalloc] [@@builtin]
external movemask8 : v -> (int[@untagged]) = "olap_unused" "caml_avx2_vec256_movemask_8" [@@noalloc] [@@builtin]
external cvtsx : h -> v = "olap_unused" "caml_avx2_cvtsx_int32x4_int64x4" [@@noalloc] [@@builtin]
(* Mots de 64 bits aux rangs idx (comptés en mots de scale octets) à partir de base, dans les voies du masque. *)
external gather : (int[@untagged]) -> v -> nativeint_u -> v -> v -> v = "olap_unused" "caml_avx2_vec256_gather64_index64"
  [@@noalloc] [@@builtin]

let[@inline always] ld256 a = load256 (N.of_int a)
let[@inline always] ld128 a = load128 (N.of_int a)
let[@inline always] splat32 x = broadcast32 (low32 (I32.of_int x))
let[@inline always] splat64 x = broadcast64 (low64 (I64.of_int x))
let[@inline always] splat8 x = broadcast8 (low8 x)
let[@inline always] prefetch a = prefetch_addr (N.of_int a)
(* Quatre entiers de 64 bits ramenés à 32, dans un demi-registre. *)
let[@inline always] narrow x = low (permute32 (const32 #0l #2l #4l #6l #0l #0l #0l #0l) x)
let[@inline always] live8 left = if left >= 8 then 0xFF else (1 lsl left) - 1  (* voies qui portent encore une ligne *)

(* ------------------------------------------------------------------------------------------------ 0. décodage *)
(* Huit valeurs à la fois (largeur de 25 bits au plus) : elles occupent « largeur » octets. La permutation d'octets
   d'AVX2 ne sort pas de sa moitié de registre : chaque moitié reçoit les 16 octets où commencent ses quatre valeurs,
   la permutation amène dans chaque voie de 32 bits les 4 octets de la sienne, un décalage variable la cale, un
   masque la borne. Au-delà de 25 bits : voies de 64 bits, deux valeurs par moitié, quatre par registre, huit par pas.
   Table, par largeur (128 octets) : rangs puis décalages du premier registre, puis ceux du second (au-delà de 25 bits). *)
let utab =
  let t = c_aligned_alloc 64 (33 * 128) in
  let st8 a x = st8 (N.of_int a) x in
  for w = 1 to 32 do
    let e = t + 128 * w and start j = (j * w) lsr 3 in
    for j = 0 to 7 do
      if w <= 25 then begin
        for k = 0 to 3 do st8 (e + 4 * j + k) (start j - start (j land 4) + k) done;
        seti32 (e + 32 + 4 * j) ((j * w) land 7)
      end
      else begin
        let half = e + 64 * (j / 4) in
        for k = 0 to 7 do st8 (half + 8 * (j land 3) + k) (start j - start (j land 6) + k) done;
        seti (half + 32 + 8 * (j land 3)) ((j * w) land 7)
      end
    done
  done;
  t

(* Décode n valeurs du bloc b à partir de la ligne start (multiple de 64) ; écrit des groupes entiers de 8. *)
let unpack c b start n (out : int32_u array) =
  let w = e_width c b in
  let base = splat32 (e_min c b) in
  let mutable i = 0 in
  if w = 0 then
    while i < n do
      set256 out i base;
      i <- i + 8
    done
  else begin
    let e = utab + 128 * w in
    let mutable p = block_words c b + 8 * (start / 64 * w) in
    if w <= 25 then begin
      let idx = ld256 e and sh = ld256 (e + 32) and mask = splat32 ((1 lsl w) - 1) and second = (4 * w) lsr 3 in
      while i < n do
        let x = shuffle8 (insert 1 (wide (ld128 p)) (ld128 (p + second))) idx in
        set256 out i (add32 (and256 (srlv32 x sh) mask) base);
        p <- p + w;
        i <- i + 8
      done
    end
    else begin
      let idx0 = ld256 e and sh0 = ld256 (e + 32) and idx1 = ld256 (e + 64) and sh1 = ld256 (e + 96) in
      let mask = splat64 ((1 lsl w) - 1) and base = low base in
      let o1 = (2 * w) lsr 3 and o2 = (4 * w) lsr 3 and o3 = (6 * w) lsr 3 in
      while i < n do
        let x0 = shuffle8 (insert 1 (wide (ld128 p)) (ld128 (p + o1))) idx0 in
        let x1 = shuffle8 (insert 1 (wide (ld128 (p + o2))) (ld128 (p + o3))) idx1 in
        set128 out i (add32h (narrow (and256 (srlv64 x0 sh0) mask)) base);
        set128 out (i + 4) (add32h (narrow (and256 (srlv64 x1 sh1) mask)) base);
        p <- p + w;
        i <- i + 8
      done
    end
  end

(* Décode les valeurs du bloc b aux positions pos (lignes dans le bloc, à partir du rang p0 du vecteur), dans
   l'ordre : out[i] est celle de pos[p0 + i]. Quatre positions à la fois : les deux mots où tient chaque valeur
   sont lus par rassemblement, dans les seules voies qui portent une ligne. *)
let[@inline always] unpack_sel c b (pos : int32_u array) p0 n (out : int32_u array) =
  let w = e_width c b in
  if w = 0 then begin
    let base = I32.of_int (e_min c b) in
    for i = 0 to n - 1 do aset out i base done
  end
  else begin
    let inp = block_words c b in
    let word = N.of_int inp and next = N.of_int (inp + 8) in
    let vw = splat64 w and mask = splat64 ((1 lsl w) - 1) and base = low (splat32 (e_min c b)) in
    let c63 = splat64 63 and zero = splat64 0 and iota = const64 #0L #1L #2L #3L in
    let mutable i = 0 in
    while i < n do
      let live = cmpgt64 (splat64 (n - i)) iota in
      let bit = mul_even (cvtsx (get128 pos (p0 + i))) vw in
      let idx = srli64 6 bit and sh = and256 bit c63 in
      let v = or256 (srlv64 (gather 8 zero word idx live) sh) (sllv64 (slli64 1 (gather 8 zero next idx live)) (sub64 c63 sh)) in
      set128 out i (add32h (narrow (and256 v mask)) base);
      i <- i + 4
    done
  end

(* ------------------------------------------------------------------------------------------------ 1. sélection *)
(* Tassement : pour chaque masque de 8 bits, les rangs de ses bits à un, dans l'ordre ; la permutation qui les lit
   amène en tête du registre les voies retenues. *)
let compact =
  let t : int32_u array = amake (8 * 256) #0l in
  for m = 0 to 255 do
    let mutable k = 0 in
    for j = 0 to 7 do
      if m land (1 lsl j) <> 0 then begin
        seta t (8 * m + k) j;
        k <- k + 1
      end
    done
  done;
  t

(* Bornes ramenées à 32 bits : les appelants passent min_int ou max_int pour « sans borne ». *)
let[@inline always] bound x = if x < -0x80000000 then -0x80000000 else if x > 0x7FFFFFFF then 0x7FFFFFFF else x
(* Masque de 8 bits des voies de x comprises entre lo et hi, parmi les left premières. *)
let[@inline always] between x lo hi left = lnot (movemask32 (or256 (cmpgt32 lo x) (cmpgt32 x hi))) land live8 left

(* Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises. *)
let[@inline always] sel_between (v : int32_u array) n lo hi base (pos : int32_u array) =
  let lo = splat32 (bound lo) and hi = splat32 (bound hi) and step = splat32 8 in
  let mutable idx = add32 (splat32 base) (const32 #0l #1l #2l #3l #4l #5l #6l #7l) in
  let mutable k = 0 in
  let mutable i = 0 in
  while i < n do
    let m = between (get256 v i) lo hi (n - i) in
    set256 pos k (permute32 (get256 compact (8 * m)) idx);
    k <- k + popcnt (I64.of_int m);
    idx <- add32 idx step;
    i <- i + 8
  done;
  k

(* Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi. *)
let[@inline always] keep_between (v : int32_u array) (pos_in : int32_u array) (pay_in : int32_u array) n lo hi
    (pos_out : int32_u array) (pay_out : int32_u array) =
  let lo = splat32 (bound lo) and hi = splat32 (bound hi) in
  let mutable k = 0 in
  let mutable i = 0 in
  while i < n do
    let m = between (get256 v i) lo hi (n - i) in
    let perm = get256 compact (8 * m) in
    set256 pos_out k (permute32 perm (get256 pos_in i));
    set256 pay_out k (permute32 perm (get256 pay_in i));
    k <- k + popcnt (I64.of_int m);
    i <- i + 8
  done;
  k

(* ------------------------------------------------------------------------------------------------ 2. expressions de T1 *)
(* Sur un vecteur de n lignes : prix remisé (x), prix taxé (y), quatre lignes à la fois ; groupe (g), huit à la fois.
   AVX2 n'a pas de produit de 64 bits : le prix remisé est le produit de deux entiers de 32 bits ; le prix taxé,
   celui d'un entier positif de 64 bits par un entier de 32, fait de ses deux moitiés. *)
let t1_exprs (ext : int32_u array) (disc : int32_u array) (tax : int32_u array) (rf : int32_u array) (ls : int32_u array)
    (x : int64_u array) (y : int64_u array) (g : int32_u array) n =
  let c100 = splat64 100 in
  let mutable i = 0 in
  while i < n do
    let vx = mul_even (cvtsx (get128 ext i)) (sub64 c100 (cvtsx (get128 disc i))) in
    let t = add64 c100 (cvtsx (get128 tax i)) in
    set256q x i vx;
    set256q y i (add64 (mul_even_u vx t) (slli64 32 (mul_even_u (srli64 32 vx) t)));
    i <- i + 4
  done;
  i <- 0;
  while i < n do
    let a = get256 rf i in
    set256 g i (add32 (add32 a a) (get256 ls i));
    i <- i + 8
  done

(* ------------------------------------------------------------------------------------------------ 3. sous-chaînes *)
(* Candidates parmi les 32 positions qui partent de p : premier octet de l'aiguille en p + i, dernier en p + i + m - 1. *)
let[@inline always] candidates p m first last = movemask8 (and256 (cmpeq8 (ld256 p) first) (cmpeq8 (ld256 (p + m - 1)) last))

(* Avance depuis i0 par pas de 32 positions tant qu'aucune n'est candidate. Rend le début du groupe de huit positions
   où est la première candidate, que la boucle par mots de 8 octets de olap.ml examine ensuite ; ou la position d'où
   il ne reste plus 32 positions à lire. *)
let search_skip buf i0 m nbytes n0 n1 =
  let first = splat8 n0 and last = splat8 n1 in
  let mutable i = i0 in
  let mutable found = false in
  while (not found) && i + 32 + m - 1 <= nbytes do
    let c = candidates (buf + i) m first last in
    if c = 0 then i <- i + 32
    else begin
      i <- i + (ctz (I64.of_int c) land lnot 7);
      found <- true
    end
  done;
  i

(* ------------------------------------------------------------------------------------------------ 4. répartition *)
(* Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène (un morceau
   commence par 64 octets : suivant, octets pris sur 32 bits), et un tampon de 64 octets ; plein, il part d'un trait
   dans le morceau, sans passer par le cache. La taille d'un tuple divise 64. Les tâches gardent pcur et plim en
   variables, comme au niveau portable : pcur compte ici les octets tenus par le tampon de chaque partition. *)
type parts = { pcur : int array; plim : int array; pdst : int array; phead : int array; ptail : int array;
               mutable tsize : int; parena : arena; mutable wc : int }

let make_parts t =
  { pcur = Array.make npart 0; plim = Array.make npart 0; pdst = Array.make npart 0; phead = Array.make npart 0;
    ptail = Array.make npart 0; tsize = 0; parena = arenas.(t); wc = 0 }

let parts_init p tsize =
  if p.wc = 0 then p.wc <- huge_alloc (64 * npart);
  Array.fill p.pcur 0 npart 0;
  Array.fill p.plim 0 npart 0;
  Array.fill p.pdst 0 npart 0;
  Array.fill p.phead 0 npart 0;
  Array.fill p.ptail 0 npart 0;
  p.tsize <- tsize

let parts_chunk p k =
  let c = arena_alloc p.parena (64 + chunk) in
  seti c 0;
  seti32 (c + 8) 0;
  let t = Array.unsafe_get p.ptail k in
  if t <> 0 then begin
    seti32 (t + 8) (Array.unsafe_get p.pdst k - (t + 64));
    seti t c
  end
  else Array.unsafe_set p.phead k c;
  Array.unsafe_set p.ptail k c;
  Array.unsafe_set p.pdst k (c + 64);
  Array.unsafe_set p.plim k (c + 64 + chunk);
  c + 64

(* Rend l'adresse du prochain tuple de la partition k : dans son tampon, vidé d'abord s'il est plein. *)
let[@inline always] parts_push p (cur : int array) (lim : int array) tsize k =
  let w = p.wc + 64 * k in
  let f = Array.unsafe_get cur k in
  if f = 64 then begin
    let t = Array.unsafe_get p.pdst k in
    let t = if t = Array.unsafe_get lim k then parts_chunk p k else t in
    let _ = store_nt (N.of_int t) (ld256 w) in
    let _ = store_nt (N.of_int (t + 32)) (ld256 (w + 32)) in
    Array.unsafe_set p.pdst k (t + 64);
    Array.unsafe_set cur k tsize;
    w
  end
  else begin
    Array.unsafe_set cur k (f + tsize);
    w + f
  end

(* Le compilateur n'a pas de primitive pour la barrière d'écriture (sfence) : une opération atomique, que le
   processeur exécute verrouillée, vide comme elle les tampons d'écriture combinée. *)
let fence = Atomic.make 0

let parts_close p =
  for k = 0 to npart - 1 do
    let f = Array.unsafe_get p.pcur k in
    if f <> 0 then begin
      let t = Array.unsafe_get p.pdst k in
      let t = if t = Array.unsafe_get p.plim k then parts_chunk p k else t in
      ignore (c_memcpy t (p.wc + 64 * k) f);
      Array.unsafe_set p.pdst k (t + f);
      Array.unsafe_set p.pcur k 0
    end;
    let t = Array.unsafe_get p.ptail k in
    if t <> 0 then seti32 (t + 8) (Array.unsafe_get p.pdst k - (t + 64))
  done;
  ignore (Atomic.fetch_and_add fence 0)
