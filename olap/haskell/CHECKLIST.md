# Haskell : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : GHC 9.14.1, backend LLVM (`-fllvm`, LLVM 18), `-O2 -mbmi2 -threaded`, et, pour que LLVM vise le
  processeur de la machine, `"-optlo=-passes=default<O2>" -optlo=-mcpu=native` avec `-fforce-recomp` (voir « Ce que
  le portage a appris ») ; au niveau spécialisé, en plus :
  `-mavx512f -mfma -optlc=-mattr=+avx512bw,+avx512dq,+avx512vl`.
* **Bibliothèques tierces** : aucune (`base` et `bytestring`, livrés avec GHC).
* **Niveaux** : portable (`Portable.hs`) et spécialisé (`Special.hs`), compilés l'un ou l'autre sous le nom
  `Level`. **Le niveau spécialisé est réduit** : les primitives vectorielles de GHC s'arrêtent presque à
  l'arithmétique. Spécialisés : la recherche de sous-chaîne (64 positions à la fois), le préchargement et le produit
  scalaire de VK. Non spécialisés : le décodage (ni permutation par une variable, ni décalage), la sélection (pas de
  compression), l'agrégation de T1 (pas de masque) et la répartition (pas d'écriture non temporelle).
* **Échappatoires** : toute la mémoire des données est hors du tas du ramasse-miettes, lue et écrite par adresse
  (`Ptr`, `peekByteOff`, `pokeByteOff`, `peekElemOff`) ; fonctions de la bibliothèque C importées
  (`foreign import ccall unsafe` : `posix_memalign`, `madvise`, `memcmp`, `memset`, `memcpy`) ; primitives non
  boxées (`MagicHash`) pour le compteur atomique et la comparaison sans branchement. Au niveau spécialisé : les
  primitives vectorielles de GHC sur 64 octets (`Word8X64#`) et son préchargement (`prefetchAddr3#`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines écrites par un programme (`gen_unpack.hs`) : les mots du groupe sont lus, puis ses 64 valeurs écrites ; le backend LLVM les vectorise |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence, aux deux niveaux : les primitives vectorielles n'ont pas de décalage de voies, la somme préfixe reste scalaire |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit accumulateurs stricts ; LLVM ne les assemble que deux par deux (quatre registres de deux composantes), sans fusion : son vectoriseur part de la dernière addition de la réduction, comme pour D, Odin, Swift et Chapel avant leur écriture en deux temps (VK portable à 3,7 × C). Les essais du 1er décembre sur ce noyau étaient faits avec un LLVM réglé pour un x86-64 de base (voir « Ce que le portage a appris ») ; refaits le 5 décembre avec LLVM réglé pour la machine, quatre fils, temps rapporté à celui de cette écriture (451 ms ; C : 116 ms) : l'écriture en deux temps, 2,16 à huit voies et 2,28 à seize, 1,57 et 1,63 avec la multiplication-addition fusionnée (`fmaddFloat#`, `-mfma`) ; seize accumulateurs, 1,47, et 1,50 fusionnés ; huit accumulateurs fusionnés, 1,51. Cette écriture reste la meilleure trouvée ; GHC donne à LLVM des adresses sous forme d'entiers, sans qu'il soit établi que ce soit ce qui l'empêche d'assembler les voies. Au niveau spécialisé, `FloatX16#` : un produit et sept multiplications-additions fusionnées (`fmaddFloatX16#`), puis la réduction par moitiés dans le registre, par quatre permutations à indices constants (`shuffleFloatX16#`). Jusqu'au 2 décembre le portage ignorait ces deux primitives, que `GHC.Prim` exporte et que `GHC.Exts` ne reprend pas : huit produits, sept sommes, seize voies sorties une à une (VK à 1,60 × C à quatre fils ; 1,10 depuis, mesuré à part). Essai, à un fil : fusion seule, 0,81 s contre 0,80 ; réduction dans le registre seule, 0,70 ; les deux, 0,55 (C : 0,50). Depuis le 15 décembre 2026, au niveau spécialisé, ce produit ne sert plus qu'aux normes, les produits de VK passant par la tranche transposée (ligne suivante) ; au niveau portable il fait toujours les produits de VK |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | au niveau spécialisé seulement (`transposed`, choisi par `special`). Transposition dans les registres par des permutations à indices constants (`shuffleFloatX16#` : `pairsLow`, `foursLow`, `quartersEven` et leurs pendants), quatre requêtes de front (`vkMany`, `fmaddFloatX16#`) ; GHC n'offrant ni comparaison ni masque vectoriels, le filtre des candidates passe par le minimum des 64 distances (`minFloatX16#`, `vkClose`). La tranche, modifiable, est lue dans `IO`, et non par les primitives pures d'indexation. Au niveau portable, essayée et non gardée : parcourue quatre vecteurs à la fois, huit accumulateurs stricts, elle prenait 1,37 fois le temps du produit d'avant (577 → 734 ms ; de 1,08 à 1,47 selon la passe) ; ce niveau a repris le produit vecteur par vecteur (`direct`), et `Portable.hs` ne porte de la tranche que des fonctions vides, pour le typage. Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,46 fois son temps au niveau spécialisé (130 → 61,2 ms ; 1,04 × C). Gardée au niveau spécialisé |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | le langage n'a pas de quoi dire que deux adresses ne se recouvrent pas. Essayé au niveau spécialisé : la requête chargée une fois par tranche dans huit registres, par une lecture ordonnée ; aucun gain (0,80 s contre 0,79), le temps étant ailleurs (multiplication et addition séparées, seize voies sorties du registre une à une). Non retenu ; l'essai date d'avant la correction du produit lui-même et n'a pas été refait : depuis le 15 décembre 2026, ce niveau passe par la tranche transposée (ligne précédente), où chaque composante de la requête est diffusée dans un registre une fois par ligne. Au niveau portable, LLVM n'assemble que des registres de deux composantes : pas de registres où garder 128 composantes |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; les boucles d'expressions restent scalaires |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence ; le tableau des groupes d'un fil est dans une zone à lui, pas sur la pile |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; la table d'une partition est une structure en mémoire, relue à chaque emploi |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence ; les tuples sont écrits champ par champ à une adresse |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | tri écrit pour le tuple de TS, sur la mémoire brute : fonctions récursives terminales à arguments stricts, champs lus par adresse ; la comparaison prend les quatre champs |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | dix couples de 8 octets en mémoire du système, lus et écrits par adresse |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | un fil léger par cœur, épinglé (`forkOn`), qui attend sa tâche dans une `MVar` ; `fetchAddIntArray#` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas de types valeur modifiables : une table ou une liste ne peut pas vivre en registres le temps d'une boucle
  comme la structure locale de la référence ; elle reste en mémoire, ses champs relus à chaque opération. Les
  compteurs d'une boucle passent en arguments d'une fonction récursive terminale.
* Les boucles d'expressions et la sélection ne sont pas vectorisées comme en C : T1 était à 1,8 fois le temps de C dans
  la campagne du 1er décembre ; elle est à 1,66 dans celle du 14, où LLVM vise le processeur de la machine.
* Pas de déroulage de boucle à la compilation hors Template Haskell : le texte des routines de décodage est
  engendré par un programme.
* Le ramasse-miettes n'a rien à parcourir, mais l'évaluation paresseuse peut ranger sur son tas ce qu'une boucle
  calcule (voir plus bas).

**Ce que le portage a appris.**

* Les statistiques de l'exécutif (`+RTS -s`) donnent les octets alloués par requête : c'est le moyen de voir ce
  qu'une boucle range sur le tas. L'agrégation de T1 y rangeait une adresse par ligne (16 octets, 60 millions de
  fois) : l'adresse d'un groupe servait à six cumuls. Écrite en « adresse de base et décalage », elle n'alloue plus
  rien : T1 passe de 2,14 à 1,63. Le hachage d'une chaîne, rendu comme valeur par sa boucle, était rangé de même :
  écrit dans le vecteur par la boucle elle-même, C16 passe de 1,41 à 1,28.
* Rendre toutes les liaisons strictes (extension `Strict`) améliore T1 mais dégrade T6 (de 0,95 à 1,34) ; forcer
  l'évaluation des adresses (`!`) augmente les allocations au lieu de les réduire. Ni l'un ni l'autre n'est gardé.
* Le fil principal d'un programme est lié à un fil du système, ce qui ralentit ses échanges avec les autres : le
  travail part d'un fil léger épinglé sur le premier cœur.
* Sans réglage de la langue du système, la sortie standard refuse les caractères accentués : le programme qui
  engendre les routines fixe son encodage.
* **GHC ne donne ses options de processeur qu'au générateur de code.** `ghc -v3` montre ce que reçoit LLVM : `opt`,
  où sont ses vectoriseurs, est lancé sans processeur ni jeu d'instructions et travaille pour un x86-64 de base ;
  `-mbmi2`, `-mavx2`, `-mavx512f` et `-mfma` ne règlent que ce que GHC émet lui-même et la ligne de `llc`. Jusqu'au
  5 décembre, ce portage était donc le seul, parmi les langages compilés d'avance, à ne pas viser le processeur de
  la machine, et croyait le faire. Pour que LLVM le vise, comme avec `-march=native` ailleurs :
  `-optlo=-mcpu=native`, et la liste de passes redonnée (`"-optlo=-passes=default<O2>"`), GHC retirant la sienne
  dès qu'une option `-optlo` est donnée ; `opt` inscrit alors le processeur sur chaque fonction, et `llc` suit.
  Il faut aussi `-fforce-recomp` : GHC ne recompile pas un module quand seules ces options changent. Le binaire
  portable passe de 28 à 610 instructions sur des registres de 256 ou 512 bits. Mesuré à part le 5 décembre
  (témoin `haskell_before`, quatre fils, [`results/witness2`](../../results/witness2)) : T1 de 106 à 91,6 ms
  (0,87) ; les onze autres requêtes de 0,98 à 1,04 fois leur temps d'avant ; 1,00 en moyenne géométrique des douze,
  aux deux niveaux. VK ne bouge pas (1,03 ; 0,97 au niveau spécialisé). La construction corrigée est gardée : elle
  donne à ce portage ce qu'ont les autres, et ne coûte rien ; sur la note, elle ne change rien de mesurable.

**Ce que le niveau spécialisé a appris** (30 novembre 2026, v7.2).

* GHC 9.14 a les vecteurs jusqu'à 512 bits. `GHC.Exts` en donne : lire, écrire, diffuser une valeur, bâtir et
  défaire un vecteur, ajouter, soustraire, multiplier, diviser, prendre le reste. `GHC.Prim` y ajoute le minimum, le
  maximum, la multiplication-addition fusionnée et la permutation de deux vecteurs à indices constants, que le
  portage n'a trouvés que le 2 décembre, par une relecture. Ni comparaison, ni masque, ni opération sur les bits, ni
  décalage, ni permutation par une variable, ni compression, ni réduction d'un vecteur à un entier ; pas d'écriture
  non temporelle. Quatre des six spécialisations de la référence ne sont pas écrites ; avec les permutations à
  indices constants, le quotient et le reste par des puissances de deux, le décodage s'écrirait peut-être : non
  essayé.
* *Rétracté le 5 décembre.* Cette liste disait ici que le niveau portable « construit pour le jeu d'instructions
  de la machine » (témoin `haskell_native`, 2 décembre) ne gagnait rien. Ce témoin passait `-mavx512f -mfma`, qui
  n'atteignent pas `opt` : il n'essayait rien, et sa conclusion ne valait pas ([`docs/V7.md`](../../docs/V7.md),
  33 et 34).
* **Une comparaison s'obtient par un quotient.** `x = c` si et seulement si `(255 - (x - c)) quot 255` vaut 1 : écrit
  ainsi sur 64 octets, LLVM en fait une comparaison vectorielle (`vpcmpeqb` vers un masque), et le produit de deux
  résultats un « et ». C'est ce qui permet la recherche de sous-chaîne à 64 positions par pas ; les candidates
  passent par un tampon de 64 octets, relu en huit mots, faute de réduction. Cela ne vaut qu'avec le backend LLVM.
* Le saut des positions sans candidate rend la main à la boucle par mots de 8 octets, la même aux deux niveaux.
  C20 gagne 14 à 17 % et pas plus : le reste de la requête est le décodage des longueurs, resté scalaire.
* Le préchargement (`prefetchAddr3#`) gagne 4 à 10 % sur les agrégations par partition (C12, C16, C33).
* `-mavx512f` ne suffit pas aux vecteurs d'octets de 512 bits : GHC ne connaît pas l'option qui les ouvre, et il
  faut la passer à LLVM (`-optlc`).
* Mesuré hors campagne, moyenne géométrique des onze requêtes : ce niveau va 1,04 fois plus vite que le niveau
  portable ; il est à 1,47 fois le temps du niveau spécialisé de C à un fil, 1,44 à quatre.
