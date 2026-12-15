# Chapel : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Chapel 2.10 compilé depuis les sources, backend LLVM 22, `chpl --fast`, `CHPL_TARGET_CPU=native`,
  un seul nœud (`CHPL_COMM=none`), tâches de l'exécutif sur qthreads.
* **Bibliothèques tierces** : aucune (modules standard `CTypes`, `IO`, `Time`, `Sort`, `BitOps`, `OS.POSIX` ; au niveau
  spécialisé, `Prefetch`, module livré avec le compilateur).
* **Niveaux** : portable et spécialisé (AVX-512). Le module `Level` vient de `portable.chpl` ou de `special.chpl`, selon
  le fichier donné au compilateur ; les primitives portables sont dans `olap.chpl`, sous une clause `where !special`, et
  celles de `special.chpl` les remplacent quand ce fichier est donné.
* **Échappatoires** : toutes les données passent par les pointeurs C du langage (`c_ptr`, `deref()`, `c_ptrTo`,
  conversions de pointeurs) et non par ses tableaux ; fonctions du système déclarées (`extern proc` : `posix_memalign`,
  `madvise`) ; `--fast` (ni bornes, ni pointeurs nuls, ni débordements vérifiés) ; au niveau spécialisé, trois types et
  trente-neuf fonctions de l'en-tête `immintrin.h` de clang déclarés (`extern type`, `extern proc`), sans une ligne de
  C.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | une procédure à paramètre de compilation (`param W`), les deux formes de la référence ; le groupe est déroulé par `for param` |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, somme préfixe par permutation masquée |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | comme la référence (un n-uplet de seize flottants, indexé par des constantes de compilation). Jusqu'au 14 décembre, devant une tranche, le produit était en deux temps, les seize voies écrites en mémoire puis réduites par moitiés au moment de la comparaison : d'un seul tenant, le compilateur n'en tirait pas les registres de C (1,69 s ; ni huit voies, ni un tableau, ni la boucle simple ne faisaient mieux) ; entièrement déroulée à la compilation, l'accumulation est pire encore (3,2 s). Depuis le 15 décembre 2026, les produits de VK passent par la tranche transposée (ligne suivante) et la forme en deux temps est retirée : le produit d'un seul tenant ne sert plus qu'aux normes. Au niveau spécialisé, à parité avec C |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | au niveau portable, comme la référence (`vkOne`, `vkFront` : deux requêtes de front) : le compilateur vectorise la rangée. Au niveau spécialisé, par les intrinsèques de clang que le portage déclare : `_mm512_shuffle_f32x4` et `_mm512_cmp_ps_mask` sont des macros de l'en-tête, qu'une déclaration n'atteint pas ; l'échange des quarts de registre passe par `_mm512_permutex2var_ps` à indices constants, et le masque des candidates par le signe de la différence entre le seuil et la distance (`_mm512_movepi32_mask`) ; quatre requêtes de front. Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,57 fois son temps au niveau portable (149 → 82,5 ms ; 1,07 × C) et à 0,48 au niveau spécialisé (110 → 53,1 ms ; 0,92 × C). Gardée aux deux niveaux |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Le langage n'a toujours pas de quoi dire que deux pointeurs ne se recouvrent pas : les accumulateurs sont des n-uplets locaux, que le compilateur garde dans des registres d'une rangée à l'autre |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est un itérateur (`iter partsEach`), intégré par le compilateur |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence (`record` de même disposition) |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quickSort(first: c_ptr(?T), …)` générique, la comparaison `less` du type est résolue à l'instanciation et intégrée en ligne |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | les fils de l'exécutif, créés au démarrage ; une boucle `coforall` par phase, une tâche par fil ; `atomic int` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Rien qui ait coûté ici : enregistrements à disposition fixe, pointeurs, spécialisation et déroulage à la
  compilation, tâches et atomiques sont dans le langage. Les tableaux du langage, ses domaines et ses
  distributions ne servent pas : le moteur est écrit dans son sous-ensemble d'interopérabilité avec C.
* Pas d'équivalent de `restrict` pour les pointeurs C. La forme de la référence se vectorise tout de même ; T1
  reste à 1,2 fois le temps de C, écart réparti entre le décodage et les boucles d'expressions et d'agrégation
  (même partage du temps qu'en C, relevé par échantillonnage).

**Ce que le portage a appris.**

* Lire les mots d'un groupe avant d'écrire ses valeurs, forme qui sert ailleurs quand `restrict` manque (C3, Swift,
  Haskell), est ici plus lente que la boucle de la référence : T1 à 1,6 au lieu de 1,2. La forme de décodage se
  choisit par compilateur, pas par backend : C3, Swift et Chapel passent tous par LLVM.
* `bytes` est un type du langage : un paramètre, un champ ou une variable de ce nom donne des erreurs de syntaxe en
  cascade, loin de leur cause.
* Les pointeurs C ne se comparent pas par `<` : les parcours s'arrêtent sur une égalité.

**Niveau spécialisé** (30 novembre 2026, v7.3 ; [`docs/V7.md`](../../docs/V7.md), 27 et 28).

Mesuré à part, à côté de C : 0,98 fois le temps de son niveau spécialisé à quatre fils, 1,00 à un fil, de 0,91 (T1) à
1,05 (C12) selon la requête ; 1,33 fois le niveau portable de Chapel.

| Point de la référence | Ici |
|---|---|
| 0. décodage, seize valeurs à la fois | comme la référence : chargement masqué, permutation d'octets, décalages variables ; les tables par largeur sont bâties à l'initialisation du module |
| 1. sélection avec compression | comme la référence ; les comparaisons de clang sont des macros, hors d'atteinte : une valeur est entre deux bornes si elle ne change ni sous le maximum avec l'une ni sous le minimum avec l'autre (`testn` d'un ou exclusif) ; LLVM en refait les deux comparaisons de la référence |
| 2. agrégation de T1, sommes masquées | comme la référence : les trente accumulateurs sont les éléments d'un tuple indexé par des constantes de compilation (`for param`), et restent en registres |
| 3. sous-chaînes, 64 positions à la fois | comme la référence ; la boucle large est une procédure à part (`searchWide`) |
| 4. répartition par tampons de 64 octets, écriture non temporelle | comme la référence ; `_mm_sfence` est déclarée sans corps dans l'en-tête : la barrière est `atomicFence()` |
| 5. préchargement | comme la référence, par le module `Prefetch` ; le parcours des tuples (`iter partsAhead`) rend avec chaque tuple celui qui est seize places plus loin dans le même morceau |
| 6. produit scalaire de VK (v7.4) | comme la référence : `_mm512_fmadd_ps`, `_mm512_reduce_add_ps` ; devant une tranche, la requête est chargée une fois dans huit registres |
| 7. somme préfixe des deltas (v7.4) | comme la référence ; le décalage de voies de clang est une macro, hors d'atteinte : une permutation dont le masque met à zéro les premières voies |
| décodage aux positions retenues | celui du niveau portable : les lectures dispersées de clang sont des macros (leur facteur d'échelle est un immédiat), hors d'atteinte ; T6 est tout de même à hauteur de C |

**Ce que le niveau spécialisé a appris.**

* Le langage n'a ni type vectoriel ni intrinsèque, mais son interopérabilité avec C passe par clang :
  `require "immintrin.h"` et des déclarations `extern` suffisent, et le backend LLVM met ces fonctions en ligne. Seules
  les intrinsèques qui sont des fonctions s'atteignent ainsi ; les macros (comparaisons, lectures dispersées,
  `_mm_prefetch`) non. La raison d'abord donnée pour ne pas écrire ce niveau, « ni types vectoriels ni intrinsèques »,
  avait été posée sans essai.
* Le langage n'a pas de compilation conditionnelle : deux modules de même nom dans deux fichiers, dont un seul est donné
  au compilateur, et des clauses `where` sur un paramètre de compilation en tiennent lieu. Le texte des primitives
  portables n'a pas bougé ; le binaire portable est à 0,5 % de l'ancien sur les onze requêtes.
* Une constante vectorielle qui traverse un appel est rangée sur la pile et rechargée à chaque tour de boucle. La boucle
  large de la recherche, écrite dans `searchBlock`, rechargeait ainsi ses deux octets répétés après `memcmp` : C20 était
  à 1,07 fois le temps de C. Dans une procédure à part, mise en ligne, ces constantes sont refaites à chaque appel et
  restent en registres : 0,99.
