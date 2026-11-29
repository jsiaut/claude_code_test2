# Julia : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Julia 1.13.3 (LLVM 20), `julia -O3 --check-bounds=no -t <fils>`. Rien n'est compilé d'avance : le
  code de chaque requête est compilé à sa première exécution, que la mesure écarte (échauffement).
* **Bibliothèques tierces** : aucune (`Base` et `Printf`, livrés avec le langage).
* **Niveaux** : portable. Le niveau spécialisé n'est pas écrit.
* **Échappatoires** : toute la mémoire des données est hors du tas du ramasse-miettes, lue et écrite par des
  pointeurs bruts (`Ptr`, `unsafe_load`, `unsafe_store!`) ; fonctions de la bibliothèque C par `ccall`
  (`posix_memalign`, `madvise`, `memcmp`, `memset`, `memcpy`) ; `--check-bounds=no` et `@inbounds` ; `@simd ivdep`,
  qui affirme que les tableaux d'une boucle ne se recouvrent pas.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | une fonction `@generated`, paramétrée par la largeur (`Val{W}`), qui écrit les 64 affectations d'un groupe ; trois formes selon la largeur (voir plus bas) |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; les boucles d'expressions portent `@simd ivdep` |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence ; le tableau des groupes d'un fil est dans une zone à lui, pas sur la pile |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est écrit en boucles à chaque emploi |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence ; le tuple est une structure immuable écrite d'un coup à l'adresse du tampon |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quick_sort!(a::Ptr{T}, n, less::F)`, que le compilateur spécialise par type d'élément et par comparaison ; pointeurs, sans vérification |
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
