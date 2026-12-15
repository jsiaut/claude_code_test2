# Julia : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Julia 1.13.3 (LLVM 20), `julia -O3 --check-bounds=no -t <fils>`. Rien n'est compilé d'avance : le
  code de chaque requête est compilé à sa première exécution, que la mesure écarte (échauffement). Le code est
  compilé pour le processeur de la machine.
* **Bibliothèques tierces** : aucune (`Base` et `Printf`, livrés avec le langage).
* **Niveaux** : portable (`portable.jl`) et spécialisé (`special.jl`, inclus à sa place quand le lanceur `olap_s`
  le demande par la variable `OLAP_LEVEL`). Tout ce que spécialise la référence l'est : décodage, sélection,
  agrégation de T1, recherche de sous-chaîne, répartition par tampons et écriture non temporelle, préchargement ;
  s'y ajoute le décodage aux positions retenues, que le compilateur de la référence vectorise seul et pas celui de
  Julia.
* **Échappatoires** : toute la mémoire des données est hors du tas du ramasse-miettes, lue et écrite par des
  pointeurs bruts (`Ptr`, `unsafe_load`, `unsafe_store!`) ; fonctions de la bibliothèque C par `ccall`
  (`posix_memalign`, `madvise`, `memcmp`, `memset`, `memcpy`) ; `--check-bounds=no` et `@inbounds` ; `@simd ivdep`,
  qui affirme que les tableaux d'une boucle ne se recouvrent pas. Au niveau spécialisé : le type vectoriel du langage
  (n-uplet de `VecElement`), et toutes ses opérations écrites dans la représentation intermédiaire de LLVM
  (`Base.llvmcall`) : vingt et une, dont dix ne sont qu'une instruction.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | une fonction `@generated`, paramétrée par la largeur (`Val{W}`), qui écrit les 64 affectations d'un groupe ; trois formes selon la largeur (voir plus bas) |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, somme préfixe par `shufflevector`, en IR de LLVM |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | boucle `@simd` avec `muladd` : le compilateur choisit ses accumulateurs (seize accumulateurs écrits, qu'il ne peut pas réordonner : 1,72 s à un fil contre 0,70) ; au niveau spécialisé, `llvm.fma.v16f32` et réduction par `llvm.vector.reduce.fadd`. Depuis le 15 décembre 2026, ce produit ne sert plus qu'aux normes : les produits de VK passent par la tranche transposée (ligne suivante) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | au niveau portable, les 64 accumulateurs sont un n-uplet (`Row`), valeur immuable refaite à chaque rangée par `ntuple` et `muladd` (`vk_row`) : le compilateur le garde dans des registres et vectorise la rangée ; deux requêtes de front (`vk_front`). Au niveau spécialisé : la transposition est une suite de mélanges de deux registres à indices constants (`shuffle2`, par `llvmcall`), quatre requêtes de front, masque de la comparaison (`vk_mask`). Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,57 fois son temps au niveau portable (148 → 81,8 ms ; 1,04 × C) et à 0,42 au niveau spécialisé (125 → 56,0 ms ; 0,96 × C). Gardée aux deux niveaux |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Le langage n'a toujours pas de quoi dire que deux pointeurs ne se recouvrent pas : les accumulateurs sont un n-uplet immuable, et les distances un autre, écrit d'un coup |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; les boucles d'expressions portent `@simd ivdep` |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence ; le tableau des groupes d'un fil est dans une zone à lui, pas sur la pile |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est écrit en boucles à chaque emploi |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence ; le tuple est une structure immuable écrite d'un coup à l'adresse du tampon |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quick_sort!(a::Ptr{T}, n, less::F)`, que le compilateur spécialise par type d'élément et par comparaison ; pointeurs, sans vérification |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | les fils de l'exécutif (`julia -t`), créés au démarrage ; chaque phase est une boucle `Threads.@threads :static`, une tâche par fil ; `Threads.Atomic{Int}` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas d'équivalent général de `restrict` : `@simd ivdep` ne vaut que pour une boucle. Le décodage d'un groupe, écrit
  en 64 affectations, dépend de ce que le vectoriseur en tire, largeur par largeur.
* Les fils ne sont pas à la main du programme : une phase se lance par l'ordonnanceur de l'exécutif (0,1 à 0,4 ms
  par phase à 4 fils, mesuré à part), ce qui pèse sur la plus courte requête (C36 : 9 ms).
* Le ramasse-miettes est présent mais sans objet : rien n'est alloué sur son tas pendant une requête, hors quelques
  petits objets par phase.

**Ce que le portage a appris.**

* Aucune forme du décodage ne gagne à toutes les largeurs. Un banc à part (temps par valeur, largeur par largeur)
  a fixé la règle : tableau d'entiers lu par une boucle `@simd ivdep` pour 8, 16 et 32 bits (0,04 ns par valeur, cinq
  fois moins que les autres formes) ; mots du groupe lus d'abord jusqu'à 5 bits ; au-delà, chaque valeur lit ses
  mots. Avec une seule forme pour toutes les largeurs, T6 passait de 1,06 à 1,29 fois le temps de C selon la forme.
* Intégrée à la tâche de T1, la boucle d'agrégation relisait deux pointeurs sur la pile à chaque ligne, comme les
  autres boucles de cette très longue fonction. Compilée à part (`@noinline`, la « barrière de fonction » du
  langage), avec `@simd ivdep` sur les boucles d'expressions, T1 passe de 1,44 à 1,25.
* Les noms de champ et de fonction ne distinguent pas les indices comptés à partir de zéro de ceux du langage,
  comptés à partir de un : toute la mémoire brute passe par deux fonctions, `at(p, i)` et `put!(p, i, v)`, comptées
  à partir de zéro comme la référence.

**Ce que le niveau spécialisé a appris** (30 novembre 2026, v7.2).

* Le langage a le type vectoriel, pas les opérations : un n-uplet de `VecElement` est un registre, que `unsafe_load`
  et `unsafe_store!` lisent et écrivent sans supposer d'alignement, mais la bibliothèque de base n'offre ni addition,
  ni comparaison, ni masque sur ce type ; la bibliothèque qui les offre (SIMD.jl) est tierce. Elles sont écrites en
  IR de LLVM, en ligne : vingt et une opérations, dont les dix plus simples tiennent en deux fonctions qui bâtissent
  leur texte pour tout nombre de voies et tout type d'entier (fonctions `@generated`). Le reste du niveau se lit
  comme celui de la référence. Mesuré hors campagne, moyenne géométrique des onze requêtes : ce niveau est à égalité
  avec celui de C à un fil, et à 2 % à quatre fils ; il va 1,37 fois plus vite que le niveau portable.
* Le décodage est engendré par largeur, comme au niveau portable : rangs de permutation et décalages sont des
  constantes de chaque routine, quand la référence les lit dans une table. T1, à un fil : 0,92 fois le temps de C.
* **Le décodage aux positions retenues n'était vectorisé à aucun niveau.** Le compilateur de C le vectorise seul,
  avec des lectures par rassemblement, parce que la règle des types du langage lui dit qu'une écriture d'entiers de
  32 bits ne touche pas les mots de 64 bits de la colonne ; Julia n'a pas cette règle, et `@simd ivdep` n'y change
  rien (v7.1). Au niveau spécialisé, la boucle est écrite avec ces lectures, huit positions à la fois (la
  spécification l'admet là où le compilateur ne vectorise pas de lui-même) : T6, à quatre fils, passe de 1,22 fois le
  temps de C à l'égalité (0,97 à 1,03 selon la mesure). Le niveau portable garde sa boucle.
* Les trente accumulateurs de T1 sont trente variables locales : les six groupes sont déroulés par
  `Base.Cartesian.@nexprs`.
* Reste C36 (1,13 à 1,17 fois le temps de C) : la requête dure 10 à 30 ms, et le lancement d'une phase par
  l'ordonnanceur de l'exécutif y pèse aux deux niveaux.
