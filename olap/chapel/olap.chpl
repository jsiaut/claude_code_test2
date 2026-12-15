// v7 (docs/V7.md ; olap/SPEC.md) : banc OLAP en Chapel, porté de la référence C (olap/c/olap.c), même architecture.
// Deux niveaux, choisis à la construction par le fichier qui porte le module Level. Avec portable.chpl : aucune
// vectorisation explicite, aucune construction propre à une famille de processeurs ; les primitives sont celles de ce
// fichier. Avec special.chpl : les primitives marquées « where !special » ici sont remplacées par les siennes.
//
// Usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]
//   requêtes : t1 t6 t9 t18 ts (données de TPC-H) c4 c12 c16 c20 c33 c36 (ClickBench) vk (SIFT1M)
//   sortie   : une ligne « RESULT;requête;niveau;fils;répétition;secondes;empreinte » par répétition ; l'empreinte est
//              le FNV-1a 64 bits du résultat canonique, que --print écrit aussi.
//
// Les données passent par les pointeurs C du langage (c_ptr) et des enregistrements (record) qui ont la disposition
// de ceux de la référence ; les tableaux et les chaînes du langage ne servent qu'au montage du résultat.
use CTypes, IO, Time, Sort, BitOps;
use OS.POSIX only memcpy, memset, memcmp;
use Level;

param PBITS = 10;               // bits de partition
param VEC = 2048;               // lignes d'un vecteur
param CHUNK = 16384;            // octets utiles d'un morceau de tampon de partition
param BLOCK = 65536;            // lignes d'un bloc : un morceau
param STEP = 2048;              // lignes entre deux jalons du format ; VEC en est un multiple
param ENC_FOR = 0, ENC_DICT = 1, ENC_RLE = 2;  // encodages : autour du minimum, dictionnaire, plages ; 3 : deltas
param VK_DIM = 128;             // VK : composantes d'un vecteur
param VK_K = 10;                // VK : voisins gardés
param VK_TILE = 64;             // VK : vecteurs d'une tranche
param NPART = 1 << PBITS;       // partitions des grandes tables
param MAXT = 64;                // fils au plus
param ARENA_BLOCK = 32 << 20;   // octets d'un bloc d'arène
param HUGE_PAGE = 1 << 21;      // octets d'une page large
param K1: uint = 0x9E3779B97F4A7C15;
param K2: uint = 0xC2B2AE3D27D4EB4F;
param AHEAD = 16;               // tuples d'avance pour le préchargement (niveau spécialisé)

type bytePtr = c_ptr(uint(8));

proc die(msg: string) {
  stderr.writeln("olap : ", msg);
  exit(2);
}

// Adresse p + off octets, vue comme un pointeur sur t.
inline proc at(p, off: int, type t): c_ptr(t) do return ((p: c_ptr(void): bytePtr) + off): c_ptr(void): c_ptr(t);

// ------------------------------------------------------------------------------------------------ mémoire, arènes
extern proc posix_memalign(ref memptr: c_ptr(void), alignment: c_size_t, size: c_size_t): c_int;
extern proc madvise(addr: c_ptr(void), length: c_size_t, advice: c_int): c_int;

// Toute la mémoire du programme (colonnes chargées, arènes, vecteurs de travail) vient du système par zones alignées
// sur 2 Mio et signalées comme pages larges : les accès dispersés (tampons de partition, tables, octets des chaînes)
// y coûtent moins de défauts de TLB.
proc hugeAlloc(size: int): c_ptr(void) {
  const n = (size + HUGE_PAGE - 1) & ~(HUGE_PAGE - 1);
  var p: c_ptr(void);
  if posix_memalign(p, HUGE_PAGE: c_size_t, n: c_size_t) != 0 then die("mémoire");
  madvise(p, n: c_size_t, 14);  // MADV_HUGEPAGE
  return p;
}

// Une arène par fil : allocation par déplacement d'un pointeur, remise à zéro du pointeur à chaque exécution ; la
// mémoire est gardée d'une répétition à l'autre.
record ArenaBlock {  // 64 octets
  var next: c_ptr(void);
  var cap, used: int;
  var pad: 5*int;
}
record Arena {
  var first, cur: c_ptr(ArenaBlock);
}

proc arenaAlloc(ref a: Arena, size: int): c_ptr(void) {
  const n = (size + 63) & ~63;
  while true {
    const b = a.cur;
    if b != nil && b.deref().used + n <= b.deref().cap {
      const p = at(b, 64 + b.deref().used, uint(8)): c_ptr(void);
      b.deref().used += n;
      return p;
    }
    if b != nil && b.deref().next != nil && (b.deref().next: c_ptr(ArenaBlock)).deref().cap >= n {
      a.cur = b.deref().next: c_ptr(ArenaBlock);
      a.cur.deref().used = 0;
      continue;
    }
    const cap = if n > ARENA_BLOCK - 64 then n else ARENA_BLOCK - 64;
    const nb = hugeAlloc(64 + cap): c_ptr(ArenaBlock);
    nb.deref().cap = cap;
    nb.deref().used = 0;
    if b != nil {
      nb.deref().next = b.deref().next;
      b.deref().next = nb: c_ptr(void);
    } else {
      nb.deref().next = nil;
      a.first = nb;
    }
    a.cur = nb;
  }
  return nil;
}
proc arenaReset(ref a: Arena) {
  a.cur = a.first;
  if a.cur != nil then a.cur.deref().used = 0;
}

// ------------------------------------------------------------------------------------------------ fils
// Les fils sont ceux de l'exécutif, créés au démarrage ; chaque phase est une boucle coforall, une tâche par fil.
var NT = 1;

// Compteur de morceaux partagé.
var counterNext: atomic int;
var counterEnd = 0;
proc counterSet(n: int) {
  counterNext.write(0);
  counterEnd = n;
}
inline proc take(): int {
  const i = counterNext.fetchAdd(1, memoryOrder.relaxed);
  return if i < counterEnd then i else -1;
}

// ------------------------------------------------------------------------------------------------ colonnes
record Entry {
  var min, max: int;
  var dataOff, auxOff: uint;
  var width, count, enc, par: uint(32);
}  // 48 octets
record Col {
  var base: bytePtr;
  var size: int;
  var kind, vtype: uint(32);
  var nrows, nblocks, auxCount: int;
  var dir: c_ptr(Entry);
  var data: c_ptr(uint);
  var aux: bytePtr;
}

var DATA = "";  // répertoire des données

proc colOpen(table: string, name: string): Col {
  var c: Col;
  try! {
    var f = open(DATA + "/" + table + "/" + name + ".msc", ioMode.r);
    c.size = f.size;
    c.base = hugeAlloc(c.size): bytePtr;  // la colonne est lue en entier : données chaudes, en pages larges
    var r = f.reader(locking=false);
    if r.readBinary(c.base, c.size) != c.size then die("lecture");
    r.close();
    f.close();
  }
  if at(c.base, 0, uint(32)).deref() != 0x3243534D then die("format");  // « MSC2 »
  c.kind = at(c.base, 4, uint(32)).deref();
  c.vtype = at(c.base, 8, uint(32)).deref();
  if at(c.base, 12, uint(32)).deref() != BLOCK then die("taille de bloc");
  const h = at(c.base, 16, int);
  c.nrows = h[0];
  c.nblocks = h[1];
  c.dir = at(c.base, h[2], Entry);
  c.data = at(c.base, h[3], uint);
  c.aux = c.base + h[4];
  c.auxCount = h[5];
  return c;
}
inline proc blockWords(const ref c: Col, b: int): c_ptr(uint) do return c.data + (c.dir[b].dataOff / 8): int;
// Octets des chaînes (genre 2) : la zone annexe ; ceux d'une colonne en dictionnaire suivent sa table de positions.
proc dictEntry(const ref c: Col, code: int): (bytePtr, int) {
  const pos = at(c.aux, 4 * code, uint(32));
  return (c.aux + (4 * (c.auxCount + 1) + pos[0]: int), (pos[1] - pos[0]): int);
}

// ------------------------------------------------------------------------------------------------ décodage
// Une routine par largeur, instance d'une procédure à paramètre de compilation : un groupe de 64 valeurs occupe
// « largeur » mots ; les positions sont des constantes. Deux formes, comme la référence : quand la largeur divise 64,
// chaque valeur tient dans un mot ; sinon, deux mots voisins sont toujours combinés, sans test, et le groupe est
// déroulé à la compilation (for param).
proc unpackW(param W: int, inp0: c_ptr(uint), out0: c_ptr(int(32)), n: int, base: uint(32)) {
  param mask: uint = (1: uint << W) - 1;
  var inp = inp0, outp = out0, g = 0;
  while g < n {
    if 64 % W == 0 {
      for j in 0..63 {
        const bit = j * W;
        outp[j] = (((inp[bit >> 6] >> (bit & 63)) & mask): uint(32) + base): int(32);
      }
    } else {
      for param j in 0..63 {
        param idx = (j * W) >> 6, sh = (j * W) & 63;
        const v = (inp[idx] >> sh) | ((inp[idx + 1] << 1) << (63 - sh));
        outp[j] = ((v & mask): uint(32) + base): int(32);
      }
    }
    inp += W;
    outp += 64;
    g += 64;
  }
}
// Appel de la routine de la largeur w.
proc unpackWidth(w: int, inp: c_ptr(uint), outp: c_ptr(int(32)), n: int, base: uint(32)) {
  for param k in 1..32 do
    if w == k {
      unpackW(k, inp, outp, n, base);
      return;
    }
}

// Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute base ; écrit des groupes entiers de 64.
proc unpackBits(inp: c_ptr(uint), w: int, n: int, base: uint(32), outp: c_ptr(int(32))) where !special {
  if w == 0 {
    for i in 0..#n do outp[i] = base: int(32);
    return;
  }
  unpackWidth(w, inp, outp, n, base);
}
// Les mêmes valeurs aux positions pos (rangs à partir du mot inp), dans l'ordre : out[i] est celle de pos[i].
inline proc selBits(inp: c_ptr(uint), w: int, base: uint(32), pos: c_ptr(int(32)), n: int, outp: c_ptr(int(32))) {
  if w == 0 {
    for i in 0..#n do outp[i] = base: int(32);
    return;
  }
  const mask = (1: uint << w) - 1;
  for i in 0..#n {
    const bit = pos[i]: int * w, idx = bit >> 6, sh = bit & 63;
    const v = (inp[idx] >> sh) | ((inp[idx + 1] << 1) << (63 - sh));
    outp[i] = ((v & mask): uint(32) + base): int(32);
  }
}
// Dictionnaire : chaque code devient sa valeur.
inline proc dictMap(dict: c_ptr(int(32)), outp: c_ptr(int(32)), n: int) {
  for i in 0..#n do outp[i] = dict[outp[i]: uint(32)];
}
// Plages : les lignes [start, start + n) du bloc, remplies plage par plage à partir de celle du jalon.
proc fillRuns(marks: c_ptr(uint(32)), val: c_ptr(int(32)), fin: c_ptr(uint(32)), start: int, n: int,
              outp: c_ptr(int(32))) {
  const stop = start + n;
  var r = marks[start / STEP]: int, row = start;
  while row < stop {
    const e = min(fin[r]: int, stop), v = val[r];
    for i in row..<e do outp[i - start] = v;
    row = e;
    r += 1;
  }
}
// Deltas : outp porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du jalon.
proc prefixSum(outp: c_ptr(int(32)), n: int, first: int(32)) where !special {
  var v = first;
  outp[0] = first;
  for i in 1..<n {
    v += outp[i];
    outp[i] = v;
  }
}
// Décode n valeurs du bloc b à partir de la ligne start (multiple de 64 ; de STEP si le bloc est en plages ou en
// deltas). Hors plages, écrit des groupes entiers (de 64 valeurs au niveau portable, de 16 au niveau spécialisé).
proc unpack(const ref c: Col, b: int, start: int, n: int, outp: c_ptr(int(32))) {
  const ref e = c.dir[b];
  const inp = blockWords(c, b);
  const w = e.width: int, par = e.par: int;
  select e.enc {
    when ENC_FOR do unpackBits(inp + (start / 64) * w, w, n, e.min: uint(32), outp);
    when ENC_DICT {  // le dictionnaire, complété à un mot, puis les codes
      unpackBits(inp + ((par + 1) / 2 + (start / 64) * w), w, n, 0: uint(32), outp);
      dictMap(inp: c_ptr(void): c_ptr(int(32)), outp, n);
    }
    when ENC_RLE {  // jalons, valeurs, fins
      const marks = inp: c_ptr(void): c_ptr(uint(32));
      fillRuns(marks, (marks + BLOCK / STEP): c_ptr(void): c_ptr(int(32)), marks + (BLOCK / STEP + par), start, n, outp);
    }
    otherwise {  // deltas : premières valeurs des vecteurs, plus petit écart, puis les écarts
      const first = inp: c_ptr(void): c_ptr(int(32));
      const dmin = first[BLOCK / STEP]: uint(32), deltas = inp + (BLOCK / STEP + 2) / 2;
      var o = 0;
      while o < n {  // vecteur par vecteur : chacun repart de son jalon
        const m = min(n - o, STEP);
        unpackBits(deltas + ((start + o) / 64) * w, w, m, dmin, outp + o);
        prefixSum(outp + o, m, first[(start + o) / STEP]);
        o += STEP;
      }
    }
  }
}
// Décode les valeurs du bloc b aux positions pos (lignes dans le bloc), dans l'ordre : out[i] est celle de pos[i].
// Sur un bloc en plages ou en deltas, le vecteur qui porte la position est décodé en entier dans tmp.
proc unpackSel(const ref c: Col, b: int, pos: c_ptr(int(32)), n: int, outp: c_ptr(int(32)), tmp: c_ptr(int(32))) {
  const ref e = c.dir[b];
  const inp = blockWords(c, b);
  if e.enc == ENC_FOR {
    selBits(inp, e.width: int, e.min: uint(32), pos, n, outp);
  } else if e.enc == ENC_DICT {
    selBits(inp + (e.par: int + 1) / 2, e.width: int, 0: uint(32), pos, n, outp);
    dictMap(inp: c_ptr(void): c_ptr(int(32)), outp, n);
  } else {
    const count = e.count: int;
    var cur = -1;
    for i in 0..#n {
      const p = pos[i]: int, v = p / STEP;
      if v != cur {
        cur = v;
        unpack(c, b, v * STEP, min(count - v * STEP, STEP), tmp);
      }
      outp[i] = tmp[p - v * STEP];
    }
  }
}

// ------------------------------------------------------------------------------------------------ hachage
inline proc load64(p: bytePtr): uint {
  var w: uint;
  memcpy(c_ptrTo(w): c_ptr(void), p: c_ptr(void), 8);
  return w;
}
inline proc hash64(k: uint): uint {
  const m = k * K1;
  return m ^ (m >> 32);
}
inline proc hashKey(k: int): uint do return hash64(k: uint);
// Octets : deux voies de mots de 64 bits ; le dernier mot, incomplet, est masqué (8 octets lisibles après la fin).
inline proc hashBytes(str: bytePtr, len: int): uint {
  var p = str, n = len;
  var h1 = K1 ^ len: uint, h2 = K2;
  while n >= 16 {
    h1 = (rotl(h1, 5) ^ load64(p)) * K1;
    h2 = (rotl(h2, 5) ^ load64(p + 8)) * K2;
    p += 16;
    n -= 16;
  }
  if n >= 8 {
    h1 = (rotl(h1, 5) ^ load64(p)) * K1;
    p += 8;
    n -= 8;
  }
  if n != 0 then h2 = (rotl(h2, 5) ^ (load64(p) & ((1: uint << (8 * n)) - 1))) * K2;
  var h = (h1 ^ rotl(h2, 32)) * K1;
  h ^= h >> 32;
  return if h != 0 then h else 1;  // 0 marque une case vide
}
inline proc partOf(h: uint): int do return (h >> (64 - PBITS)): int;

// ------------------------------------------------------------------------------------------------ table de hachage
// Adressage ouvert, sondage linéaire, capacité en puissance de deux, clé et valeur dans la même case ; doublement
// quand la table est à moitié pleine. Clés entières positives ou nulles ; -1 marque une case vide.
record Cell {
  var key, val: int;
}
record Map {
  var cells: c_ptr(Cell);
  var mask, count: int;
  var arena: c_ptr(Arena);
}

proc mapInit(ref m: Map, a: c_ptr(Arena), cap: int) {
  m.arena = a;
  m.mask = cap - 1;
  m.count = 0;
  m.cells = arenaAlloc(a.deref(), cap * 16): c_ptr(Cell);
  memset(m.cells: c_ptr(void), 0xFF, (cap * 16): c_size_t);
}
proc pow2For(n: int): int {  // capacité pour n clés : au moins le double, 16 au moins
  var cap = 16;
  while cap < 2 * n do cap *= 2;
  return cap;
}
// Capacité de départ d'une table d'agrégation qui recevra n tuples : celle d'un huitième de n clés ; elle double
// ensuite à la demande.
proc pow2Start(n: int): int do return pow2For(n / 8);
inline proc mapFindH(const ref m: Map, key: int, h: uint): c_ptr(Cell) {  // h : hachage de la clé
  var i = h: int & m.mask;
  while true {
    const c = m.cells + i;
    if c.deref().key == key then return c;
    if c.deref().key == -1 then return nil;
    i = (i + 1) & m.mask;
  }
  return nil;
}
inline proc mapFind(const ref m: Map, key: int): c_ptr(Cell) do return mapFindH(m, key, hashKey(key));
proc mapGrow(ref m: Map) {
  const old = m;
  mapInit(m, old.arena, 2 * (old.mask + 1));
  for j in 0..old.mask do
    if old.cells[j].key != -1 {
      var i = hashKey(old.cells[j].key): int & m.mask;
      while m.cells[i].key != -1 do i = (i + 1) & m.mask;
      m.cells[i] = old.cells[j];
    }
  m.count = old.count;
}
// Rend la case de la clé, créée avec la valeur 0 si elle manquait (fresh le dit).
inline proc mapUpsert(ref m: Map, key: int, ref fresh: bool): c_ptr(Cell) {
  if (m.count + 1) * 2 > m.mask + 1 then mapGrow(m);
  var i = hashKey(key): int & m.mask;
  while true {
    const c = m.cells + i;
    if c.deref().key == key {
      fresh = false;
      return c;
    }
    if c.deref().key == -1 {
      c.deref().key = key;
      c.deref().val = 0;
      m.count += 1;
      fresh = true;
      return c;
    }
    i = (i + 1) & m.mask;
  }
  return nil;
}
inline proc mapUpsert(ref m: Map, key: int): c_ptr(Cell) {
  var fresh: bool;
  return mapUpsert(m, key, fresh);
}

// Filtre de Bloom par blocs, devant les sondes de semi-jointure : 16 bits par clé, deux bits dans un même mot de
// 64 bits. Un refus est sûr ; une acceptation se confirme dans la table.
record Bloom {
  var bits: c_ptr(uint);
  var mask: int;
}
proc bloomInit(ref f: Bloom, a: c_ptr(Arena), nkeys: int) {
  var words = 64;
  while words * 4 < nkeys do words *= 2;
  f.bits = arenaAlloc(a.deref(), words * 8): c_ptr(uint);
  memset(f.bits: c_ptr(void), 0, (words * 8): c_size_t);
  f.mask = words - 1;
}
inline proc bloomBits(h: uint): uint do return (1: uint << (h & 63)) | (1: uint << ((h >> 6) & 63));
inline proc bloomAdd(const ref f: Bloom, h: uint) {
  f.bits[(h >> 12): int & f.mask] |= bloomBits(h);
}
inline proc bloomTest(const ref f: Bloom, h: uint): bool {
  const m = bloomBits(h);
  return (f.bits[(h >> 12): int & f.mask] & m) == m;
}

// Même table pour des clés faites d'un entier et d'une chaîne : la case garde le hachage, l'entier, la position
// et la longueur de la chaîne, et un compte. Hachage nul : case vide.
record SCell {
  var hash: uint;
  var ikey, pos: int;
  var len, count: uint(32);
}
record SMap {
  var cells: c_ptr(SCell);
  var mask, n: int;
  var arena: c_ptr(Arena);
  var strs: bytePtr;
}

proc smapInit(ref m: SMap, a: c_ptr(Arena), cap: int, strs: bytePtr) {
  m.arena = a;
  m.mask = cap - 1;
  m.n = 0;
  m.strs = strs;
  m.cells = arenaAlloc(a.deref(), cap * 32): c_ptr(SCell);
  memset(m.cells: c_ptr(void), 0, (cap * 32): c_size_t);
}
proc smapGrow(ref m: SMap) {
  const old = m;
  smapInit(m, old.arena, 2 * (old.mask + 1), old.strs);
  for j in 0..old.mask do
    if old.cells[j].hash != 0 {
      var i = old.cells[j].hash: int & m.mask;
      while m.cells[i].hash != 0 do i = (i + 1) & m.mask;
      m.cells[i] = old.cells[j];
    }
  m.n = old.n;
}
inline proc smapAdd(ref m: SMap, hash: uint, ikey: int, pos: int, len: uint(32)) {
  if (m.n + 1) * 2 > m.mask + 1 then smapGrow(m);
  var i = hash: int & m.mask;
  while true {
    ref c = m.cells[i];
    if c.hash == hash && c.ikey == ikey && c.len == len &&
       memcmp((m.strs + c.pos): c_ptr(void), (m.strs + pos): c_ptr(void), len: c_size_t) == 0 {
      c.count += 1;
      return;
    }
    if c.hash == 0 {
      c.hash = hash;
      c.ikey = ikey;
      c.pos = pos;
      c.len = len;
      c.count = 1;
      m.n += 1;
      return;
    }
    i = (i + 1) & m.mask;
  }
}

// ------------------------------------------------------------------------------------------------ sélection, T1
record Agg1 {  // un groupe de T1
  var qty, base, discPrice, charge, disc, count, pad0, pad1: int;
}

// Sélection. Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises ; sans branchement.
inline proc selBetween(v: c_ptr(int(32)), n: int, lo: int(32), hi: int(32), base: int, pos: c_ptr(int(32))): int
    where !special {
  var k = 0;
  for i in 0..#n {
    pos[k] = (base + i): int(32);
    k += (v[i] >= lo): int & (v[i] <= hi): int;
  }
  return k;
}
// Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
inline proc keepBetween(v: c_ptr(int(32)), posIn: c_ptr(int(32)), payIn: c_ptr(int(32)), n: int, lo: int(32),
                        hi: int(32), posOut: c_ptr(int(32)), payOut: c_ptr(int(32))): int where !special {
  var k = 0;
  for i in 0..#n {
    posOut[k] = posIn[i];
    payOut[k] = payIn[i];
    k += (v[i] >= lo): int & (v[i] <= hi): int;
  }
  return k;
}

// Agrégation de T1 : un vecteur de n lignes dans le tableau des six groupes ; ship non nul : seules comptent les
// lignes dont la date ne dépasse pas cut (vecteur de sélection dans sel).
inline proc t1Add(agg: c_ptr(Agg1), grp: c_ptr(int(32)), qty: c_ptr(int(32)), ext: c_ptr(int(32)),
                  disc: c_ptr(int(32)), dp: c_ptr(int), ch: c_ptr(int), i: int) {
  ref g = agg[grp[i]];
  g.qty += qty[i];
  g.base += ext[i];
  g.discPrice += dp[i];
  g.charge += ch[i];
  g.disc += disc[i];
  g.count += 1;
}
inline proc t1Aggregate(agg: c_ptr(Agg1), grp: c_ptr(int(32)), qty: c_ptr(int(32)), ext: c_ptr(int(32)),
                        disc: c_ptr(int(32)), dp: c_ptr(int), ch: c_ptr(int), ship: c_ptr(int(32)), cut: int(32),
                        n: int, sel: c_ptr(int(32))) where !special {
  if ship == nil {
    for i in 0..#n do t1Add(agg, grp, qty, ext, disc, dp, ch, i);
  } else {
    const k = selBetween(ship, n, min(int(32)), cut, 0, sel);
    for j in 0..#k do t1Add(agg, grp, qty, ext, disc, dp, ch, sel[j]);
  }
}

// ------------------------------------------------------------------------------------------------ partitions
// Tampons d'un fil : pour chaque partition, une liste de morceaux de CHUNK octets pris dans son arène.
record PChunk {  // 64 octets
  var next: c_ptr(void);
  var used, pad: uint(32);
  var fill: 6*int;
}
record Parts {
  var cur, lim: c_ptr(bytePtr);  // place du prochain tuple, fin du morceau en cours
  var head, tail: c_ptr(c_ptr(PChunk));
  var tsize: int;
  var arena: c_ptr(Arena);
}

proc partsInit(ref p: Parts, a: c_ptr(Arena), tsize: int) {
  if p.cur == nil {
    p.cur = allocate(bytePtr, NPART);
    p.lim = allocate(bytePtr, NPART);
    p.head = allocate(c_ptr(PChunk), NPART);
    p.tail = allocate(c_ptr(PChunk), NPART);
  }
  for k in 0..#NPART {
    p.cur[k] = nil;
    p.lim[k] = nil;
    p.head[k] = nil;
    p.tail[k] = nil;
  }
  p.tsize = tsize;
  p.arena = a;
}
proc partsChunk(const ref p: Parts, k: int): bytePtr {
  const c = arenaAlloc(p.arena.deref(), 64 + CHUNK): c_ptr(PChunk);
  c.deref().next = nil;
  c.deref().used = 0;
  const t = p.tail[k];
  if t != nil {
    t.deref().used = (p.cur[k] - at(t, 64, uint(8))): uint(32);
    t.deref().next = c: c_ptr(void);
  } else {
    p.head[k] = c;
  }
  p.tail[k] = c;
  p.cur[k] = at(c, 64, uint(8));
  p.lim[k] = p.cur[k] + CHUNK / p.tsize * p.tsize;
  return p.cur[k];
}
inline proc partsPush(const ref p: Parts, k: int, type T): c_ptr(T) {
  var t = p.cur[k];
  if t == p.lim[k] then t = partsChunk(p, k);
  p.cur[k] = t + p.tsize;
  return t: c_ptr(void): c_ptr(T);
}
proc partsClose(const ref p: Parts) {
  for k in 0..#NPART {
    const t = p.tail[k];
    if t != nil then t.deref().used = (p.cur[k] - at(t, 64, uint(8))): uint(32);
  }
}
proc partsCount(p, nt: int, k: int): int {
  var n = 0;
  for t in 0..#nt {
    var c = p[t].head[k];
    while c != nil {
      n += c.deref().used: int / p[t].tsize;
      c = c.deref().next: c_ptr(PChunk);
    }
  }
  return n;
}
// Parcours des tuples (de type T) de la partition k dans les tampons de tous les fils.
iter partsEach(type T, p, nt: int, k: int): c_ptr(T) {
  for t in 0..#nt {
    var c = p[t].head[k];
    while c != nil {
      var x = at(c, 64, T);
      const e = at(c, 64 + c.deref().used: int, T);
      while x != e {
        yield x;
        x += 1;
      }
      c = c.deref().next: c_ptr(PChunk);
    }
  }
}
// Le même parcours, avec le tuple placé AHEAD tuples plus loin dans le même morceau (nil s'il n'y en a pas, et
// toujours nil au niveau portable) : le niveau spécialisé précharge ce que ce tuple touchera.
iter partsAhead(type T, p, nt: int, k: int): (c_ptr(T), c_ptr(T)) {
  for t in 0..#nt {
    var c = p[t].head[k];
    while c != nil {
      var x = at(c, 64, T);
      const e = at(c, 64 + c.deref().used: int, T);
      while x != e {
        yield (x, if special && e - x > AHEAD then x + AHEAD else nil: c_ptr(T));
        x += 1;
      }
      c = c.deref().next: c_ptr(PChunk);
    }
  }
}

// ------------------------------------------------------------------------------------------------ état des fils
record Scratch {
  var a, b, c, d, e, f, g, sel, sel2, sel3, pos: c_ptr(int(32));
  var x, y: c_ptr(int);
  var h: c_ptr(uint);
  var len, rows, tmp: c_ptr(int(32));
}
proc scratchInit(ref s: Scratch) {
  const m = hugeAlloc(11 * 4 * VEC + 3 * 8 * VEC + 2 * 4 * BLOCK + 4 * STEP);
  s.a = at(m, 0, int(32));
  s.b = at(m, 4 * VEC, int(32));
  s.c = at(m, 8 * VEC, int(32));
  s.d = at(m, 12 * VEC, int(32));
  s.e = at(m, 16 * VEC, int(32));
  s.f = at(m, 20 * VEC, int(32));
  s.g = at(m, 24 * VEC, int(32));
  s.sel = at(m, 28 * VEC, int(32));
  s.sel2 = at(m, 32 * VEC, int(32));
  s.sel3 = at(m, 36 * VEC, int(32));
  s.pos = at(m, 40 * VEC, int(32));
  s.x = at(m, 44 * VEC, int);
  s.y = at(m, 52 * VEC, int);
  s.h = at(m, 60 * VEC, uint);
  s.len = at(m, 68 * VEC, int(32));
  s.rows = at(m, 68 * VEC + 4 * BLOCK, int(32));
  s.tmp = at(m, 68 * VEC + 8 * BLOCK, int(32));
}
const arena = allocate(Arena, MAXT, clear=true);
const scratch = allocate(Scratch, MAXT, clear=true);
type PartsT = if special then PartsS else Parts;  // tampons de partition du niveau construit
const parts = allocate(PartsT, MAXT, clear=true);
const parts2 = allocate(PartsT, MAXT, clear=true);

// Liste d'entiers de 64 bits dans une arène.
record List {
  var v: c_ptr(int);
  var n, cap: int;
  var a: c_ptr(Arena);
}
proc listInit(ref l: List, a: c_ptr(Arena)) {
  l.v = nil;
  l.n = 0;
  l.cap = 0;
  l.a = a;
}
proc listGrow(ref l: List) {
  const cap = if l.cap != 0 then 2 * l.cap else 1024;
  const v = arenaAlloc(l.a.deref(), cap * 8): c_ptr(int);
  if l.n != 0 then memcpy(v: c_ptr(void), l.v: c_ptr(void), (l.n * 8): c_size_t);
  l.v = v;
  l.cap = cap;
}
inline proc listPush(ref l: List, x: int) {
  if l.n == l.cap then listGrow(l);
  l.v[l.n] = x;
  l.n += 1;
}

// ------------------------------------------------------------------------------------------------ résultat
var res: bytePtr;
var resLen = 0, resCap = 0;
proc outBytes(p: bytePtr, n: int) {
  if resLen + n > resCap {
    resCap = 2 * (resLen + n) + 4096;
    const grown = allocate(uint(8), resCap);
    if resLen != 0 then memcpy(grown: c_ptr(void), res: c_ptr(void), resLen: c_size_t);
    if res != nil then deallocate(res);
    res = grown;
  }
  memcpy((res + resLen): c_ptr(void), p: c_ptr(void), n: c_size_t);
  resLen += n;
}
proc outText(s: string) {
  outBytes(s.c_str(): c_ptr(void): bytePtr, s.numBytes);
}
proc fnv1a(p: bytePtr, n: int): uint {
  var h: uint = 0xCBF29CE484222325;
  for i in 0..#n do h = (h ^ p[i]) * 0x100000001B3;
  return h;
}

// ------------------------------------------------------------------------------------------------ dates
proc daysFromCivil(year: int, m: int, d: int): int(32) {  // jours depuis le 1er janvier 1970
  const y = if m <= 2 then year - 1 else year;
  const era = (if y >= 0 then y else y - 399) / 400;
  const yoe = y - era * 400;
  const doy = (153 * (m + (if m > 2 then -3 else 9)) + 2) / 5 + d - 1;
  const doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
  return (era * 146097 + doe - 719468): int(32);
}
const yearStart = allocate(int(32), 200);  // premier jour de chaque année à partir de 1970
inline proc yearOf(days: int(32)): int {
  var y = days: int / 366;
  while yearStart[y + 1] <= days do y += 1;
  return 1970 + y;
}

// ------------------------------------------------------------------------------------------------ sous-chaînes
// Lignes d'un bloc de chaînes qui contiennent l'aiguille (2 octets au moins) : les octets du bloc sont parcourus
// d'un trait, par mots de 8 octets ; un mot est candidat si, à une même position, il porte le premier octet de
// l'aiguille et le mot décalé de sa longueur moins un porte le dernier. Une occurrence compte si elle tient dans
// une ligne, et une ligne compte une fois.
param ONES: uint = 0x0101010101010101;
param HIGHS: uint = 0x8080808080808080;
inline proc zeroBytes(x: uint): uint {  // bit de poids fort de chaque octet nul de x, exactement
  return ~(((x & ~HIGHS) + ~HIGHS) | x) & HIGHS;
}
proc searchBlock(buf: bytePtr, nbytes: int, len: c_ptr(int(32)), needle: bytePtr, m: int, rows: c_ptr(int(32))): int
    where !special {
  var r = 0, k = 0;
  var rowEnd = if nbytes != 0 then len[0]: int else 0;
  const first = ONES * needle[0], last = ONES * needle[m - 1];
  const stop = if nbytes >= m then nbytes - m + 1 else 0;  // positions de départ possibles : [0, stop)
  var i = 0;
  while i < stop {
    var cand: uint = 0;
    // boucle serrée sur les mots sans candidate
    while i + 8 <= stop {
      cand = zeroBytes((load64(buf + i) ^ first) | (load64(buf + i + m - 1) ^ last));
      if cand != 0 then break;
      i += 8;
    }
    if cand == 0 then  // fin du bloc : moins de 8 positions, octet par octet
      for j in i..<stop do
        if buf[j] == needle[0] && buf[j + m - 1] == needle[m - 1] then cand |= (0x80: uint) << (8 * (j - i));
    var next = i + 8;
    while cand != 0 {
      const pos = i + (ctz(cand): int >> 3);  // un bit candidat par octet du mot : rang du bit / 8
      cand &= cand - 1;
      if memcmp((buf + pos + 1): c_ptr(void), (needle + 1): c_ptr(void), (m - 2): c_size_t) != 0 then continue;
      while rowEnd <= pos {
        r += 1;
        rowEnd += len[r];
      }
      if pos + m <= rowEnd {  // la suite de la ligne est sautée
        rows[k] = r: int(32);
        k += 1;
        next = rowEnd;
        break;
      }
    }
    i = next;
  }
  return k;
}
// Longueurs d'un bloc de chaînes (dans len) ; rend le nombre de ses octets.
proc blockLengths(const ref c: Col, b: int, len: c_ptr(int(32))): int {
  const n = c.dir[b].count: int;
  unpack(c, b, 0, n, len);
  var total = 0;
  for i in 0..#n do total += len[i];
  return total;
}

// ------------------------------------------------------------------------------------------------ dix premiers
record Top {
  var count, len: uint(32);
  var ikey, pos: int;
}
record Top10 {
  var t: 10*Top;
  var n: int;
}
// Ordre : compte décroissant, entier croissant, chaîne croissante.
proc topBefore(const ref a: Top, const ref b: Top, strs: bytePtr): bool {
  if a.count != b.count then return a.count > b.count;
  if a.ikey != b.ikey then return a.ikey < b.ikey;
  const c = memcmp((strs + a.pos): c_ptr(void), (strs + b.pos): c_ptr(void), min(a.len, b.len): c_size_t);
  return if c != 0 then c < 0 else a.len < b.len;
}
proc topAdd(ref t: Top10, const ref x: Top, strs: bytePtr) {
  if t.n == 10 && !topBefore(x, t.t[9], strs) then return;
  var i = 9;
  if t.n < 10 {
    i = t.n;
    t.n += 1;
  }
  while i > 0 && topBefore(x, t.t[i - 1], strs) {
    t.t[i] = t.t[i - 1];
    i -= 1;
  }
  t.t[i] = x;
}

// ================================================================================================ T1 (TPC-H Q1)
var t1Ship, t1Rf, t1Ls, t1Qty, t1Ext, t1Disc, t1Tax: Col;
var t1Cut: int(32);
const t1Agg = allocate(Agg1, MAXT * 6, clear=true);

proc t1Task(tid: int) {
  const ref s = scratch[tid];
  var agg: 6*Agg1;
  const groups = c_ptrTo(agg): c_ptr(void): c_ptr(Agg1);
  var b = take();
  while b >= 0 {
    const ref e = t1Ship.dir[b];
    if e.min <= t1Cut {                  // sinon : bloc exclu par sa carte de zones
      const all = e.max <= t1Cut;        // bloc retenu en entier : le filtre n'est pas évalué
      const count = e.count: int;
      for st in 0..<count by VEC {
        const n = min(count - st, VEC);
        unpack(t1Rf, b, st, n, s.a);
        unpack(t1Ls, b, st, n, s.b);
        unpack(t1Qty, b, st, n, s.c);
        unpack(t1Ext, b, st, n, s.d);
        unpack(t1Disc, b, st, n, s.e);
        unpack(t1Tax, b, st, n, s.f);
        for i in 0..#n do s.x[i] = s.d[i]: int * (100 - s.e[i]);
        for i in 0..#n do s.y[i] = s.x[i] * (100 + s.f[i]);
        for i in 0..#n do s.g[i] = s.a[i] * 2 + s.b[i];
        var ship: c_ptr(int(32)) = nil;
        if !all {
          unpack(t1Ship, b, st, n, s.pos);
          ship = s.pos;
        }
        t1Aggregate(groups, s.g, s.c, s.d, s.e, s.x, s.y, ship, t1Cut, n, s.sel);
      }
    }
    b = take();
  }
  for g in 0..5 do t1Agg[6 * tid + g] = agg[g];
}
proc t1Open() {
  t1Ship = colOpen("lineitem", "l_shipdate");
  t1Rf = colOpen("lineitem", "l_returnflag");
  t1Ls = colOpen("lineitem", "l_linestatus");
  t1Qty = colOpen("lineitem", "l_quantity");
  t1Ext = colOpen("lineitem", "l_extendedprice");
  t1Disc = colOpen("lineitem", "l_discount");
  t1Tax = colOpen("lineitem", "l_tax");
  t1Cut = daysFromCivil(1998, 9, 2);
}
proc t1Run() {
  counterSet(t1Ship.nblocks);
  coforall tid in 0..#NT do t1Task(tid);
  for g in 0..5 {
    var a: Agg1;
    for t in 0..#NT {
      const ref x = t1Agg[6 * t + g];
      a.qty += x.qty;
      a.base += x.base;
      a.discPrice += x.discPrice;
      a.charge += x.charge;
      a.disc += x.disc;
      a.count += x.count;
    }
    if a.count == 0 then continue;
    const (rf, n1) = dictEntry(t1Rf, g / 2), (ls, n2) = dictEntry(t1Ls, g % 2);
    outBytes(rf, n1);
    outText("|");
    outBytes(ls, n2);
    outText("|" + a.qty: string + "|" + a.base: string + "|" + a.discPrice: string + "|" + a.charge: string + "|" +
            a.disc: string + "|" + a.count: string + "\n");
  }
}

// ================================================================================================ T6 (TPC-H Q6)
var t6Ship, t6Disc, t6Qty, t6Ext: Col;
var t6Lo, t6Hi: int(32);
const t6Sum = allocate(int, MAXT * 8, clear=true);

proc t6Task(tid: int) {
  const ref s = scratch[tid];
  var sum = 0;
  var b = take();
  while b >= 0 {
    const ref e = t6Ship.dir[b];
    if e.max >= t6Lo && e.min < t6Hi {
      const count = e.count: int;
      for st in 0..<count by VEC {
        const n = min(count - st, VEC);
        unpack(t6Ship, b, st, n, s.a);
        const k = selBetween(s.a, n, t6Lo, t6Hi - 1, st, s.pos);
        if k == 0 then continue;
        unpackSel(t6Disc, b, s.pos, k, s.b, s.tmp);
        const k2 = keepBetween(s.b, s.pos, s.b, k, 5, 7, s.sel, s.c);
        if k2 == 0 then continue;
        unpackSel(t6Qty, b, s.sel, k2, s.d, s.tmp);
        const k3 = keepBetween(s.d, s.sel, s.c, k2, min(int(32)), 2399, s.sel2, s.e);
        if k3 == 0 then continue;
        unpackSel(t6Ext, b, s.sel2, k3, s.f, s.tmp);
        for i in 0..#k3 do sum += s.f[i]: int * s.e[i];
      }
    }
    b = take();
  }
  t6Sum[8 * tid] = sum;
}
proc t6Open() {
  t6Ship = colOpen("lineitem", "l_shipdate");
  t6Disc = colOpen("lineitem", "l_discount");
  t6Qty = colOpen("lineitem", "l_quantity");
  t6Ext = colOpen("lineitem", "l_extendedprice");
  t6Lo = daysFromCivil(1994, 1, 1);
  t6Hi = daysFromCivil(1995, 1, 1);
}
proc t6Run() {
  counterSet(t6Ship.nblocks);
  coforall tid in 0..#NT do t6Task(tid);
  var sum = 0;
  for t in 0..#NT do sum += t6Sum[8 * t];
  outText(sum: string + "\n");
}

// ================================================================================================ T9 (TPC-H Q9)
// 1. part : noms qui contiennent « green » -> ensemble de pièces (table et filtre de Bloom) ;
// 2. partsupp : lignes de ces pièces -> (pièce, fournisseur) -> coût ; 3. supplier -> nation ;
// 4. lineitem : lignes de ces pièces, montant et nation, réparties par commande ;
// 5. orders : (commande, date) réparties de même ; 6. par partition : table des lignes de lineitem, sondée par les
//    commandes ; agrégat par nation et année.
record T9Tuple {
  var okey, nation: int(32);
  var amount: int;
}
record T9Order {
  var okey, date: int(32);
}
var t9PPartkey, t9PName, t9PsPartkey, t9PsSuppkey, t9PsCost, t9SSuppkey, t9SNationkey, t9NNationkey, t9NName: Col;
var t9LPartkey, t9LSuppkey, t9LOrderkey, t9LQty, t9LExt, t9LDisc, t9OOrderkey, t9OOrderdate: Col;
const t9L1 = allocate(List, MAXT, clear=true), t9L2 = allocate(List, MAXT, clear=true);  // listes des fils
var t9Part, t9Ps, t9Supp: Map;
const t9Agg = allocate(Map, MAXT, clear=true);
var t9Fpart: Bloom;

proc t9PartTask(tid: int) {
  const ref s = scratch[tid];
  var l1: List;
  listInit(l1, arena + tid);
  const green = "green".c_str(): c_ptr(void): bytePtr;
  var b = take();
  while b >= 0 {
    const nbytes = blockLengths(t9PName, b, s.len);
    const k = searchBlock(t9PName.aux + t9PName.dir[b].auxOff: int, nbytes, s.len, green, 5, s.rows);
    for i in 0..<k by VEC {
      const n = min(k - i, VEC);
      unpackSel(t9PPartkey, b, s.rows + i, n, s.a, s.tmp);
      for j in 0..#n do listPush(l1, s.a[j]);
    }
    b = take();
  }
  t9L1[tid] = l1;
}
// Positions (dans le bloc) et clés des lignes d'un vecteur dont la clé est dans un ensemble (table et filtre).
inline proc semi(const ref set: Map, const ref filter: Bloom, key: c_ptr(int(32)), n: int, st: int,
                 pos: c_ptr(int(32)), keys: c_ptr(int(32))): int {
  var k = 0;
  for i in 0..#n {
    const h = hashKey(key[i]);
    if bloomTest(filter, h) && mapFindH(set, key[i], h) != nil {
      pos[k] = (st + i): int(32);
      keys[k] = key[i];
      k += 1;
    }
  }
  return k;
}
proc t9PsTask(tid: int) {
  const ref s = scratch[tid];
  var l1, l2: List;
  listInit(l1, arena + tid);
  listInit(l2, arena + tid);
  var b = take();
  while b >= 0 {
    const count = t9PsPartkey.dir[b].count: int;
    for st in 0..<count by VEC {
      const n = min(count - st, VEC);
      unpack(t9PsPartkey, b, st, n, s.a);
      const k = semi(t9Part, t9Fpart, s.a, n, st, s.pos, s.b);
      if k == 0 then continue;
      unpackSel(t9PsSuppkey, b, s.pos, k, s.c, s.tmp);
      unpackSel(t9PsCost, b, s.pos, k, s.d, s.tmp);
      for i in 0..#k {
        listPush(l1, (s.b[i]: int << 32) | s.c[i]: int);
        listPush(l2, s.d[i]);
      }
    }
    b = take();
  }
  t9L1[tid] = l1;
  t9L2[tid] = l2;
}
proc t9LineTask(tid: int) {
  const ref s = scratch[tid];
  ref p = parts[tid];
  partsInit(p, arena + tid, c_sizeof(T9Tuple): int);
  var b = take();
  while b >= 0 {
    const count = t9LPartkey.dir[b].count: int;
    for st in 0..<count by VEC {
      const n = min(count - st, VEC);
      unpack(t9LPartkey, b, st, n, s.a);
      const k = semi(t9Part, t9Fpart, s.a, n, st, s.pos, s.b);
      if k == 0 then continue;
      unpackSel(t9LSuppkey, b, s.pos, k, s.c, s.tmp);
      unpackSel(t9LOrderkey, b, s.pos, k, s.d, s.tmp);
      unpackSel(t9LQty, b, s.pos, k, s.e, s.tmp);
      unpackSel(t9LExt, b, s.pos, k, s.f, s.tmp);
      unpackSel(t9LDisc, b, s.pos, k, s.g, s.tmp);
      if special then
        for i in 0..#k {  // les cases des deux tables sont préchargées pour tout le vecteur
          prefetch(t9Ps.cells + (hashKey((s.b[i]: int << 32) | s.c[i]: int): int & t9Ps.mask));
          prefetch(t9Supp.cells + (hashKey(s.c[i]): int & t9Supp.mask));
        }
      for i in 0..#k {
        const cost = mapFind(t9Ps, (s.b[i]: int << 32) | s.c[i]: int).deref().val;
        const nation = mapFind(t9Supp, s.c[i]).deref().val;
        ref t = partsPush(p, partOf(hashKey(s.d[i])), T9Tuple).deref();
        t.okey = s.d[i];
        t.nation = nation: int(32);
        t.amount = s.f[i]: int * (100 - s.g[i]) - cost * s.e[i];
      }
    }
    b = take();
  }
  partsClose(p);
}
proc t9OrdersTask(tid: int) {
  const ref s = scratch[tid];
  ref p = parts2[tid];
  partsInit(p, arena + tid, c_sizeof(T9Order): int);
  var b = take();
  while b >= 0 {
    const count = t9OOrderkey.dir[b].count: int;
    for st in 0..<count by VEC {
      const n = min(count - st, VEC);
      unpack(t9OOrderkey, b, st, n, s.a);
      unpack(t9OOrderdate, b, st, n, s.b);
      for i in 0..#n do s.h[i] = hashKey(s.a[i]);
      for i in 0..#n {
        ref t = partsPush(p, partOf(s.h[i]), T9Order).deref();
        t.okey = s.a[i];
        t.date = s.b[i];
      }
    }
    b = take();
  }
  partsClose(p);
}
proc t9JoinTask(tid: int) {
  var agg: Map;
  mapInit(agg, arena + tid, 1024);
  var k = take();
  while k >= 0 {
    const n = partsCount(parts, NT, k);
    if n != 0 {
      const tu = arenaAlloc(arena[tid], n * 16): c_ptr(T9Tuple);
      const next = arenaAlloc(arena[tid], n * 4): c_ptr(int(32));
      var m: Map;  // commande -> rang de son dernier tuple ; next chaîne les tuples d'une même commande
      mapInit(m, arena + tid, pow2For(n));
      var i = 0;
      for t in partsEach(T9Tuple, parts, NT, k) {
        var fresh: bool;
        const c = mapUpsert(m, t.deref().okey, fresh);
        tu[i] = t.deref();
        next[i] = if fresh then -1: int(32) else c.deref().val: int(32);
        c.deref().val = i;
        i += 1;
      }
      for (o, oa) in partsAhead(T9Order, parts2, NT, k) {
        if special then if oa != nil then prefetch(m.cells + (hashKey(oa.deref().okey): int & m.mask));
        const c = mapFind(m, o.deref().okey);
        if c == nil then continue;
        const year = yearOf(o.deref().date);
        var j = c.deref().val: int(32);
        while j >= 0 {
          mapUpsert(agg, (tu[j].nation: int << 16) | year).deref().val += tu[j].amount;
          j = next[j];
        }
      }
    }
    k = take();
  }
  t9Agg[tid] = agg;
}
proc t9Open() {
  t9PPartkey = colOpen("part", "p_partkey");
  t9PName = colOpen("part", "p_name");
  t9PsPartkey = colOpen("partsupp", "ps_partkey");
  t9PsSuppkey = colOpen("partsupp", "ps_suppkey");
  t9PsCost = colOpen("partsupp", "ps_supplycost");
  t9SSuppkey = colOpen("supplier", "s_suppkey");
  t9SNationkey = colOpen("supplier", "s_nationkey");
  t9NNationkey = colOpen("nation", "n_nationkey");
  t9NName = colOpen("nation", "n_name");
  t9LPartkey = colOpen("lineitem", "l_partkey");
  t9LSuppkey = colOpen("lineitem", "l_suppkey");
  t9LOrderkey = colOpen("lineitem", "l_orderkey");
  t9LQty = colOpen("lineitem", "l_quantity");
  t9LExt = colOpen("lineitem", "l_extendedprice");
  t9LDisc = colOpen("lineitem", "l_discount");
  t9OOrderkey = colOpen("orders", "o_orderkey");
  t9OOrderdate = colOpen("orders", "o_orderdate");
}
record T9Row {
  var name: bytes;
  var year, sum: int;
}
record T9Order_ : relativeComparator {  // nom, puis année décroissante
  proc compare(x: T9Row, y: T9Row): int {
    if x.name != y.name then return if x.name < y.name then -1 else 1;
    return if x.year > y.year then -1 else if x.year < y.year then 1 else 0;
  }
}
proc t9Run() {
  const a0 = arena;
  const ref s = scratch[0];
  counterSet(t9PName.nblocks);
  coforall tid in 0..#NT do t9PartTask(tid);
  var n = 0;
  for t in 0..#NT do n += t9L1[t].n;
  mapInit(t9Part, a0, pow2For(n));
  bloomInit(t9Fpart, a0, n);
  for t in 0..#NT do
    for i in 0..#t9L1[t].n {
      mapUpsert(t9Part, t9L1[t].v[i]);
      bloomAdd(t9Fpart, hashKey(t9L1[t].v[i]));
    }
  counterSet(t9PsPartkey.nblocks);
  coforall tid in 0..#NT do t9PsTask(tid);
  n = 0;
  for t in 0..#NT do n += t9L1[t].n;
  mapInit(t9Ps, a0, pow2For(n));
  for t in 0..#NT do
    for i in 0..#t9L1[t].n do mapUpsert(t9Ps, t9L1[t].v[i]).deref().val = t9L2[t].v[i];
  mapInit(t9Supp, a0, pow2For(t9SSuppkey.nrows));
  for b in 0..#t9SSuppkey.nblocks {
    const count = t9SSuppkey.dir[b].count: int;
    for st in 0..<count by VEC {
      const m = min(count - st, VEC);
      unpack(t9SSuppkey, b, st, m, s.a);
      unpack(t9SNationkey, b, st, m, s.b);
      for i in 0..#m do mapUpsert(t9Supp, s.a[i]).deref().val = s.b[i];
    }
  }
  counterSet(t9LPartkey.nblocks);
  coforall tid in 0..#NT do t9LineTask(tid);
  counterSet(t9OOrderkey.nblocks);
  coforall tid in 0..#NT do t9OrdersTask(tid);
  counterSet(NPART);
  coforall tid in 0..#NT do t9JoinTask(tid);
  // fusion ; nation -> nom ; tri par nom puis année décroissante
  var total: Map;
  mapInit(total, a0, 1024);
  for t in 0..#NT do
    for j in 0..t9Agg[t].mask do
      if t9Agg[t].cells[j].key != -1 then mapUpsert(total, t9Agg[t].cells[j].key).deref().val += t9Agg[t].cells[j].val;
  var nat: Map;
  mapInit(nat, a0, 64);
  unpack(t9NNationkey, 0, 0, t9NNationkey.nrows, s.a);
  unpack(t9NName, 0, 0, t9NName.nrows, s.b);
  for i in 0..#t9NNationkey.nrows do mapUpsert(nat, s.a[i]).deref().val = s.b[i];
  var rows: [0..#total.count] T9Row;
  var nr = 0;
  for j in 0..total.mask do
    if total.cells[j].key != -1 {
      const (p, len) = dictEntry(t9NName, mapFind(nat, total.cells[j].key >> 16).deref().val);
      rows[nr].name = try! bytes.createCopyingBuffer(p, length=len);
      rows[nr].year = total.cells[j].key & 0xFFFF;
      rows[nr].sum = total.cells[j].val;
      nr += 1;
    }
  sort(rows, comparator=new T9Order_());
  for r in rows {
    outBytes(r.name.c_str(): c_ptr(void): bytePtr, r.name.numBytes);
    outText("|" + r.year: string + "|" + r.sum: string + "\n");
  }
}

// ================================================================================================ T18 (TPC-H Q18)
record KeyQty {
  var key, qty: int(32);
}
record T18Row {
  var okey, cust, date, price, sum: int;
  var name: bytePtr;
  var len: int;
}
record T18Order : relativeComparator {  // prix décroissant, date, commande
  proc compare(x: T18Row, y: T18Row): int {
    if x.price != y.price then return if x.price > y.price then -1 else 1;
    if x.date != y.date then return if x.date < y.date then -1 else 1;
    return if x.okey < y.okey then -1 else if x.okey > y.okey then 1 else 0;
  }
}
var t18LOrderkey, t18LQty, t18OOrderkey, t18OCustkey, t18OOrderdate, t18OTotalprice, t18CCustkey, t18CName: Col;
const t18L1 = allocate(List, MAXT, clear=true), t18L2 = allocate(List, MAXT, clear=true),
      t18L3 = allocate(List, MAXT, clear=true), t18L4 = allocate(List, MAXT, clear=true);
var t18Big, t18Cust: Map;
const t18Sums = allocate(Map, MAXT, clear=true);
var t18Fbig, t18Fcust: Bloom;

proc t18ScatterTask(tid: int) {  // lineitem réparti par commande
  const ref s = scratch[tid];
  ref p = parts[tid];
  partsInit(p, arena + tid, c_sizeof(KeyQty): int);
  var b = take();
  while b >= 0 {
    const count = t18LOrderkey.dir[b].count: int;
    for st in 0..<count by VEC {
      const n = min(count - st, VEC);
      unpack(t18LOrderkey, b, st, n, s.a);
      unpack(t18LQty, b, st, n, s.b);
      for i in 0..#n do s.h[i] = hashKey(s.a[i]);
      for i in 0..#n {
        ref t = partsPush(p, partOf(s.h[i]), KeyQty).deref();
        t.key = s.a[i];
        t.qty = s.b[i];
      }
    }
    b = take();
  }
  partsClose(p);
}
proc t18AggTask(tid: int) {  // une partition : somme par commande ; garde celles de plus de 300 unités
  var l1: List;
  listInit(l1, arena + tid);
  var k = take();
  while k >= 0 {
    var m: Map;
    mapInit(m, arena + tid, pow2Start(partsCount(parts, NT, k)));
    for (t, ta) in partsAhead(KeyQty, parts, NT, k) {
      if special then if ta != nil then prefetch(m.cells + (hashKey(ta.deref().key): int & m.mask));
      mapUpsert(m, t.deref().key).deref().val += t.deref().qty;
    }
    for j in 0..m.mask do
      if m.cells[j].key != -1 && m.cells[j].val > 30000 then listPush(l1, m.cells[j].key);
    k = take();
  }
  t18L1[tid] = l1;
}
proc t18OrdersTask(tid: int) {  // commandes retenues : client, date, prix
  const ref s = scratch[tid];
  var l1, l2, l3, l4: List;
  listInit(l1, arena + tid);
  listInit(l2, arena + tid);
  listInit(l3, arena + tid);
  listInit(l4, arena + tid);
  var b = take();
  while b >= 0 {
    const count = t18OOrderkey.dir[b].count: int;
    for st in 0..<count by VEC {
      const n = min(count - st, VEC);
      unpack(t18OOrderkey, b, st, n, s.a);
      const k = semi(t18Big, t18Fbig, s.a, n, st, s.pos, s.b);
      if k == 0 then continue;
      unpackSel(t18OCustkey, b, s.pos, k, s.c, s.tmp);
      unpackSel(t18OOrderdate, b, s.pos, k, s.d, s.tmp);
      unpackSel(t18OTotalprice, b, s.pos, k, s.e, s.tmp);
      for i in 0..#k {
        listPush(l1, s.b[i]);
        listPush(l2, s.c[i]);
        listPush(l3, s.d[i]);
        listPush(l4, s.e[i]);
      }
    }
    b = take();
  }
  t18L1[tid] = l1;
  t18L2[tid] = l2;
  t18L3[tid] = l3;
  t18L4[tid] = l4;
}
proc t18CustTask(tid: int) {  // clients de ces commandes : position et longueur de leur nom
  const ref s = scratch[tid];
  var l1, l2, l3: List;
  listInit(l1, arena + tid);
  listInit(l2, arena + tid);
  listInit(l3, arena + tid);
  var b = take();
  while b >= 0 {
    const count = t18CCustkey.dir[b].count: int;
    var pos = t18CName.dir[b].auxOff: int;
    for st in 0..<count by VEC {
      const n = min(count - st, VEC);
      unpack(t18CCustkey, b, st, n, s.a);
      unpack(t18CName, b, st, n, s.b);
      for i in 0..#n {
        const h = hashKey(s.a[i]);
        if bloomTest(t18Fcust, h) && mapFindH(t18Cust, s.a[i], h) != nil {
          listPush(l1, s.a[i]);
          listPush(l2, pos);
          listPush(l3, s.b[i]);
        }
        pos += s.b[i];
      }
    }
    b = take();
  }
  t18L1[tid] = l1;
  t18L2[tid] = l2;
  t18L3[tid] = l3;
}
proc t18SumTask(tid: int) {  // lineitem des commandes retenues : somme des quantités
  const ref s = scratch[tid];
  var m: Map;
  mapInit(m, arena + tid, 1024);
  var b = take();
  while b >= 0 {
    const count = t18LOrderkey.dir[b].count: int;
    for st in 0..<count by VEC {
      const n = min(count - st, VEC);
      unpack(t18LOrderkey, b, st, n, s.a);
      const k = semi(t18Big, t18Fbig, s.a, n, st, s.pos, s.b);
      if k == 0 then continue;
      unpackSel(t18LQty, b, s.pos, k, s.c, s.tmp);
      for i in 0..#k do mapUpsert(m, s.b[i]).deref().val += s.c[i];
    }
    b = take();
  }
  t18Sums[tid] = m;
}
proc t18Open() {
  t18LOrderkey = colOpen("lineitem", "l_orderkey");
  t18LQty = colOpen("lineitem", "l_quantity");
  t18OOrderkey = colOpen("orders", "o_orderkey");
  t18OCustkey = colOpen("orders", "o_custkey");
  t18OOrderdate = colOpen("orders", "o_orderdate");
  t18OTotalprice = colOpen("orders", "o_totalprice");
  t18CCustkey = colOpen("customer", "c_custkey");
  t18CName = colOpen("customer", "c_name");
}
proc t18Run() {
  const a0 = arena;
  // 1. et 2. agrégation de lineitem par commande ; 3. commandes de plus de 300 unités
  counterSet(t18LOrderkey.nblocks);
  coforall tid in 0..#NT do t18ScatterTask(tid);
  counterSet(NPART);
  coforall tid in 0..#NT do t18AggTask(tid);
  var n = 0;
  for t in 0..#NT do n += t18L1[t].n;
  mapInit(t18Big, a0, pow2For(n));
  bloomInit(t18Fbig, a0, n);
  for t in 0..#NT do
    for i in 0..#t18L1[t].n {
      mapUpsert(t18Big, t18L1[t].v[i]);
      bloomAdd(t18Fbig, hashKey(t18L1[t].v[i]));
    }
  // 4. leurs lignes dans orders
  counterSet(t18OOrderkey.nblocks);
  coforall tid in 0..#NT do t18OrdersTask(tid);
  var rows: [0..#n] T18Row;
  var nr = 0;
  mapInit(t18Cust, a0, pow2For(n));
  bloomInit(t18Fcust, a0, n);
  for t in 0..#NT do
    for i in 0..#t18L1[t].n {
      rows[nr].okey = t18L1[t].v[i];
      rows[nr].cust = t18L2[t].v[i];
      rows[nr].date = t18L3[t].v[i];
      rows[nr].price = t18L4[t].v[i];
      nr += 1;
      mapUpsert(t18Cust, t18L2[t].v[i]);
      bloomAdd(t18Fcust, hashKey(t18L2[t].v[i]));
    }
  // 5. leurs clients ; 6. leurs lignes dans lineitem
  counterSet(t18CCustkey.nblocks);
  coforall tid in 0..#NT do t18CustTask(tid);
  var name: Map;  // client -> rang dans les listes des fils
  mapInit(name, a0, pow2For(n));
  var pos, len: List;
  listInit(pos, a0);
  listInit(len, a0);
  for t in 0..#NT do
    for i in 0..#t18L1[t].n {
      mapUpsert(name, t18L1[t].v[i]).deref().val = pos.n;
      listPush(pos, t18L2[t].v[i]);
      listPush(len, t18L3[t].v[i]);
    }
  counterSet(t18LOrderkey.nblocks);
  coforall tid in 0..#NT do t18SumTask(tid);
  for i in 0..#nr {
    for t in 0..#NT {
      const c = mapFind(t18Sums[t], rows[i].okey);
      if c != nil then rows[i].sum += c.deref().val;
    }
    const j = mapFind(name, rows[i].cust).deref().val;
    rows[i].name = t18CName.aux + pos.v[j];
    rows[i].len = len.v[j];
  }
  sort(rows, comparator=new T18Order());
  for i in 0..#min(nr, 100) {
    const ref r = rows[i];
    outBytes(r.name, r.len);
    outText("|" + r.cust: string + "|" + r.okey: string + "|" + r.date: string + "|" + r.price: string + "|" +
            r.sum: string + "\n");
  }
}

// ================================================================================================ TS (tri de orders)
// Ordre : prix décroissant, date, clé de commande. Tuple de 16 octets : clé de tri (écart au prix maximal sur les
// bits hauts, date sur les 16 bits bas), puis clé de commande.
param TS_RANKS = 10000;  // rangs par ligne du résultat
record TSTuple {
  var key, okey: int;
}
inline proc less(const ref a: TSTuple, const ref b: TSTuple): bool {
  return a.key < b.key || (a.key == b.key && a.okey < b.okey);
}
var tsPrice, tsDate, tsOkey: Col;
var tsPmax, tsTotal, tsNblocks: int;
var tsShift: int;                                 // partition : écart au prix maximal >> tsShift
const tsBase = allocate(int, NPART, clear=true);  // rang de départ de chaque partition
// par fil et par bloc de rangs : somme, dernière ligne
const tsSum = allocate(c_ptr(int), MAXT, clear=true), tsLkey = allocate(c_ptr(int), MAXT, clear=true),
      tsLokey = allocate(c_ptr(int), MAXT, clear=true);

proc tsScatterTask(tid: int) {  // tuples répartis par plages de prix
  const ref s = scratch[tid];
  ref p = parts[tid];
  partsInit(p, arena + tid, c_sizeof(TSTuple): int);
  const pmax = tsPmax, shift = tsShift;
  var b = take();
  while b >= 0 {
    const count = tsPrice.dir[b].count: int;
    for st in 0..<count by VEC {
      const n = min(count - st, VEC);
      unpack(tsPrice, b, st, n, s.a);
      unpack(tsDate, b, st, n, s.b);
      unpack(tsOkey, b, st, n, s.c);
      for i in 0..#n do s.x[i] = pmax - s.a[i];
      for i in 0..#n {
        ref t = partsPush(p, s.x[i] >> shift, TSTuple).deref();
        t.key = s.x[i] << 16 | s.b[i];
        t.okey = s.c[i];
      }
    }
    b = take();
  }
  partsClose(p);
}
// Tri d'une partition (SPEC 4.8), générique : la comparaison `less` du type des éléments est résolue à
// l'instanciation.
proc quickSort(first: c_ptr(?T), count: int): void {
  var a = first, n = count;
  while n > 24 {
    const m = n / 2, l = n - 1;
    if less(a[m], a[0]) then a[0] <=> a[m];
    if less(a[l], a[0]) then a[0] <=> a[l];
    if less(a[l], a[m]) then a[m] <=> a[l];
    const pivot = a[m];
    var i = 0, j = n - 1;
    while true {
      do { i += 1; } while less(a[i], pivot);
      do { j -= 1; } while less(pivot, a[j]);
      if i >= j then break;
      a[i] <=> a[j];
    }
    const left = j + 1;  // a[0..<left] <= pivot <= a[left..<n]
    if left < n - left {
      quickSort(a, left);
      a += left;
      n -= left;
    } else {
      quickSort(a + left, n - left);
      n = left;
    }
  }
  for i in 1..<n {
    const x = a[i];
    var j = i;
    while j > 0 && less(x, a[j - 1]) {
      a[j] = a[j - 1];
      j -= 1;
    }
    a[j] = x;
  }
}
proc tsSortTask(tid: int) {  // une partition : recopiée, triée, puis parcourue avec le rang de chaque ligne
  const nblocks = tsNblocks, total = tsTotal;
  const sum = arenaAlloc(arena[tid], nblocks * 8): c_ptr(int), lkey = arenaAlloc(arena[tid], nblocks * 8): c_ptr(int),
        lokey = arenaAlloc(arena[tid], nblocks * 8): c_ptr(int);
  tsSum[tid] = sum;
  tsLkey[tid] = lkey;
  tsLokey[tid] = lokey;
  for b in 0..#nblocks {
    sum[b] = 0;
    lokey[b] = -1;
  }
  var k = take();
  while k >= 0 {
    const n = partsCount(parts, NT, k);
    if n > 0 {
      const tu = arenaAlloc(arena[tid], n * 16): c_ptr(TSTuple);
      var i = 0;
      for t in partsEach(TSTuple, parts, NT, k) {
        tu[i] = t.deref();
        i += 1;
      }
      quickSort(tu, n);
      var r = tsBase[k];  // rang de la ligne qui précède la partition
      for q in 0..#n {
        r += 1;
        const b = (r - 1) / TS_RANKS;
        sum[b] += r * (tu[q].okey % 1000);
        if r % TS_RANKS == 0 || r == total {
          lkey[b] = tu[q].key;
          lokey[b] = tu[q].okey;
        }
      }
    }
    k = take();
  }
}
proc tsOpen() {
  tsPrice = colOpen("orders", "o_totalprice");
  tsDate = colOpen("orders", "o_orderdate");
  tsOkey = colOpen("orders", "o_orderkey");
  var pmin = max(int);
  tsPmax = min(int);
  for b in 0..#tsPrice.nblocks {  // bornes du prix : cartes de zones
    pmin = min(pmin, tsPrice.dir[b].min);
    tsPmax = max(tsPmax, tsPrice.dir[b].max);
  }
  tsTotal = tsPrice.nrows;
  tsNblocks = (tsTotal + TS_RANKS - 1) / TS_RANKS;
  tsShift = 0;
  while (tsPmax - pmin) >> tsShift >= NPART do tsShift += 1;
}
proc tsRun() {
  counterSet(tsPrice.nblocks);
  coforall tid in 0..#NT do tsScatterTask(tid);
  var rank = 0;
  for k in 0..#NPART {
    tsBase[k] = rank;
    rank += partsCount(parts, NT, k);
  }
  counterSet(NPART);
  coforall tid in 0..#NT do tsSortTask(tid);
  for b in 0..#tsNblocks {
    var sum = 0, key = 0, okey = -1;
    for t in 0..#NT {
      sum += tsSum[t][b];
      if tsLokey[t][b] >= 0 {
        key = tsLkey[t][b];
        okey = tsLokey[t][b];
      }
    }
    outText(min((b + 1) * TS_RANKS, tsTotal): string + "|" + okey: string + "|" + (tsPmax - (key >> 16)): string + "|" +
            (key & 0xFFFF): string + "|" + sum: string + "\n");
  }
}

// ================================================================================================ C4
var c4Uid: Col;
const c4Count = allocate(int, MAXT * 8, clear=true), c4Minus1 = allocate(int, MAXT * 8, clear=true);

proc c4ScatterTask(tid: int) {
  const ref s = scratch[tid];
  ref p = parts[tid];
  partsInit(p, arena + tid, 8);
  var b = take();
  while b >= 0 {
    const count = c4Uid.dir[b].count: int;
    const v = blockWords(c4Uid, b): c_ptr(void): c_ptr(int);  // 64 bits : valeurs telles quelles
    for st in 0..<count by VEC {
      const n = min(count - st, VEC);
      for i in 0..#n do s.h[i] = hashKey(v[st + i]);
      for i in 0..#n do partsPush(p, partOf(s.h[i]), int).deref() = v[st + i];
    }
    b = take();
  }
  partsClose(p);
}
proc c4CountTask(tid: int) {
  var count = 0, minus1 = 0;
  var k = take();
  while k >= 0 {
    var m: Map;
    mapInit(m, arena + tid, pow2Start(partsCount(parts, NT, k)));
    for (t, ta) in partsAhead(int, parts, NT, k) {
      if special then if ta != nil then prefetch(m.cells + (hashKey(ta.deref()): int & m.mask));
      if t.deref() == -1 then minus1 = 1;  // la valeur qui marque les cases vides est comptée à part
      else mapUpsert(m, t.deref());
    }
    count += m.count;
    k = take();
  }
  c4Count[8 * tid] = count;
  c4Minus1[8 * tid] = minus1;
}
proc c4Open() {
  c4Uid = colOpen("hits", "UserID");
}
proc c4Run() {
  counterSet(c4Uid.nblocks);
  coforall tid in 0..#NT do c4ScatterTask(tid);
  counterSet(NPART);
  coforall tid in 0..#NT do c4CountTask(tid);
  var count = 0, minus1 = 0;
  for t in 0..#NT {
    count += c4Count[8 * t];
    minus1 |= c4Minus1[8 * t];
  }
  outText((count + minus1): string + "\n");
}

// ================================================================================================ agrégations par chaîne
// C12, C16, C33, C36 : les lignes retenues sont hachées, réparties, puis agrégées partition par partition ; chaque
// fil garde ses dix premiers groupes.
record STuple {
  var hash: uint;
  var ikey, pos: int;
  var len, pad: uint(32);
}
var csStr, csUid, csCounter, csDate, csDch, csRefresh: Col;
var csMode = 0;  // 12, 16, 33, 36
var csLo, csHi: int(32);
const csTop = allocate(Top10, MAXT, clear=true);

proc csScatterTask(tid: int) {
  const ref s = scratch[tid];
  ref p = parts[tid];
  partsInit(p, arena + tid, c_sizeof(STuple): int);
  const strs = csStr.aux;
  var b = take();
  while b >= 0 {
    const count = csStr.dir[b].count: int;
    var skip = false;
    if csMode == 36 {  // cartes de zones : compteur et date
      const ref ec = csCounter.dir[b], ed = csDate.dir[b];
      skip = ec.min > 62 || ec.max < 62 || ed.max < csLo || ed.min > csHi;
    }
    if !skip {
      const uid: c_ptr(int) = if csMode == 16 then blockWords(csUid, b): c_ptr(void): c_ptr(int) else nil;
      var pos = csStr.dir[b].auxOff: int;
      for st in 0..<count by VEC {
        const n = min(count - st, VEC);
        unpack(csStr, b, st, n, s.a);  // longueurs
        for i in 0..#n {
          s.x[i] = pos;
          pos += s.a[i];
        }
        var k = 0;
        if csMode == 36 {
          unpack(csCounter, b, st, n, s.b);
          k = selBetween(s.b, n, 62, 62, st, s.pos);
          if k == 0 then continue;
          unpackSel(csDate, b, s.pos, k, s.c, s.tmp);
          unpackSel(csDch, b, s.pos, k, s.d, s.tmp);
          unpackSel(csRefresh, b, s.pos, k, s.e, s.tmp);
          var k2 = 0;
          for i in 0..#k {
            const j = s.pos[i] - st;
            s.sel[k2] = j: int(32);
            k2 += (s.c[i] >= csLo): int & (s.c[i] <= csHi): int & (s.d[i] == 0): int & (s.e[i] == 0): int &
                  (s.a[j] > 0): int;
          }
          k = k2;
        } else if csMode == 12 {
          k = selBetween(s.a, n, 1, max(int(32)), 0, s.sel);
        } else {
          for i in 0..#n do s.sel[i] = i: int(32);
          k = n;
        }
        for j in 0..#k {
          const i = s.sel[j];
          s.h[j] = hashBytes(strs + s.x[i], s.a[i]);
        }
        if uid != nil then
          for j in 0..#k {
            const h = hash64(s.h[j] ^ (uid[st + s.sel[j]]: uint * K2));
            s.h[j] = if h != 0 then h else 1;
          }
        for j in 0..#k {
          const i = s.sel[j];
          ref t = partsPush(p, partOf(s.h[j]), STuple).deref();
          t.hash = s.h[j];
          t.ikey = if uid != nil then uid[st + i] else 0;
          t.pos = s.x[i];
          t.len = s.a[i]: uint(32);
        }
      }
    }
    b = take();
  }
  partsClose(p);
}
proc csAggTask(tid: int) {
  var top: Top10;
  const strs = csStr.aux;
  var k = take();
  while k >= 0 {
    var m: SMap;
    smapInit(m, arena + tid, pow2Start(partsCount(parts, NT, k)), strs);
    for (t, ta) in partsAhead(STuple, parts, NT, k) {
      if special then
        if ta != nil {  // à AHEAD tuples : la case et les octets du tuple ; à mi-distance : les octets de la case
          prefetch(m.cells + (ta.deref().hash: int & m.mask));
          prefetch(strs + ta.deref().pos);
          const half = t + AHEAD / 2;
          const c = m.cells + (half.deref().hash: int & m.mask);
          if c.deref().hash == half.deref().hash then prefetch(strs + c.deref().pos);
        }
      smapAdd(m, t.deref().hash, t.deref().ikey, t.deref().pos, t.deref().len);
    }
    for j in 0..m.mask do
      if m.cells[j].hash != 0 {
        var x: Top;
        x.count = m.cells[j].count;
        x.len = m.cells[j].len;
        x.ikey = m.cells[j].ikey;
        x.pos = m.cells[j].pos;
        topAdd(top, x, strs);
      }
    k = take();
  }
  csTop[tid] = top;
}
proc csOpen(mode: int) {
  csMode = mode;
  csStr = colOpen("hits", if mode == 12 || mode == 16 then "SearchPhrase" else "URL");
  if mode == 16 then csUid = colOpen("hits", "UserID");
  if mode == 36 {
    csCounter = colOpen("hits", "CounterID");
    csDate = colOpen("hits", "EventDate");
    csDch = colOpen("hits", "DontCountHits");
    csRefresh = colOpen("hits", "IsRefresh");
    csLo = daysFromCivil(2013, 7, 1);
    csHi = daysFromCivil(2013, 7, 31);
  }
}
proc csRun() {
  counterSet(csStr.nblocks);
  coforall tid in 0..#NT do csScatterTask(tid);
  counterSet(NPART);
  coforall tid in 0..#NT do csAggTask(tid);
  var all: Top10;
  for t in 0..#NT do
    for i in 0..#csTop[t].n do topAdd(all, csTop[t].t[i], csStr.aux);
  for i in 0..#all.n {
    if csMode == 16 then outText(all.t[i].ikey: string + "|");
    outBytes(csStr.aux + all.t[i].pos, all.t[i].len: int);
    outText("|" + all.t[i].count: string + "\n");
  }
}

// ================================================================================================ C20
var c20Url: Col;
const c20Count = allocate(int, MAXT * 8, clear=true);

proc c20Task(tid: int) {
  const ref s = scratch[tid];
  const google = "google".c_str(): c_ptr(void): bytePtr;
  var count = 0;
  var b = take();
  while b >= 0 {
    const nbytes = blockLengths(c20Url, b, s.len);
    count += searchBlock(c20Url.aux + c20Url.dir[b].auxOff: int, nbytes, s.len, google, 6, s.rows);
    b = take();
  }
  c20Count[8 * tid] = count;
}
proc c20Open() {
  c20Url = colOpen("hits", "URL");
}
proc c20Run() {
  counterSet(c20Url.nblocks);
  coforall tid in 0..#NT do c20Task(tid);
  var count = 0;
  for t in 0..#NT do count += c20Count[8 * t];
  outText(count: string + "\n");
}

// ================================================================================================ VK
// Les dix plus proches voisins de chaque vecteur de requête, en distance euclidienne au carré, par parcours exhaustif
// de la base. Par tranche de VK_TILE vecteurs de base : leurs normes, la tranche transposée (SPEC, 4.9), puis, pour
// VK_FRONT requêtes à la fois, leurs distances aux vecteurs de la tranche (norme de la requête + norme du vecteur -
// 2 x produit). Chaque fil garde, par requête, ses dix meilleurs dans un tableau trié par (distance, identifiant).
// La transposition, les distances et leur filtre sont du niveau : ceux du niveau portable sont ici, les autres dans
// special.chpl.
param VK_FRONT = if special then 4 else 2;  // requêtes menées de front devant une tranche
record Near {
  var d: real(32);
  var id: int(32);
}
var vkBase, vkQuery: Col;
var vkBv, vkQv, vkQn: c_ptr(real(32));  // les vecteurs sont lus en place
var vkBest: c_ptr(Near);
var vkNq = 0;

// Produit scalaire de deux vecteurs de VK, en simple précision. Seize voies : la composante k va à l'accumulateur
// k mod 16 ; puis réduction par moitiés.
inline proc dot(a: c_ptr(real(32)), b: c_ptr(real(32))): real(32) where !special {
  var s: 16 * real(32);
  for k in 0..<VK_DIM by 16 do
    for param j in 0..15 do s(j) += a[k + j] * b[k + j];
  for param j in 0..7 do s(j) += s(j + 8);
  for param j in 0..3 do s(j) += s(j + 4);
  return (s(0) + s(2)) + (s(1) + s(3));
}
inline proc nearBefore(d: real(32), id: int(32), const ref x: Near): bool do
  return d < x.d || (d == x.d && id < x.id);
// Insère (d, id) à sa place parmi les dix couples de b.
inline proc nearInsert(b: c_ptr(Near), d: real(32), id: int(32)) {
  var j = VK_K - 1;
  while j > 0 && nearBefore(d, id, b[j - 1]) {
    b[j] = b[j - 1];
    j -= 1;
  }
  b[j].d = d;
  b[j].id = id;
}
proc nearClear(b: c_ptr(Near), n: int) {
  for i in 0..#n {
    b[i].d = inf: real(32);
    b[i].id = max(int(32));
  }
}
// Tranche transposée : t porte les VK_TILE vecteurs d'une tranche composante par composante (t[k * VK_TILE + j] =
// composante k du vecteur j), une tranche incomplète complétée par des zéros. La copie va rangée par rangée.
proc vkTranspose(v: c_ptr(real(32)), n: int, t: c_ptr(real(32))) where !special {
  for k in 0..<VK_DIM do
    for j in 0..<VK_TILE do t[k * VK_TILE + j] = if j < n then v[j * VK_DIM + k] else 0.0: real(32);
}
// Distances d'une requête, puis de deux menées de front, aux VK_TILE vecteurs de la tranche : la composante k de la
// requête multiplie la rangée k, et VK_TILE accumulateurs portent les produits scalaires, sans voies ni réduction ;
// la boucle intérieure se vectorise sans réordonner un seul calcul. À deux requêtes, chaque rangée, lue une fois,
// sert les deux. Le langage n'a pas de quoi dire que deux pointeurs ne se recouvrent pas : les accumulateurs sont des
// n-uplets locaux, que le compilateur garde dans des registres d'une rangée à l'autre.
proc vkOne(t: c_ptr(real(32)), q: c_ptr(real(32)), norm: c_ptr(real(32)), qn: c_ptr(real(32)),
           dist: c_ptr(real(32))) where !special {
  var a: VK_TILE * real(32);
  for k in 0..<VK_DIM {
    const x = q[k], r = t + k * VK_TILE;
    for j in 0..<VK_TILE do a(j) += x * r[j];
  }
  const n = qn[0];
  for j in 0..<VK_TILE do dist[j] = n + norm[j] - 2.0: real(32) * a(j);
}
proc vkFront(t: c_ptr(real(32)), q: c_ptr(real(32)), norm: c_ptr(real(32)), qn: c_ptr(real(32)),
             dist: c_ptr(real(32))) where !special {
  var a, b: VK_TILE * real(32);
  for k in 0..<VK_DIM {
    const x = q[k], y = q[VK_DIM + k], r = t + k * VK_TILE;
    for j in 0..<VK_TILE {
      a(j) += x * r[j];
      b(j) += y * r[j];
    }
  }
  const n0 = qn[0], n1 = qn[1];
  for j in 0..<VK_TILE {
    dist[j] = n0 + norm[j] - 2.0: real(32) * a(j);
    dist[VK_TILE + j] = n1 + norm[j] - 2.0: real(32) * b(j);
  }
}
// Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id0, devant ses dix
// meilleurs. Si toutes dépassent celle du dixième, rien à faire : un compte ici, le masque d'une comparaison au
// niveau spécialisé. Sinon elles sont présentées dans l'ordre des identifiants, comme si les vecteurs étaient venus
// un par un.
inline proc vkOffer(dist: c_ptr(real(32)), n: int, id0: int(32), b: c_ptr(Near)) where !special {
  const w = b[VK_K - 1].d;
  var c = 0: int(32);
  for j in 0..<VK_TILE do c += (dist[j] <= w): int(32);
  if c == 0 then return;
  for i in 0..#n {
    const id = id0 + i: int(32);
    if nearBefore(dist[i], id, b[VK_K - 1]) then nearInsert(b, dist[i], id);
  }
}
proc vkTask(tid: int) {
  const mine = vkBest + tid * vkNq * VK_K;
  nearClear(mine, vkNq * VK_K);
  const norm = arenaAlloc(arena[tid], 4 * VK_TILE): c_ptr(real(32));
  const tile = arenaAlloc(arena[tid], 4 * VK_DIM * VK_TILE): c_ptr(real(32));  // la tranche transposée : 32 Kio
  const dist = arenaAlloc(arena[tid], 4 * VK_FRONT * VK_TILE): c_ptr(real(32));
  var m = take();
  while m >= 0 {
    const row = m * VEC, n = min(vkBase.nrows - row, VEC);
    var t = 0;
    while t < n {  // tranche de vecteurs qui tient dans le cache de premier niveau
      const tn = min(VK_TILE, n - t), v = vkBv + (row + t) * VK_DIM, id = (row + t): int(32);
      // normes : chaque vecteur avec lui-même ; une tranche incomplète : celles des zéros
      for i in 0..<VK_TILE do norm[i] = if i < tn then dot(v + i * VK_DIM, v + i * VK_DIM) else 0.0: real(32);
      vkTranspose(v, tn, tile);
      var q = 0;
      while q + VK_FRONT <= vkNq {
        vkFront(tile, vkQv + q * VK_DIM, norm, vkQn + q, dist);
        for z in 0..<VK_FRONT do vkOffer(dist + z * VK_TILE, tn, id, mine + (q + z) * VK_K);
        q += VK_FRONT;
      }
      while q < vkNq {
        vkOne(tile, vkQv + q * VK_DIM, norm, vkQn + q, dist);
        vkOffer(dist, tn, id, mine + q * VK_K);
        q += 1;
      }
      t += VK_TILE;
    }
    m = take();
  }
}
proc vkOpen() {
  vkBase = colOpen("base", "vec");
  vkQuery = colOpen("query", "vec");
  if vkBase.kind != 3 || vkQuery.kind != 3 || vkBase.auxCount != VK_DIM || vkQuery.auxCount != VK_DIM then die("vecteurs");
  vkBv = vkBase.data: c_ptr(void): c_ptr(real(32));
  vkQv = vkQuery.data: c_ptr(void): c_ptr(real(32));
  vkNq = vkQuery.nrows;
  vkQn = hugeAlloc(4 * vkNq): c_ptr(real(32));
  vkBest = hugeAlloc(8 * VK_K * vkNq * NT): c_ptr(Near);
}
proc vkRun() {
  for q in 0..#vkNq do vkQn[q] = dot(vkQv + q * VK_DIM, vkQv + q * VK_DIM);
  counterSet((vkBase.nrows + VEC - 1) / VEC);
  coforall tid in 0..#NT do vkTask(tid);
  var top: c_array(Near, VK_K);
  const ptop = c_ptrTo(top[0]);
  for q in 0..#vkNq {  // fusion des dix meilleurs de chaque fil
    nearClear(ptop, VK_K);
    for t in 0..#NT {
      const b = vkBest + (t * vkNq + q) * VK_K;
      for j in 0..#VK_K do
        if nearBefore(b[j].d, b[j].id, ptop[VK_K - 1]) then nearInsert(ptop, b[j].d, b[j].id);
    }
    for j in 0..#VK_K do
      if ptop[j].id != max(int(32)) then
        outText(q: string + "|" + (j + 1): string + "|" + ptop[j].id: string + "|" + (ptop[j].d: int): string + "\n");
  }
}

// ================================================================================================ principal
proc runQuery(q: string) {
  select q {
    when "t1" do t1Run();
    when "t6" do t6Run();
    when "t9" do t9Run();
    when "t18" do t18Run();
    when "ts" do tsRun();
    when "c4" do c4Run();
    when "c20" do c20Run();
    when "vk" do vkRun();
    otherwise do csRun();
  }
}
proc main(args: [] string) {
  if args.size < 5 then die("usage : olap <requête> <fils> <répétitions> <répertoire des données> [--print]");
  const q = args[1];
  NT = try! args[2]: int;
  const reps = try! args[3]: int;
  DATA = args[4];
  const print = args.size > 5 && args[5] == "--print";
  if NT < 1 || NT > MAXT then die("nombre de fils");
  for y in 0..#200 do yearStart[y] = daysFromCivil(1970 + y, 1, 1);
  for t in 0..#NT do scratchInit(scratch[t]);
  select q {
    when "t1" do t1Open();
    when "t6" do t6Open();
    when "t9" do t9Open();
    when "t18" do t18Open();
    when "ts" do tsOpen();
    when "c4" do c4Open();
    when "c12" do csOpen(12);
    when "c16" do csOpen(16);
    when "c33" do csOpen(33);
    when "c36" do csOpen(36);
    when "c20" do c20Open();
    when "vk" do vkOpen();
    otherwise do die("requête inconnue");
  }
  var clock: stopwatch;
  for r in 0..#reps {
    for t in 0..#NT do arenaReset(arena[t]);
    resLen = 0;
    clock.clear();
    clock.start();
    runQuery(q);
    clock.stop();
    writef("RESULT;%s;%s;%i;%i;%.6dr;%016xu\n", q, levelName, NT, r, clock.elapsed(), fnv1a(res, resLen));
    if print && r == reps - 1 then try! stdout.writeBinary(res, resLen);
    stdout.flush();
  }
}
