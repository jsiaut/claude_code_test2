# Zig : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Zig 0.18.0-dev.1298 (LLVM 23), la version de développement, comme dans la v6.1 (`docs/V5_2.md`, dans
  l'archive : [`docs/HISTORY.md`](../../docs/HISTORY.md)) ; `-O fast -mcpu native`.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable et spécialisé ; le fichier racine (`olap_p.zig`, `olap_s.zig`) fixe une constante que le
  code teste à la compilation.
* **Échappatoires** : pointeurs à plusieurs éléments (`[*]T`) et conversions de pointeurs sur la mémoire prise au
  système ; appels du système directs (`mmap`, `madvise`, `open`, `pread`) ; au niveau spécialisé, trois instructions
  en assembleur en ligne. Le mode `-O fast` ne vérifie ni bornes ni débordements.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | comme la référence : routines engendrées à la compilation (`comptime`), les 64 affectations déroulées par `inline for` |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, somme préfixe par `@Vector(16, i32)` et `@shuffle` |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit voies, et `@mulAdd` pour la fusion : à seize voies, le compilateur prend des registres de 512 bits, plus lents ici (0,93 s à un fil contre 0,71) ; au niveau spécialisé, `@Vector(16, f32)` et `@mulAdd`. Depuis le 15 décembre 2026, ce produit ne sert plus qu'aux normes : les produits de VK passent par la tranche transposée (ligne suivante) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | comme la référence aux deux niveaux. Au niveau portable : `@mulAdd` sur les 64 valeurs d'une ligne, deux requêtes de front (`vkFront`). Au niveau spécialisé, sur des `@Vector(16, f32)` : la transposition est une suite de `@shuffle` dont les indices sont calculés à la compilation (`weave`, `quarters`), quatre requêtes de front, et le masque des candidates vient d'une comparaison de vecteurs (`@bitCast`). Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,47 fois son temps au niveau portable (159 → 76,6 ms ; 1,02 × C) et à 0,47 au niveau spécialisé (123 → 59,1 ms ; 1,02 × C). Gardée aux deux niveaux |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Ses fonctions déclarent leurs paramètres `noalias` comme elle le faisait, et leurs accumulateurs sont des tableaux locaux |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence (`mmap` aligné sur 2 Mio, puis `madvise`) |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; tuples typés (`push(T, k)`, `tuples(T, c)`) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence (`extern struct`) |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quickSort(comptime T, comptime less, …)`, la comparaison est une fonction `inline` connue à la compilation |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `std.Thread`, `std.Io.Mutex` et `std.Io.Condition`, `std.atomic.Value` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Niveau spécialisé.** Types vectoriels du langage (`@Vector`) pour le décodage (la permutation d'octets de chaque
largeur est un masque de `@shuffle` calculé à la compilation), l'agrégation de T1 (`@select`), la recherche de
sous-chaîne et les comparaisons de la sélection ; `@prefetch` pour le préchargement. Trois instructions n'ont pas
d'opération dans le langage et passent par l'assembleur en ligne : la compression des positions (`vpcompressd`),
l'écriture non temporelle (`vmovntdq`) et `sfence`.

**Ce que la v7.1 a appris** (29 novembre 2026). `unpackSel` reçoit `noalias` sur ses deux pointeurs. En C, la règle
des types du langage dit au compilateur qu'une écriture d'entiers de 32 bits ne touche pas les mots de 64 bits de la
colonne, et la boucle est vectorisée avec des lectures dispersées ; Zig n'a pas cette règle. Mesuré hors campagne, à
quatre fils, temps rapportés à C : T6 de 1,13 à 1,02 au niveau portable, de 1,16 à 1,02 au niveau spécialisé.
