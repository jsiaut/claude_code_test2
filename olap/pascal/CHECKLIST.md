# Pascal : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Free Pascal 3.3.1, la version de développement (commit `0cbc16b5` du 5 décembre 2026), par son générateur
  de code LLVM avec le clang et le lld du banc (23.1.5), mode ObjFPC : `-Clv17.0 -XlS-23 -XLL -O3 -CpCOREAVX2
  -OpCOREAVX2`, puis `-ao-march=native`. C'est une exception à la règle des versions publiées, comme pour Zig, décidée
  par l'auteur ([`docs/V7.md`](../../docs/V7.md), 35 à 39). **La campagne du 1er décembre a mesuré ce portage par Free
  Pascal 3.2.2 (2021) et son générateur natif ; celle du 14 décembre le mesure par cette chaîne-ci : 0,96 fois le temps
  de C, en tête du premier étage sans que cette place soit établie ([`docs/V7.md`](../../docs/V7.md), 48).** Trois
  étapes entre les deux, chacune mesurée à part : le 5 décembre, la 3.3.1 et son générateur LLVM avec clang 18
  (0,73 fois le temps de la 3.2.2, [`results/witness3`](../../results/witness3)) ; le 6 décembre, le réglage de la
  source pour LLVM et le passage à clang 23 (0,87 fois le temps du 5 décembre, soit 0,99 fois le temps de C ; à source
  égale, clang 18 est 4 % derrière clang 23 ; [`results/witness5`](../../results/witness5)). Les chaînes d'avant se
  mesurent encore par des témoins : `pascal_before` (3.2.2), `pascal_native` (générateur natif de la 3.3.1),
  `pascal_v77` (le portage du 5 décembre), `pascal_llvm18` (la source d'aujourd'hui par clang 18). Ce qu'il a fallu
  trouver pour le générateur LLVM : il annonce LLVM 7 à 17 et s'emploie avec un clang plus récent en lui déclarant la
  version 17.0 ; l'éditeur de liens GNU refuse ses tables d'exceptions, il faut lld (`-XLL`) ; le compilateur ne dit pas
  le processeur à clang, ce que fait `-ao-march=native` ; ses utilitaires ne se lient pas ainsi, et seuls le compilateur
  et sa bibliothèque d'exécution sont installés (`env/install.sh`, étape `fpcdev`). Free Pascal embarque dans chaque
  binaire la date de construction du compilateur : l'empreinte d'un binaire dépend du jour où la chaîne a été installée.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable seulement (voir les manques).
* **Échappatoires** : pointeurs typés et arithmétique de pointeurs partout (`{$POINTERMATH ON}` : colonnes chargées,
  arènes, tables, tampons) ; `posix_memalign`, `madvise` et `memcmp` (`external 'c'`). Les vérifications de bornes et de
  débordement sont coupées (`{$R-}{$Q-}`), ce qui est le réglage par défaut du compilateur.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines engendrées par un programme (`gen_unpack.pas` écrit `unpack_gen.inc`) : cette version du langage n'a pas de généricité sur les constantes. Chaque routine lit d'abord les mots du groupe dans des variables locales, puis en tire les 64 valeurs, à positions constantes ; quand la largeur ne divise pas 64, deux mots voisins sont toujours combinés, comme dans la référence. Le compilateur ne dit rien à LLVM du recouvrement des pointeurs : sans les variables locales, chaque affectation relisait ses mots après l'écriture d'avant, et rien n'était vectorisé |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence, les valeurs passant par un tableau local, recopié ensuite dans la sortie : le compilateur sait qu'un tableau local ne recouvre ni l'entrée ni les positions, et LLVM vectorise la boucle par lectures indexées |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit voies depuis le soir du 15 décembre 2026, seize jusque-là, en deux temps : les voies de chaque produit d'une tranche sont écrites en mémoire, puis réduites par moitiés, comme en D, Odin ou C3 ; LLVM les assemble alors en registres de 256 bits, quand il n'assemblait les accumulateurs d'une somme que deux par deux. La section de VK est sous `{$OPTIMIZATION FASTMATH}` : sans cette directive, le compilateur garde les exceptions de la virgule flottante et émet des opérations que LLVM ne vectorise pas ; avec elle, elles sont celles d'un compilateur C, et rien n'est réordonné. La multiplication et l'addition sont fusionnées par `FMASingle`, l'opération de la bibliothèque du langage ; les deux routines du produit sont intégrées en ligne. Essais du 6 décembre, quatre fils, VK : 196 ms en deux temps avec fusion, 163 avec en plus l'intégration en ligne et la requête dans un tableau local, 258 d'un seul tenant (C : 159) ; mesuré à part le même jour, sur une machine bruyante : 1,14 fois le temps de C, de 1,11 à 1,35 selon la passe. Le 5 décembre, sans fusion : 193 ms, sur une autre machine ; jusque-là, par FPC 3.2.2 : huit accumulateurs scalaires, VK à 9 fois le temps de C. Depuis le 15 décembre 2026, ce produit en deux temps ne sert plus qu'aux normes (`Dot`) : les produits de VK passent par la tranche transposée (ligne suivante). Le soir du même jour, il passe à huit voies (`DotLanes`, `LanesSum`) : réduit aux normes, le produit à seize voies était assemblé en registres de 512 bits, après lesquels le reste de VK ralentit ([`docs/V7.md`](../../docs/V7.md), 52 et 53) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | comme la référence (`VkTranspose`, `VkOne`, `VkFront` : deux requêtes de front), sous `{$OPTIMIZATION FASTMATH}` comme le produit scalaire, la multiplication et l'addition fusionnées par `FMASingle` : LLVM vectorise la rangée. Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,63 fois son temps au niveau portable (155 → 98,1 ms ; 1,20 × C). Gardée. Réglée le soir du 15 décembre ([`docs/V7.md`](../../docs/V7.md), 52 et 53), pour trois causes lues dans le code produit. Le compte des candidates (`VkOffer`) restait scalaire, 14 % du temps de VK : son compteur de 32 bits était additionné en 64 bits, récurrence que LLVM ne reconnaît pas ; il est de 64 bits. Les normes allaient dans des registres de 512 bits, après quoi le reste de VK ralentit : leur produit scalaire a huit voies (ligne précédente). La transposition prenait des masques de 512 bits : une tranche complète est copiée sans test par valeur (`VkTranspose`), une tranche incomplète garde la boucle d'avant. Pas à pas, hors campagne, à un fil : de 1,21 × C à 1,13, puis 1,05, puis 1,01. Essayés sans effet : le compte par comparaison d'entiers, par un « ou » de booléens, par un compteur de 32 bits converti. Mesuré à part contre le code d'avant (quinze passes, quatre fils) : VK à 0,88 fois son temps, quatorze passes sur quinze sous 1 (99,8 → 88,5 ms ; de 1,23 à 1,07 × C). Gain établi, réglage gardé |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Le langage n'a toujours pas d'attribut de non-recouvrement : les accumulateurs sont des tableaux locaux, dont le compilateur sait qu'ils ne recouvrent rien |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; LLVM vectorise les trois expressions de T1. Les boucles de sélection sans branchement, la demi-jointure et deux boucles de la répartition par chaîne ont des compteurs de 32 bits : le compilateur ramène une variable de 64 bits à 32 bits en lisant la moitié de son emplacement, et LLVM coupait alors le compteur en deux moitiés recollées à chaque tour (21 instructions par ligne sur T6, au lieu du code de C) |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence (`BsfQWord` pour le rang du premier bit) |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence : `posix_memalign`, puis `madvise` ; les fichiers sont lus par `BlockRead` |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | tri écrit pour le tuple de TS (`TSSort`) ; la comparaison prend les quatre champs en scalaires et le partage avance par pointeurs : le compilateur garde des scalaires dans des registres, pas des enregistrements (mesuré avec la 3.2.2 : de 1,47 à 1,30 fois le temps de C ; par LLVM, TS est à 0,93, mesuré à part) |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | fils créés une fois par `BeginThread`, bloqués entre deux phases sur un événement (`RTLEvent`) ; compteur par `InterLockedExchangeAdd64` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas de SIMD explicite : ni types vectoriels ni intrinsèques (celles que la 3.3.1 prépare, de SSE à SSE4.2, ne sont pas
  activées). L'assembleur en ligne existe, mais écrire les primitives en assembleur sortirait du langage : pas de niveau
  spécialisé. Essai du 30 novembre 2026 avec FPC 3.2.2 ([`docs/V7.md`](../../docs/V7.md), 27) : l'assembleur en ligne
  accepte AVX2 et refuse AVX-512 (registres `zmm` et opérations inconnus de cette version ; la 3.3.1 les connaît), et
  une routine en assembleur n'est jamais mise en ligne. Le niveau serait fait de noyaux entiers en assembleur.
* Le générateur de code natif de Free Pascal ne vectorise pas, dans la 3.2.2 comme dans la 3.3.1 : par lui, décodage,
  expressions et hachages par vecteur sont scalaires. C'est son générateur LLVM qui apporte la vectorisation, depuis le
  5 décembre. Le portage a été réglé pour lui le 6 décembre, après un profil par échantillonnage de T1 et de T6
  ([`docs/V7.md`](../../docs/V7.md), 38) : décodage par variables locales, sélection à compteurs de 32 bits, décodage
  aux positions retenues par un tableau local, produit scalaire fusionné ; et clang 23, celui du banc, à la place de
  clang 18, qui assemblait mal le décodage vectorisé. Mesuré à part : T1 de 110 à 84,0 ms, T6 de 39,8 à 24,4, VK de
  263 à 194 ; ce qui reste au-dessus de C au-delà de 1 % : VK (1,14 fois son temps), C36, C20 et T18 (de 1,04 à 1,06).
* Pas de généricité sur les constantes dans cette version : routines de décodage engendrées.
* Vérifié le 5 décembre, après le défaut trouvé en Go : le compilateur intègre bien les vingt fonctions que le
  portage marque `inline` (insertion dans une table, écriture dans une partition, sondes). Construit avec ses notes
  (`-vnh`), il n'en signale aucune comme non intégrée, et le code flottant vise bien AVX (`vmulss`). Ce contrôle
  a été fait sur la 3.2.2 ; par LLVM, c'est son intégrateur qui décide.
* La comparaison d'octets de la bibliothèque (`CompareByte`) est lente sur les longues chaînes (C33 à un fil :
  3,3 s). L'égalité de deux chaînes passe par `memcmp` de la bibliothèque C à partir de 32 octets, comme la
  référence, et par mots de 8 octets en dessous (C33 : 2,5 s par mots seuls, 2,3 s ainsi).
* Le langage ne distingue pas les majuscules des minuscules : une variable locale `k2` masque une constante `K2`
  sans que le compilateur le signale. Les constantes de hachage s'appellent donc `HK1` et `HK2`.
