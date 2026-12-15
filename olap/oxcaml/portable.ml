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

(* ------------------------------------------------------------------------------------------------ VK *)
(* Les vecteurs de VK. Le compilateur n'a pas de primitive d'adresse pour les flottants de 32 bits : lu par ses bits,
   chacun passe par un registre entier (10,9 s à un fil pour VK). À l'ouverture, les vecteurs sont donc recopiés dans
   un tableau de flottants non boxés, que le noyau lit par indice. *)
type vecs = F32.t array

let vecs_of_col c =
  let n = c.nrows * vk_dim in
  let a : vecs = amake n #0.0s in
  for i = 0 to n - 1 do aset a i (getf (c.data + 4 * i)) done;
  a

(* Produit scalaire, en simple précision, du vecteur de rang i de a et du vecteur de rang j de b ; il sert aux normes.
   Huit voies : la composante k va à l'accumulateur k mod 8. Le compilateur ne vectorise pas : huit accumulateurs
   scalaires. *)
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

(* Tranche transposée (SPEC, 4.9) : tile porte les vk_tile vecteurs d'une tranche composante par composante
   (tile.(k * vk_tile + j) = composante k du vecteur j), une tranche incomplète complétée par des zéros ; norm, leurs
   normes. *)
let vk_front = 2  (* requêtes menées de front devant une tranche *)

type work = { tile : F32.t array; norm : F32.t array }

let vk_work (_ : arena) = { tile = amake (vk_dim * vk_tile) #0.0s; norm = amake vk_tile #0.0s }

(* Les n vecteurs de bv à partir du rang row : leurs normes, puis la tranche, rangée par rangée. *)
let vk_load (w : work) (bv : vecs) row n =
  for i = 0 to vk_tile - 1 do aset w.norm i (if i < n then dot bv (row + i) bv (row + i) else #0.0s) done;
  for k = 0 to vk_dim - 1 do
    let o = k * vk_tile in
    for j = 0 to n - 1 do aset w.tile (o + j) (aget bv ((row + j) * vk_dim + k)) done;
    for j = n to vk_tile - 1 do aset w.tile (o + j) #0.0s done
  done

(* Une requête, ou deux menées de front (count), devant la tranche. Le compilateur ne vectorise pas : la tranche est
   parcourue quatre vecteurs à la fois, voisins dans chaque rangée, et leurs accumulateurs, huit à deux requêtes,
   restent dans des registres ; chaque case de la tranche, lue une fois, sert les deux requêtes. Chaque distance est
   présentée à see dès son calcul ; bound ne sert qu'au niveau spécialisé. *)
let[@inline always] vk_queries (w : work) (qv : vecs) q count n qn ~bound:_ ~see =
  let tile = w.tile and norm = w.norm in
  let q1 = if count = 2 then q + 1 else q in
  let x = vk_dim * q and y = vk_dim * q1 in
  let mutable j = 0 in
  while j < vk_tile do
    let j0 = j in
    let mutable a0 = #0.0s in
    let mutable a1 = #0.0s in
    let mutable a2 = #0.0s in
    let mutable a3 = #0.0s in
    let mutable b0 = #0.0s in
    let mutable b1 = #0.0s in
    let mutable b2 = #0.0s in
    let mutable b3 = #0.0s in
    for k = 0 to vk_dim - 1 do
      let x0 = aget qv (x + k) and y0 = aget qv (y + k) and o = k * vk_tile + j0 in
      let r0 = aget tile o and r1 = aget tile (o + 1) and r2 = aget tile (o + 2) and r3 = aget tile (o + 3) in
      a0 <- F32.add a0 (F32.mul x0 r0);
      a1 <- F32.add a1 (F32.mul x0 r1);
      a2 <- F32.add a2 (F32.mul x0 r2);
      a3 <- F32.add a3 (F32.mul x0 r3);
      b0 <- F32.add b0 (F32.mul y0 r0);
      b1 <- F32.add b1 (F32.mul y0 r1);
      b2 <- F32.add b2 (F32.mul y0 r2);
      b3 <- F32.add b3 (F32.mul y0 r3)
    done;
    (* La norme de la requête n'est lue qu'ici : gardée d'un bout à l'autre, elle prendrait le seizième registre, et
       un accumulateur irait en pile. *)
    let[@inline always] offer z i p =
      if j0 + i < n then begin
        let qnorm = getf (qn + 4 * (q + z)) in
        see z (j0 + i) (F32.to_int (F32.sub (F32.add qnorm (aget norm (j0 + i))) (F32.mul #2.0s p)))
      end in
    offer 0 0 a0;
    offer 0 1 a1;
    offer 0 2 a2;
    offer 0 3 a3;
    if count = 2 then begin
      offer 1 0 b0;
      offer 1 1 b1;
      offer 1 2 b2;
      offer 1 3 b3
    end;
    j <- j + 4
  done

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
