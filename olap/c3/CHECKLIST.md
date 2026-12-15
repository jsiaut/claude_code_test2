# C3 : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : C3 0.8.5 (LLVM 23), `-O3 --x86cpu=native`.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable et spécialisé (`special.c3`, compilé à la place de `portable.c3`), ce dernier incomplet :
  décodage, sélection, agrégation de T1, recherche de sous-chaîne et préchargement sont spécialisés ; la répartition
  reste celle du niveau portable (voir les manques).
* **Échappatoires** : pointeurs bruts et conversions de pointeurs partout (colonnes chargées, arènes, tables,
  tampons) ; fonctions du système déclarées (`extern fn`) et fonctions de la bibliothèque C ; `-O3` compile sans
  les vérifications du mode sûr ; `@noalias` (pointeurs sans recouvrement) et la méthode `mad` (multiplication et
  addition fusionnées). Au niveau spécialisé : vecteurs du langage (`int[<16>]`, `char[<64>]`, `float[<16>]`) et
  macros de sa bibliothèque (`swizzle`, `swizzle2`, `mem::load`, `comp_eq`, `mask_to_int`, `math::select`,
  `math::fma`, `@prefetch`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | une macro à paramètre de compilation (`$w`), le groupe déroulé par `$for`, et 32 enveloppes pour la table ; les mots d'un groupe sont lus avant que ses valeurs soient écrites (voir les manques) |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, la somme préfixe décale les voies par `swizzle2` |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | au niveau portable, en deux temps : les seize voies de chaque produit d'une tranche sont écrites en mémoire, puis réduites par moitiés quand le produit est demandé (`Dots`) ; la fusion est demandée par la méthode `mad` de la bibliothèque standard. D'un seul tenant, comme dans la référence : 0,89 s (1,6 × C), un registre de 512 bits suivi de treize permutations pour le réduire. Au niveau spécialisé : `math::fma` sur `float[<16>]`, moitiés additionnées par `swizzle`. Depuis le 15 décembre 2026, ce produit ne sert plus qu'aux normes : les produits de VK passent par la tranche transposée (ligne suivante) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | comme la référence aux deux niveaux. Au niveau portable : la méthode `mad` sur les 64 valeurs d'une rangée, deux requêtes de front (`vk_front`). Au niveau spécialisé, sur `float[<16>]`, sans rien qui nomme une instruction : la transposition par des `swizzle2` à indices constants (`transpose16`), quatre requêtes de front, masque de la comparaison (`vk_mask`). Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,64 fois son temps au niveau portable (135 → 86,1 ms ; 1,07 × C) et à 0,48 au niveau spécialisé (114 → 57,8 ms ; 0,99 × C). Gardée aux deux niveaux |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Ses fonctions déclarent leurs pointeurs `@noalias` et restent hors ligne (`@noinline`), comme elle : la déclaration ne survit pas à l'intégration |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est une macro à corps (`@parts_each`) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : module générique `olap::qs <Type>`, la comparaison est une méthode `less` du type, intégrée en ligne |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `Thread`, `Mutex` et `ConditionVariable` de `std::thread` ; `Atomic{ulong}.add` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas d'équivalent de `restrict` : écrit comme dans la référence, le décodage n'était pas vectorisé (T1 à 1,28 fois
  le temps de C). Les routines lisent d'abord les mots d'un groupe dans des variables locales, puis écrivent ses 64
  valeurs : T1 revient à 1,03.
* Le tri de la bibliothèque standard n'est pas employé : les lignes de résultat (quelques centaines) sont triées
  par insertion.

**Ce que le niveau spécialisé a appris** (29 novembre 2026, v7.1).

* **Ni écriture non temporelle, ni compression des voies retenues**, et l'assembleur en ligne du langage ne connaît
  pas ces instructions. La répartition reste donc celle du niveau portable : les tampons (`Parts`) sont passés dans
  `olap.c3`, communs aux deux niveaux.
* **Sélection sans compression** : le masque de 16 bits est lu par octets ; une table donne, pour chaque octet, les
  rangs de ses bits à un, tassés ; huit positions sont écrites d'un coup. Parcourir les bits du masque un à un ne
  gagnait rien sur le niveau portable (T6 à 1,98 fois le temps du niveau spécialisé de C, à cause des branchements) ;
  avec la table, 1,37 ; avec une seconde sélection sans branchement, 1,19.
* **Décodage** : la permutation du langage (`swizzle`) veut des indices connus à la compilation. La largeur l'est
  dans chaque instance : la macro écrit les 64 indices en fonction de `$w`, et le compilateur en tire la même
  instruction que la référence (`vpermb`), avec des constantes au lieu de tables. T1 est à 0,89 fois le temps du
  niveau spécialisé de C.
* Mesuré hors campagne, à quatre fils : ce niveau est à 1,1 fois celui de C en moyenne géométrique (T18, C4, C12 et
  C16, où la répartition compte, sont à 1,07 à 1,14).
