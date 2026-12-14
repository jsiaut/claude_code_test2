(* v7 : niveau portable du banc OLAP en OxCaml (olap/SPEC.md, 7), compilé sous le nom Level : les primitives qui ont
   deux formes, ici sans vectorisation explicite ni construction propre à une famille de processeurs ; special.ml
   définit les mêmes, sous les mêmes noms. *)
open Base

let level = "p"
let special = false
(* Ce que seul le niveau spécialisé emploie, et que olap.ml nomme sous « if special » : sans effet ici. *)
let[@inline always] search_skip (_ : int) i (_ : int) (_ : int) (_ : int) (_ : int) = i
let[@inline always] prefetch (_ : int) = ()

(* ------------------------------------------------------------------------------------------------ décodage *)
(* Les routines par largeur sont dans unpack_gen.ml. Décode n valeurs de w bits, compactées à partir de l'adresse
   inp, vers out à partir du rang off, pair, et leur ajoute base ; écrit des groupes entiers de 64. Les routines
   écrivent deux valeurs par mot de 64 bits : le vecteur leur est donné vu comme un tableau d'entiers de 64 bits non
   boxés, les deux sortes de tableaux rangeant leurs éléments nus à partir du même mot (Obj.magic ; l'identité opaque
   empêche l'optimiseur de raisonner sur ce changement de type). La base va dans les deux moitiés du mot si la plus
   grande valeur, augmentée de la base, tient sur 32 bits : aucune retenue ne passe alors d'une valeur à sa voisine ;
   sinon elle est ajoutée ensuite. *)
let unpack_bits inp w n base (out : int32_u array) off =
  if w = 0 then begin
    let base = I32.of_int base in
    for i = off to off + n - 1 do aset out i base done
  end
  else begin
    let words : int64_u array = Obj.magic (Sys.opaque_identity out) in
    let first = off lsr 1 and last = (off + n + 1) lsr 1 and ub = base land 0xFFFFFFFF in
    if ub + (1 lsl w) - 1 <= 0xFFFFFFFF then begin
      let b = I64.of_int ub in
      Unpack_gen.unpack w inp words first last (I64.logor (I64.shift_left b 32) b)
    end
    else begin
      Unpack_gen.unpack w inp words first last #0L;
      let base = I32.of_int base in
      for i = off to off + ((n + 63) land lnot 63) - 1 do aset out i (I32.add (aget out i) base) done
    end
  end

(* Les mêmes valeurs aux positions pos (rangs à partir de l'adresse inp, lus à partir du rang p0 du vecteur), dans
   l'ordre : out[i] est celle de pos[p0 + i]. *)
let[@inline always] sel_bits inp w base (pos : int32_u array) p0 n (out : int32_u array) =
  let base = I32.of_int base in
  if w = 0 then for i = 0 to n - 1 do aset out i base done
  else begin
    let mask = I64.sub (I64.shift_left #1L w) #1L in
    for i = 0 to n - 1 do
      let bit = geta pos (p0 + i) * w in
      (* une seule lecture de huit octets, à l'octet où commence la valeur *)
      let v = I64.shift_right_logical (get64 (inp + (bit lsr 3))) (bit land 7) in
      aset out i (I32.add (I64.to_int32_u (I64.logand v mask)) base)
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

(* ------------------------------------------------------------------------------------------------ produit scalaire *)
(* Les vecteurs de VK. Le compilateur n'a pas de primitive d'adresse pour les flottants de 32 bits : lu par ses bits,
   chacun passe par un registre entier (10,9 s à un fil pour VK). À l'ouverture, les vecteurs sont donc recopiés dans
   un tableau de flottants non boxés, que le noyau lit par indice. *)
type vecs = F32.t array

let vecs_of_col c =
  let n = c.nrows * vk_dim in
  let a : vecs = amake n #0.0s in
  for i = 0 to n - 1 do aset a i (getf (c.data + 4 * i)) done;
  a

(* Produit scalaire, en simple précision, du vecteur de rang i de a et du vecteur de rang j de b. Huit voies : la
   composante k va à l'accumulateur k mod 8. Le compilateur ne vectorise pas : huit accumulateurs scalaires. *)
let[@inline always] dot (a : vecs) i (b : vecs) j =
  let x = vk_dim * i and y = vk_dim * j in
  let mutable s0 = #0.0s in
  let mutable s1 = #0.0s in
  let mutable s2 = #0.0s in
  let mutable s3 = #0.0s in
  let mutable s4 = #0.0s in
  let mutable s5 = #0.0s in
  let mutable s6 = #0.0s in
  let mutable s7 = #0.0s in
  let mutable k = 0 in
  while k < vk_dim do
    s0 <- F32.add s0 (F32.mul (aget a (x + k)) (aget b (y + k)));
    s1 <- F32.add s1 (F32.mul (aget a (x + k + 1)) (aget b (y + k + 1)));
    s2 <- F32.add s2 (F32.mul (aget a (x + k + 2)) (aget b (y + k + 2)));
    s3 <- F32.add s3 (F32.mul (aget a (x + k + 3)) (aget b (y + k + 3)));
    s4 <- F32.add s4 (F32.mul (aget a (x + k + 4)) (aget b (y + k + 4)));
    s5 <- F32.add s5 (F32.mul (aget a (x + k + 5)) (aget b (y + k + 5)));
    s6 <- F32.add s6 (F32.mul (aget a (x + k + 6)) (aget b (y + k + 6)));
    s7 <- F32.add s7 (F32.mul (aget a (x + k + 7)) (aget b (y + k + 7)));
    k <- k + 8
  done;
  (* réduction par moitiés : les voies j et j + 4, puis j et j + 2, puis 0 et 1 *)
  F32.add (F32.add (F32.add s0 s4) (F32.add s2 s6)) (F32.add (F32.add s1 s5) (F32.add s3 s7))

(* Les produits scalaires du vecteur i de a et de trois vecteurs de b, de rangs j, j + 1 et j + 2 ; deux voies chacun.
   Chaque composante de a, lue une fois, sert trois produits : moins de lectures et de calculs de rangs par produit
   (0,80 fois le temps d'un vecteur à la fois, mesuré à part). *)
let[@inline always] dot3 (a : vecs) i (b : vecs) j =
  let x = vk_dim * i and y = vk_dim * j in
  let mutable a0 = #0.0s in
  let mutable a1 = #0.0s in
  let mutable b0 = #0.0s in
  let mutable b1 = #0.0s in
  let mutable c0 = #0.0s in
  let mutable c1 = #0.0s in
  let mutable k = 0 in
  while k < vk_dim do
    let x0 = aget a (x + k) and x1 = aget a (x + k + 1) in
    a0 <- F32.add a0 (F32.mul x0 (aget b (y + k)));
    b0 <- F32.add b0 (F32.mul x0 (aget b (y + vk_dim + k)));
    c0 <- F32.add c0 (F32.mul x0 (aget b (y + 2 * vk_dim + k)));
    a1 <- F32.add a1 (F32.mul x1 (aget b (y + k + 1)));
    b1 <- F32.add b1 (F32.mul x1 (aget b (y + vk_dim + k + 1)));
    c1 <- F32.add c1 (F32.mul x1 (aget b (y + 2 * vk_dim + k + 1)));
    k <- k + 2
  done;
  #(F32.add a0 a1, F32.add b0 b1, F32.add c0 c1)

(* ------------------------------------------------------------------------------------------------ sélection *)
(* L'intervalle [lo, hi] d'une sélection, ramené aux entiers de 32 bits : son début, et son nombre de valeurs. *)
let[@inline always] range_lo lo = if lo < -0x80000000 then -0x80000000 else lo
let[@inline always] range_lim lo hi =
  I64.of_int ((if hi > 0x7FFFFFFF then 0x7FFFFFFF else hi) - range_lo lo + 1)
(* 1 si x est entre lo et lo + lim - 1, 0 sinon ; sans branchement : la distance à lo, non signée sur 32 bits, moins
   lim, et le signe de cette différence sur 64 bits. *)
let[@inline always] in_range x lo lim =
  I64.to_int (I64.shift_right_logical (I64.sub (I64.logand (I64.sub (I64.of_int32_u x) lo) #0xFFFFFFFFL) lim) 63)

(* Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises. *)
let[@inline always] sel_between (v : int32_u array) n lo hi base (pos : int32_u array) =
  let lim = range_lim lo hi and lo = I64.of_int (range_lo lo) in
  let mutable k = 0 in
  for i = 0 to n - 1 do
    seta pos k (base + i);
    k <- k + in_range (aget v i) lo lim
  done;
  k

(* Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi. *)
let[@inline always] keep_between (v : int32_u array) (pos_in : int32_u array) (pay_in : int32_u array) n lo hi
    (pos_out : int32_u array) (pay_out : int32_u array) =
  let lim = range_lim lo hi and lo = I64.of_int (range_lo lo) in
  let mutable k = 0 in
  for i = 0 to n - 1 do
    aset pos_out k (aget pos_in i);
    aset pay_out k (aget pay_in i);
    k <- k + in_range (aget v i) lo lim
  done;
  k

(* ------------------------------------------------------------------------------------------------ expressions de T1 *)
(* Sur un vecteur de n lignes : prix remisé (x), prix taxé (y), groupe (g). Une seule boucle, en entiers non boxés : le
   compilateur ne vectorise pas, et trois boucles en entiers du langage font 43 instructions par ligne pour 23. *)
let t1_exprs (ext : int32_u array) (disc : int32_u array) (tax : int32_u array) (rf : int32_u array) (ls : int32_u array)
    (x : int64_u array) (y : int64_u array) (g : int32_u array) n =
  for i = 0 to n - 1 do
    let dp = I64.mul (I64.of_int32_u (aget ext i)) (I64.sub #100L (I64.of_int32_u (aget disc i))) in
    aset x i dp;
    aset y i (I64.mul dp (I64.add #100L (I64.of_int32_u (aget tax i))));
    aset g i (I32.add (I32.add (aget rf i) (aget rf i)) (aget ls i))
  done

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

let make_parts t =
  { pcur = Array.make npart 0; plim = Array.make npart 0; phead = Array.make npart 0; ptail = Array.make npart 0;
    tsize = 0; parena = arenas.(t) }
