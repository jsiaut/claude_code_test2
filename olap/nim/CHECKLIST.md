# Nim : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Nim 2.2.12, compilé en C par clang 23 ; `-d:danger --mm:arc --passC:-march=native`.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable. Le niveau spécialisé n'est pas écrit.
* **Échappatoires** : `ptr UncheckedArray`, `cast` et `addr` partout (colonnes chargées, arènes, tables, tampons) ;
  `-d:danger` (aucune vérification à l'exécution) ; fonctions POSIX de la bibliothèque standard, et `madvise`,
  `memcmp`, `memset` et `printf` importées du C (`importc`) ; `{.cast(gcsafe).}` dans les tâches, qui lisent des
  variables globales.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | comme la référence : instances d'un générique sur une constante (`static int`), le groupe déroulé par une macro ; `{.noalias.}` sur ses pointeurs (le `restrict` du C engendré) |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est un gabarit (`template`) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quickSort[T]` générique, la comparaison `less` du type est liée à l'instanciation (`mixin`) et intégrée en ligne |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `createThread`, `Lock` et `Cond` de `std/locks` ; `Atomic[uint64].fetchAdd` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.** Aucun qui ait changé l'architecture.

**Ce que le portage a appris.**

* Les identifiants ne distinguent ni la casse (hors la première lettre) ni les soulignés : la constante
  `ARENA_BLOCK` et le type `ArenaBlock` sont le même nom.
* Un gabarit évalue son argument à chaque emploi : écrit en gabarit, le test des octets nuls lisait deux fois ses
  mots. Les petites fonctions sont des procédures `{.inline.}`.
* Le langage n'a pas d'arithmétique de pointeurs ; la faire par conversion en entier fait perdre au compilateur C
  la garantie de non-recouvrement, et la vectorisation du décodage avec elle : les routines indexent leurs deux
  pointeurs (T1 à un fil : de 1,26 à 1,15 fois le temps de C).
* T6 reste à 1,17 fois le temps de C pour un nombre d'instructions exécutées égal à 4 % près (compté par valgrind sur
  le petit jeu) : cause non établie.
