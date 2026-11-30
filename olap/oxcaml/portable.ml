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

(* ------------------------------------------------------------------------------------------------ sélection *)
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

(* ------------------------------------------------------------------------------------------------ expressions de T1 *)
(* Sur un vecteur de n lignes : prix remisé (x), prix taxé (y), groupe (g). *)
let t1_exprs (ext : int32_u array) (disc : int32_u array) (tax : int32_u array) (rf : int32_u array) (ls : int32_u array)
    (x : int64_u array) (y : int64_u array) (g : int32_u array) n =
  for i = 0 to n - 1 do aset x i (I64.mul (I64.of_int32_u (aget ext i)) (I64.of_int (100 - geta disc i))) done;
  for i = 0 to n - 1 do aset y i (I64.mul (aget x i) (I64.of_int (100 + geta tax i))) done;
  for i = 0 to n - 1 do seta g i ((geta rf i * 2) + geta ls i) done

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
