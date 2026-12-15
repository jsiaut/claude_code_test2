// v7 (docs/V7.md ; olap/SPEC.md, 7) : niveau spécialisé du banc OLAP en Chapel, à la place des primitives de même nom
// de olap.chpl. Même plan, mêmes structures, mêmes fonctions de hachage ; AVX-512 (F, BW, DQ, VL, VBMI).
//
//   0. décodage : seize valeurs à la fois, par permutation d'octets et décalages variables ;
//   1. sélection : comparaison de 16 valeurs et compression des positions retenues (vpcompressd) ;
//   2. agrégation de T1 : sommes masquées par groupe, huit lignes à la fois ;
//   3. recherche de sous-chaîne : premier et dernier octet de l'aiguille comparés à 64 positions à la fois ;
//   4. répartition : un tampon de 64 octets par partition, vidé par une écriture non temporelle ;
//   5. préchargement des cases et des octets à venir dans les agrégations et les sondes (dans olap.chpl, sous special) ;
//   6. VK : la tranche transposée par registres, quatre requêtes de front, le masque d'une comparaison ; pour les
//      normes, le produit scalaire à seize voies dans un registre, multiplication et addition fusionnées ;
//   7. somme préfixe des blocs en deltas : seize valeurs à la fois, par décalages de voies.
//
// Le langage n'a ni type vectoriel ni intrinsèque : les types et les fonctions de l'en-tête de clang sont déclarés
// (extern type, extern proc) et le backend LLVM les met en ligne. Seules les intrinsèques qui sont des fonctions
// s'atteignent ainsi : les comparaisons, qui sont des macros, s'écrivent par minimum, maximum et « testn » ; les
// lectures dispersées n'ont pas d'équivalent ; le préchargement vient du module Prefetch de la bibliothèque, et la
// barrière qui suit les écritures non temporelles est atomicFence (_mm_sfence est déclarée sans corps).
module Level {
  use CTypes, BitOps;
  use OS.POSIX only memcpy, memcmp;
  public use Prefetch only prefetch;
  use olap;
  require "immintrin.h";

  param special = true;
  param levelName = "s";

  extern type __m512i;
  extern type __m256i;
  extern type __m512;
  extern proc _mm512_setzero_ps(): __m512;
  extern proc _mm512_loadu_ps(p: c_ptrConst(void)): __m512;
  extern proc _mm512_fmadd_ps(a: __m512, b: __m512, c: __m512): __m512;
  extern proc _mm512_reduce_add_ps(a: __m512): real(32);
  extern type __m512d;
  extern proc _mm512_set1_ps(x: real(32)): __m512;
  extern proc _mm512_storeu_ps(p: c_ptr(void), a: __m512): void;
  extern proc _mm512_add_ps(a: __m512, b: __m512): __m512;
  extern proc _mm512_sub_ps(a: __m512, b: __m512): __m512;
  extern proc _mm512_fnmadd_ps(a: __m512, b: __m512, c: __m512): __m512;
  extern proc _mm512_unpacklo_ps(a: __m512, b: __m512): __m512;
  extern proc _mm512_unpackhi_ps(a: __m512, b: __m512): __m512;
  extern proc _mm512_unpacklo_pd(a: __m512d, b: __m512d): __m512d;
  extern proc _mm512_unpackhi_pd(a: __m512d, b: __m512d): __m512d;
  extern proc _mm512_castps_pd(a: __m512): __m512d;
  extern proc _mm512_castpd_ps(a: __m512d): __m512;
  extern proc _mm512_castps_si512(a: __m512): __m512i;
  extern proc _mm512_permutex2var_ps(a: __m512, idx: __m512i, b: __m512): __m512;
  extern proc _mm512_movepi32_mask(a: __m512i): uint(16);
  extern proc _mm512_permutexvar_epi32(idx: __m512i, a: __m512i): __m512i;
  extern proc _mm512_maskz_permutexvar_epi32(k: uint(16), idx: __m512i, a: __m512i): __m512i;
  extern proc _mm512_setzero_si512(): __m512i;
  extern proc _mm512_set1_epi8(x: c_char): __m512i;
  extern proc _mm512_set1_epi32(x: int(32)): __m512i;
  extern proc _mm512_set1_epi64(x: int): __m512i;
  extern proc _mm512_loadu_si512(p: c_ptrConst(void)): __m512i;
  extern proc _mm512_storeu_si512(p: c_ptr(void), a: __m512i): void;
  extern proc _mm512_stream_si512(p: c_ptr(void), a: __m512i): void;
  extern proc _mm512_maskz_loadu_epi8(k: uint, p: c_ptrConst(void)): __m512i;
  extern proc _mm512_maskz_loadu_epi32(k: uint(16), p: c_ptrConst(void)): __m512i;
  extern proc _mm512_permutexvar_epi8(idx: __m512i, a: __m512i): __m512i;
  extern proc _mm512_srlv_epi32(a: __m512i, count: __m512i): __m512i;
  extern proc _mm512_srlv_epi64(a: __m512i, count: __m512i): __m512i;
  extern proc _mm512_and_si512(a: __m512i, b: __m512i): __m512i;
  extern proc _mm512_or_si512(a: __m512i, b: __m512i): __m512i;
  extern proc _mm512_xor_si512(a: __m512i, b: __m512i): __m512i;
  extern proc _mm512_add_epi32(a: __m512i, b: __m512i): __m512i;
  extern proc _mm512_min_epi32(a: __m512i, b: __m512i): __m512i;
  extern proc _mm512_max_epi32(a: __m512i, b: __m512i): __m512i;
  extern proc _mm512_mask_testn_epi32_mask(u: uint(16), a: __m512i, b: __m512i): uint(16);
  extern proc _mm512_testn_epi8_mask(a: __m512i, b: __m512i): uint;
  extern proc _mm512_mask_compressstoreu_epi32(p: c_ptr(void), k: uint(16), a: __m512i): void;
  extern proc _mm512_cvtepi32_epi64(a: __m256i): __m512i;
  extern proc _mm512_cvtepi64_epi32(a: __m512i): __m256i;
  extern proc _mm512_castsi512_si256(a: __m512i): __m256i;
  extern proc _mm512_mask_add_epi64(src: __m512i, k: uint(8), a: __m512i, b: __m512i): __m512i;
  extern proc _mm512_reduce_add_epi64(a: __m512i): int;
  extern proc _mm256_set1_epi32(x: int(32)): __m256i;
  extern proc _mm256_loadu_si256(p: c_ptrConst(void)): __m256i;
  extern proc _mm256_storeu_si256(p: c_ptr(void), a: __m256i): void;
  extern proc _mm256_add_epi32(a: __m256i, b: __m256i): __m256i;
  extern proc _mm256_xor_si256(a: __m256i, b: __m256i): __m256i;
  extern proc _mm256_min_epi32(a: __m256i, b: __m256i): __m256i;
  extern proc _mm256_mask_testn_epi32_mask(u: uint(8), a: __m256i, b: __m256i): uint(8);

  inline proc load512(p): __m512i do return _mm512_loadu_si512(p: c_ptr(void): c_ptrConst(void));
  inline proc load256(p): __m256i do return _mm256_loadu_si256(p: c_ptr(void): c_ptrConst(void));
  // Masque des n premières voies sur « lanes ».
  inline proc firstLanes(n: int, param lanes: int) do return if n >= lanes then (1 << lanes) - 1 else (1 << n) - 1;

  // ---------------------------------------------------------------------------------------------- 0. décodage
  // Seize valeurs à la fois (largeur de 25 bits au plus) : elles occupent 2 x largeur octets ; une permutation
  // d'octets (vpermb) amène dans chaque voie de 32 bits les 4 octets où commence sa valeur, un décalage variable la
  // cale, un masque la borne. Au-delà de 25 bits : huit valeurs à la fois dans des voies de 64 bits.
  // Table, par largeur : 64 octets d'indices pour la permutation, puis les décalages des voies.
  const unpackTab = allocate(uint(8), 33 * 128, clear=true, alignment=64);
  for w in 1..32 {
    const idx = unpackTab + 128 * w;
    if w <= 25 {
      const sh = (idx + 64): c_ptr(void): c_ptr(uint(32));
      for j in 0..15 {
        for k in 0..3 do idx[4 * j + k] = (((j * w) >> 3) + k): uint(8);
        sh[j] = ((j * w) & 7): uint(32);
      }
    } else {
      const sh = (idx + 64): c_ptr(void): c_ptr(uint);
      for j in 0..7 {
        for k in 0..7 do idx[8 * j + k] = (((j * w) >> 3) + k): uint(8);
        sh[j] = ((j * w) & 7): uint;
      }
    }
  }

  // Décode n valeurs de w bits, compactées à partir du mot inp, et leur ajoute min ; écrit des groupes entiers de 16.
  proc unpackBits(inp: c_ptr(uint), w: int, n: int, min: uint(32), outp: c_ptr(int(32))) {
    const base = _mm512_set1_epi32(min: int(32));
    if w == 0 {
      for i in 0..<n by 16 do _mm512_storeu_si512((outp + i): c_ptr(void), base);
      return;
    }
    var p = inp: c_ptr(void): bytePtr;
    const tab = unpackTab + 128 * w;
    const idx = load512(tab), sh = load512(tab + 64);
    var i = 0;
    if w <= 25 {
      const mask = _mm512_set1_epi32(((1 << w) - 1): int(32));
      const need = ((1 << (2 * w + 4)) - 1): uint;  // octets lus : pas au-delà de ce que le format garantit
      while i < n {
        const x = _mm512_permutexvar_epi8(idx, _mm512_maskz_loadu_epi8(need, p: c_ptr(void): c_ptrConst(void)));
        _mm512_storeu_si512((outp + i): c_ptr(void),
                            _mm512_add_epi32(_mm512_and_si512(_mm512_srlv_epi32(x, sh), mask), base));
        i += 16;
        p += 2 * w;
      }
    } else {
      const mask = _mm512_set1_epi64((1 << w) - 1), base8 = _mm512_castsi512_si256(base);
      const need = ((1 << (w + 8)) - 1): uint;
      while i < n {
        const x = _mm512_permutexvar_epi8(idx, _mm512_maskz_loadu_epi8(need, p: c_ptr(void): c_ptrConst(void)));
        const v = _mm512_cvtepi64_epi32(_mm512_and_si512(_mm512_srlv_epi64(x, sh), mask));
        _mm256_storeu_si256((outp + i): c_ptr(void), _mm256_add_epi32(v, base8));
        i += 8;
        p += w;
      }
    }
  }

  // ---------------------------------------------------------------------------------------------- 7. somme préfixe
  // Indices qui décalent les voies de 1, 2, 4 et 8 rangs vers le haut, puis seize fois le rang 15.
  const laneShift = allocate(int(32), 5 * 16, clear=true, alignment=64);
  for s in 0..3 do
    for j in 0..15 do laneShift[16 * s + j] = max(j - (1 << s), 0): int(32);
  for j in 0..15 do laneShift[64 + j] = 15;

  // Deltas : outp porte les écarts d'un vecteur de n lignes ; il reçoit ses valeurs, la première étant celle du
  // jalon. Seize valeurs à la fois : quatre additions du registre décalé de 1, 2, 4 puis 8 voies (une permutation
  // dont le masque met à zéro les premières voies), plus la dernière valeur du registre d'avant. Écrit des groupes
  // entiers de 16.
  proc prefixSum(outp: c_ptr(int(32)), n: int, first: int(32)) {
    outp[0] = first;
    const up1 = load512(laneShift), up2 = load512(laneShift + 16), up4 = load512(laneShift + 32),
          up8 = load512(laneShift + 48), last = load512(laneShift + 64);
    var carry = _mm512_setzero_si512();
    var i = 0;
    while i < n {
      var x = load512(outp + i);
      x = _mm512_add_epi32(x, _mm512_maskz_permutexvar_epi32(0xFFFE, up1, x));
      x = _mm512_add_epi32(x, _mm512_maskz_permutexvar_epi32(0xFFFC, up2, x));
      x = _mm512_add_epi32(x, _mm512_maskz_permutexvar_epi32(0xFFF0, up4, x));
      x = _mm512_add_epi32(x, _mm512_maskz_permutexvar_epi32(0xFF00, up8, x));
      x = _mm512_add_epi32(x, carry);
      _mm512_storeu_si512((outp + i): c_ptr(void), x);
      carry = _mm512_permutexvar_epi32(last, x);
      i += 16;
    }
  }

  // ---------------------------------------------------------------------------------------------- 6. VK
  // Produit scalaire de deux vecteurs de VK : seize voies dans un registre, multiplication et addition fusionnées. Il
  // ne sert qu'aux normes.
  inline proc loadF(p: c_ptr(real(32))): __m512 do return _mm512_loadu_ps(p: c_ptr(void): c_ptrConst(void));
  inline proc dot(a: c_ptr(real(32)), b: c_ptr(real(32))): real(32) {
    var s = _mm512_setzero_ps();
    for param k in 0..7 do s = _mm512_fmadd_ps(loadF(a + 16 * k), loadF(b + 16 * k), s);
    return _mm512_reduce_add_ps(s);
  }

  // Tranche transposée (SPEC, 4.9) : t porte les 64 vecteurs d'une tranche composante par composante, quatre
  // registres par rangée. Seize vecteurs sur seize composantes se transposent dans les registres : voies entrelacées
  // par paires, puis par quatre, puis quarts de registre échangés (l'intrinsèque de cet échange est une macro : une
  // permutation à deux sources et indices constants la remplace, et le compilateur rend la même instruction).
  const quartersEven = allocate(int(32), 16, alignment=64), quartersOdd = allocate(int(32), 16, alignment=64);
  for i in 0..15 {
    quartersEven[i] = (4 * (i / 4 * 2) + i % 4): int(32);
    quartersOdd[i] = (4 * (i / 4 * 2 + 1) + i % 4): int(32);
  }
  inline proc foursLow(a: __m512, b: __m512): __m512 do
    return _mm512_castpd_ps(_mm512_unpacklo_pd(_mm512_castps_pd(a), _mm512_castps_pd(b)));
  inline proc foursHigh(a: __m512, b: __m512): __m512 do
    return _mm512_castpd_ps(_mm512_unpackhi_pd(_mm512_castps_pd(a), _mm512_castps_pd(b)));
  inline proc transpose16(ref r: 16 * __m512) {
    const even = load512(quartersEven), odd = load512(quartersOdd);
    var t, u: 16 * __m512;
    for param i in 0..15 by 2 {
      t(i) = _mm512_unpacklo_ps(r(i), r(i + 1));
      t(i + 1) = _mm512_unpackhi_ps(r(i), r(i + 1));
    }
    for param i in 0..15 by 4 {
      u(i) = foursLow(t(i), t(i + 2));
      u(i + 1) = foursHigh(t(i), t(i + 2));
      u(i + 2) = foursLow(t(i + 1), t(i + 3));
      u(i + 3) = foursHigh(t(i + 1), t(i + 3));
    }
    for param e in 0..3 {
      const abLo = _mm512_permutex2var_ps(u(e), even, u(4 + e)), abHi = _mm512_permutex2var_ps(u(e), odd, u(4 + e)),
            cdLo = _mm512_permutex2var_ps(u(8 + e), even, u(12 + e)),
            cdHi = _mm512_permutex2var_ps(u(8 + e), odd, u(12 + e));
      r(e) = _mm512_permutex2var_ps(abLo, even, cdLo);
      r(4 + e) = _mm512_permutex2var_ps(abHi, even, cdHi);
      r(8 + e) = _mm512_permutex2var_ps(abLo, odd, cdLo);
      r(12 + e) = _mm512_permutex2var_ps(abHi, odd, cdHi);
    }
  }
  proc vkTranspose(v: c_ptr(real(32)), n: int, t: c_ptr(real(32))) {
    if n < VK_TILE {  // tranche incomplète, la dernière d'une table : copie, complétée par des zéros
      for k in 0..<VK_DIM do
        for j in 0..<VK_TILE do t[k * VK_TILE + j] = if j < n then v[j * VK_DIM + k] else 0.0: real(32);
      return;
    }
    var r: 16 * __m512;
    for jb in 0..<VK_TILE by 16 do
      for kb in 0..<VK_DIM by 16 {
        for param i in 0..15 do r(i) = loadF(v + (jb + i) * VK_DIM + kb);
        transpose16(r);
        for param d in 0..15 do _mm512_storeu_ps((t + (kb + d) * VK_TILE + jb): c_ptr(void), r(d));
      }
  }

  // Distances d'une requête, puis de quatre menées de front, aux 64 vecteurs de la tranche. Chaque composante d'une
  // requête, diffusée dans un registre, multiplie une rangée de t ; quatre registres d'accumulateurs par requête sont
  // ses 64 produits scalaires, sans réduction. À quatre requêtes, chaque rangée, lue une fois, sert les quatre.
  proc vkOne(t: c_ptr(real(32)), q: c_ptr(real(32)), norm: c_ptr(real(32)), qn: c_ptr(real(32)),
             dist: c_ptr(real(32))) {
    var s: 4 * __m512;
    for param i in 0..3 do s(i) = _mm512_setzero_ps();
    for k in 0..<VK_DIM {
      const x = _mm512_set1_ps(q[k]), r = t + k * VK_TILE;
      for param i in 0..3 do s(i) = _mm512_fmadd_ps(x, loadF(r + 16 * i), s(i));
    }
    const two = _mm512_set1_ps(2.0: real(32)), n = _mm512_set1_ps(qn[0]);
    for param i in 0..3 do
      _mm512_storeu_ps((dist + 16 * i): c_ptr(void), _mm512_fnmadd_ps(two, s(i), _mm512_add_ps(n, loadF(norm + 16 * i))));
  }
  proc vkFront(t: c_ptr(real(32)), q: c_ptr(real(32)), norm: c_ptr(real(32)), qn: c_ptr(real(32)),
               dist: c_ptr(real(32))) {
    var s: 16 * __m512;
    for param i in 0..15 do s(i) = _mm512_setzero_ps();
    for k in 0..<VK_DIM {
      const r = t + k * VK_TILE;
      const t0 = loadF(r), t1 = loadF(r + 16), t2 = loadF(r + 32), t3 = loadF(r + 48);
      for param z in 0..3 {
        const x = _mm512_set1_ps(q[z * VK_DIM + k]);
        s(4 * z) = _mm512_fmadd_ps(x, t0, s(4 * z));
        s(4 * z + 1) = _mm512_fmadd_ps(x, t1, s(4 * z + 1));
        s(4 * z + 2) = _mm512_fmadd_ps(x, t2, s(4 * z + 2));
        s(4 * z + 3) = _mm512_fmadd_ps(x, t3, s(4 * z + 3));
      }
    }
    const two = _mm512_set1_ps(2.0: real(32));
    for param z in 0..3 {
      const n = _mm512_set1_ps(qn[z]);
      for param i in 0..3 do
        _mm512_storeu_ps((dist + z * VK_TILE + 16 * i): c_ptr(void),
                         _mm512_fnmadd_ps(two, s(4 * z + i), _mm512_add_ps(n, loadF(norm + 16 * i))));
    }
  }

  // Les distances d'une requête aux n vecteurs d'une tranche, dont le premier a l'identifiant id0, devant ses dix
  // meilleurs : un masque, un bit par distance qui ne dépasse pas celle du dixième, puis ses bits dans l'ordre des
  // identifiants. La comparaison de flottants est une macro : le masque vient du signe de la différence (la distance
  // dépasse w quand w - distance est négatif).
  inline proc vkOffer(dist: c_ptr(real(32)), n: int, id0: int(32), b: c_ptr(Near)) {
    const w = _mm512_set1_ps(b[VK_K - 1].d);
    var over = 0: uint;
    for param i in 0..3 do
      over |= _mm512_movepi32_mask(_mm512_castps_si512(_mm512_sub_ps(w, loadF(dist + 16 * i)))): uint << (16 * i);
    var m = ~over;
    if n < 64 then m &= (1: uint << n) - 1;
    while m != 0 {
      const i = ctz(m): int, id = id0 + i: int(32);
      if nearBefore(dist[i], id, b[VK_K - 1]) then nearInsert(b, dist[i], id);
      m &= m - 1;
    }
  }

  // ---------------------------------------------------------------------------------------------- 1. sélection
  const iota16 = allocate(int(32), 16, alignment=64);
  for i in 0..15 do iota16[i] = i: int(32);

  // Voies vivantes de x comprises entre lo et hi, bornes comprises : x ne change ni sous le maximum avec lo, ni sous
  // le minimum avec hi.
  inline proc between(x: __m512i, vlo: __m512i, vhi: __m512i, live: uint(16)): uint(16) {
    const d = _mm512_or_si512(_mm512_xor_si512(x, _mm512_max_epi32(x, vlo)),
                              _mm512_xor_si512(x, _mm512_min_epi32(x, vhi)));
    return _mm512_mask_testn_epi32_mask(live, d, d);
  }
  // Positions (base + i) des valeurs v[i] comprises entre lo et hi, bornes comprises.
  inline proc selBetween(v: c_ptr(int(32)), n: int, lo: int(32), hi: int(32), base: int, pos: c_ptr(int(32))): int {
    const vlo = _mm512_set1_epi32(lo), vhi = _mm512_set1_epi32(hi), step = _mm512_set1_epi32(16);
    var idx = _mm512_add_epi32(_mm512_set1_epi32(base: int(32)), load512(iota16));
    var k = 0, i = 0;
    while i < n {
      const live = firstLanes(n - i, 16): uint(16);
      const m = between(_mm512_maskz_loadu_epi32(live, (v + i): c_ptr(void): c_ptrConst(void)), vlo, vhi, live);
      _mm512_mask_compressstoreu_epi32((pos + k): c_ptr(void), m, idx);
      k += popCount(m);
      idx = _mm512_add_epi32(idx, step);
      i += 16;
    }
    return k;
  }
  // Parmi n entrées (position, charge) : garde celles dont la valeur v[i] est entre lo et hi.
  inline proc keepBetween(v: c_ptr(int(32)), posIn: c_ptr(int(32)), payIn: c_ptr(int(32)), n: int, lo: int(32),
                          hi: int(32), posOut: c_ptr(int(32)), payOut: c_ptr(int(32))): int {
    const vlo = _mm512_set1_epi32(lo), vhi = _mm512_set1_epi32(hi);
    var k = 0, i = 0;
    while i < n {
      const live = firstLanes(n - i, 16): uint(16);
      const m = between(_mm512_maskz_loadu_epi32(live, (v + i): c_ptr(void): c_ptrConst(void)), vlo, vhi, live);
      _mm512_mask_compressstoreu_epi32((posOut + k): c_ptr(void), m,
                                       _mm512_maskz_loadu_epi32(live, (posIn + i): c_ptr(void): c_ptrConst(void)));
      _mm512_mask_compressstoreu_epi32((payOut + k): c_ptr(void), m,
                                       _mm512_maskz_loadu_epi32(live, (payIn + i): c_ptr(void): c_ptrConst(void)));
      k += popCount(m);
      i += 16;
    }
    return k;
  }

  // ---------------------------------------------------------------------------------------------- 2. agrégation de T1
  // Huit lignes à la fois : pour chacun des six groupes, un masque et cinq additions masquées. Les trente
  // accumulateurs sont les éléments d'un tuple, indexé par des constantes de compilation.
  inline proc t1Aggregate(agg: c_ptr(Agg1), grp: c_ptr(int(32)), qty: c_ptr(int(32)), ext: c_ptr(int(32)),
                          disc: c_ptr(int(32)), dp: c_ptr(int), ch: c_ptr(int), ship: c_ptr(int(32)), cut: int(32),
                          n: int, sel: c_ptr(int(32))) {
    var acc: 30*__m512i;
    var cnt: 6*int;
    for param j in 0..29 do acc[j] = _mm512_setzero_si512();
    const vcut = _mm256_set1_epi32(cut);
    var i = 0;
    while i < n {
      var live = firstLanes(n - i, 8): uint(8);
      if ship != nil {  // date au plus égale à cut : elle ne change pas sous le minimum avec cut
        const s8 = load256(ship + i), d8 = _mm256_xor_si256(s8, _mm256_min_epi32(s8, vcut));
        live = _mm256_mask_testn_epi32_mask(live, d8, d8);
      }
      const g8 = load256(grp + i);
      const q = _mm512_cvtepi32_epi64(load256(qty + i)), e = _mm512_cvtepi32_epi64(load256(ext + i)),
            d = _mm512_cvtepi32_epi64(load256(disc + i)), x = load512(dp + i), y = load512(ch + i);
      for param g in 0..5 {
        const gd = _mm256_xor_si256(g8, _mm256_set1_epi32(g));
        const m = _mm256_mask_testn_epi32_mask(live, gd, gd);
        acc[5 * g] = _mm512_mask_add_epi64(acc[5 * g], m, acc[5 * g], q);
        acc[5 * g + 1] = _mm512_mask_add_epi64(acc[5 * g + 1], m, acc[5 * g + 1], e);
        acc[5 * g + 2] = _mm512_mask_add_epi64(acc[5 * g + 2], m, acc[5 * g + 2], x);
        acc[5 * g + 3] = _mm512_mask_add_epi64(acc[5 * g + 3], m, acc[5 * g + 3], y);
        acc[5 * g + 4] = _mm512_mask_add_epi64(acc[5 * g + 4], m, acc[5 * g + 4], d);
        cnt[g] += popCount(m);
      }
      i += 8;
    }
    for param g in 0..5 {
      ref a = agg[g];
      a.qty += _mm512_reduce_add_epi64(acc[5 * g]);
      a.base += _mm512_reduce_add_epi64(acc[5 * g + 1]);
      a.discPrice += _mm512_reduce_add_epi64(acc[5 * g + 2]);
      a.charge += _mm512_reduce_add_epi64(acc[5 * g + 3]);
      a.disc += _mm512_reduce_add_epi64(acc[5 * g + 4]);
      a.count += cnt[g];
    }
  }

  // ---------------------------------------------------------------------------------------------- 3. sous-chaînes
  // Candidates parmi les 64 positions qui partent de p : premier octet de l'aiguille en p + i, dernier en p + i + m - 1
  // (c0 et c1 : ces deux octets, répétés).
  param SEARCH_STEP = 64;
  inline proc searchCandidates(p: bytePtr, m: int, c0: __m512i, c1: __m512i): uint {
    const d = _mm512_or_si512(_mm512_xor_si512(load512(p), c0), _mm512_xor_si512(load512(p + (m - 1)), c1));
    return _mm512_testn_epi8_mask(d, d);
  }
  // Avance i de 64 positions à la fois tant qu'aucune n'est candidate et qu'il en reste autant dans le bloc ; rend le
  // masque des candidates qui partent de i (0 : il reste moins de 64 positions). Procédure à part, sans appel : ses
  // deux constantes restent dans des registres, que l'appel de memcmp ferait ranger sur la pile dans searchBlock.
  proc searchWide(buf: bytePtr, ref i: int, nbytes: int, m: int, b0: uint(8), b1: uint(8)): uint {
    const c0 = _mm512_set1_epi8(b0: c_char), c1 = _mm512_set1_epi8(b1: c_char);
    var j = i;
    var cand: uint = 0;
    while j + SEARCH_STEP + m - 1 <= nbytes {
      cand = searchCandidates(buf + j, m, c0, c1);
      if cand != 0 then break;
      j += SEARCH_STEP;
    }
    i = j;
    return cand;
  }
  // La recherche de olap.chpl, avec 64 positions d'un coup tant qu'il en reste autant dans le bloc.
  proc searchBlock(buf: bytePtr, nbytes: int, len: c_ptr(int(32)), needle: bytePtr, m: int, rows: c_ptr(int(32))): int {
    var r = 0, k = 0;
    var rowEnd = if nbytes != 0 then len[0]: int else 0;
    const first = ONES * needle[0], last = ONES * needle[m - 1];
    const stop = if nbytes >= m then nbytes - m + 1 else 0;  // positions de départ possibles : [0, stop)
    var i = 0;
    while i < stop {
      var step = 8, shift = 3;  // un bit candidat par octet du mot : rang du bit / 8
      // 64 positions d'un coup, un bit candidat par position ; la boucle ne s'arrête qu'à une candidate
      var cand = searchWide(buf, i, nbytes, m, needle[0], needle[m - 1]);
      if cand != 0 {
        step = SEARCH_STEP;
        shift = 0;
      } else {
        // fin du bloc : mots de 8 octets, puis octet par octet
        while i + 8 <= stop {
          cand = zeroBytes((load64(buf + i) ^ first) | (load64(buf + i + m - 1) ^ last));
          if cand != 0 then break;
          i += 8;
        }
        if cand == 0 then
          for j in i..<stop do
            if buf[j] == needle[0] && buf[j + m - 1] == needle[m - 1] then cand |= (0x80: uint) << (8 * (j - i));
      }
      var next = i + step;
      while cand != 0 {
        const pos = i + (ctz(cand): int >> shift);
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

  // ---------------------------------------------------------------------------------------------- 4. répartition
  // Chaque partition a un tampon de 64 octets ; plein, il part d'un trait dans le morceau, sans passer par le cache.
  // Les morceaux et leur chaînage sont ceux de olap.chpl : les lectures (partsCount, partsEach) sont communes.
  record PartsS {
    var dst, lim: c_ptr(bytePtr);  // place du prochain tampon dans le morceau en cours, fin de ce morceau
    var head, tail: c_ptr(c_ptr(PChunk));
    var fill: bytePtr;             // octets occupés du tampon de chaque partition
    var wc: bytePtr;               // les tampons : 64 octets par partition
    var tsize: int;
    var arena: c_ptr(Arena);
  }

  proc partsInit(ref p: PartsS, a: c_ptr(Arena), tsize: int) {
    if p.dst == nil {
      p.dst = allocate(bytePtr, NPART);
      p.lim = allocate(bytePtr, NPART);
      p.head = allocate(c_ptr(PChunk), NPART);
      p.tail = allocate(c_ptr(PChunk), NPART);
      p.fill = allocate(uint(8), NPART);
      p.wc = hugeAlloc(NPART * 64): bytePtr;
    }
    for k in 0..#NPART {
      p.dst[k] = nil;
      p.lim[k] = nil;
      p.head[k] = nil;
      p.tail[k] = nil;
      p.fill[k] = 0;
    }
    p.tsize = tsize;
    p.arena = a;
  }
  proc partsChunk(const ref p: PartsS, k: int) {
    const c = arenaAlloc(p.arena.deref(), 64 + CHUNK): c_ptr(PChunk);
    c.deref().next = nil;
    c.deref().used = 0;
    const t = p.tail[k];
    if t != nil {
      t.deref().used = (p.dst[k] - at(t, 64, uint(8))): uint(32);
      t.deref().next = c: c_ptr(void);
    } else {
      p.head[k] = c;
    }
    p.tail[k] = c;
    p.dst[k] = at(c, 64, uint(8));
    p.lim[k] = p.dst[k] + CHUNK;
  }
  inline proc partsPush(const ref p: PartsS, k: int, type T): c_ptr(T) {
    const buf = p.wc + 64 * k;
    var f = p.fill[k]: int;
    if f == 64 {  // tampon plein : il est vidé avant de resservir
      if p.dst[k] == p.lim[k] then partsChunk(p, k);
      _mm512_stream_si512(p.dst[k]: c_ptr(void), load512(buf));
      p.dst[k] += 64;
      f = 0;
    }
    p.fill[k] = (f + p.tsize): uint(8);
    return (buf + f): c_ptr(void): c_ptr(T);
  }
  proc partsClose(const ref p: PartsS) {
    for k in 0..#NPART {
      const f = p.fill[k]: int;
      if f != 0 {
        if p.dst[k] == p.lim[k] then partsChunk(p, k);
        memcpy(p.dst[k]: c_ptr(void), (p.wc + 64 * k): c_ptr(void), f: c_size_t);
        p.dst[k] += f;
        p.fill[k] = 0;
      }
      const t = p.tail[k];
      if t != nil then t.deref().used = (p.dst[k] - at(t, 64, uint(8))): uint(32);
    }
    atomicFence();  // les écritures non temporelles sont rangées avant que d'autres fils ne lisent
  }
}
