# Swift : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Swift 6.4.2 (LLVM 21 de la chaîne), `-swift-version 6 -Ounchecked -wmo -target-cpu native` ; au
  niveau spécialisé, en plus : `-D SPECIAL -enable-experimental-feature BuiltinModule`.
* **Bibliothèques tierces** : aucune (bibliothèque standard, `Synchronization`, et `Foundation`, livrée avec la
  chaîne).
* **Niveaux** : portable (`portable.swift`) et spécialisé (`special.swift`, compilé à sa place). Tout ce que
  spécialise la référence l'est : décodage, sélection, agrégation de T1, recherche de sous-chaîne, répartition par
  tampons et écriture non temporelle, préchargement ; s'y ajoute le décodage aux positions retenues, que le
  compilateur de la référence vectorise seul et pas celui de Swift.
* **Échappatoires** : pointeurs non vérifiés partout (`UnsafePointer`, `UnsafeMutablePointer`, mémoire réinterprétée
  par `assumingMemoryBound` et `loadUnaligned`) ; opérateurs à enveloppe (`&+`, `&*`) ; état partagé déclaré
  `nonisolated(unsafe)` ; `-Ounchecked` (ni bornes ni débordements vérifiés) ; fonctions de la bibliothèque C par
  l'import que fait `Foundation`. Au niveau spécialisé : types vectoriels de la bibliothèque standard ; dix
  intrinsèques de clang, par le module `_Builtin_intrinsics.intel` de la chaîne ; deux intrinsèques de LLVM, par le
  module `Builtin` du compilateur, qu'ouvre une option expérimentale ; conversions de bits entre types de vecteurs
  (`unsafeBitCast`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines écrites par un programme (`gen_unpack.swift`), en quatre formes selon la largeur (voir les manques) |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, somme préfixe par `_mm512_maskz_permutexvar_epi32` (l'intrinsèque de décalage de voies est une macro, que le module n'importe pas) |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | seize voies dans un `InlineArray`, avec `addingProduct` pour la fusion. Jusqu'au 14 décembre, devant une tranche, le produit était en deux temps, les seize voies écrites en mémoire puis réduites par moitiés au moment de la comparaison : d'un seul tenant, le compilateur part de la dernière addition et n'assemble que des registres de 128 bits à deux voies (1,70 s ; huit voies, des variables locales ou des pointeurs avancés n'y changeaient rien). Depuis le 15 décembre 2026, les produits de VK passent par la tranche transposée (ligne suivante) et la forme en deux temps est retirée : le produit d'un seul tenant ne sert plus qu'aux normes. Au niveau spécialisé, `_mm512_fmadd_ps` et `_mm512_reduce_add_ps` |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | au niveau portable, les 64 accumulateurs vont par groupes de seize dans des tableaux locaux (`InlineArray<16, Float>` : `vkRow`, `vkDist`, `vkPut`), deux requêtes de front, et le compte des candidates va par seize voies (`vkReach`) : écrite par une boucle de 64, comme dans la référence, la forme laissait les accumulateurs en mémoire, dans des registres de 256 bits (1,3 fois le temps d'avant). Les normes sont calculées avant la transposition, par le produit scalaire : tirées de la tranche transposée, elles coûtaient davantage (115 ms contre 98). Au niveau spécialisé, par les intrinsèques de clang : `_mm512_shuffle_f32x4` est une macro, que le langage n'importe pas, et l'échange des quarts de registre passe par `_mm512_permutex2var_ps` à indices constants ; quatre requêtes de front ; le masque des candidates vient de la comparaison des vecteurs de la bibliothèque standard (`SIMD16<Float>`). Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,61 fois son temps au niveau portable (146 → 88,1 ms ; 1,15 × C) et à 0,42 au niveau spécialisé (124 → 51,7 ms ; 0,89 × C). Gardée aux deux niveaux. Essai du soir du 15 décembre ([`docs/V7.md`](../../docs/V7.md), 52 et 53) : au niveau portable, le compte des candidates par seize voies (`vkReach`) est compilé en seize lectures groupées de quatre valeurs, 10 % du temps de VK ; un filtre par le minimum des distances, par seize voies, donnait hors campagne de 1,09 à 1,03 × C à un fil. Mesuré à part contre le code d'avant (quinze passes, quatre fils) : 0,93, neuf passes sur quinze sous 1 (94,3 → 89,4 ms ; de 1,16 à 1,09 × C) : rien d'établi, et le filtre est retiré, ce niveau reprenant son compte à l'octet près. Essayé aussi : le compte par un compteur unique, que le compilateur laisse en boucle scalaire (1,28 × C). Non établi n'est pas réfuté : la mesure, très agitée, ne lisait rien sous 8 à 10 % |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Le langage n'a toujours pas de quoi dire que deux pointeurs ne se recouvrent pas : les accumulateurs sont des valeurs locales (`InlineArray` au niveau portable, registres au niveau spécialisé), et les distances y sont calculées avant d'être écrites |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est un itérateur (`PartsIter`) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quickSort<T: Comparable>` sur des pointeurs non vérifiés, la comparaison est l'opérateur `<` du type ; le compilateur spécialise la fonction et l'intègre en ligne |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `Thread` et `NSCondition` de `Foundation` ; `Atomic<UInt64>` de `Synchronization` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas d'équivalent de `restrict`, et pas de déroulage de boucle à la compilation. Le texte des routines de décodage
  est engendré, et sa forme suit ce que le compilateur vectorise sans cette garantie : tableau d'entiers pour 8, 16
  et 32 bits ; boucle par octet pour 2 et 4 bits ; demi-mots de 32 bits pour 1 bit ; ailleurs, les mots du groupe
  lus avant que ses 64 valeurs soient écrites. D, compilé par le même LLVM 21 mais avec `@restrict`, garde la boucle
  de la référence.
* `Synchronization` n'a pas de variable de condition : les fils attendent sur des `NSCondition` de `Foundation`.

**Ce que le portage a appris.**

* Une structure passée par `inout` à une fonction non intégrée reste en mémoire dans toute la boucle qui l'emploie :
  ses champs sont relus et réécrits à chaque tour. Les doublements de table et l'avance de l'itérateur rendent donc
  une nouvelle valeur au lieu de modifier la leur (C4 : de 1,10 à 1,00 fois le temps de C).
* Écrites en ligne droite comme les autres, les routines des largeurs qui divisent 64 étaient mal vectorisées (le
  compilateur ramène certaines valeurs à 32 bits et pas les autres) : T1 à 1,22. Avec les formes ci-dessus, le
  décodage prend le même temps qu'en C, et T1 est à 1,14 : le reste est dans les boucles de sélection et
  d'agrégation, dont le code machine est un peu moins bon.
* Garder les vérifications (`-O`) coûte 1 à 2 % sur la moyenne des dix requêtes : presque tout passe déjà par des
  pointeurs non vérifiés et des opérateurs à enveloppe.
* Le mode Swift 6 refuse tout état global modifiable partagé : il est déclaré `nonisolated(unsafe)`, et les tâches
  sont des fonctions globales qui en prennent une copie à leur entrée.

**Ce que le niveau spécialisé a appris** (30 novembre 2026, v7.2).

* La bibliothèque standard a les types vectoriels de 512 bits, leur arithmétique, leurs décalages par voie et leurs
  comparaisons ; elle n'a ni masque d'un bit par voie, ni compression, ni permutation d'octets, ni chargement masqué,
  ni écriture non temporelle. La chaîne livre les intrinsèques de clang (`_Builtin_intrinsics.intel`), mais seules
  celles que clang écrit comme des fonctions s'importent : les comparaisons vers un masque, les lectures par
  rassemblement et le préchargement y sont des macros, et la barrière d'écriture (`_mm_sfence`) y est déclarée sans
  corps, donc sans symbole à l'édition de liens. Le masque s'obtient par la comparaison de la bibliothèque suivie de
  `_mm512_movepi32_mask` (le compilateur fond les deux en une comparaison vers un masque) ; la barrière et le
  préchargement, par le module `Builtin` du compilateur, qui donne les intrinsèques de LLVM par leur nom.
* Ce module `Builtin` ne remplace pas le premier : sa traduction des signatures est incomplète. Celles du
  rassemblement et de la compression y perdent un paramètre, et ne s'appellent pas.
* **Les opérations de la bibliothèque ne valent pas toutes une instruction.** Entre deux vecteurs, une comparaison
  ou une addition a une forme écrite pour chaque type. Avec un opérande scalaire (`x .== c`), dans
  `replace(with:where:)` et dans les conversions entre types de voies, c'est la forme générique qui sert : une boucle
  voie par voie, que le compilateur ne revectorise pas toujours. La première écriture de ce niveau, juste, rendait
  C20 105 fois plus lente que le niveau spécialisé de C, et T1 11,6 fois. Récrites entre deux vecteurs, ou par une
  intrinsèque, les mêmes opérations redeviennent une instruction.
* Le décodage aux positions retenues est écrit par vecteurs de huit : rangs, décalages et masques sont calculés par
  vecteur, les mots lus un rang après l'autre faute de rassemblement ; le compilateur charge d'un coup les deux mots
  de chaque valeur.
* Mesuré hors campagne, moyenne géométrique des onze requêtes : 0,99 fois le temps du niveau spécialisé de C à un
  fil, 0,98 à quatre (de 0,88 à 1,07 selon la requête) ; ce niveau va 1,35 fois plus vite que le niveau portable.
