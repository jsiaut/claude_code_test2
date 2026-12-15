# D : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : LDC 1.43.0 (D 2.113, LLVM 21), `-O3 -release -boundscheck=off -mcpu=native -singleobj`.
* **Bibliothèques tierces** : aucune (bibliothèque d'exécution et bibliothèque standard du langage).
* **Niveaux** : portable et spécialisé (`special.d`, compilé à la place de `portable.d`). Tout ce que spécialise la
  référence l'est : décodage, sélection, agrégation de T1, recherche de sous-chaîne, répartition par tampons et
  écriture non temporelle, préchargement.
* **Échappatoires** : pointeurs bruts et `cast` partout (colonnes chargées, arènes, tables, tampons) ; variables
  globales partagées par `__gshared` ; `-boundscheck=off` ; `@restrict` et `@llvmFastMathFlag("contract")` (attributs
  de LDC : pointeurs sans recouvrement, fusion de la multiplication et de l'addition) ; fonctions de la bibliothèque
  C par les liaisons du langage, et `madvise` déclaré (`extern (C)`). Au niveau spécialisé : types vectoriels du
  langage (`core.simd`), permutation de voies et opération fusionnée de la bibliothèque du compilateur
  (`shufflevector` de `ldc.simd`, `llvm_fma` de `ldc.intrinsics`), quatre fonctions intégrées du compilateur
  (`ldc.gccbuiltins_x86`), et douze fragments écrits dans la représentation intermédiaire de LLVM (`ldc.llvmasm`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | comme la référence : instances d'un gabarit paramétré par la largeur ; le groupe est déroulé par `static foreach` |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, la somme préfixe décale les voies par `shufflevector` de `ldc.simd` |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | au niveau portable, en deux temps : les seize voies de chaque produit d'une tranche sont écrites en mémoire, puis réduites par moitiés quand le produit est demandé (`Dots`). Écrits ensemble, comme dans la référence, les deux temps donnent 1,95 s (3 × C) : le vectoriseur de LLVM 21 part de la dernière addition et n'assemble que des registres de deux voies ; huit voies, les opérations de tableaux du langage ou `llvm_fmuladd` n'y changent rien. La fusion est demandée par `@llvmFastMathFlag("contract")`. Au niveau spécialisé, comme la référence : `llvm_fma` sur `float16`, somme des voies par une intrinsèque de LLVM. Depuis le 15 décembre 2026, ce produit ne sert plus qu'aux normes : les produits de VK passent par la tranche transposée (ligne suivante) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | comme la référence aux deux niveaux. Au niveau portable : `vkOne` et `vkFront` (deux requêtes de front), sous `@llvmFastMathFlag("contract")` ; LLVM vectorise la ligne écrite d'un seul tenant, ce qu'il ne faisait pas du produit à seize voies. Au niveau spécialisé, sur `float16` : transposition par `shufflevector` (`transpose16`), quatre requêtes de front, masque de la comparaison (`vkMask`). Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,55 fois son temps au niveau portable (156 → 79,1 ms ; 0,97 × C) et à 0,49 au niveau spécialisé (107 → 55,0 ms ; 0,94 × C). Gardée aux deux niveaux |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Au niveau portable, ses fonctions déclarent leurs pointeurs sans recouvrement comme elle le faisait (`@restrict`, attribut de LDC), et leurs accumulateurs sont des tableaux locaux |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est un gabarit qui reçoit une fonction littérale |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : gabarit `quickSort(T, alias less)`, la comparaison est un paramètre du gabarit, intégrée en ligne |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `core.thread.Thread`, `Mutex` et `Condition` de `core.sync` ; `core.atomic.atomicFetchAdd` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.** Aucun qui ait changé l'architecture. Le ramasse-miettes du langage est présent mais sans objet : rien
n'est alloué sur son tas après le démarrage (les fils et leurs verrous).

**Ce que le portage a appris.**

* Une variable globale est locale à chaque fil par défaut : tout l'état partagé est déclaré `__gshared`.
* Une fermeture écrite dans une boucle partage ses variables entre les tours : les fils recevaient tous le même
  numéro, et le programme tournait sans fin sur des structures corrompues. Chaque fil est créé par un appel de
  fonction, qui a sa propre fermeture.
* `init` est une propriété prédéfinie de tout type : les initialisations s'appellent `setup`.

**Ce que le niveau spécialisé a appris** (29 novembre 2026, v7.1).

* Le langage a les types vectoriels de 512 bits et leur arithmétique, mais pas de mot pour un masque d'un bit par
  voie, un chargement masqué, une compression ou une écriture non temporelle ; les fonctions intégrées du compilateur
  ne les couvrent pas non plus, LLVM les ayant retirées de ses intrinsèques propres à x86. Ils sont écrits en IR de
  LLVM, en ligne. Mesuré hors campagne, à quatre fils : ce niveau est à 2 % de celui de C en moyenne géométrique.
* Un vecteur déclaré `const` et passé en argument fait planter le compilateur (LDC 1.43.0) : les vecteurs locaux
  sont déclarés sans `const`.
* **L'écart de T6 avait une cause** : le décodage aux positions retenues (`unpackSel`) n'était pas vectorisé. En C,
  le compilateur sait qu'une écriture d'entiers de 32 bits ne touche pas les mots de 64 bits de la colonne (règle des
  types du langage) et vectorise la boucle avec des lectures dispersées ; D n'a pas cette règle. Avec `@restrict` sur
  les deux pointeurs, à quatre fils, temps rapportés à C : T6 de 1,31 à 1,16 au niveau portable et de 1,09 à 0,99
  au niveau spécialisé ; T9 de 1,07 à 0,96 et de 0,98 à 0,94.
