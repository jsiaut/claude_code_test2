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
     5. préchargement des cases et des octets à venir dans les agrégations et les sondes (dans olap.ml, sous special) ;
     6. VK : la tranche transposée par registres, une requête à la fois dans huit registres, le masque d'une
        comparaison ; pour les normes, le produit scalaire à huit voies par registre, deux registres,
        multiplication et addition fusionnées.

   La somme préfixe des blocs en deltas reste scalaire : à 256 bits, décaler les voies demande une permutation et un
   masque par addition.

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
external fmadd8 : v -> v -> v -> v = "olap_unused" "caml_fma_float32x8_mul_add" [@@noalloc] [@@builtin]  (* a x b + c *)
external fnmadd8 : v -> v -> v -> v = "olap_unused" "caml_fma_float32x8_neg_mul_add" [@@noalloc] [@@builtin]  (* c - a x b *)
external trunc8 : v -> v = "olap_unused" "caml_avx_cvtt_float32x8_int32x8" [@@noalloc] [@@builtin]  (* flottants -> entiers *)
external load_splat32 : nativeint_u -> v = "olap_unused" "caml_avx_vec256_load_broadcast32" [@@noalloc] [@@builtin]
external store256 : nativeint_u -> v -> unit# = "olap_unused" "caml_avx_vec256_store_unaligned" [@@noalloc] [@@builtin]
(* Voies entrelacées de deux registres, dans chaque moitié : par paires (32 bits), puis par quatre (64 bits) ; et
   deux moitiés choisies parmi les quatre de deux registres (0x20 : les basses, 0x31 : les hautes). *)
external pairs_low : v -> v -> v = "olap_unused" "caml_avx_vec128x2_interleave_low_32" [@@noalloc] [@@builtin]
external pairs_high : v -> v -> v = "olap_unused" "caml_avx_vec128x2_interleave_high_32" [@@noalloc] [@@builtin]
external fours_low : v -> v -> v = "olap_unused" "caml_avx_vec128x2_interleave_low_64" [@@noalloc] [@@builtin]
external fours_high : v -> v -> v = "olap_unused" "caml_avx_vec128x2_interleave_high_64" [@@noalloc] [@@builtin]
external halves : (int[@untagged]) -> v -> v -> v = "olap_unused" "caml_avx_vec256_permute2_128" [@@noalloc] [@@builtin]
external addf8 : v -> v -> v = "olap_unused" "caml_avx_float32x8_add" [@@noalloc] [@@builtin]
external mulf8 : v -> v -> v = "olap_unused" "caml_avx_float32x8_mul" [@@noalloc] [@@builtin]
external addf4 : h -> h -> h = "olap_unused" "caml_sse_float32x4_add" [@@noalloc] [@@builtin]
external haddf4 : h -> h -> h = "olap_unused" "caml_sse3_float32x4_hadd" [@@noalloc] [@@builtin]
external high128 : (int[@untagged]) -> v -> h = "olap_unused" "caml_avx_vec256_extract_128" [@@noalloc] [@@builtin]
external high_to_low : h -> h -> h = "olap_unused" "caml_sse_vec128_high_64_to_low_64" [@@noalloc] [@@builtin]
external low_float : h -> F32.t = "olap_unused" "caml_float32x4_low_to_float32" [@@noalloc] [@@builtin]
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

(* Décode n valeurs de w bits, compactées à partir de l'adresse inp, vers out à partir du rang off, et leur ajoute
   base ; écrit des groupes entiers de 8. *)
let unpack_bits inp w n base (out : int32_u array) off =
  let base = splat32 base in
  let mutable i = off in
  let stop = off + n in
  if w = 0 then
    while i < stop do
      set256 out i base;
      i <- i + 8
    done
  else begin
    let e = utab + 128 * w in
    let mutable p = inp in
    if w <= 25 then begin
      let idx = ld256 e and sh = ld256 (e + 32) and mask = splat32 ((1 lsl w) - 1) and second = (4 * w) lsr 3 in
      while i < stop do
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
      while i < stop do
        let x0 = shuffle8 (insert 1 (wide (ld128 p)) (ld128 (p + o1))) idx0 in
        let x1 = shuffle8 (insert 1 (wide (ld128 (p + o2))) (ld128 (p + o3))) idx1 in
        set128 out i (add32h (narrow (and256 (srlv64 x0 sh0) mask)) base);
        set128 out (i + 4) (add32h (narrow (and256 (srlv64 x1 sh1) mask)) base);
        p <- p + w;
        i <- i + 8
      done
    end
  end

(* Les mêmes valeurs aux positions pos (rangs à partir de l'adresse inp, lus à partir du rang p0 du vecteur), dans
   l'ordre : out[i] est celle de pos[p0 + i]. Quatre positions à la fois : les deux mots où tient chaque valeur
   sont lus par rassemblement, dans les seules voies qui portent une ligne. *)
let[@inline always] sel_bits inp w base (pos : int32_u array) p0 n (out : int32_u array) =
  if w = 0 then begin
    let base = I32.of_int base in
    for i = 0 to n - 1 do aset out i base done
  end
  else begin
    let word = N.of_int inp and next = N.of_int (inp + 8) in
    let vw = splat64 w and mask = splat64 ((1 lsl w) - 1) and base = low (splat32 base) in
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

(* Deltas : out porte, à partir du rang off, les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première
   étant celle du jalon. *)
let prefix_sum (out : int32_u array) off n first =
  let mutable v = first in
  seta out off first;
  for i = off + 1 to off + n - 1 do
    v <- v + geta out i;
    seta out i v
  done

(* ------------------------------------------------------------------------------------------------ 6. VK *)
(* Les vecteurs de VK sont lus en place : leur adresse. *)
type vecs = int

let vecs_of_col c = c.data

(* Produit scalaire du vecteur de rang i de a et du vecteur de rang j de b : seize voies dans deux registres de
   256 bits, multiplication et addition fusionnées ; puis réduction par moitiés. Les huit pas sont écrits : le
   compilateur ne déroule pas de boucle. *)
let[@inline always] dot (a : vecs) i (b : vecs) j =
  let x = N.of_int (a + 4 * vk_dim * i) and y = N.of_int (b + 4 * vk_dim * j) in  (* adresses de la machine *)
  let s = mulf8 (load256 x) (load256 y) in
  let t = mulf8 (load256 (N.add x #32n)) (load256 (N.add y #32n)) in
  let s = fmadd8 (load256 (N.add x #64n)) (load256 (N.add y #64n)) s in
  let t = fmadd8 (load256 (N.add x #96n)) (load256 (N.add y #96n)) t in
  let s = fmadd8 (load256 (N.add x #128n)) (load256 (N.add y #128n)) s in
  let t = fmadd8 (load256 (N.add x #160n)) (load256 (N.add y #160n)) t in
  let s = fmadd8 (load256 (N.add x #192n)) (load256 (N.add y #192n)) s in
  let t = fmadd8 (load256 (N.add x #224n)) (load256 (N.add y #224n)) t in
  let s = fmadd8 (load256 (N.add x #256n)) (load256 (N.add y #256n)) s in
  let t = fmadd8 (load256 (N.add x #288n)) (load256 (N.add y #288n)) t in
  let s = fmadd8 (load256 (N.add x #320n)) (load256 (N.add y #320n)) s in
  let t = fmadd8 (load256 (N.add x #352n)) (load256 (N.add y #352n)) t in
  let s = fmadd8 (load256 (N.add x #384n)) (load256 (N.add y #384n)) s in
  let t = fmadd8 (load256 (N.add x #416n)) (load256 (N.add y #416n)) t in
  let s = fmadd8 (load256 (N.add x #448n)) (load256 (N.add y #448n)) s in
  let t = fmadd8 (load256 (N.add x #480n)) (load256 (N.add y #480n)) t in
  let s8 = addf8 s t in
  let s4 = addf4 (low s8) (high128 1 s8) in
  let s2 = addf4 s4 (high_to_low s4 s4) in
  low_float (haddf4 s2 s2)

(* Tranche transposée (SPEC, 4.9) : tile porte les 64 vecteurs d'une tranche composante par composante, huit registres
   par rangée ; norm, leurs normes ; dist, les distances entières d'une requête. Le processeur a seize registres de
   256 bits : une requête à la fois, ses 64 produits dans huit registres d'accumulateurs. *)
let vk_front = 1  (* requêtes menées de front devant une tranche *)

type work = { tile : int; norm : int; dist : int32_u array }

let vk_work a = { tile = arena_alloc a (4 * vk_dim * vk_tile); norm = arena_alloc a (4 * vk_tile); dist = amake vk_tile #0l }

let[@inline always] st256 a x = let _ = store256 (N.of_int a) x in ()

(* Les n vecteurs de bv à partir du rang row : leurs normes, puis la tranche. Huit vecteurs sur huit composantes se
   transposent dans les registres : voies entrelacées par paires, puis par quatre, puis moitiés de registre
   échangées. *)
let vk_load (w : work) (bv : vecs) row n =
  for i = 0 to vk_tile - 1 do
    setf (w.norm + 4 * i) (if i < n then dot bv (row + i) bv (row + i) else #0.0s)
  done;
  let v = bv + 4 * vk_dim * row and s = 4 * vk_tile in
  if n < vk_tile then  (* tranche incomplète, la dernière d'une table : copie, complétée par des zéros *)
    for k = 0 to vk_dim - 1 do
      for j = 0 to vk_tile - 1 do
        set32 (w.tile + s * k + 4 * j) (if j < n then get32 (v + 4 * (j * vk_dim + k)) else #0l)
      done
    done
  else
    for jb = 0 to vk_tile / 8 - 1 do
      for kb = 0 to vk_dim / 8 - 1 do
        let p = v + 32 * (jb * vk_dim + kb) and d = 4 * vk_dim in
        let r0 = ld256 p and r1 = ld256 (p + d) and r2 = ld256 (p + 2 * d) and r3 = ld256 (p + 3 * d) in
        let r4 = ld256 (p + 4 * d) and r5 = ld256 (p + 5 * d) and r6 = ld256 (p + 6 * d) and r7 = ld256 (p + 7 * d) in
        let t0 = pairs_low r0 r1 and t1 = pairs_high r0 r1 and t2 = pairs_low r2 r3 and t3 = pairs_high r2 r3 in
        let t4 = pairs_low r4 r5 and t5 = pairs_high r4 r5 and t6 = pairs_low r6 r7 and t7 = pairs_high r6 r7 in
        let u0 = fours_low t0 t2 and u1 = fours_high t0 t2 and u2 = fours_low t1 t3 and u3 = fours_high t1 t3 in
        let u4 = fours_low t4 t6 and u5 = fours_high t4 t6 and u6 = fours_low t5 t7 and u7 = fours_high t5 t7 in
        let o = w.tile + 32 * (kb * vk_tile + jb) in
        st256 o (halves 0x20 u0 u4);
        st256 (o + s) (halves 0x20 u1 u5);
        st256 (o + 2 * s) (halves 0x20 u2 u6);
        st256 (o + 3 * s) (halves 0x20 u3 u7);
        st256 (o + 4 * s) (halves 0x31 u0 u4);
        st256 (o + 5 * s) (halves 0x31 u1 u5);
        st256 (o + 6 * s) (halves 0x31 u2 u6);
        st256 (o + 7 * s) (halves 0x31 u3 u7)
      done
    done

(* La requête q devant la tranche (count vaut 1). Chaque composante de la requête, diffusée dans un registre,
   multiplie une rangée ; huit registres d'accumulateurs sont ses 64 produits scalaires, sans réduction. Les distances,
   converties en entiers, sont écrites dans dist ; un masque retient celles qui ne dépassent pas bound, la distance
   du dixième meilleur, et elles seules sont présentées à see, dans l'ordre des rangs. *)
let[@inline always] vk_queries (w : work) (qv : vecs) q (_count : int) n qn ~bound ~see =
  let x = qv + 4 * vk_dim * q and tile = w.tile in
  let mutable s0 = splat32 0 in
  let mutable s1 = splat32 0 in
  let mutable s2 = splat32 0 in
  let mutable s3 = splat32 0 in
  let mutable s4 = splat32 0 in
  let mutable s5 = splat32 0 in
  let mutable s6 = splat32 0 in
  let mutable s7 = splat32 0 in
  for k = 0 to vk_dim - 1 do
    let c = load_splat32 (N.of_int (x + 4 * k)) and r = N.of_int (tile + 4 * vk_tile * k) in  (* adresse de la machine *)
    s0 <- fmadd8 c (load256 r) s0;
    s1 <- fmadd8 c (load256 (N.add r #32n)) s1;
    s2 <- fmadd8 c (load256 (N.add r #64n)) s2;
    s3 <- fmadd8 c (load256 (N.add r #96n)) s3;
    s4 <- fmadd8 c (load256 (N.add r #128n)) s4;
    s5 <- fmadd8 c (load256 (N.add r #160n)) s5;
    s6 <- fmadd8 c (load256 (N.add r #192n)) s6;
    s7 <- fmadd8 c (load256 (N.add r #224n)) s7
  done;
  let b = bound 0 in
  let far = splat32 (if b > 0x7FFFFFFF then 0x7FFFFFFF else b) in  (* aucun dixième encore : max_int *)
  let xn = load_splat32 (N.of_int (qn + 4 * q)) and two = splat32 0x40000000 in  (* 2.0, par ses bits *)
  let[@inline always] put g s =  (* les huit distances du registre de rang g, et leurs huit bits du masque *)
    let d = trunc8 (fnmadd8 two s (addf8 xn (ld256 (w.norm + 32 * g)))) in
    set256 w.dist (8 * g) d;
    I64.shift_left (I64.of_int (lnot (movemask32 (cmpgt32 d far)) land 0xFF)) (8 * g) in
  let m0 = I64.logor (I64.logor (put 0 s0) (put 1 s1)) (I64.logor (put 2 s2) (put 3 s3)) in
  let m1 = I64.logor (I64.logor (put 4 s4) (put 5 s5)) (I64.logor (put 6 s6) (put 7 s7)) in
  let mutable m = I64.logor m0 m1 in
  if n < vk_tile then m <- I64.logand m (I64.sub (I64.shift_left #1L n) #1L);
  while not (I64.equal m #0L) do
    let j = ctz m in
    see 0 j (geta w.dist j);
    m <- I64.logand m (I64.sub m #1L)
  done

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
