{ v7 (docs/V7.md ; olap/SPEC.md) : le banc OLAP en Pascal (Free Pascal 3.2.2, mode ObjFPC). Niveau portable
  seulement : le langage n'a ni types vectoriels ni intrinsèques (CHECKLIST.md).

  Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
    requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
    sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
               le FNV-1a 64 bits du résultat canonique, que --print écrit aussi. }
{$mode objfpc}{$H+}{$POINTERMATH ON}{$INLINE ON}{$Q-}{$R-}{$S-}{$B-}
program olap;

uses
  cthreads, BaseUnix, Linux, SysUtils;

const
  PBITS = 10;                 { bits de partition }
  VEC = 2048;                 { lignes d'un vecteur }
  CHUNK = 16384;              { octets utiles d'un morceau de tampon de partition }
  BLOCK = 65536;              { lignes d'un bloc : un morceau }
  STEP = 2048;                { lignes entre deux jalons du format ; VEC en est un multiple }
  ENC_FOR = 0;                { encodages : autour du minimum, }
  ENC_DICT = 1;               { dictionnaire, }
  ENC_RLE = 2;                { plages ; 3 : deltas }
  VK_DIM = 128;               { VK : composantes d'un vecteur }
  VK_K = 10;                  { VK : voisins gardés }
  VK_TILE = 64;               { VK : vecteurs d'une tranche }
  VK_FRONT = 2;               { VK : requêtes menées de front devant une tranche }
  NPART = 1 shl PBITS;        { partitions des grandes tables }
  MAXT = 64;                  { fils au plus }
  ARENA_BLOCK = 32 shl 20;    { octets d'un bloc d'arène }
  HUGE_PAGE = 1 shl 21;       { octets d'une page large }
  HK1 = QWord($9E3779B97F4A7C15);
  HK2 = QWord($C2B2AE3D27D4EB4F);

type
  P8 = ^Byte;
  P32 = ^Int32;
  PU32 = ^UInt32;
  P64 = ^Int64;
  PU64 = ^QWord;
  PF32 = ^Single;

procedure Die(const msg: AnsiString);
begin
  WriteLn(StdErr, 'olap : ', msg);
  Halt(2);
end;

{ ------------------------------------------------------------------------------------------------ mémoire, arènes }
{ Toute la mémoire du programme (colonnes chargées, arènes, vecteurs de travail) vient du système par zones alignées
  sur 2 Mio et signalées comme pages larges. }
function posix_memalign(memptr: PPointer; alignment, size: PtrUInt): cint; cdecl; external 'c';
function madvise(addr: Pointer; len: PtrUInt; advice: cint): cint; cdecl; external 'c';
function memcmp(a, b: Pointer; n: PtrUInt): cint; cdecl; external 'c';

function HugeAlloc(n: PtrUInt): Pointer;
begin
  n := (n + HUGE_PAGE - 1) and not PtrUInt(HUGE_PAGE - 1);
  if posix_memalign(@Result, HUGE_PAGE, n) <> 0 then
    Die('mémoire');
  madvise(Result, n, 14);  { MADV_HUGEPAGE }
end;

{ Une arène par fil : allocation par déplacement d'un pointeur, remise à zéro du pointeur à chaque exécution ; la
  mémoire est gardée d'une répétition à l'autre. }
type
  PArenaBlock = ^TArenaBlock;
  TArenaBlock = record  { 64 octets }
    next: PArenaBlock;
    cap, used: PtrUInt;
    pad: array[0..39] of Byte;
  end;
  TArena = record
    first, cur: PArenaBlock;
  end;

function ArenaAlloc(var a: TArena; n: PtrUInt): Pointer;
var
  b, nb: PArenaBlock;
  cap: PtrUInt;
begin
  n := (n + 63) and not PtrUInt(63);
  while true do
  begin
    b := a.cur;
    if (b <> nil) and (b^.used + n <= b^.cap) then
    begin
      Result := P8(b) + SizeOf(TArenaBlock) + b^.used;
      b^.used := b^.used + n;
      Exit;
    end;
    if (b <> nil) and (b^.next <> nil) and (b^.next^.cap >= n) then
    begin
      a.cur := b^.next;
      a.cur^.used := 0;
      Continue;
    end;
    cap := ARENA_BLOCK - SizeOf(TArenaBlock);
    if n > cap then
      cap := n;
    nb := HugeAlloc(SizeOf(TArenaBlock) + cap);
    nb^.cap := cap;
    nb^.used := 0;
    if b <> nil then
    begin
      nb^.next := b^.next;
      b^.next := nb;
    end
    else
    begin
      nb^.next := nil;
      a.first := nb;
    end;
    a.cur := nb;
  end;
end;

procedure ArenaReset(var a: TArena);
begin
  a.cur := a.first;
  if a.cur <> nil then
    a.cur^.used := 0;
end;

{ ------------------------------------------------------------------------------------------------ fils persistants }
{ Les fils sont créés une fois ; entre deux phases, chacun attend, bloqué, son événement. Le fil principal est le
  fil 0. }
type
  TTaskFn = procedure(tid: Int32);

var
  NT: Int32;
  poolFn: TTaskFn;
  poolGo: array[0..MAXT - 1] of PRTLEvent;
  poolDone: PRTLEvent;
  poolLock: TRTLCriticalSection;
  poolPending: Int32;

function Worker(arg: Pointer): PtrInt;
var
  tid: Int32;
begin
  tid := Int32(PtrInt(arg));
  while true do
  begin
    RTLEventWaitFor(poolGo[tid]);
    poolFn(tid);
    EnterCriticalSection(poolLock);
    Dec(poolPending);
    if poolPending = 0 then
      RTLEventSetEvent(poolDone);
    LeaveCriticalSection(poolLock);
  end;
  Result := 0;
end;

procedure PoolStart;
var
  i: Int32;
begin
  InitCriticalSection(poolLock);
  poolDone := RTLEventCreate;
  for i := 1 to NT - 1 do
  begin
    poolGo[i] := RTLEventCreate;
    BeginThread(@Worker, Pointer(PtrInt(i)));
  end;
end;

{ Exécute fn sur tous les fils et attend la fin de tous. }
procedure Run(fn: TTaskFn);
var
  i: Int32;
begin
  if NT > 1 then
  begin
    poolFn := fn;
    poolPending := NT - 1;
    for i := 1 to NT - 1 do
      RTLEventSetEvent(poolGo[i]);
  end;
  fn(0);
  if NT > 1 then
    RTLEventWaitFor(poolDone);
end;

{ Compteur de morceaux partagé : la seule opération atomique. }
var
  ctrNext, ctrN: Int64;

procedure CounterSet(n: Int64);
begin
  ctrNext := 0;
  ctrN := n;
end;

function Take: Int64; inline;
begin
  Result := InterLockedExchangeAdd64(ctrNext, 1);
  if Result >= ctrN then
    Result := -1;
end;

{ ------------------------------------------------------------------------------------------------ colonnes }
type
  TEntry = record  { une entrée du répertoire des blocs : 48 octets }
    min, max: Int64;
    data_off, aux_off: QWord;
    width, count, enc, par: UInt32;
  end;
  PEntry = ^TEntry;
  TCol = record
    base: P8;
    size, nrows, nblocks, aux_count: QWord;
    kind, vtype: UInt32;
    dir: PEntry;
    data: PU64;
    aux: P8;
  end;
  PCol = ^TCol;

var
  DataDir: AnsiString;

function ColOpen(const table, name: AnsiString): TCol;
var
  f: file;
  off, n, got: Int64;
begin
  Assign(f, DataDir + '/' + table + '/' + name + '.msc');
  {$I-}
  FileMode := 0;
  Reset(f, 1);
  {$I+}
  if IOResult <> 0 then
    Die('ouverture de ' + table + '/' + name);
  Result.size := FileSize(f);
  Result.base := HugeAlloc(Result.size + 64);  { la colonne est lue en entier : données chaudes, en pages larges }
  off := 0;
  while off < Int64(Result.size) do
  begin
    n := Int64(Result.size) - off;
    if n > 1 shl 30 then
      n := 1 shl 30;
    BlockRead(f, (Result.base + off)^, n, got);
    if got <= 0 then
      Die('lecture');
    off := off + got;
  end;
  Close(f);
  FillChar((Result.base + Result.size)^, 64, 0);
  if PU32(Result.base)^ <> $3243534D then  { « MSC2 » }
    Die('format');
  Result.kind := PU32(Result.base + 4)^;
  Result.vtype := PU32(Result.base + 8)^;
  if PU32(Result.base + 12)^ <> BLOCK then
    Die('taille de bloc');
  Result.nrows := PU64(Result.base + 16)^;
  Result.nblocks := PU64(Result.base + 24)^;
  Result.dir := PEntry(Result.base + PU64(Result.base + 32)^);
  Result.data := PU64(Result.base + PU64(Result.base + 40)^);
  Result.aux := Result.base + PU64(Result.base + 48)^;
  Result.aux_count := PU64(Result.base + 56)^;
end;

function BlockWords(const c: TCol; b: Int64): PU64; inline;
begin
  Result := c.data + c.dir[b].data_off div 8;
end;

{ Octets d'une entrée de dictionnaire : ils suivent la table des positions. }
function DictEntry(const c: TCol; code: UInt32; out len: UInt32): P8;
var
  pos: PU32;
begin
  pos := PU32(c.aux + 4 * QWord(code));
  len := pos[1] - pos[0];
  Result := c.aux + 4 * (c.aux_count + 1) + pos[0];
end;

{ ------------------------------------------------------------------------------------------------ décodage }
{ Une routine par largeur, engendrée par gen_unpack.pas : un groupe de 64 valeurs occupe « largeur » mots. }
{$I unpack_gen.inc}

{ Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute base ; écrit des groupes entiers de 64. }
procedure UnpackBits(inp: PU64; w, n, base: UInt32; outp: P32);
var
  i: UInt32;
begin
  if w = 0 then
  begin
    for i := 0 to n - 1 do
      outp[i] := Int32(base);
    Exit;
  end;
  UNPACK_FN[w](inp, outp, n, base);
end;

{ Les mêmes valeurs aux positions pos (rangs à partir du mot inp), dans l'ordre : outp[i] est celle de pos[i]. Elles
  sont d'abord écrites dans un tableau local, puis recopiées : le compilateur sait qu'un tableau local ne recouvre ni
  l'entrée ni les positions, ce que le langage ne peut pas lui dire de outp. }
procedure SelBits(inp: PU64; w, base: UInt32; pos: P32; n: UInt32; outp: P32);
var
  sh, m: UInt32;
  i: Int32;
  mask, bit, idx, v: QWord;
  buf: array[0..VEC - 1] of Int32;
begin
  if w = 0 then
  begin
    for i := 0 to Int32(n) - 1 do
      outp[i] := Int32(base);
    Exit;
  end;
  mask := (QWord(1) shl w) - 1;
  while n > 0 do
  begin
    m := n;
    if m > VEC then
      m := VEC;
    for i := 0 to Int32(m) - 1 do
    begin
      bit := QWord(pos[i]) * w;
      idx := bit shr 6;
      sh := bit and 63;
      v := (inp[idx] shr sh) or ((inp[idx + 1] shl 1) shl (63 - sh));
      buf[i] := Int32(UInt32(v and mask) + base);
    end;
    Move(buf, outp^, m * SizeOf(Int32));
    pos := pos + m;
    outp := outp + m;
    n := n - m;
  end;
end;

{ Dictionnaire : chaque code devient sa valeur. }
procedure DictMap(dict: P32; outp: P32; n: UInt32);
var
  i: Int32;
begin
  for i := 0 to Int32(n) - 1 do
    outp[i] := dict[UInt32(outp[i])];
end;

{ Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon. }
procedure FillRuns(marks: PU32; val: P32; fin: PU32; start, n: UInt32; outp: P32);
var
  r, row, e, last: UInt32;
  v: Int32;
begin
  last := start + n;
  r := marks[start div STEP];
  row := start;
  while row < last do
  begin
    e := fin[r];
    if e > last then
      e := last;
    v := val[r];
    while row < e do
    begin
      outp[row - start] := v;
      Inc(row);
    end;
    Inc(r);
  end;
end;

{ Deltas : outp porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon. }
procedure PrefixSum(outp: P32; n: UInt32; first: Int32);
var
  i: Int32;
  v: UInt32;
begin
  v := UInt32(first);
  outp[0] := first;
  for i := 1 to Int32(n) - 1 do
  begin
    v := v + UInt32(outp[i]);
    outp[i] := Int32(v);
  end;
end;

{ Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de STEP si le bloc est en plages ou en
  deltas). Hors plages, écrit des groupes entiers de 64. }
procedure Unpack(const c: TCol; b: Int64; start, n: UInt32; outp: P32);
var
  e: PEntry;
  inp: PU64;
  w, o, m, dmin: UInt32;
  marks: PU32;
  first: P32;
begin
  e := @c.dir[b];
  inp := BlockWords(c, b);
  w := e^.width;
  case e^.enc of
    ENC_FOR:
      UnpackBits(inp + QWord(start div 64) * w, w, n, UInt32(e^.min), outp);
    ENC_DICT:  { le dictionnaire, complété à un mot, puis les codes }
      begin
        UnpackBits(inp + (e^.par + 1) div 2 + QWord(start div 64) * w, w, n, 0, outp);
        DictMap(P32(inp), outp, n);
      end;
    ENC_RLE:  { jalons, valeurs, fins }
      begin
        marks := PU32(inp);
        FillRuns(marks, P32(marks + BLOCK div STEP), marks + BLOCK div STEP + e^.par, start, n, outp);
      end;
  else  { deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts }
    begin
      first := P32(inp);
      dmin := UInt32(first[BLOCK div STEP]);
      inp := inp + (BLOCK div STEP + 2) div 2;
      o := 0;
      while o < n do  { vecteur par vecteur : chacun repart de son jalon }
      begin
        m := n - o;
        if m > STEP then
          m := STEP;
        UnpackBits(inp + QWord((start + o) div 64) * w, w, m, dmin, outp + o);
        PrefixSum(outp + o, m, first[(start + o) div STEP]);
        o := o + STEP;
      end;
    end;
  end;
end;

{ Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : outp[i] est celle de pos[i].
  Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp. }
procedure UnpackSel(const c: TCol; b: Int64; pos: P32; n: UInt32; outp, tmp: P32);
var
  e: PEntry;
  inp: PU64;
  i: Int32;
  p, v, cur, m: UInt32;
begin
  e := @c.dir[b];
  inp := BlockWords(c, b);
  if e^.enc = ENC_FOR then
    SelBits(inp, e^.width, UInt32(e^.min), pos, n, outp)
  else if e^.enc = ENC_DICT then
  begin
    SelBits(inp + (e^.par + 1) div 2, e^.width, 0, pos, n, outp);
    DictMap(P32(inp), outp, n);
  end
  else
  begin
    cur := High(UInt32);
    for i := 0 to Int32(n) - 1 do
    begin
      p := UInt32(pos[i]);
      v := p div STEP;
      if v <> cur then
      begin
        cur := v;
        m := e^.count - v * STEP;
        if m > STEP then
          m := STEP;
        Unpack(c, b, v * STEP, m, tmp);
      end;
      outp[i] := tmp[p mod STEP];
    end;
  end;
end;

{ ------------------------------------------------------------------------------------------------ hachage }
function Hash64(k: QWord): QWord; inline;
begin
  k := k * HK1;
  Result := k xor (k shr 32);
end;

{ Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin). }
function HashBytes(p: P8; n: UInt32): QWord; inline;
var
  h1, h2, h: QWord;
begin
  h1 := HK1 xor n;
  h2 := HK2;
  while n >= 16 do
  begin
    h1 := (RolQWord(h1, 5) xor PU64(p)^) * HK1;
    h2 := (RolQWord(h2, 5) xor PU64(p + 8)^) * HK2;
    p := p + 16;
    n := n - 16;
  end;
  if n >= 8 then
  begin
    h1 := (RolQWord(h1, 5) xor PU64(p)^) * HK1;
    p := p + 8;
    n := n - 8;
  end;
  if n > 0 then
    h2 := (RolQWord(h2, 5) xor (PU64(p)^ and ((QWord(1) shl (8 * n)) - 1))) * HK2;
  h := (h1 xor RolQWord(h2, 32)) * HK1;
  h := h xor (h shr 32);
  if h = 0 then
    h := 1;  { 0 marque une case vide }
  Result := h;
end;

function PartOf(h: QWord): UInt32; inline;
begin
  Result := h shr (64 - PBITS);
end;

{ ------------------------------------------------------------------------------------------------ table de hachage }
{ Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case ; doublement
  quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide. }
type
  TCell = record
    key, val: Int64;
  end;
  PCell = ^TCell;
  TMap = record
    cells: PCell;
    mask, count: QWord;
    arena: ^TArena;
  end;

procedure MapInit(var m: TMap; var a: TArena; cap: QWord);
begin
  m.arena := @a;
  m.mask := cap - 1;
  m.count := 0;
  m.cells := ArenaAlloc(a, cap * SizeOf(TCell));
  FillChar(m.cells^, cap * SizeOf(TCell), $FF);
end;

function Pow2For(n: QWord): QWord;  { capacité pour n clés : au moins le double, 16 au moins }
begin
  Result := 16;
  while Result < 2 * n do
    Result := Result * 2;
end;

{ Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés. }
function Pow2Start(n: QWord): QWord;
begin
  Result := Pow2For(n div 8);
end;

function MapFindH(const m: TMap; key: Int64; h: QWord): PCell; inline;  { h : Hash64 de la clé }
var
  i: QWord;
  c: PCell;
begin
  i := h and m.mask;
  while true do
  begin
    c := @m.cells[i];
    if c^.key = key then
      Exit(c);
    if c^.key = -1 then
      Exit(nil);
    i := (i + 1) and m.mask;
  end;
end;

function MapFind(const m: TMap; key: Int64): PCell; inline;
begin
  Result := MapFindH(m, key, Hash64(QWord(key)));
end;

procedure MapGrow(var m: TMap);
var
  old: TMap;
  i, j: QWord;
begin
  old := m;
  MapInit(m, old.arena^, 2 * (old.mask + 1));
  for j := 0 to old.mask do
    if old.cells[j].key <> -1 then
    begin
      i := Hash64(QWord(old.cells[j].key)) and m.mask;
      while m.cells[i].key <> -1 do
        i := (i + 1) and m.mask;
      m.cells[i] := old.cells[j];
    end;
  m.count := old.count;
end;

{ Rend la case de la clé, créée avec la valeur 0 si elle manquait (fresh le dit). }
function MapUpsert(var m: TMap; key: Int64; out fresh: Boolean): PCell; inline;
var
  i: QWord;
  c: PCell;
begin
  if (m.count + 1) * 2 > m.mask + 1 then
    MapGrow(m);
  i := Hash64(QWord(key)) and m.mask;
  while true do
  begin
    c := @m.cells[i];
    if c^.key = key then
    begin
      fresh := false;
      Exit(c);
    end;
    if c^.key = -1 then
    begin
      c^.key := key;
      c^.val := 0;
      Inc(m.count);
      fresh := true;
      Exit(c);
    end;
    i := (i + 1) and m.mask;
  end;
end;

{ Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
  64 bits. Un refus est sûr ; une acceptation se confirme dans la table. }
type
  TBloom = record
    bits: PU64;
    mask: QWord;
  end;

procedure BloomInit(var f: TBloom; var a: TArena; nkeys: QWord);
var
  words: QWord;
begin
  words := 64;
  while words * 4 < nkeys do
    words := words * 2;
  f.bits := ArenaAlloc(a, words * 8);
  FillChar(f.bits^, words * 8, 0);
  f.mask := words - 1;
end;

function BloomBits(h: QWord): QWord; inline;
begin
  Result := (QWord(1) shl (h and 63)) or (QWord(1) shl ((h shr 6) and 63));
end;

procedure BloomAdd(var f: TBloom; h: QWord); inline;
begin
  f.bits[(h shr 12) and f.mask] := f.bits[(h shr 12) and f.mask] or BloomBits(h);
end;

function BloomTest(const f: TBloom; h: QWord): Boolean; inline;
var
  m: QWord;
begin
  m := BloomBits(h);
  Result := (f.bits[(h shr 12) and f.mask] and m) = m;
end;

{ Même table pour des clés faites d'un entier et d'une chaîne : la case garde le hachage, l'entier, la position et
  la longueur de la chaîne, et un compte. Hachage nul : case vide. }
type
  TSCell = record
    hash: QWord;
    ikey: Int64;
    ref: QWord;
    len, count: UInt32;
  end;
  PSCell = ^TSCell;
  TSMap = record
    cells: PSCell;
    mask, n: QWord;
    arena: ^TArena;
    bytes: P8;
  end;

procedure SMapInit(var m: TSMap; var a: TArena; cap: QWord; bytes: P8);
begin
  m.arena := @a;
  m.mask := cap - 1;
  m.n := 0;
  m.bytes := bytes;
  m.cells := ArenaAlloc(a, cap * SizeOf(TSCell));
  FillChar(m.cells^, cap * SizeOf(TSCell), 0);
end;

procedure SMapGrow(var m: TSMap);
var
  old: TSMap;
  i, j: QWord;
begin
  old := m;
  SMapInit(m, old.arena^, 2 * (old.mask + 1), old.bytes);
  for j := 0 to old.mask do
    if old.cells[j].hash <> 0 then
    begin
      i := old.cells[j].hash and m.mask;
      while m.cells[i].hash <> 0 do
        i := (i + 1) and m.mask;
      m.cells[i] := old.cells[j];
    end;
  m.n := old.n;
end;

{ Égalité de n octets. À partir de 32 octets : memcmp de la bibliothèque C, comme la référence. En dessous : par mots
  de 8 octets, le dernier masqué (8 octets lisibles après la fin), sans appel. }
function Same(p, q: P8; n: UInt32): Boolean; inline;
begin
  if n >= 32 then
    Exit(memcmp(p, q, n) = 0);
  while n >= 8 do
  begin
    if PU64(p)^ <> PU64(q)^ then
      Exit(false);
    p := p + 8;
    q := q + 8;
    n := n - 8;
  end;
  Result := (n = 0) or (((PU64(p)^ xor PU64(q)^) and ((QWord(1) shl (8 * n)) - 1)) = 0);
end;

procedure SMapAdd(var m: TSMap; hash: QWord; ikey: Int64; ref: QWord; len: UInt32); inline;
var
  i: QWord;
  c: PSCell;
begin
  if (m.n + 1) * 2 > m.mask + 1 then
    SMapGrow(m);
  i := hash and m.mask;
  while true do
  begin
    c := @m.cells[i];
    if (c^.hash = hash) and (c^.ikey = ikey) and (c^.len = len)
      and Same(m.bytes + c^.ref, m.bytes + ref, len) then
    begin
      Inc(c^.count);
      Exit;
    end;
    if c^.hash = 0 then
    begin
      c^.hash := hash;
      c^.ikey := ikey;
      c^.ref := ref;
      c^.len := len;
      c^.count := 1;
      Inc(m.n);
      Exit;
    end;
    i := (i + 1) and m.mask;
  end;
end;

{ ------------------------------------------------------------------------------------------------ sélection, T1 }
type
  TAgg1 = record  { un groupe de T1 }
    qty, base, disc_price, charge, disc, count: Int64;
    pad: array[0..1] of Int64;
  end;
  PAgg1 = ^TAgg1;

{ Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises ; sans branchement. Les compteurs
  sont de 32 bits, comme les positions : ramener un compteur de 64 bits à 32 bits le fait lire par moitiés. }
function SelBetween(v: P32; n: UInt32; lo, hi: Int32; base: UInt32; pos: P32): UInt32;
var
  i, k: UInt32;
begin
  k := 0;
  i := 0;
  while i < n do
  begin
    pos[k] := Int32(base + i);
    k := k + UInt32(Ord(v[i] >= lo) and Ord(v[i] <= hi));
    Inc(i);
  end;
  Result := k;
end;

{ Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi. }
function KeepBetween(v, pos_in, pay_in: P32; n: UInt32; lo, hi: Int32; pos_out, pay_out: P32): UInt32;
var
  i, k: UInt32;
begin
  k := 0;
  i := 0;
  while i < n do
  begin
    pos_out[k] := pos_in[i];
    pay_out[k] := pay_in[i];
    k := k + UInt32(Ord(v[i] >= lo) and Ord(v[i] <= hi));
    Inc(i);
  end;
  Result := k;
end;

{ Les trois primitives de T1 sur un vecteur : prix remisé, prix taxé, groupe. }
procedure T1Expr(n: UInt32; ext, disc, tax, rf, ls: P32; x, y: P64; g: P32);
var
  i: PtrInt;
begin
  for i := 0 to PtrInt(n) - 1 do
    x[i] := Int64(ext[i]) * (100 - disc[i]);
  for i := 0 to PtrInt(n) - 1 do
    y[i] := x[i] * (100 + tax[i]);
  for i := 0 to PtrInt(n) - 1 do
    g[i] := rf[i] * 2 + ls[i];
end;

{ Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes ; ship non nul : seules comptent les
  lignes dont la date ne dépasse pas cut (vecteur de sélection dans sel). }
procedure T1Aggregate(agg: PAgg1; grp, qty, ext, disc: P32; dp, ch: P64; ship: P32; cut: Int32; n: UInt32; sel: P32);
var
  i, j, k: PtrInt;
  g: PAgg1;
begin
  if ship = nil then
  begin
    for i := 0 to PtrInt(n) - 1 do
    begin
      g := @agg[grp[i]];
      g^.qty := g^.qty + qty[i];
      g^.base := g^.base + ext[i];
      g^.disc_price := g^.disc_price + dp[i];
      g^.charge := g^.charge + ch[i];
      g^.disc := g^.disc + disc[i];
      Inc(g^.count);
    end;
  end
  else
  begin
    k := SelBetween(ship, n, Low(Int32), cut, 0, sel);
    for j := 0 to k - 1 do
    begin
      i := sel[j];
      g := @agg[grp[i]];
      g^.qty := g^.qty + qty[i];
      g^.base := g^.base + ext[i];
      g^.disc_price := g^.disc_price + dp[i];
      g^.charge := g^.charge + ch[i];
      g^.disc := g^.disc + disc[i];
      Inc(g^.count);
    end;
  end;
end;

{ ------------------------------------------------------------------------------------------------ partitions }
{ Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène. }
type
  PPChunk = ^TPChunk;
  TPChunk = record  { 64 octets }
    next: PPChunk;
    used, pad: UInt32;
    fill: array[0..47] of Byte;
  end;
  TParts = record
    cur, lim: array[0..NPART - 1] of P8;
    head, tail: array[0..NPART - 1] of PPChunk;
    tsize: UInt32;
    arena: ^TArena;
  end;

procedure PartsInit(var p: TParts; var a: TArena; tsize: UInt32);
begin
  FillChar(p, SizeOf(p), 0);
  p.tsize := tsize;
  p.arena := @a;
end;

function PartsChunk(var p: TParts; k: UInt32): P8;
var
  c: PPChunk;
begin
  c := ArenaAlloc(p.arena^, SizeOf(TPChunk) + CHUNK);
  c^.next := nil;
  c^.used := 0;
  if p.tail[k] <> nil then
  begin
    p.tail[k]^.used := p.cur[k] - P8(p.tail[k] + 1);
    p.tail[k]^.next := c;
  end
  else
    p.head[k] := c;
  p.tail[k] := c;
  p.cur[k] := P8(c + 1);
  p.lim[k] := p.cur[k] + CHUNK div p.tsize * p.tsize;
  Result := p.cur[k];
end;

function PartsPush(var p: TParts; k: UInt32): Pointer; inline;
var
  t: P8;
begin
  t := p.cur[k];
  if t = p.lim[k] then
    t := PartsChunk(p, k);
  p.cur[k] := t + p.tsize;
  Result := t;
end;

procedure PartsClose(var p: TParts);
var
  k: UInt32;
begin
  for k := 0 to NPART - 1 do
    if p.tail[k] <> nil then
      p.tail[k]^.used := p.cur[k] - P8(p.tail[k] + 1);
end;

{ ------------------------------------------------------------------------------------------------ état des fils }
type
  TScratch = record
    a, b, c, d, e, f, g, sel, sel2, sel3, pos: array[0..VEC - 1] of Int32;
    tmp: array[0..STEP - 1] of Int32;
    x, y: array[0..VEC - 1] of Int64;
    h: array[0..VEC - 1] of QWord;
    len, rows: array[0..BLOCK - 1] of Int32;
  end;
  PScratch = ^TScratch;

var
  arena: array[0..MAXT - 1] of TArena;
  scratch: array[0..MAXT - 1] of PScratch;
  parts, parts2: array[0..MAXT - 1] of TParts;

function PartsCount(k: UInt32): QWord;
var
  t: Int32;
  c: PPChunk;
begin
  Result := 0;
  for t := 0 to NT - 1 do
  begin
    c := parts[t].head[k];
    while c <> nil do
    begin
      Result := Result + c^.used div parts[t].tsize;
      c := c^.next;
    end;
  end;
end;

{ Liste d'entiers de 64 bits dans une arène. }
type
  TList = record
    v: P64;
    n, cap: QWord;
    a: ^TArena;
  end;

procedure ListInit(var l: TList; var a: TArena);
begin
  l.v := nil;
  l.n := 0;
  l.cap := 0;
  l.a := @a;
end;

procedure ListPush(var l: TList; x: Int64); inline;
var
  cap: QWord;
  v: P64;
begin
  if l.n = l.cap then
  begin
    if l.cap > 0 then
      cap := 2 * l.cap
    else
      cap := 1024;
    v := ArenaAlloc(l.a^, cap * 8);
    if l.n > 0 then
      Move(l.v^, v^, l.n * 8);
    l.v := v;
    l.cap := cap;
  end;
  l.v[l.n] := x;
  Inc(l.n);
end;

{ ------------------------------------------------------------------------------------------------ résultat }
var
  res: P8;
  resLen, resCap: PtrUInt;

procedure OutBytes(p: Pointer; n: PtrUInt);
begin
  if resLen + n > resCap then
  begin
    resCap := 2 * (resLen + n) + 4096;
    ReallocMem(res, resCap);
  end;
  Move(p^, (res + resLen)^, n);
  resLen := resLen + n;
end;

procedure OutStr(const s: AnsiString);
begin
  OutBytes(PAnsiChar(s), Length(s));
end;

function Fnv1a(p: P8; n: PtrUInt): QWord;
var
  i: PtrUInt;
begin
  Result := QWord($CBF29CE484222325);
  if n > 0 then
    for i := 0 to n - 1 do
      Result := (Result xor p[i]) * QWord($100000001B3);
end;

{ ------------------------------------------------------------------------------------------------ dates }
function DaysFromCivil(y, m, d: Int32): Int32;  { jours depuis le 1er janvier 1970 }
var
  era, yoe, doy, doe: Int32;
begin
  if m <= 2 then
    y := y - 1;
  if y >= 0 then
    era := y div 400
  else
    era := (y - 399) div 400;
  yoe := y - era * 400;
  if m > 2 then
    doy := (153 * (m - 3) + 2) div 5 + d - 1
  else
    doy := (153 * (m + 9) + 2) div 5 + d - 1;
  doe := yoe * 365 + yoe div 4 - yoe div 100 + doy;
  Result := era * 146097 + doe - 719468;
end;

var
  yearStart: array[0..199] of Int32;  { premier jour de chaque année à partir de 1970 }

function YearOf(days: Int32): Int32; inline;
var
  y: Int32;
begin
  y := days div 366;
  while yearStart[y + 1] <= days do
    Inc(y);
  Result := 1970 + y;
end;

{ ------------------------------------------------------------------------------------------------ sous-chaînes }
{ Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
  d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
  l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans une
  ligne, et une ligne compte une fois. }
const
  ONES = QWord($0101010101010101);
  HIGHS = QWord($8080808080808080);

function ZeroBytes(x: QWord): QWord; inline;  { bit de poids fort de chaque octet nul de x, exactement }
begin
  Result := not (((x and not HIGHS) + not HIGHS) or x) and HIGHS;
end;

function SearchBlock(buf: P8; nbytes: QWord; len: P32; needle: P8; m: UInt32; rows: P32): UInt32;
var
  r, k: UInt32;
  row_end, first, last, stop, i, j, cand, next, at: QWord;
begin
  r := 0;
  k := 0;
  if nbytes > 0 then
    row_end := len[0]
  else
    row_end := 0;
  first := ONES * needle[0];
  last := ONES * needle[m - 1];
  if nbytes >= m then
    stop := nbytes - m + 1  { positions de départ possibles : [0, stop) }
  else
    stop := 0;
  i := 0;
  while i < stop do
  begin
    cand := 0;
    while i + 8 <= stop do  { boucle serrée sur les mots sans candidate }
    begin
      cand := ZeroBytes((PU64(buf + i)^ xor first) or (PU64(buf + i + m - 1)^ xor last));
      if cand <> 0 then
        Break;
      i := i + 8;
    end;
    if cand = 0 then  { fin du bloc : moins de 8 positions, octet par octet }
    begin
      j := i;
      while j < stop do
      begin
        if (buf[j] = needle[0]) and (buf[j + m - 1] = needle[m - 1]) then
          cand := cand or (QWord($80) shl (8 * (j - i)));
        Inc(j);
      end;
    end;
    next := i + 8;
    while cand <> 0 do
    begin
      at := i + (BsfQWord(cand) shr 3);
      cand := cand and (cand - 1);
      if CompareByte((buf + at + 1)^, (needle + 1)^, m - 2) <> 0 then
        Continue;
      while row_end <= at do
      begin
        Inc(r);
        row_end := row_end + QWord(len[r]);
      end;
      if at + m <= row_end then  { la suite de la ligne est sautée }
      begin
        rows[k] := r;
        Inc(k);
        next := row_end;
        Break;
      end;
    end;
    i := next;
  end;
  Result := k;
end;

{ Longueurs d'un bloc de chaînes (dans len) ; rend le nombre de ses octets. }
function BlockLengths(const c: TCol; b: Int64; len: P32): QWord;
var
  n: UInt32;
  i: PtrInt;
begin
  n := c.dir[b].count;
  Unpack(c, b, 0, n, len);
  Result := 0;
  for i := 0 to PtrInt(n) - 1 do
    Result := Result + QWord(len[i]);
end;

{ ------------------------------------------------------------------------------------------------ dix premiers }
type
  TTop = record
    count, len: UInt32;
    ikey: Int64;
    ref: QWord;
  end;
  TTop10 = record
    t: array[0..9] of TTop;
    n: Int32;
  end;

var
  topBytes: P8;

function TopBefore(const a, b: TTop): Boolean;  { ordre : compte décroissant, entier croissant, chaîne croissante }
var
  n: UInt32;
  c: SizeInt;
begin
  if a.count <> b.count then
    Exit(a.count > b.count);
  if a.ikey <> b.ikey then
    Exit(a.ikey < b.ikey);
  if a.len < b.len then
    n := a.len
  else
    n := b.len;
  c := CompareByte((topBytes + a.ref)^, (topBytes + b.ref)^, n);
  if c <> 0 then
    Result := c < 0
  else
    Result := a.len < b.len;
end;

procedure TopAdd(var t: TTop10; const x: TTop);
var
  i: Int32;
begin
  if (t.n = 10) and not TopBefore(x, t.t[9]) then
    Exit;
  if t.n < 10 then
  begin
    i := t.n;
    Inc(t.n);
  end
  else
    i := 9;
  while (i > 0) and TopBefore(x, t.t[i - 1]) do
  begin
    t.t[i] := t.t[i - 1];
    Dec(i);
  end;
  t.t[i] := x;
end;

{ ================================================================================================ T1 (TPC-H Q1) }
var
  t1_ship, t1_rf, t1_ls, t1_qty, t1_ext, t1_disc, t1_tax: TCol;
  t1_cut: Int32;
  t1_agg: array[0..MAXT - 1, 0..5] of TAgg1;

procedure T1Task(tid: Int32);
var
  s: PScratch;
  agg: array[0..5] of TAgg1;
  b: Int64;
  e: PEntry;
  st, n: UInt32;
  whole: Boolean;
  ship: P32;
begin
  s := scratch[tid];
  FillChar(agg, SizeOf(agg), 0);
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    e := @t1_ship.dir[b];
    if e^.min > t1_cut then
      Continue;  { bloc exclu par sa carte de zones }
    whole := e^.max <= t1_cut;  { bloc retenu en entier : le filtre n'est pas évalué }
    st := 0;
    while st < e^.count do
    begin
      n := e^.count - st;
      if n > VEC then
        n := VEC;
      Unpack(t1_rf, b, st, n, @s^.a[0]);
      Unpack(t1_ls, b, st, n, @s^.b[0]);
      Unpack(t1_qty, b, st, n, @s^.c[0]);
      Unpack(t1_ext, b, st, n, @s^.d[0]);
      Unpack(t1_disc, b, st, n, @s^.e[0]);
      Unpack(t1_tax, b, st, n, @s^.f[0]);
      T1Expr(n, @s^.d[0], @s^.e[0], @s^.f[0], @s^.a[0], @s^.b[0], @s^.x[0], @s^.y[0], @s^.g[0]);
      ship := nil;
      if not whole then
      begin
        Unpack(t1_ship, b, st, n, @s^.pos[0]);
        ship := @s^.pos[0];
      end;
      T1Aggregate(@agg[0], @s^.g[0], @s^.c[0], @s^.d[0], @s^.e[0], @s^.x[0], @s^.y[0], ship, t1_cut, n, @s^.sel[0]);
      st := st + VEC;
    end;
  end;
  Move(agg, t1_agg[tid], SizeOf(agg));
end;

procedure T1Open;
begin
  t1_ship := ColOpen('lineitem', 'l_shipdate');
  t1_rf := ColOpen('lineitem', 'l_returnflag');
  t1_ls := ColOpen('lineitem', 'l_linestatus');
  t1_qty := ColOpen('lineitem', 'l_quantity');
  t1_ext := ColOpen('lineitem', 'l_extendedprice');
  t1_disc := ColOpen('lineitem', 'l_discount');
  t1_tax := ColOpen('lineitem', 'l_tax');
  t1_cut := DaysFromCivil(1998, 9, 2);
end;

procedure T1Run;
var
  g, t: Int32;
  a: TAgg1;
  x: PAgg1;
  n1, n2: UInt32;
  rf, ls: P8;
begin
  CounterSet(t1_ship.nblocks);
  Run(@T1Task);
  for g := 0 to 5 do
  begin
    FillChar(a, SizeOf(a), 0);
    for t := 0 to NT - 1 do
    begin
      x := @t1_agg[t, g];
      a.qty := a.qty + x^.qty;
      a.base := a.base + x^.base;
      a.disc_price := a.disc_price + x^.disc_price;
      a.charge := a.charge + x^.charge;
      a.disc := a.disc + x^.disc;
      a.count := a.count + x^.count;
    end;
    if a.count = 0 then
      Continue;
    rf := DictEntry(t1_rf, g div 2, n1);
    ls := DictEntry(t1_ls, g mod 2, n2);
    OutBytes(rf, n1);
    OutStr('|');
    OutBytes(ls, n2);
    OutStr('|' + IntToStr(a.qty) + '|' + IntToStr(a.base) + '|' + IntToStr(a.disc_price) + '|' + IntToStr(a.charge)
      + '|' + IntToStr(a.disc) + '|' + IntToStr(a.count) + #10);
  end;
end;

{ ================================================================================================ T6 (TPC-H Q6) }
var
  t6_ship, t6_disc, t6_qty, t6_ext: TCol;
  t6_lo, t6_hi: Int32;
  t6_sum: array[0..MAXT - 1, 0..7] of Int64;

procedure T6Task(tid: Int32);
var
  s: PScratch;
  sum, b: Int64;
  e: PEntry;
  st, n, k, k2, k3: UInt32;
  i: PtrInt;
begin
  s := scratch[tid];
  sum := 0;
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    e := @t6_ship.dir[b];
    if (e^.max < t6_lo) or (e^.min >= t6_hi) then
      Continue;
    st := 0;
    while st < e^.count do
    begin
      n := e^.count - st;
      if n > VEC then
        n := VEC;
      Unpack(t6_ship, b, st, n, @s^.a[0]);
      k := SelBetween(@s^.a[0], n, t6_lo, t6_hi - 1, st, @s^.pos[0]);
      st := st + VEC;
      if k = 0 then
        Continue;
      UnpackSel(t6_disc, b, @s^.pos[0], k, @s^.b[0], @s^.tmp[0]);
      k2 := KeepBetween(@s^.b[0], @s^.pos[0], @s^.b[0], k, 5, 7, @s^.sel[0], @s^.c[0]);
      if k2 = 0 then
        Continue;
      UnpackSel(t6_qty, b, @s^.sel[0], k2, @s^.d[0], @s^.tmp[0]);
      k3 := KeepBetween(@s^.d[0], @s^.sel[0], @s^.c[0], k2, Low(Int32), 2399, @s^.sel2[0], @s^.e[0]);
      if k3 = 0 then
        Continue;
      UnpackSel(t6_ext, b, @s^.sel2[0], k3, @s^.f[0], @s^.tmp[0]);
      for i := 0 to PtrInt(k3) - 1 do
        sum := sum + Int64(s^.f[i]) * s^.e[i];
    end;
  end;
  t6_sum[tid, 0] := sum;
end;

procedure T6Open;
begin
  t6_ship := ColOpen('lineitem', 'l_shipdate');
  t6_disc := ColOpen('lineitem', 'l_discount');
  t6_qty := ColOpen('lineitem', 'l_quantity');
  t6_ext := ColOpen('lineitem', 'l_extendedprice');
  t6_lo := DaysFromCivil(1994, 1, 1);
  t6_hi := DaysFromCivil(1995, 1, 1);
end;

procedure T6Run;
var
  sum: Int64;
  t: Int32;
begin
  CounterSet(t6_ship.nblocks);
  Run(@T6Task);
  sum := 0;
  for t := 0 to NT - 1 do
    sum := sum + t6_sum[t, 0];
  OutStr(IntToStr(sum) + #10);
end;

{ ================================================================================================ T9 (TPC-H Q9) }
{ 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
  2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
  4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
  5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
     commandes ; agrégat par nation et année. }
type
  TT9Tuple = record
    okey, nation: Int32;
    amount: Int64;
  end;
  PT9Tuple = ^TT9Tuple;
  TPair = record  { (commande, date) de T9 ; (commande, quantité) de T18 }
    key, val: Int32;
  end;
  PPair = ^TPair;

var
  t9_p_partkey, t9_p_name, t9_ps_partkey, t9_ps_suppkey, t9_ps_cost, t9_s_suppkey, t9_s_nationkey, t9_n_nationkey,
  t9_n_name, t9_l_partkey, t9_l_suppkey, t9_l_orderkey, t9_l_qty, t9_l_ext, t9_l_disc, t9_o_orderkey,
  t9_o_orderdate: TCol;
  l1, l2, l3, l4: array[0..MAXT - 1] of TList;  { listes des fils }
  t9_part, t9_ps, t9_supp: TMap;
  t9_agg: array[0..MAXT - 1] of TMap;
  t9_fpart: TBloom;

const
  GREEN: array[0..4] of AnsiChar = 'green';
  GOOGLE: array[0..5] of AnsiChar = 'google';

procedure T9PartTask(tid: Int32);
var
  s: PScratch;
  b: Int64;
  nbytes: QWord;
  k, i, n: UInt32;
  j: PtrInt;
begin
  s := scratch[tid];
  ListInit(l1[tid], arena[tid]);
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    nbytes := BlockLengths(t9_p_name, b, @s^.len[0]);
    k := SearchBlock(t9_p_name.aux + t9_p_name.dir[b].aux_off, nbytes, @s^.len[0], @GREEN[0], 5, @s^.rows[0]);
    i := 0;
    while i < k do
    begin
      n := k - i;
      if n > VEC then
        n := VEC;
      UnpackSel(t9_p_partkey, b, @s^.rows[i], n, @s^.a[0], @s^.tmp[0]);
      for j := 0 to PtrInt(n) - 1 do
        ListPush(l1[tid], s^.a[j]);
      i := i + VEC;
    end;
  end;
end;

{ Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans la table, derrière son filtre. }
function Semi(const f: TBloom; const m: TMap; key: P32; n, st: UInt32; pos, outp: P32): UInt32;
var
  i, k: UInt32;
  h: QWord;
begin
  k := 0;
  i := 0;
  while i < n do
  begin
    h := Hash64(QWord(Int64(key[i])));
    if BloomTest(f, h) and (MapFindH(m, key[i], h) <> nil) then
    begin
      pos[k] := Int32(st + i);
      outp[k] := key[i];
      Inc(k);
    end;
    Inc(i);
  end;
  Result := k;
end;

procedure T9PsTask(tid: Int32);
var
  s: PScratch;
  b: Int64;
  count, st, n, k: UInt32;
  i: PtrInt;
begin
  s := scratch[tid];
  ListInit(l1[tid], arena[tid]);
  ListInit(l2[tid], arena[tid]);
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    count := t9_ps_partkey.dir[b].count;
    st := 0;
    while st < count do
    begin
      n := count - st;
      if n > VEC then
        n := VEC;
      Unpack(t9_ps_partkey, b, st, n, @s^.a[0]);
      k := Semi(t9_fpart, t9_part, @s^.a[0], n, st, @s^.pos[0], @s^.b[0]);
      st := st + VEC;
      if k = 0 then
        Continue;
      UnpackSel(t9_ps_suppkey, b, @s^.pos[0], k, @s^.c[0], @s^.tmp[0]);
      UnpackSel(t9_ps_cost, b, @s^.pos[0], k, @s^.d[0], @s^.tmp[0]);
      for i := 0 to PtrInt(k) - 1 do
      begin
        ListPush(l1[tid], (Int64(s^.b[i]) shl 32) or s^.c[i]);
        ListPush(l2[tid], s^.d[i]);
      end;
    end;
  end;
end;

procedure T9LineTask(tid: Int32);
var
  s: PScratch;
  b, cost, nation: Int64;
  count, st, n, k: UInt32;
  i: PtrInt;
  t: PT9Tuple;
begin
  s := scratch[tid];
  PartsInit(parts[tid], arena[tid], SizeOf(TT9Tuple));
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    count := t9_l_partkey.dir[b].count;
    st := 0;
    while st < count do
    begin
      n := count - st;
      if n > VEC then
        n := VEC;
      Unpack(t9_l_partkey, b, st, n, @s^.a[0]);
      k := Semi(t9_fpart, t9_part, @s^.a[0], n, st, @s^.pos[0], @s^.b[0]);
      st := st + VEC;
      if k = 0 then
        Continue;
      UnpackSel(t9_l_suppkey, b, @s^.pos[0], k, @s^.c[0], @s^.tmp[0]);
      UnpackSel(t9_l_orderkey, b, @s^.pos[0], k, @s^.d[0], @s^.tmp[0]);
      UnpackSel(t9_l_qty, b, @s^.pos[0], k, @s^.e[0], @s^.tmp[0]);
      UnpackSel(t9_l_ext, b, @s^.pos[0], k, @s^.f[0], @s^.tmp[0]);
      UnpackSel(t9_l_disc, b, @s^.pos[0], k, @s^.g[0], @s^.tmp[0]);
      for i := 0 to PtrInt(k) - 1 do
      begin
        cost := MapFind(t9_ps, (Int64(s^.b[i]) shl 32) or s^.c[i])^.val;
        nation := MapFind(t9_supp, s^.c[i])^.val;
        t := PartsPush(parts[tid], PartOf(Hash64(QWord(Int64(s^.d[i])))));
        t^.okey := s^.d[i];
        t^.nation := nation;
        t^.amount := Int64(s^.f[i]) * (100 - s^.g[i]) - cost * s^.e[i];
      end;
    end;
  end;
  PartsClose(parts[tid]);
end;

procedure T9OrdersTask(tid: Int32);
var
  s: PScratch;
  b: Int64;
  count, st, n: UInt32;
  i: PtrInt;
  t: PPair;
begin
  s := scratch[tid];
  PartsInit(parts2[tid], arena[tid], SizeOf(TPair));
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    count := t9_o_orderkey.dir[b].count;
    st := 0;
    while st < count do
    begin
      n := count - st;
      if n > VEC then
        n := VEC;
      Unpack(t9_o_orderkey, b, st, n, @s^.a[0]);
      Unpack(t9_o_orderdate, b, st, n, @s^.b[0]);
      for i := 0 to PtrInt(n) - 1 do
        s^.h[i] := Hash64(QWord(Int64(s^.a[i])));
      for i := 0 to PtrInt(n) - 1 do
      begin
        t := PartsPush(parts2[tid], PartOf(s^.h[i]));
        t^.key := s^.a[i];
        t^.val := s^.b[i];
      end;
      st := st + VEC;
    end;
  end;
  PartsClose(parts2[tid]);
end;

procedure T9JoinTask(tid: Int32);
var
  agg: ^TMap;
  m: TMap;  { commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande }
  k, year: Int64;
  n, i, cnt, q: QWord;
  tu, src: PT9Tuple;
  od: PPair;
  next: P32;
  c: PCell;
  ch: PPChunk;
  t, j: Int32;
  fresh: Boolean;
begin
  agg := @t9_agg[tid];
  MapInit(agg^, arena[tid], 1024);
  while true do
  begin
    k := Take;
    if k < 0 then
      Break;
    n := PartsCount(k);
    if n = 0 then
      Continue;
    tu := ArenaAlloc(arena[tid], n * SizeOf(TT9Tuple));
    next := ArenaAlloc(arena[tid], n * SizeOf(Int32));
    MapInit(m, arena[tid], Pow2For(n));
    i := 0;
    for t := 0 to NT - 1 do
    begin
      ch := parts[t].head[k];
      while ch <> nil do
      begin
        src := PT9Tuple(ch + 1);
        cnt := ch^.used div SizeOf(TT9Tuple);
        q := 0;
        while q < cnt do
        begin
          c := MapUpsert(m, src[q].okey, fresh);
          tu[i] := src[q];
          if fresh then
            next[i] := -1
          else
            next[i] := Int32(c^.val);
          c^.val := Int64(i);
          Inc(i);
          Inc(q);
        end;
        ch := ch^.next;
      end;
    end;
    for t := 0 to NT - 1 do
    begin
      ch := parts2[t].head[k];
      while ch <> nil do
      begin
        od := PPair(ch + 1);
        cnt := ch^.used div SizeOf(TPair);
        q := 0;
        while q < cnt do
        begin
          c := MapFind(m, od[q].key);
          if c <> nil then
          begin
            year := YearOf(od[q].val);
            j := Int32(c^.val);
            while j >= 0 do
            begin
              c := MapUpsert(agg^, (Int64(tu[j].nation) shl 16) or year, fresh);
              c^.val := c^.val + tu[j].amount;
              j := next[j];
            end;
          end;
          Inc(q);
        end;
        ch := ch^.next;
      end;
    end;
  end;
end;

procedure T9Open;
begin
  t9_p_partkey := ColOpen('part', 'p_partkey');
  t9_p_name := ColOpen('part', 'p_name');
  t9_ps_partkey := ColOpen('partsupp', 'ps_partkey');
  t9_ps_suppkey := ColOpen('partsupp', 'ps_suppkey');
  t9_ps_cost := ColOpen('partsupp', 'ps_supplycost');
  t9_s_suppkey := ColOpen('supplier', 's_suppkey');
  t9_s_nationkey := ColOpen('supplier', 's_nationkey');
  t9_n_nationkey := ColOpen('nation', 'n_nationkey');
  t9_n_name := ColOpen('nation', 'n_name');
  t9_l_partkey := ColOpen('lineitem', 'l_partkey');
  t9_l_suppkey := ColOpen('lineitem', 'l_suppkey');
  t9_l_orderkey := ColOpen('lineitem', 'l_orderkey');
  t9_l_qty := ColOpen('lineitem', 'l_quantity');
  t9_l_ext := ColOpen('lineitem', 'l_extendedprice');
  t9_l_disc := ColOpen('lineitem', 'l_discount');
  t9_o_orderkey := ColOpen('orders', 'o_orderkey');
  t9_o_orderdate := ColOpen('orders', 'o_orderdate');
end;

type
  TT9Row = record
    name: P8;
    len: UInt32;
    year, sum: Int64;
  end;
  PT9Row = ^TT9Row;

function T9Before(const a, b: TT9Row): Boolean;  { nom de la nation, puis année décroissante }
var
  n: UInt32;
  c: SizeInt;
begin
  if a.len < b.len then
    n := a.len
  else
    n := b.len;
  c := CompareByte(a.name^, b.name^, n);
  if c <> 0 then
    Exit(c < 0);
  if a.len <> b.len then
    Exit(a.len < b.len);
  Result := a.year > b.year;
end;

procedure T9Run;
var
  a0: ^TArena;
  s: PScratch;
  n, i, j, nr, b: QWord;
  t: Int32;
  count, st, m: UInt32;
  q: PtrInt;
  fresh: Boolean;
  total, nat: TMap;
  c: PCell;
  rows: PT9Row;
  row: TT9Row;
begin
  a0 := @arena[0];
  s := scratch[0];
  CounterSet(t9_p_name.nblocks);
  Run(@T9PartTask);
  n := 0;
  for t := 0 to NT - 1 do
    n := n + l1[t].n;
  MapInit(t9_part, a0^, Pow2For(n));
  BloomInit(t9_fpart, a0^, n);
  for t := 0 to NT - 1 do
    if l1[t].n > 0 then
      for i := 0 to l1[t].n - 1 do
      begin
        MapUpsert(t9_part, l1[t].v[i], fresh);
        BloomAdd(t9_fpart, Hash64(QWord(l1[t].v[i])));
      end;
  CounterSet(t9_ps_partkey.nblocks);
  Run(@T9PsTask);
  n := 0;
  for t := 0 to NT - 1 do
    n := n + l1[t].n;
  MapInit(t9_ps, a0^, Pow2For(n));
  for t := 0 to NT - 1 do
    if l1[t].n > 0 then
      for i := 0 to l1[t].n - 1 do
        MapUpsert(t9_ps, l1[t].v[i], fresh)^.val := l2[t].v[i];
  MapInit(t9_supp, a0^, Pow2For(t9_s_suppkey.nrows));
  for b := 0 to t9_s_suppkey.nblocks - 1 do
  begin
    count := t9_s_suppkey.dir[b].count;
    st := 0;
    while st < count do
    begin
      m := count - st;
      if m > VEC then
        m := VEC;
      Unpack(t9_s_suppkey, b, st, m, @s^.a[0]);
      Unpack(t9_s_nationkey, b, st, m, @s^.b[0]);
      for q := 0 to PtrInt(m) - 1 do
        MapUpsert(t9_supp, s^.a[q], fresh)^.val := s^.b[q];
      st := st + VEC;
    end;
  end;
  CounterSet(t9_l_partkey.nblocks);
  Run(@T9LineTask);
  CounterSet(t9_o_orderkey.nblocks);
  Run(@T9OrdersTask);
  CounterSet(NPART);
  Run(@T9JoinTask);
  { fusion ; nation -> nom ; tri par nom puis année décroissante }
  MapInit(total, a0^, 1024);
  for t := 0 to NT - 1 do
    for j := 0 to t9_agg[t].mask do
      if t9_agg[t].cells[j].key <> -1 then
      begin
        c := MapUpsert(total, t9_agg[t].cells[j].key, fresh);
        c^.val := c^.val + t9_agg[t].cells[j].val;
      end;
  MapInit(nat, a0^, 64);
  Unpack(t9_n_nationkey, 0, 0, t9_n_nationkey.nrows, @s^.a[0]);
  Unpack(t9_n_name, 0, 0, t9_n_name.nrows, @s^.b[0]);
  for q := 0 to PtrInt(t9_n_nationkey.nrows) - 1 do
    MapUpsert(nat, s^.a[q], fresh)^.val := s^.b[q];
  rows := ArenaAlloc(a0^, (total.count + 1) * SizeOf(TT9Row));
  nr := 0;
  for j := 0 to total.mask do
    if total.cells[j].key <> -1 then
    begin
      row.name := DictEntry(t9_n_name, MapFind(nat, total.cells[j].key shr 16)^.val, row.len);
      row.year := total.cells[j].key and $FFFF;
      row.sum := total.cells[j].val;
      i := nr;  { tri par insertion : quelques centaines de lignes }
      while (i > 0) and T9Before(row, rows[i - 1]) do
      begin
        rows[i] := rows[i - 1];
        Dec(i);
      end;
      rows[i] := row;
      Inc(nr);
    end;
  if nr > 0 then
    for i := 0 to nr - 1 do
    begin
      OutBytes(rows[i].name, rows[i].len);
      OutStr('|' + IntToStr(rows[i].year) + '|' + IntToStr(rows[i].sum) + #10);
    end;
end;

{ ================================================================================================ T18 (TPC-H Q18) }
type
  TT18Row = record
    okey, cust, date, price, sum: Int64;
    name: P8;
    len: UInt32;
  end;
  PT18Row = ^TT18Row;

var
  t18_l_orderkey, t18_l_qty, t18_o_orderkey, t18_o_custkey, t18_o_orderdate, t18_o_totalprice, t18_c_custkey,
  t18_c_name: TCol;
  t18_big, t18_cust: TMap;
  t18_sums: array[0..MAXT - 1] of TMap;
  t18_fbig, t18_fcust: TBloom;

procedure T18ScatterTask(tid: Int32);  { lineitem réparti par commande }
var
  s: PScratch;
  b: Int64;
  count, st, n: UInt32;
  i: PtrInt;
  t: PPair;
begin
  s := scratch[tid];
  PartsInit(parts[tid], arena[tid], SizeOf(TPair));
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    count := t18_l_orderkey.dir[b].count;
    st := 0;
    while st < count do
    begin
      n := count - st;
      if n > VEC then
        n := VEC;
      Unpack(t18_l_orderkey, b, st, n, @s^.a[0]);
      Unpack(t18_l_qty, b, st, n, @s^.b[0]);
      for i := 0 to PtrInt(n) - 1 do
        s^.h[i] := Hash64(QWord(Int64(s^.a[i])));
      for i := 0 to PtrInt(n) - 1 do
      begin
        t := PartsPush(parts[tid], PartOf(s^.h[i]));
        t^.key := s^.a[i];
        t^.val := s^.b[i];
      end;
      st := st + VEC;
    end;
  end;
  PartsClose(parts[tid]);
end;

procedure T18AggTask(tid: Int32);  { une partition : somme par commande ; garde celles de plus de 300 unités }
var
  m: TMap;
  k: Int64;
  cnt, q, j: QWord;
  tu: PPair;
  c: PCell;
  ch: PPChunk;
  t: Int32;
  fresh: Boolean;
begin
  ListInit(l1[tid], arena[tid]);
  while true do
  begin
    k := Take;
    if k < 0 then
      Break;
    MapInit(m, arena[tid], Pow2Start(PartsCount(k)));
    for t := 0 to NT - 1 do
    begin
      ch := parts[t].head[k];
      while ch <> nil do
      begin
        tu := PPair(ch + 1);
        cnt := ch^.used div SizeOf(TPair);
        q := 0;
        while q < cnt do
        begin
          c := MapUpsert(m, tu[q].key, fresh);
          c^.val := c^.val + tu[q].val;
          Inc(q);
        end;
        ch := ch^.next;
      end;
    end;
    for j := 0 to m.mask do
      if (m.cells[j].key <> -1) and (m.cells[j].val > 30000) then
        ListPush(l1[tid], m.cells[j].key);
  end;
end;

procedure T18OrdersTask(tid: Int32);  { commandes retenues : client, date, prix }
var
  s: PScratch;
  b: Int64;
  count, st, n, k: UInt32;
  i: PtrInt;
begin
  s := scratch[tid];
  ListInit(l1[tid], arena[tid]);
  ListInit(l2[tid], arena[tid]);
  ListInit(l3[tid], arena[tid]);
  ListInit(l4[tid], arena[tid]);
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    count := t18_o_orderkey.dir[b].count;
    st := 0;
    while st < count do
    begin
      n := count - st;
      if n > VEC then
        n := VEC;
      Unpack(t18_o_orderkey, b, st, n, @s^.a[0]);
      k := Semi(t18_fbig, t18_big, @s^.a[0], n, st, @s^.pos[0], @s^.b[0]);
      st := st + VEC;
      if k = 0 then
        Continue;
      UnpackSel(t18_o_custkey, b, @s^.pos[0], k, @s^.c[0], @s^.tmp[0]);
      UnpackSel(t18_o_orderdate, b, @s^.pos[0], k, @s^.d[0], @s^.tmp[0]);
      UnpackSel(t18_o_totalprice, b, @s^.pos[0], k, @s^.e[0], @s^.tmp[0]);
      for i := 0 to PtrInt(k) - 1 do
      begin
        ListPush(l1[tid], s^.b[i]);
        ListPush(l2[tid], s^.c[i]);
        ListPush(l3[tid], s^.d[i]);
        ListPush(l4[tid], s^.e[i]);
      end;
    end;
  end;
end;

procedure T18CustTask(tid: Int32);  { clients de ces commandes : position et longueur de leur nom }
var
  s: PScratch;
  b: Int64;
  pos, h: QWord;
  count, st, n: UInt32;
  i: PtrInt;
begin
  s := scratch[tid];
  ListInit(l1[tid], arena[tid]);
  ListInit(l2[tid], arena[tid]);
  ListInit(l3[tid], arena[tid]);
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    count := t18_c_custkey.dir[b].count;
    pos := t18_c_name.dir[b].aux_off;
    st := 0;
    while st < count do
    begin
      n := count - st;
      if n > VEC then
        n := VEC;
      Unpack(t18_c_custkey, b, st, n, @s^.a[0]);
      Unpack(t18_c_name, b, st, n, @s^.b[0]);
      for i := 0 to PtrInt(n) - 1 do
      begin
        h := Hash64(QWord(Int64(s^.a[i])));
        if BloomTest(t18_fcust, h) and (MapFindH(t18_cust, s^.a[i], h) <> nil) then
        begin
          ListPush(l1[tid], s^.a[i]);
          ListPush(l2[tid], Int64(pos));
          ListPush(l3[tid], s^.b[i]);
        end;
        pos := pos + QWord(s^.b[i]);
      end;
      st := st + VEC;
    end;
  end;
end;

procedure T18SumTask(tid: Int32);  { lineitem des commandes retenues : somme des quantités }
var
  s: PScratch;
  m: ^TMap;
  b: Int64;
  count, st, n, k: UInt32;
  i: PtrInt;
  c: PCell;
  fresh: Boolean;
begin
  s := scratch[tid];
  m := @t18_sums[tid];
  MapInit(m^, arena[tid], 1024);
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    count := t18_l_orderkey.dir[b].count;
    st := 0;
    while st < count do
    begin
      n := count - st;
      if n > VEC then
        n := VEC;
      Unpack(t18_l_orderkey, b, st, n, @s^.a[0]);
      k := Semi(t18_fbig, t18_big, @s^.a[0], n, st, @s^.pos[0], @s^.b[0]);
      st := st + VEC;
      if k = 0 then
        Continue;
      UnpackSel(t18_l_qty, b, @s^.pos[0], k, @s^.c[0], @s^.tmp[0]);
      for i := 0 to PtrInt(k) - 1 do
      begin
        c := MapUpsert(m^, s^.b[i], fresh);
        c^.val := c^.val + s^.c[i];
      end;
    end;
  end;
end;

procedure T18Open;
begin
  t18_l_orderkey := ColOpen('lineitem', 'l_orderkey');
  t18_l_qty := ColOpen('lineitem', 'l_quantity');
  t18_o_orderkey := ColOpen('orders', 'o_orderkey');
  t18_o_custkey := ColOpen('orders', 'o_custkey');
  t18_o_orderdate := ColOpen('orders', 'o_orderdate');
  t18_o_totalprice := ColOpen('orders', 'o_totalprice');
  t18_c_custkey := ColOpen('customer', 'c_custkey');
  t18_c_name := ColOpen('customer', 'c_name');
end;

function T18Before(const a, b: TT18Row): Boolean;  { prix décroissant, date, commande }
begin
  if a.price <> b.price then
    Exit(a.price > b.price);
  if a.date <> b.date then
    Exit(a.date < b.date);
  Result := a.okey < b.okey;
end;

procedure T18Run;
var
  a0: ^TArena;
  n, i, j, nr: QWord;
  t: Int32;
  fresh: Boolean;
  rows: PT18Row;
  row: TT18Row;
  name: TMap;  { client -> rang dans les listes des fils }
  pos, len: TList;
  c: PCell;
begin
  a0 := @arena[0];
  { 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités }
  CounterSet(t18_l_orderkey.nblocks);
  Run(@T18ScatterTask);
  CounterSet(NPART);
  Run(@T18AggTask);
  n := 0;
  for t := 0 to NT - 1 do
    n := n + l1[t].n;
  MapInit(t18_big, a0^, Pow2For(n));
  BloomInit(t18_fbig, a0^, n);
  for t := 0 to NT - 1 do
    if l1[t].n > 0 then
      for i := 0 to l1[t].n - 1 do
      begin
        MapUpsert(t18_big, l1[t].v[i], fresh);
        BloomAdd(t18_fbig, Hash64(QWord(l1[t].v[i])));
      end;
  { 4. leurs lignes dans orders }
  CounterSet(t18_o_orderkey.nblocks);
  Run(@T18OrdersTask);
  rows := ArenaAlloc(a0^, (n + 1) * SizeOf(TT18Row));
  nr := 0;
  MapInit(t18_cust, a0^, Pow2For(n));
  BloomInit(t18_fcust, a0^, n);
  for t := 0 to NT - 1 do
    if l1[t].n > 0 then
      for i := 0 to l1[t].n - 1 do
      begin
        rows[nr].okey := l1[t].v[i];
        rows[nr].cust := l2[t].v[i];
        rows[nr].date := l3[t].v[i];
        rows[nr].price := l4[t].v[i];
        rows[nr].sum := 0;
        rows[nr].name := nil;
        rows[nr].len := 0;
        Inc(nr);
        MapUpsert(t18_cust, l2[t].v[i], fresh);
        BloomAdd(t18_fcust, Hash64(QWord(l2[t].v[i])));
      end;
  { 5. leurs clients ; 6. leurs lignes dans lineitem }
  CounterSet(t18_c_custkey.nblocks);
  Run(@T18CustTask);
  MapInit(name, a0^, Pow2For(n));
  ListInit(pos, a0^);
  ListInit(len, a0^);
  for t := 0 to NT - 1 do
    if l1[t].n > 0 then
      for i := 0 to l1[t].n - 1 do
      begin
        MapUpsert(name, l1[t].v[i], fresh)^.val := Int64(pos.n);
        ListPush(pos, l2[t].v[i]);
        ListPush(len, l3[t].v[i]);
      end;
  CounterSet(t18_l_orderkey.nblocks);
  Run(@T18SumTask);
  if nr > 0 then
    for i := 0 to nr - 1 do
    begin
      for t := 0 to NT - 1 do
      begin
        c := MapFind(t18_sums[t], rows[i].okey);
        if c <> nil then
          rows[i].sum := rows[i].sum + c^.val;
      end;
      j := MapFind(name, rows[i].cust)^.val;
      rows[i].name := t18_c_name.aux + pos.v[j];
      rows[i].len := len.v[j];
    end;
  if nr > 1 then
    for i := 1 to nr - 1 do  { tri par insertion : quelques centaines de lignes }
    begin
      row := rows[i];
      j := i;
      while (j > 0) and T18Before(row, rows[j - 1]) do
      begin
        rows[j] := rows[j - 1];
        Dec(j);
      end;
      rows[j] := row;
    end;
  i := 0;
  while (i < nr) and (i < 100) do
  begin
    OutBytes(rows[i].name, rows[i].len);
    OutStr('|' + IntToStr(rows[i].cust) + '|' + IntToStr(rows[i].okey) + '|' + IntToStr(rows[i].date) + '|'
      + IntToStr(rows[i].price) + '|' + IntToStr(rows[i].sum) + #10);
    Inc(i);
  end;
end;

{ ================================================================================================ TS (tri de orders) }
{ Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
  bits hauts, date sur les 16 bits bas), puis clé de commande. }
const
  TS_RANKS = 10000;  { rangs par ligne du résultat }

type
  TTSTuple = record
    key, okey: Int64;
  end;
  PTSTuple = ^TTSTuple;

var
  ts_price, ts_date, ts_okey: TCol;
  ts_pmax, ts_total, ts_nblocks: Int64;
  ts_shift: Int32;                                     { partition : écart au prix maximal shr ts_shift }
  ts_base: array[0..NPART - 1] of QWord;               { rang de départ de chaque partition }
  ts_sum, ts_lkey, ts_lokey: array[0..MAXT - 1] of P64;  { par fil et par bloc de rangs : somme, dernière ligne }

procedure TSScatterTask(tid: Int32);  { tuples répartis par plages de prix }
var
  s: PScratch;
  b: Int64;
  count, st, n: UInt32;
  i: PtrInt;
  t: PTSTuple;
begin
  s := scratch[tid];
  PartsInit(parts[tid], arena[tid], SizeOf(TTSTuple));
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    count := ts_price.dir[b].count;
    st := 0;
    while st < count do
    begin
      n := count - st;
      if n > VEC then
        n := VEC;
      Unpack(ts_price, b, st, n, @s^.a[0]);
      Unpack(ts_date, b, st, n, @s^.b[0]);
      Unpack(ts_okey, b, st, n, @s^.c[0]);
      for i := 0 to PtrInt(n) - 1 do
        s^.x[i] := ts_pmax - s^.a[i];
      for i := 0 to PtrInt(n) - 1 do
      begin
        t := PartsPush(parts[tid], UInt32(s^.x[i] shr ts_shift));
        t^.key := (s^.x[i] shl 16) or s^.b[i];
        t^.okey := s^.c[i];
      end;
      st := st + VEC;
    end;
  end;
  PartsClose(parts[tid]);
end;

{ Ordre de deux tuples donnés par leurs champs : en scalaires, le compilateur les garde dans des registres. }
function TSLess(ka, oa, kb, ob: Int64): Boolean; inline;
begin
  Result := (ka < kb) or ((ka = kb) and (oa < ob));
end;

procedure TSSwap(a, b: PTSTuple); inline;
var
  k, o: Int64;
begin
  k := a^.key; o := a^.okey;
  a^.key := b^.key; a^.okey := b^.okey;
  b^.key := k; b^.okey := o;
end;

{ Tri d'une partition (SPEC 4.8), écrit pour le tuple de TS. }
procedure TSSort(a: PTSTuple; n: PtrInt);
var
  m, l, pi, pj, last: PTSTuple;
  pk, po: Int64;
  left: PtrInt;
begin
  while n > 24 do
  begin
    m := a + n div 2;
    l := a + n - 1;
    if TSLess(m^.key, m^.okey, a^.key, a^.okey) then
      TSSwap(a, m);
    if TSLess(l^.key, l^.okey, a^.key, a^.okey) then
      TSSwap(a, l);
    if TSLess(l^.key, l^.okey, m^.key, m^.okey) then
      TSSwap(m, l);
    pk := m^.key;
    po := m^.okey;
    pi := a;
    pj := l;
    while true do
    begin
      repeat
        Inc(pi);
      until not TSLess(pi^.key, pi^.okey, pk, po);
      repeat
        Dec(pj);
      until not TSLess(pk, po, pj^.key, pj^.okey);
      if pi >= pj then
        Break;
      TSSwap(pi, pj);
    end;
    left := pj - a + 1;  { a[0..left-1] <= pivot <= a[left..n-1] }
    if left < n - left then
    begin
      TSSort(a, left);
      a := a + left;
      n := n - left;
    end
    else
    begin
      TSSort(a + left, n - left);
      n := left;
    end;
  end;
  last := a + n;
  pi := a + 1;
  while pi < last do
  begin
    pk := pi^.key;
    po := pi^.okey;
    pj := pi;
    while (pj > a) and TSLess(pk, po, pj[-1].key, pj[-1].okey) do
    begin
      pj^ := pj[-1];
      Dec(pj);
    end;
    pj^.key := pk;
    pj^.okey := po;
    Inc(pi);
  end;
end;

procedure TSSortTask(tid: Int32);  { une partition : recopiée, triée, puis parcourue avec le rang de chaque ligne }
var
  sum, lkey, lokey: P64;
  tu, src: PTSTuple;
  ch: PPChunk;
  k, b, r: Int64;
  n, i, q, cnt: PtrInt;
  t: Int32;
begin
  sum := ArenaAlloc(arena[tid], ts_nblocks * 8);
  lkey := ArenaAlloc(arena[tid], ts_nblocks * 8);
  lokey := ArenaAlloc(arena[tid], ts_nblocks * 8);
  ts_sum[tid] := sum;
  ts_lkey[tid] := lkey;
  ts_lokey[tid] := lokey;
  for b := 0 to ts_nblocks - 1 do
  begin
    sum[b] := 0;
    lokey[b] := -1;
  end;
  while true do
  begin
    k := Take;
    if k < 0 then
      Break;
    n := PartsCount(k);
    if n = 0 then
      Continue;
    tu := ArenaAlloc(arena[tid], n * SizeOf(TTSTuple));
    i := 0;
    for t := 0 to NT - 1 do
    begin
      ch := parts[t].head[k];
      while ch <> nil do
      begin
        src := PTSTuple(ch + 1);
        cnt := ch^.used div SizeOf(TTSTuple);
        for q := 0 to cnt - 1 do
          tu[i + q] := src[q];
        i := i + cnt;
        ch := ch^.next;
      end;
    end;
    TSSort(tu, n);
    r := ts_base[k];  { rang de la ligne qui précède la partition }
    for i := 0 to n - 1 do
    begin
      Inc(r);
      b := (r - 1) div TS_RANKS;
      sum[b] := sum[b] + r * (tu[i].okey mod 1000);
      if (r mod TS_RANKS = 0) or (r = ts_total) then
      begin
        lkey[b] := tu[i].key;
        lokey[b] := tu[i].okey;
      end;
    end;
  end;
end;

procedure TSOpen;
var
  b, pmin: Int64;
begin
  ts_price := ColOpen('orders', 'o_totalprice');
  ts_date := ColOpen('orders', 'o_orderdate');
  ts_okey := ColOpen('orders', 'o_orderkey');
  pmin := High(Int64);
  ts_pmax := Low(Int64);
  for b := 0 to Int64(ts_price.nblocks) - 1 do  { bornes du prix : cartes de zones }
  begin
    if ts_price.dir[b].min < pmin then
      pmin := ts_price.dir[b].min;
    if ts_price.dir[b].max > ts_pmax then
      ts_pmax := ts_price.dir[b].max;
  end;
  ts_total := ts_price.nrows;
  ts_nblocks := (ts_total + TS_RANKS - 1) div TS_RANKS;
  ts_shift := 0;
  while (ts_pmax - pmin) shr ts_shift >= NPART do
    Inc(ts_shift);
end;

procedure TSRun;
var
  rank: QWord;
  b, sum, key, okey, last: Int64;
  k: UInt32;
  t: Int32;
begin
  CounterSet(ts_price.nblocks);
  Run(@TSScatterTask);
  rank := 0;
  for k := 0 to NPART - 1 do
  begin
    ts_base[k] := rank;
    rank := rank + PartsCount(k);
  end;
  CounterSet(NPART);
  Run(@TSSortTask);
  for b := 0 to ts_nblocks - 1 do
  begin
    sum := 0;
    key := 0;
    okey := -1;
    for t := 0 to NT - 1 do
    begin
      sum := sum + ts_sum[t][b];
      if ts_lokey[t][b] >= 0 then
      begin
        key := ts_lkey[t][b];
        okey := ts_lokey[t][b];
      end;
    end;
    last := (b + 1) * TS_RANKS;
    if last > ts_total then
      last := ts_total;
    OutStr(IntToStr(last) + '|' + IntToStr(okey) + '|' + IntToStr(ts_pmax - (key shr 16)) + '|' + IntToStr(key and $FFFF)
      + '|' + IntToStr(sum) + #10);
  end;
end;

{ ================================================================================================ C4 }
var
  c4_uid: TCol;
  c4_count: array[0..MAXT - 1, 0..7] of QWord;

procedure C4ScatterTask(tid: Int32);
var
  s: PScratch;
  b: Int64;
  count, st, n: UInt32;
  i: PtrInt;
  v: P64;
begin
  s := scratch[tid];
  PartsInit(parts[tid], arena[tid], 8);
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    count := c4_uid.dir[b].count;
    v := P64(BlockWords(c4_uid, b));  { 64 bits : valeurs telles quelles }
    st := 0;
    while st < count do
    begin
      n := count - st;
      if n > VEC then
        n := VEC;
      for i := 0 to PtrInt(n) - 1 do
        s^.h[i] := Hash64(QWord(v[st + i]));
      for i := 0 to PtrInt(n) - 1 do
        P64(PartsPush(parts[tid], PartOf(s^.h[i])))^ := v[st + i];
      st := st + VEC;
    end;
  end;
  PartsClose(parts[tid]);
end;

procedure C4CountTask(tid: Int32);
var
  m: TMap;
  k: Int64;
  count, minus1, cnt, q: QWord;
  v: P64;
  ch: PPChunk;
  t: Int32;
  fresh: Boolean;
begin
  count := 0;
  minus1 := 0;
  while true do
  begin
    k := Take;
    if k < 0 then
      Break;
    MapInit(m, arena[tid], Pow2Start(PartsCount(k)));
    for t := 0 to NT - 1 do
    begin
      ch := parts[t].head[k];
      while ch <> nil do
      begin
        v := P64(ch + 1);
        cnt := ch^.used div 8;
        q := 0;
        while q < cnt do
        begin
          if v[q] = -1 then
            minus1 := 1  { la valeur qui marque les cases vides est comptée à part }
          else
            MapUpsert(m, v[q], fresh);
          Inc(q);
        end;
        ch := ch^.next;
      end;
    end;
    count := count + m.count;
  end;
  c4_count[tid, 0] := count;
  c4_count[tid, 1] := minus1;
end;

procedure C4Open;
begin
  c4_uid := ColOpen('hits', 'UserID');
end;

procedure C4Run;
var
  count, minus1: QWord;
  t: Int32;
begin
  CounterSet(c4_uid.nblocks);
  Run(@C4ScatterTask);
  CounterSet(NPART);
  Run(@C4CountTask);
  count := 0;
  minus1 := 0;
  for t := 0 to NT - 1 do
  begin
    count := count + c4_count[t, 0];
    minus1 := minus1 or c4_count[t, 1];
  end;
  OutStr(IntToStr(count + minus1) + #10);
end;

{ ================================================================================================ agrégations par chaîne }
{ C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
  fil garde ses dix premiers groupes. }
type
  TSTuple = record
    hash: QWord;
    ikey: Int64;
    ref: QWord;
    len, pad: UInt32;
  end;
  PSTuple = ^TSTuple;

var
  cs_str, cs_uid, cs_counter, cs_date, cs_dch, cs_refresh: TCol;
  cs_mode: Int32;  { 12, 16, 33, 36 }
  cs_lo, cs_hi: Int32;
  cs_top: array[0..MAXT - 1] of TTop10;

procedure CsScatterTask(tid: Int32);
var
  s: PScratch;
  bytes: P8;
  b: Int64;
  pos, h: QWord;
  count, st, n, k, k2: UInt32;
  i, j: PtrInt;
  r: Int32;  { rang dans le vecteur, de 32 bits comme le vecteur de sélection qui le reçoit }
  uid: P64;
  ec, ed: PEntry;
  t: PSTuple;
begin
  s := scratch[tid];
  PartsInit(parts[tid], arena[tid], SizeOf(TSTuple));
  bytes := cs_str.aux;
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    count := cs_str.dir[b].count;
    if cs_mode = 36 then  { cartes de zones : compteur et date }
    begin
      ec := @cs_counter.dir[b];
      ed := @cs_date.dir[b];
      if (ec^.min > 62) or (ec^.max < 62) or (ed^.max < cs_lo) or (ed^.min > cs_hi) then
        Continue;
    end;
    if cs_mode = 16 then
      uid := P64(BlockWords(cs_uid, b))
    else
      uid := nil;
    pos := cs_str.dir[b].aux_off;
    st := 0;
    while st < count do
    begin
      n := count - st;
      if n > VEC then
        n := VEC;
      Unpack(cs_str, b, st, n, @s^.a[0]);  { longueurs }
      for i := 0 to PtrInt(n) - 1 do
      begin
        s^.x[i] := Int64(pos);
        pos := pos + QWord(s^.a[i]);
      end;
      k := 0;
      if cs_mode = 36 then
      begin
        Unpack(cs_counter, b, st, n, @s^.b[0]);
        k := SelBetween(@s^.b[0], n, 62, 62, st, @s^.pos[0]);
        if k > 0 then
        begin
          UnpackSel(cs_date, b, @s^.pos[0], k, @s^.c[0], @s^.tmp[0]);
          UnpackSel(cs_dch, b, @s^.pos[0], k, @s^.d[0], @s^.tmp[0]);
          UnpackSel(cs_refresh, b, @s^.pos[0], k, @s^.e[0], @s^.tmp[0]);
          k2 := 0;
          for i := 0 to PtrInt(k) - 1 do
          begin
            r := s^.pos[i] - Int32(st);
            s^.sel[k2] := r;
            k2 := k2 + UInt32(Ord(s^.c[i] >= cs_lo) and Ord(s^.c[i] <= cs_hi) and Ord(s^.d[i] = 0) and Ord(s^.e[i] = 0)
              and Ord(s^.a[r] > 0));
          end;
          k := k2;
        end;
      end
      else if cs_mode = 12 then
        k := SelBetween(@s^.a[0], n, 1, High(Int32), 0, @s^.sel[0])
      else
      begin
        for r := 0 to Int32(n) - 1 do
          s^.sel[r] := r;
        k := n;
      end;
      for j := 0 to PtrInt(k) - 1 do
      begin
        i := s^.sel[j];
        s^.h[j] := HashBytes(bytes + s^.x[i], s^.a[i]);
      end;
      if uid <> nil then
        for j := 0 to PtrInt(k) - 1 do
        begin
          h := Hash64(s^.h[j] xor (QWord(uid[st + s^.sel[j]]) * HK2));
          if h = 0 then
            h := 1;
          s^.h[j] := h;
        end;
      for j := 0 to PtrInt(k) - 1 do
      begin
        i := s^.sel[j];
        t := PartsPush(parts[tid], PartOf(s^.h[j]));
        t^.hash := s^.h[j];
        if uid <> nil then
          t^.ikey := uid[st + i]
        else
          t^.ikey := 0;
        t^.ref := s^.x[i];
        t^.len := s^.a[i];
      end;
      st := st + VEC;
    end;
  end;
  PartsClose(parts[tid]);
end;

procedure CsAggTask(tid: Int32);
var
  top: ^TTop10;
  m: TSMap;
  k: Int64;
  cnt, q, j: QWord;
  tu: PSTuple;
  ch: PPChunk;
  t: Int32;
  x: TTop;
begin
  top := @cs_top[tid];
  top^.n := 0;
  while true do
  begin
    k := Take;
    if k < 0 then
      Break;
    SMapInit(m, arena[tid], Pow2Start(PartsCount(k)), cs_str.aux);
    for t := 0 to NT - 1 do
    begin
      ch := parts[t].head[k];
      while ch <> nil do
      begin
        tu := PSTuple(ch + 1);
        cnt := ch^.used div SizeOf(TSTuple);
        q := 0;
        while q < cnt do
        begin
          SMapAdd(m, tu[q].hash, tu[q].ikey, tu[q].ref, tu[q].len);
          Inc(q);
        end;
        ch := ch^.next;
      end;
    end;
    for j := 0 to m.mask do
      if m.cells[j].hash <> 0 then
      begin
        x.count := m.cells[j].count;
        x.len := m.cells[j].len;
        x.ikey := m.cells[j].ikey;
        x.ref := m.cells[j].ref;
        TopAdd(top^, x);
      end;
  end;
end;

procedure CsOpen(mode: Int32);
begin
  cs_mode := mode;
  if (mode = 12) or (mode = 16) then
    cs_str := ColOpen('hits', 'SearchPhrase')
  else
    cs_str := ColOpen('hits', 'URL');
  if mode = 16 then
    cs_uid := ColOpen('hits', 'UserID');
  if mode = 36 then
  begin
    cs_counter := ColOpen('hits', 'CounterID');
    cs_date := ColOpen('hits', 'EventDate');
    cs_dch := ColOpen('hits', 'DontCountHits');
    cs_refresh := ColOpen('hits', 'IsRefresh');
    cs_lo := DaysFromCivil(2013, 7, 1);
    cs_hi := DaysFromCivil(2013, 7, 31);
  end;
end;

procedure CsRun;
var
  all: TTop10;
  t, i: Int32;
begin
  CounterSet(cs_str.nblocks);
  Run(@CsScatterTask);
  topBytes := cs_str.aux;
  CounterSet(NPART);
  Run(@CsAggTask);
  all.n := 0;
  for t := 0 to NT - 1 do
    for i := 0 to cs_top[t].n - 1 do
      TopAdd(all, cs_top[t].t[i]);
  for i := 0 to all.n - 1 do
  begin
    if cs_mode = 16 then
      OutStr(IntToStr(all.t[i].ikey) + '|');
    OutBytes(cs_str.aux + all.t[i].ref, all.t[i].len);
    OutStr('|' + IntToStr(all.t[i].count) + #10);
  end;
end;

{ ================================================================================================ C20 }
var
  c20_url: TCol;
  c20_count: array[0..MAXT - 1, 0..7] of QWord;

procedure C20Task(tid: Int32);
var
  s: PScratch;
  b: Int64;
  count, nbytes: QWord;
begin
  s := scratch[tid];
  count := 0;
  while true do
  begin
    b := Take;
    if b < 0 then
      Break;
    nbytes := BlockLengths(c20_url, b, @s^.len[0]);
    count := count + SearchBlock(c20_url.aux + c20_url.dir[b].aux_off, nbytes, @s^.len[0], @GOOGLE[0], 6, @s^.rows[0]);
  end;
  c20_count[tid, 0] := count;
end;

procedure C20Open;
begin
  c20_url := ColOpen('hits', 'URL');
end;

procedure C20Run;
var
  count: QWord;
  t: Int32;
begin
  CounterSet(c20_url.nblocks);
  Run(@C20Task);
  count := 0;
  for t := 0 to NT - 1 do
    count := count + c20_count[t, 0];
  OutStr(IntToStr(count) + #10);
end;

{ ================================================================================================ VK }
{ Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
  de la base. Par tranche de VK_TILE vecteurs de base : leurs normes, la tranche transposée (SPEC, 4.9), puis, pour
  VK_FRONT requêtes à la fois, leurs distances aux vecteurs de la tranche (norme de la requête + norme du vecteur -
  2 x produit). Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par (distance, identifiant). }
type
  TNear = record
    d: Single;
    id: Int32;
  end;
  PNear = ^TNear;

var
  vk_base, vk_query: TCol;
  vk_bv, vk_qv, vk_qn: PF32;
  vk_nq: Int32;
  vk_best: PNear;

{ Par le générateur de code LLVM, le compilateur garde par défaut les exceptions de la virgule flottante, et émet des
  opérations que LLVM ne vectorise pas. FASTMATH, pour cette section seulement, les rend ordinaires : ce que fait un
  compilateur C sans qu'on le lui demande. Rien n'y est réordonné pour autant : l'ordre des additions est écrit. }
{$PUSH}{$OPTIMIZATION FASTMATH}

{ Les seize voies du produit scalaire de a et b, en simple précision, écrites à l : la composante k va à la voie
  k mod 16. Le produit, qui sert aux normes, est en deux temps : écrites en mémoire, les seize voies donnent au
  vectoriseur de LLVM de quoi les assembler ; rendues par une somme, il ne les assemble que deux par deux. La
  multiplication et l'addition sont fusionnées par FMASingle, l'opération de la bibliothèque du langage. }
procedure DotLanes(l, a, b: PF32); inline;
var
  s0, s1, s2, s3, s4, s5, s6, s7, s8, s9, s10, s11, s12, s13, s14, s15: Single;
  k: Int32;
begin
  s0 := 0; s1 := 0; s2 := 0; s3 := 0; s4 := 0; s5 := 0; s6 := 0; s7 := 0;
  s8 := 0; s9 := 0; s10 := 0; s11 := 0; s12 := 0; s13 := 0; s14 := 0; s15 := 0;
  k := 0;
  while k < VK_DIM do
  begin
    s0 := FMASingle(a[k], b[k], s0);
    s1 := FMASingle(a[k + 1], b[k + 1], s1);
    s2 := FMASingle(a[k + 2], b[k + 2], s2);
    s3 := FMASingle(a[k + 3], b[k + 3], s3);
    s4 := FMASingle(a[k + 4], b[k + 4], s4);
    s5 := FMASingle(a[k + 5], b[k + 5], s5);
    s6 := FMASingle(a[k + 6], b[k + 6], s6);
    s7 := FMASingle(a[k + 7], b[k + 7], s7);
    s8 := FMASingle(a[k + 8], b[k + 8], s8);
    s9 := FMASingle(a[k + 9], b[k + 9], s9);
    s10 := FMASingle(a[k + 10], b[k + 10], s10);
    s11 := FMASingle(a[k + 11], b[k + 11], s11);
    s12 := FMASingle(a[k + 12], b[k + 12], s12);
    s13 := FMASingle(a[k + 13], b[k + 13], s13);
    s14 := FMASingle(a[k + 14], b[k + 14], s14);
    s15 := FMASingle(a[k + 15], b[k + 15], s15);
    k := k + 16;
  end;
  l[0] := s0; l[1] := s1; l[2] := s2; l[3] := s3; l[4] := s4; l[5] := s5; l[6] := s6; l[7] := s7;
  l[8] := s8; l[9] := s9; l[10] := s10; l[11] := s11; l[12] := s12; l[13] := s13; l[14] := s14; l[15] := s15;
end;

{ Réduction par moitiés des seize voies : les voies j et j + 8, puis j et j + 4, j et j + 2, 0 et 1. }
function LanesSum(l: PF32): Single; inline;
begin
  Result := (((l[0] + l[8]) + (l[4] + l[12])) + ((l[2] + l[10]) + (l[6] + l[14])))
    + (((l[1] + l[9]) + (l[5] + l[13])) + ((l[3] + l[11]) + (l[7] + l[15])));
end;

{ Produit scalaire de deux vecteurs. }
function Dot(a, b: PF32): Single;
var
  l: array[0..15] of Single;
begin
  DotLanes(@l[0], a, b);
  Result := LanesSum(@l[0]);
end;

function NearBefore(d: Single; id: Int32; const x: TNear): Boolean; inline;
begin
  Result := (d < x.d) or ((d = x.d) and (id < x.id));
end;

procedure NearInsert(b: PNear; d: Single; id: Int32);
var
  j: Int32;
begin
  j := VK_K - 1;
  while (j > 0) and NearBefore(d, id, b[j - 1]) do
  begin
    b[j] := b[j - 1];
    Dec(j);
  end;
  b[j].d := d;
  b[j].id := id;
end;

procedure NearClear(b: PNear; n: Int32);
var
  i: Int32;
begin
  for i := 0 to n - 1 do
  begin
    b[i].d := 3.4e38;  { plus grand que toute distance }
    b[i].id := High(Int32);
  end;
end;

{ Tranche transposée : t porte les VK_TILE vecteurs d'une tranche composante par composante (t[k * VK_TILE + j] =
  composante k du vecteur j), une tranche incomplète complétée par des zéros. La copie va rangée par rangée. }
procedure VkTranspose(v: PF32; n: Int32; t: PF32);
var
  j, k: Int32;
begin
  for k := 0 to VK_DIM - 1 do
    for j := 0 to VK_TILE - 1 do
      if j < n then
        t[k * VK_TILE + j] := v[j * VK_DIM + k]
      else
        t[k * VK_TILE + j] := 0;
end;

{ Distances d'une requête, puis de deux menées de front, aux VK_TILE vecteurs de la tranche : la composante k de la
  requête multiplie la rangée k, et VK_TILE accumulateurs portent les produits scalaires, sans voies ni réduction ;
  la boucle intérieure se vectorise sans réordonner un seul calcul. À deux requêtes, chaque rangée, lue une fois,
  sert les deux. Les accumulateurs sont des tableaux locaux : le compilateur sait qu'ils ne recouvrent rien (le
  langage n'a pas d'attribut de non-recouvrement). }
procedure VkOne(t, q, norm, qn, dist: PF32);
var
  a: array[0..VK_TILE - 1] of Single;
  r: PF32;
  x, n: Single;
  j, k: Int32;
begin
  for j := 0 to VK_TILE - 1 do
    a[j] := 0;
  for k := 0 to VK_DIM - 1 do
  begin
    x := q[k];
    r := t + k * VK_TILE;
    for j := 0 to VK_TILE - 1 do
      a[j] := FMASingle(x, r[j], a[j]);
  end;
  n := qn[0];
  for j := 0 to VK_TILE - 1 do
    dist[j] := n + norm[j] - 2.0 * a[j];
end;

procedure VkFront(t, q, norm, qn, dist: PF32);
var
  a, b: array[0..VK_TILE - 1] of Single;
  r: PF32;
  x, y, n0, n1: Single;
  j, k: Int32;
begin
  for j := 0 to VK_TILE - 1 do
  begin
    a[j] := 0;
    b[j] := 0;
  end;
  for k := 0 to VK_DIM - 1 do
  begin
    x := q[k];
    y := q[VK_DIM + k];
    r := t + k * VK_TILE;
    for j := 0 to VK_TILE - 1 do
    begin
      a[j] := FMASingle(x, r[j], a[j]);
      b[j] := FMASingle(y, r[j], b[j]);
    end;
  end;
  n0 := qn[0];
  n1 := qn[1];
  for j := 0 to VK_TILE - 1 do
  begin
    dist[j] := n0 + norm[j] - 2.0 * a[j];
    dist[VK_TILE + j] := n1 + norm[j] - 2.0 * b[j];
  end;
end;

{ Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id0, devant ses dix
  meilleurs. Si toutes dépassent celle du dixième, rien à faire : un compte le dit. Sinon elles sont présentées dans
  l'ordre des identifiants, comme si les vecteurs étaient venus un par un. }
procedure VkOffer(dist: PF32; n, id0: Int32; b: PNear);
var
  w: Single;
  c, i: Int32;
begin
  w := b[VK_K - 1].d;
  c := 0;
  for i := 0 to VK_TILE - 1 do
    c := c + Ord(dist[i] <= w);
  if c = 0 then
    Exit;
  for i := 0 to n - 1 do
    if NearBefore(dist[i], id0 + i, b[VK_K - 1]) then
      NearInsert(b, dist[i], id0 + i);
end;

procedure VkTask(tid: Int32);
var
  mine: PNear;
  norm, tile, dist, v: PF32;
  m, row: Int64;
  n, t, tn, q, i, z, id: Int32;
begin
  mine := vk_best + Int64(tid) * vk_nq * VK_K;
  NearClear(mine, vk_nq * VK_K);
  norm := ArenaAlloc(arena[tid], VK_TILE * SizeOf(Single));
  tile := ArenaAlloc(arena[tid], VK_DIM * VK_TILE * SizeOf(Single));  { la tranche transposée : 32 Kio }
  dist := ArenaAlloc(arena[tid], VK_FRONT * VK_TILE * SizeOf(Single));
  while true do
  begin
    m := Take;
    if m < 0 then
      Break;
    row := m * VEC;
    if Int64(vk_base.nrows) - row < VEC then
      n := Int64(vk_base.nrows) - row
    else
      n := VEC;
    t := 0;
    while t < n do  { tranche de vecteurs qui tient dans le cache de premier niveau }
    begin
      tn := n - t;
      if tn > VK_TILE then
        tn := VK_TILE;
      v := vk_bv + (row + t) * VK_DIM;
      id := row + t;
      for i := 0 to VK_TILE - 1 do  { normes : chaque vecteur avec lui-même ; tranche incomplète : celles des zéros }
        if i < tn then
          norm[i] := Dot(v + i * VK_DIM, v + i * VK_DIM)
        else
          norm[i] := 0;
      VkTranspose(v, tn, tile);
      q := 0;
      while q + VK_FRONT <= vk_nq do
      begin
        VkFront(tile, vk_qv + q * VK_DIM, norm, vk_qn + q, dist);
        for z := 0 to VK_FRONT - 1 do
          VkOffer(dist + z * VK_TILE, tn, id, mine + (q + z) * VK_K);
        q := q + VK_FRONT;
      end;
      while q < vk_nq do
      begin
        VkOne(tile, vk_qv + q * VK_DIM, norm, vk_qn + q, dist);
        VkOffer(dist, tn, id, mine + q * VK_K);
        Inc(q);
      end;
      t := t + VK_TILE;
    end;
  end;
end;

procedure VkOpen;
begin
  vk_base := ColOpen('base', 'vec');
  vk_query := ColOpen('query', 'vec');
  if (vk_base.kind <> 3) or (vk_query.kind <> 3) or (vk_base.aux_count <> VK_DIM) or (vk_query.aux_count <> VK_DIM) then
    Die('vecteurs');
  vk_bv := PF32(vk_base.data);
  vk_qv := PF32(vk_query.data);
  vk_nq := vk_query.nrows;
  vk_qn := HugeAlloc(vk_nq * SizeOf(Single));
  vk_best := HugeAlloc(Int64(NT) * vk_nq * VK_K * SizeOf(TNear));
end;

procedure VkRun;
var
  top: array[0..VK_K - 1] of TNear;
  b: PNear;
  q, t, j: Int32;
begin
  for q := 0 to vk_nq - 1 do
    vk_qn[q] := Dot(vk_qv + q * VK_DIM, vk_qv + q * VK_DIM);
  CounterSet((vk_base.nrows + VEC - 1) div VEC);
  Run(@VkTask);
  for q := 0 to vk_nq - 1 do  { fusion des dix meilleurs de chaque fil }
  begin
    NearClear(@top[0], VK_K);
    for t := 0 to NT - 1 do
    begin
      b := vk_best + (Int64(t) * vk_nq + q) * VK_K;
      for j := 0 to VK_K - 1 do
        if NearBefore(b[j].d, b[j].id, top[VK_K - 1]) then
          NearInsert(@top[0], b[j].d, b[j].id);
    end;
    for j := 0 to VK_K - 1 do
    begin
      if top[j].id = High(Int32) then
        Break;
      OutStr(IntToStr(q) + '|' + IntToStr(j + 1) + '|' + IntToStr(top[j].id) + '|' + IntToStr(Trunc(top[j].d)) + #10);
    end;
  end;
end;

{ ================================================================================================ principal }
{$POP}

procedure NothingTask(tid: Int32);
begin
end;

function Now: Double;
var
  ts: TTimeSpec;
begin
  clock_gettime(CLOCK_MONOTONIC, @ts);
  Result := ts.tv_sec + 1e-9 * ts.tv_nsec;
end;

var
  q, line: AnsiString;
  reps, r, t, y: Int32;
  doPrint: Boolean;
  runq: procedure;
  t0, dt: Double;
  fs: TFormatSettings;
begin
  if ParamCount < 4 then
    Die('usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]');
  q := ParamStr(1);
  NT := StrToInt(ParamStr(2));
  reps := StrToInt(ParamStr(3));
  DataDir := ParamStr(4);
  doPrint := (ParamCount > 4) and (ParamStr(5) = '--print');
  if (NT < 1) or (NT > MAXT) then
    Die('nombre de fils');
  for y := 0 to 199 do
    yearStart[y] := DaysFromCivil(1970 + y, 1, 1);
  for t := 0 to NT - 1 do
    scratch[t] := HugeAlloc(SizeOf(TScratch));
  runq := nil;
  if q = 't1' then begin T1Open; runq := @T1Run; end
  else if q = 't6' then begin T6Open; runq := @T6Run; end
  else if q = 't9' then begin T9Open; runq := @T9Run; end
  else if q = 't18' then begin T18Open; runq := @T18Run; end
  else if q = 'ts' then begin TSOpen; runq := @TSRun; end
  else if q = 'c4' then begin C4Open; runq := @C4Run; end
  else if q = 'c12' then begin CsOpen(12); runq := @CsRun; end
  else if q = 'c16' then begin CsOpen(16); runq := @CsRun; end
  else if q = 'c33' then begin CsOpen(33); runq := @CsRun; end
  else if q = 'c36' then begin CsOpen(36); runq := @CsRun; end
  else if q = 'c20' then begin C20Open; runq := @C20Run; end
  else if q = 'vk' then begin VkOpen; runq := @VkRun; end
  else Die('requête inconnue');
  PoolStart;
  Run(@NothingTask);
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  for r := 0 to reps - 1 do
  begin
    for t := 0 to NT - 1 do
      ArenaReset(arena[t]);
    resLen := 0;
    t0 := Now;
    runq();
    dt := Now - t0;
    line := 'RESULT;' + q + ';p;' + IntToStr(NT) + ';' + IntToStr(r) + ';' + FormatFloat('0.000000', dt, fs) + ';'
      + LowerCase(IntToHex(Int64(Fnv1a(res, resLen)), 16)) + #10;
    FpWrite(1, PAnsiChar(line), Length(line));
    if doPrint and (r = reps - 1) and (resLen > 0) then
      FpWrite(1, res^, resLen);
  end;
end.
