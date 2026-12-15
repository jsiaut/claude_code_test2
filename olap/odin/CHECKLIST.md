# Odin : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Odin dev-2026-10 (LLVM 22), `-o:speed -microarch:native -no-bounds-check`.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable et spécialisé (`special.odin`, sous `-define:SPECIAL=true`). Tout ce que spécialise la
  référence l'est ; le décodage l'est sous une autre forme (voir plus bas).
* **Échappatoires** : multi-pointeurs (`[^]T`) et conversions de pointeurs partout (colonnes chargées, arènes,
  tables, tampons) ; `-no-bounds-check` ; fonctions du système déclarées (`foreign`) ; procédures `"contextless"` ;
  `#no_alias` (pointeurs sans recouvrement) et `intrinsics.fused_mul_add` (multiplication et addition fusionnées).
  Au niveau spécialisé : vecteurs du langage (`#simd[N]T`, `core:simd`) et intrinsèques (`base:intrinsics` :
  compression, écriture non temporelle, préchargement) ; une intrinsèque x86 (`_mm_sfence`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | comme la référence : une procédure à paramètre constant (`$W`), le groupe déroulé par `#unroll for`, et 32 enveloppes pour la table ; `#no_alias` sur ses pointeurs |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, la somme préfixe décale les voies par `simd.shuffle` |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | au niveau portable, en deux temps : les seize voies de chaque produit d'une tranche sont écrites en mémoire, puis réduites par moitiés quand le produit est demandé (`Dots`) ; la fusion est demandée par `intrinsics.fused_mul_add`. D'un seul tenant, comme dans la référence : 2,1 s (3,8 × C), LLVM 22 partant de la dernière addition pour n'assembler que des registres de deux voies. Au niveau spécialisé, comme la référence : `simd.fused_mul_add` sur `#simd[16]f32`, `simd.reduce_add_bisect`. Depuis le 15 décembre 2026, ce produit ne sert plus qu'aux normes : les produits de VK passent par la tranche transposée (ligne suivante) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | comme la référence aux deux niveaux. Au niveau portable : `intrinsics.fused_mul_add` sur les 64 valeurs d'une ligne, deux requêtes de front (`vk_front`) ; LLVM vectorise la ligne écrite d'un seul tenant, ce qu'il ne faisait pas du produit à seize voies. Au niveau spécialisé, sur `#simd[16]f32` : transposition dans les registres (`transpose16`), quatre requêtes de front déroulées par `#unroll`, masque par `simd.lanes_le` et `simd.extract_msbs` (`vk_mask`). Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,75 fois son temps au niveau portable (137 → 95,9 ms ; 1,25 × C) et à 0,54 au niveau spécialisé (116 → 62,7 ms ; 1,09 × C). Gardée aux deux niveaux. Réglée le soir du 15 décembre ([`docs/V7.md`](../../docs/V7.md), 52 et 53) : la tranche, les normes et les distances étaient des variables locales, la tranche non alignée sur la pile ; elles viennent maintenant de l'arène du fil, alignée sur 64 octets, aux deux niveaux (`vk_task`). Mesuré à part contre le code d'avant (quinze passes, quatre fils) : VK à 0,84 fois son temps au niveau spécialisé, quatorze passes sur quinze sous 1 (66,9 → 56,5 ms ; de 1,12 à 0,93 × C) : gain établi, gardé. Au niveau portable, mesuré avec en plus une tranche complète copiée sans test par valeur, la transposition y prenant des masques de 512 bits : 0,89, onze passes sur quinze seulement (90,5 → 80,3 ms ; de 1,13 à 1,00 × C) : rien d'établi, et la copie sans test est retirée ; l'arène, code commun aux deux niveaux, y reste (hors campagne, l'arène seule : de 1,13 à 1,06 × C). Non établi n'est pas réfuté : la mesure, très agitée, ne lisait rien sous 8 à 10 % |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Au niveau portable, ses procédures déclarent leurs pointeurs sans recouvrement comme elle le faisait (`#no_alias`), et leurs accumulateurs sont des tableaux locaux |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples d'une partition est écrit à chaque emploi (le langage n'a ni macro ni fermeture) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quick_sort($T, $less, …)`, le type et la comparaison sont des paramètres connus à la compilation ; la comparaison est `#force_inline` |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `core:thread`, `sync.Mutex` et `sync.Cond` ; `intrinsics.atomic_add_explicit` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.** Aucun qui ait changé l'architecture.

**Ce que le niveau spécialisé a appris** (29 novembre 2026, v7.1).

* Tout s'écrit avec les vecteurs du langage, sans intrinsèque propre à x86 : comparaisons par voie, compression
  (`masked_compress_store`), masque en bits (`extract_msbs`), écriture non temporelle (`non_temporal_store`). Mesuré
  hors campagne, à quatre fils : ce niveau est à 4 % de celui de C en moyenne géométrique.
* **Une chose manque : la permutation d'octets sur 512 bits entiers** (`vpermb`). Celle du langage
  (`runtime_swizzle`) opère par tranche de 128 bits. Le décodage charge quatre fenêtres de 16 octets, une par
  tranche, les réunit et permute dans chaque tranche ; le reste (décalage variable, masque) est celui de la
  référence. Coût mesuré : T6 à 1,11 fois le temps du niveau spécialisé de C.
* La boucle des six groupes de T1, écrite comme dans la référence, laissait les trente accumulateurs en mémoire :
  le compilateur ne la déroule qu'à moitié. Déroulée à la compilation (`#unroll for`), T1 passe de 1,44 à 1,07 fois
  le temps de C.
* `unpack_sel` reçoit `#no_alias` sur ses deux pointeurs : le langage n'a pas de règle des types pour le
  recouvrement. T6 passe de 1,05 à 0,93 au niveau portable, de 1,18 à 1,11 au niveau spécialisé.
