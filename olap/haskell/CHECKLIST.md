# Haskell : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : GHC 9.14.1, backend LLVM (`-fllvm`, LLVM 18), `-O2 -mbmi2 -threaded` ; au niveau spécialisé, en
  plus : `-mavx512f -mfma -optlc=-mattr=+avx512bw,+avx512dq,+avx512vl`.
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
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit accumulateurs stricts ; LLVM ne les assemble que deux par deux (quatre registres de deux composantes), sans fusion : son vectoriseur part de la dernière addition de la réduction, comme pour D, Odin, Swift et Chapel avant leur écriture en deux temps (VK portable à 3,7 × C). Essayé après la campagne du 1er décembre, sans gain, C pour témoin : construire pour AVX2 ou AVX-512 avec FMA au lieu de `-mbmi2` seul (0,66 et 0,67 s à quatre fils, contre 0,67) ; l'écriture en deux temps, à huit ou seize voies, fusionnée ou non (de 2,6 à 4,6 s à un fil, contre 2,2 : le code produit est alors scalaire ; GHC donne à LLVM des adresses sous forme d'entiers, sans qu'il soit établi que ce soit la cause) ; seize accumulateurs (3,2 s) ; la multiplication-addition fusionnée, `fmaddFloat#` avec `-mfma` (3,3 s à huit voies, 4,1 à seize). Au niveau spécialisé, `FloatX16#` : un produit et sept multiplications-additions fusionnées (`fmaddFloatX16#`), puis la réduction par moitiés dans le registre, par quatre permutations à indices constants (`shuffleFloatX16#`). Jusqu'au 2 décembre le portage ignorait ces deux primitives, que `GHC.Prim` exporte et que `GHC.Exts` ne reprend pas : huit produits, sept sommes, seize voies sorties une à une (VK à 1,60 × C à quatre fils ; 1,10 depuis, mesuré à part). Essai, à un fil : fusion seule, 0,81 s contre 0,80 ; réduction dans le registre seule, 0,70 ; les deux, 0,55 (C : 0,50) |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | le langage n'a pas de quoi dire que deux adresses ne se recouvrent pas. Essayé au niveau spécialisé : la requête chargée une fois par tranche dans huit registres, par une lecture ordonnée ; aucun gain (0,80 s contre 0,79), le temps étant ailleurs (multiplication et addition séparées, seize voies sorties du registre une à une). Non retenu ; l'essai date d'avant la correction du produit lui-même (ligne précédente) et n'a pas été refait. Au niveau portable, LLVM n'assemble que des registres de deux composantes : pas de registres où garder 128 composantes |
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
* Les boucles d'expressions et la sélection ne sont pas vectorisées : T1 est à 1,6 fois le temps de C.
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

**Ce que le niveau spécialisé a appris** (30 novembre 2026, v7.2).

* GHC 9.14 a les vecteurs jusqu'à 512 bits. `GHC.Exts` en donne : lire, écrire, diffuser une valeur, bâtir et
  défaire un vecteur, ajouter, soustraire, multiplier, diviser, prendre le reste. `GHC.Prim` y ajoute le minimum, le
  maximum, la multiplication-addition fusionnée et la permutation de deux vecteurs à indices constants, que le
  portage n'a trouvés que le 2 décembre, par une relecture. Ni comparaison, ni masque, ni opération sur les bits, ni
  décalage, ni permutation par une variable, ni compression, ni réduction d'un vecteur à un entier ; pas d'écriture
  non temporelle. Quatre des six spécialisations de la référence ne sont pas écrites ; avec les permutations à
  indices constants, le quotient et le reste par des puissances de deux, le décodage s'écrirait peut-être : non
  essayé.
* Le niveau portable construit pour le jeu d'instructions de la machine (témoin `haskell_native`, mesuré à part le
  2 décembre) ne gagne rien : 1,03 fois le temps du portage en moyenne géométrique des douze requêtes, de 0,94
  (T6) à 1,16 (T1). Le build garde `-mbmi2` seul.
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
