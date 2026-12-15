# Nim : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Nim 2.2.12, compilé en C par clang 23 ; `-d:danger --mm:arc --passC:-march=native`.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable et spécialisé (`special.nim`, inclus à la place de `portable.nim` sous `-d:special`). Tout
  ce que spécialise la référence l'est : décodage, sélection, agrégation de T1, recherche de sous-chaîne, répartition
  par tampons et écriture non temporelle, préchargement.
* **Échappatoires** : `ptr UncheckedArray`, `cast` et `addr` partout (colonnes chargées, arènes, tables, tampons) ;
  `-d:danger` (aucune vérification à l'exécution) ; fonctions POSIX de la bibliothèque standard, et `madvise`,
  `memcmp`, `memset` et `printf` importées du C (`importc`) ; `{.cast(gcsafe).}` dans les tâches, qui lisent des
  variables globales. Au niveau spécialisé : les types et trente-six intrinsèques de `<immintrin.h>`, importés
  du C un par un (`importc`), et `__builtin_prefetch`.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | comme la référence : instances d'un générique sur une constante (`static int`), le groupe déroulé par une macro ; `{.noalias.}` sur ses pointeurs (le `restrict` du C engendré) |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, `_mm512_alignr_epi32` et `_mm512_permutexvar_epi32`, importés du compilateur C comme les autres |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | comme la référence, vectorisé par le compilateur C ; l'accumulation est écrite `s = s + a * b` : avec `+=`, qui passe par une fonction du langage, le compilateur C ne voit plus la multiplication et l'addition ensemble et ne les fusionne pas (VK : 0,66 s au lieu de 0,55). Au niveau spécialisé, `_mm512_fmadd_ps` et `_mm512_reduce_add_ps` importés. Depuis le 15 décembre 2026, ce produit ne sert plus qu'aux normes : les produits de VK passent par la tranche transposée (ligne suivante) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | comme la référence aux deux niveaux. Au niveau portable, le compilateur C vectorise la ligne (`vkFront`, deux requêtes de front ; l'accumulation est écrite `a[j] = a[j] + x * t[…]`, comme dans le produit scalaire, pour que la multiplication et l'addition se fusionnent). Au niveau spécialisé, par les intrinsèques importées : transposition dans les registres (`transpose16`), quatre requêtes de front, masque de la comparaison (`vkMask`). Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,67 fois son temps au niveau portable (125 → 82,3 ms ; 1,02 × C) et à 0,49 au niveau spécialisé (111 → 56,2 ms ; 0,96 × C). Gardée aux deux niveaux |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Au niveau portable, ses fonctions déclarent leurs pointeurs sans recouvrement comme elle le faisait (`{.noalias.}`, que le langage traduit par `restrict`), et leurs accumulateurs sont des tableaux locaux |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est un gabarit (`template`) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quickSort[T]` générique, la comparaison `less` du type est liée à l'instanciation (`mixin`) et intégrée en ligne |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence ; le dixième est comparé par adresse : reçu par valeur, ses deux champs sont lus d'un mot de 64 bits puis séparés par les registres entiers (VK spécialisé : 0,54 s au lieu de 0,47) |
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

**Ce que le niveau spécialisé a appris** (29 novembre 2026, v7.1).

* Le langage n'a pas de types vectoriels : il emprunte ceux du compilateur C, avec ses intrinsèques. Le niveau est
  donc la traduction mot pour mot de celui de la référence ; mesuré hors campagne, à quatre fils, il est à 4 % de
  celui de C en moyenne géométrique.
* `unpackSel` reçoit `{.noalias.}` sur ses deux pointeurs (le `restrict` du C) : Nim compile son C sans la règle des
  types (`-fno-strict-aliasing`). Sans effet mesurable au niveau portable (T6 à 1,03 fois le temps de C avant comme
  après) ; au niveau spécialisé, T6 passe de 1,16 à 1,09 et T9 de 1,02 à 0,97.
