# Mojo : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Mojo 1.2.0, `mojo build -D ASSERT=none` (optimisation au niveau 3 et processeur de la machine par
  défaut).
* **Bibliothèques tierces** : aucune (bibliothèque standard `std`).
* **Niveaux** : portable et spécialisé (`-D SPECIAL=true`), dans le même fichier : le niveau spécialisé est fait des
  branches `comptime if SPECIAL`. Tout ce que spécialise la référence l'est : décodage, sélection, agrégation de T1,
  recherche de sous-chaîne, répartition par tampons et écriture non temporelle, préchargement.
* **Échappatoires** : pointeurs non vérifiés partout (`Pointer[..., MutUntrackedOrigin]`, `unsafe_offset`,
  `unsafe_bitcast`, `unsafe_load`, mémoire de `unsafe_alloc`) ; adresses rangées comme des entiers
  (`unsafe_from_address`) ; fonctions de la bibliothèque C appelées par leur nom (`external_call` : `madvise`,
  `open`, `lseek`, `read`, `close`, `write`, `memcmp`) ; module privé de l'exécutif (`std.runtime._asyncrt`) pour
  les fils ; `-D ASSERT=none` (assertions de la bibliothèque coupées). Au niveau spécialisé : types vectoriels du
  langage (`SIMD[...]`) et ses intrinsèques (`compressed_store`, `prefetch`, `pack_bits`) ; une intrinsèque de LLVM
  appelée par son nom (`llvm_intrinsic` : la permutation d'octets) ; assembleur en ligne (`inlined_assembly` :
  l'écriture non temporelle et `sfence`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | une fonction à paramètre de compilation (`unpack_w[W]`), groupe déroulé par `comptime for`, mots du groupe lus d'abord ; le compilateur vectorise ce code en ligne droite |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; la lecture du dictionnaire est déroulée par quatre à la main, faute de dérouleur (T1 spécialisé : 2 % de gagnés) ; au niveau spécialisé, la somme préfixe décale les voies par `shift_right` du type vectoriel |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit voies au niveau portable depuis le soir du 15 décembre 2026, seize jusque-là, dans un tableau local, déroulées par `comptime for` ; le compilateur fusionne de lui-même la multiplication et l'addition. Jusqu'au 14 décembre, devant une tranche, le produit était en deux temps, les seize voies écrites en mémoire puis réduites par moitiés au moment de la comparaison : d'un seul tenant, le compilateur traduit la réduction du registre en 22 instructions, dont 13 permutations (0,87 s, 1,35 fois C d'alors ; dix autres écritures essayées sans gain). Depuis le 15 décembre 2026, les produits de VK passent par la tranche transposée (ligne suivante) et la forme en deux temps est retirée : le produit d'un seul tenant ne sert plus qu'aux normes. À seize voies, ces normes allaient dans des registres de 512 bits, après lesquels le reste de VK ralentit : huit voies les ramènent à 256 bits ([`docs/V7.md`](../../docs/V7.md), 52 et 53). Au niveau spécialisé, `fma` et `reduce_add` du type vectoriel |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | au niveau portable, chaque rangée est déroulée à la compilation (`comptime for`), sans réordonner un seul calcul : le compilateur vectorise le code déroulé, pas les boucles (écrite en boucle, la rangée reste scalaire, et VK prend 8,4 fois plus de temps) ; deux requêtes de front (`vk_front`). Au niveau spécialisé, dans le même fichier : transposition dans les registres (`transpose16`), quatre requêtes de front, masque de la comparaison. Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,71 fois son temps au niveau portable (137 → 92,1 ms ; 1,20 × C) et à 0,50 au niveau spécialisé (115 → 57,4 ms ; 1,02 × C). Gardée aux deux niveaux. Réglée le soir du 15 décembre ([`docs/V7.md`](../../docs/V7.md), 52 et 53) : au niveau portable, les normes étaient calculées dans des registres de 512 bits, après quoi le reste de VK ralentit (de 7 à 11 % à un fil dans la référence, quand on le lui impose) ; leur produit scalaire a maintenant huit voies (ligne précédente). Essayé sans effet : le compte des candidates groupé par huit, que LLVM assemble quand même en registres de 512 bits. Mesuré à part contre le code d'avant (quinze passes, quatre fils) : VK à 0,91 fois son temps au niveau portable, quatorze passes sur quinze sous 1 (97,0 → 88,4 ms ; de 1,18 à 1,05 × C). Gain établi par la règle et gardé ; il est de la taille de ce que cette mesure laisse voir (des binaires identiques s'y écartent de 7 à 9,5 %, dont le niveau spécialisé de ce portage, binaire inchangé lu à 1,08), et hors campagne il ne s'est vu que par temps calme (de 1,16 à 1,05 × C) |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Le langage n'a toujours pas de quoi dire que deux pointeurs ne se recouvrent pas : les accumulateurs sont des tableaux locaux, et les distances y sont calculées avant d'être écrites |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | par blocs de 16 valeurs déroulés à la compilation, que le compilateur vectorise (voir les manques) |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence (`unsafe_alloc` aligné sur 2 Mio, `madvise`) ; les colonnes sont lues par `read` droit dans leur zone |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence ; le tableau des groupes d'un fil est dans une zone à lui |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; table, liste et tampons sont des mots à des positions fixes en mémoire, relus à chaque opération |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence ; les tuples sont écrits champ par champ à une adresse |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | tri écrit pour le tuple de TS, sur la mémoire brute : positions en octets, champs lus par adresse ; la comparaison prend les quatre champs |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence ; dix couples de 8 octets lus et écrits par adresse |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | tâches de l'exécutif asynchrone (`create_task`), dont les fils sont gardés d'une phase à l'autre ; le fil principal exécute la tâche 0 ; `Atomic[UInt64].fetch_add` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* **Le compilateur ne déroule ni ne vectorise les boucles.** Sa chaîne de passes LLVM (`mojo build --llvm-timing`
  les nomme) n'a ni le vectoriseur de boucles ni le dérouleur ; elle a le vectoriseur de code en ligne droite. Le
  langage offre des types vectoriels explicites (`SIMD[type, largeur]`), que le niveau portable interdit. Écrites
  comme dans la référence, les boucles par vecteur restent scalaires : T1 à 1,27 fois le temps de C, T6 à 1,54.
  Elles sont donc écrites par blocs de 16 valeurs déroulés à la compilation (`comptime for`), résultats calculés
  dans un tableau local puis écrits : le compilateur en fait du code vectoriel (T1 : de 1,05 à 1,17 selon la
  mesure). La sélection sans branchement est déroulée quatre fois à la main (T6 : 1,17) ; le reste de l'écart sur
  T6 est dans le décodage, vectorisé mais avec plus de permutations qu'en C.
* **Pas d'interface publique de fils.** Les tâches passent par le module privé de l'exécutif asynchrone, livré avec
  la bibliothèque standard ; rien d'autre ne lance un calcul sur un autre cœur.
* **Pas de variables globales.** L'état commun est une structure de pointeurs passée à chaque tâche.
* **Un pointeur n'est jamais nul.** Les liens qui peuvent manquer (bloc suivant, premier morceau, case absente) sont
  des adresses entières, converties en pointeurs au moment d'être suivies.
* Pas d'équivalent de `restrict` : les lectures d'un bloc ou d'un groupe précèdent ses écritures dans la source.

**Ce que le portage a appris.**

* Le vectoriseur de code en ligne droite peut aussi desservir : il réunit les deux voies du hachage des chaînes en
  une multiplication vectorielle de 64 bits, dont la latence allonge la chaîne de dépendances (C33 : 1,09). La boucle
  prend donc un mot par tour et échange les voies (C33 : 1,05) ; les valeurs de hachage sont celles de la référence.
* Comparer les chaînes par mots de 8 octets dans la source coûte cher sur les longues (C33 : 1,25) : chaque
  comparaison occupe trop d'instructions pour que le processeur engage d'avance celles des lignes suivantes. Avec
  `memcmp` de la bibliothèque C, comme la référence : 1,04.
* Une boucle au nombre de tours connu à la compilation n'est pas déroulée non plus : vérifier une candidate de la
  recherche de sous-chaîne octet par octet coûtait 20 à 30 % sur C20 ; par un mot masqué de 8 octets, C20 est à
  0,96.
* `out` et `ref` sont des mots réservés ; `len` refuse les chaînes (`byte_length`) ; l'arithmétique de pointeurs par
  `+` est dépréciée (`unsafe_offset`).
* `as_c_string_span().ptr()`, la forme non dépréciée pour passer un chemin à `open`, arrête ici le compilateur
  (« recursive reference to declaration ») : le chemin est copié dans une zone terminée par un octet nul.

**Ce que le niveau spécialisé a appris** (29 novembre 2026, v7.1).

* Le langage a les types vectoriels, les comparaisons en masques, la compression et le préchargement. Il n'a ni la
  permutation d'octets à indices variables sur 512 bits, ni l'écriture non temporelle : la première passe par une
  intrinsèque de LLVM appelée par son nom, la seconde par l'assembleur en ligne.
* Le langage n'a pas de variables globales où ranger les tables du décodage : comme au niveau portable, chaque
  largeur a son instance, et les indices de la permutation et les décalages y sont des constantes. T1 est à 0,83
  fois le temps du niveau spécialisé de C, qui lit ces valeurs dans des tables.
* Mesuré hors campagne, à quatre fils : ce niveau est à 1 % de celui de C en moyenne géométrique. T6 est à 1,20 :
  le décodage aux positions retenues reste une boucle scalaire, que le compilateur ne vectorise pas.
* Les colonnes sont chargées avec 64 octets de marge au lieu de 8 : le décodage spécialisé lit 64 octets d'un coup.
