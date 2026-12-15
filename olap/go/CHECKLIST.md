# Go : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : go 1.27.3, `GOAMD64=v4`. Niveau spécialisé : `GOEXPERIMENT=simd` (paquet `simd/archsimd`,
  expérimental). Ce paquet a aussi des types de 128 bits pour arm64 et pour wasm ; le portage emploie ceux de 256
  et de 512 bits, qu'il n'a que pour amd64. Un paquet `simd` portable, à largeur de vecteur indifférente, existe à
  côté, expérimental lui aussi : non essayé. Depuis le 6 décembre, `-buildvcs=false` : le binaire n'embarque plus
  l'identifiant du commit, et son empreinte ne dépend que de ses sources ; le code machine est le même
  ([`docs/V7.md`](../../docs/V7.md), 38).
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable et spécialisé, ce dernier incomplet (voir les manques).
* **Échappatoires** : `unsafe` (pointeurs et tranches sur la mémoire hors tas des colonnes, des arènes, des tables et
  des tampons ; depuis le 7 décembre, les vecteurs lus par adresse dans la boucle d'agrégation de T1 ; depuis le 14, le
  vecteur de sortie du décodage vu comme des mots de 64 bits aux largeurs 1, 2, 4 et 32) ; mémoire hors tas par
  `syscall.Mmap` et `syscall.Madvise`. Partout ailleurs, les vérifications de bornes restent là où le code passe par des
  tranches : le compilateur en garde 322 dans les trois fichiers du niveau portable (259 dans `olap.go`, 31 dans
  `portable.go`, 32 dans `unpack_gen.go` ; 51 de plus dans le tri de la bibliothèque), comptées par
  `-gcflags=-d=ssa/check_bce/debug=1`. Une option les retire toutes (`-gcflags=all=-B` : 0). Mesurée à part deux fois
  (témoin `go_nobounds`), elle ne rend rien : 0,99 fois le temps le 2 décembre, 1,00 le 5 sur le portage récrit, en
  moyenne géométrique des douze requêtes. Elle est écartée, et le portage garde ses vérifications
  ([`docs/V7.md`](../../docs/V7.md), 32 et 34).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines engendrées par un programme (`gen_unpack.go` écrit `unpack_gen.go`) : le langage n'a pas de généricité sur les constantes ; chaque routine est la suite des 64 affectations d'un groupe, à positions constantes ; depuis le 14 décembre, les largeurs 1, 2 et 4 lisent dans une table les 8, 4 ou 2 valeurs d'un octet, et la largeur 32 reprend le mot tel quel : retirées le 7 décembre faute de gain établi, ces tables sont remesurées ([`docs/V7.md`](../../docs/V7.md), 43 et 46) |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, somme préfixe par `archsimd` (`ConcatPermute`) |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | le compilateur ne vectorise pas. Il fusionne la multiplication et l'addition en simple précision, mais entre registres seulement : sa règle vient après celle qui fond une lecture dans la multiplication (cette liste disait à tort qu'il ne les fusionne pas). Du 14 au 15 décembre, les produits d'une tranche étaient menés trois par trois, deux voies par vecteur : chaque composante de la requête, lue une fois, servait trois produits, et la fusion se faisait (à part, 26,2 ns par produit au lieu de 33,2 ; hors campagne, VK à 0,78 fois son temps). Depuis le 15 décembre 2026, les produits de VK passent par la tranche transposée (ligne suivante), et ce produit ne sert plus qu'aux normes : huit accumulateurs (`dot`). Au niveau spécialisé, `archsimd`, seize voies dans un registre : la réduction reste dans les registres, le code scalaire du compilateur (SSE) ne devant pas s'exécuter tant que les moitiés hautes des registres sont en usage |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | au niveau portable, le compilateur ne vectorise pas la rangée : écrite comme dans la référence, un accumulateur en mémoire par vecteur, la tranche transposée prenait 1,5 fois le temps d'avant. Elle est parcourue quatre vecteurs à la fois, voisins dans chaque rangée, deux requêtes de front (`vkMany`) : huit accumulateurs dans des registres, chaque case, lue une fois, servant les deux requêtes, et la multiplication et l'addition se fusionnent (quatorze des quinze registres) ; les candidates sont présentées aux dix meilleurs directement, dans l'ordre. Au niveau spécialisé (`archsimd`) : transposition dans les registres, par `ConcatPermute` sur une table d'indices (`vkWeave`) ; deux requêtes de front et non quatre, le compilateur ne gardant que quinze registres vectoriels d'un tour à l'autre (112 ms à quatre requêtes, des accumulateurs passant par la pile ; 92 à trois, 92 à deux) ; masque de la comparaison. Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,75 fois son temps au niveau portable (865 → 663 ms ; 8,64 × C) et à 0,66 au niveau spécialisé (150 → 100 ms ; 1,73 × C). Gardée aux deux niveaux |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente). Au niveau portable, chaque composante de la requête, lue une fois, sert quatre vecteurs voisins, et les huit accumulateurs sont des variables locales, dans des registres ; au niveau spécialisé, chaque composante de la requête est diffusée dans un registre une fois par ligne |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; le compilateur ne vectorise pas : ces boucles restent scalaires au niveau portable ; depuis le 7 décembre, les trois expressions de T1 sont calculées en une seule boucle |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence (tranches sur la mémoire chargée) |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence : `mmap` anonyme aligné sur 2 Mio, puis `madvise` ; rien de tout cela n'est dans le tas du ramasse-miettes |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence ; les produits d'une tranche sont calculés d'abord, puis comparés : une primitive par tranche |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence ; depuis le 7 décembre, au niveau portable, la boucle lit ses vecteurs par adresse (`unsafe`) : le rang d'une ligne vient du vecteur de sélection, et par tranches il restait deux vérifications de bornes par ligne (30 instructions par ligne, 19 par adresse) |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; tuples typés par généricité (`take[T]`, `tuples[T]`) ; l'écriture d'un tuple et l'insertion dans une table sont en deux temps au site d'appel (voir les manques) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | tri écrit pour le type du tuple (`tsSort`) : une comparaison passée à une fonction générique ne serait pas intégrée en ligne ; il passe par une tranche, bornes vérifiées (par pointeurs `unsafe`, le gain n'est pas mesurable) |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | goroutines persistantes, bloquées sur un canal entre deux phases ; `sync.WaitGroup` ; `atomic.Uint64` ; `GOMAXPROCS` vaut le nombre de fils |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas de vectorisation automatique : au niveau portable, décodage, expressions et hachages par vecteur sont
  scalaires.
* Niveau spécialisé : `simd/archsimd` donne le décodage, la sélection, l'agrégation de T1, la recherche de
  sous-chaîne, et les expressions et hachages par vecteur, écrits ici à la main ; il n'a ni écriture non temporelle ni
  préchargement : la répartition et les sondes restent celles du niveau portable.
* Le code scalaire que le compilateur écrit en SSE (mises à zéro, copies) est lent tant que les registres AVX sont
  en usage : chaque primitive vectorielle finit par `ClearAVXUpperBits`, et réduit ses accumulateurs sans passer par
  la mémoire (mesuré : T1 spécialisé de 556 à 354 ms à un fil).
* Pas de directive d'intégration en ligne. Le compilateur n'intègre une fonction que sous un coût de 80, et un
  appel qu'il n'intègre pas en vaut 57 (`-gcflags=-m=2`) : aucune fonction ne peut porter à la fois un chemin court
  et l'appel de son cas rare. Jusqu'au 5 décembre, l'insertion dans une table (`upsertFresh`, coût 141 ;
  `(*SMap).add`, 173) et l'écriture d'un tuple dans une partition (`push[T]`, 94) restaient des appels, une fois
  par ligne, dans huit requêtes sur douze, là où la référence les intègre (`static inline`) ; cette liste donnait
  le manque comme sans remède hors profil. Elles sont maintenant écrites en deux temps aux sites d'appel : `slot`,
  intégrée, rend la case de la clé ou la case vide où elle irait, puis `claim`, hors ligne, prend la case ; `full`
  et `take`, intégrées, puis `chunk`, hors ligne. Mesuré à part le 5 décembre (témoin `go_before`, quatre fils,
  [`results/witness2`](../../results/witness2)) : 0,93 fois le temps d'avant en moyenne géométrique des douze
  requêtes, aux deux niveaux. Niveau portable : T18 de 395 à 319 ms (0,83), C4 de 79,7 à 62,2 ms (0,78), C16 de
  237 à 205 ms (0,87), C12 de 76,9 à 71,1 ms, C33 de 531 à 484 ms et TS de 287 à 266 ms (0,92 à 0,93) ; T1, T6,
  T9, C20, C36 et VK de 0,98 à 1,03. La campagne du 1er décembre mesurait le portage d'avant.
* Avec un profil des douze requêtes (`-pgo`, témoin `go_pgo`) : 0,94 fois le temps du portage d'avant, le
  2 décembre (C4 0,86, T1 0,87, T6 et T18 0,89) ; 1,01 le 5 décembre sur le portage récrit. Ce que le profil
  rendait sur C4 et T18, le portage l'a maintenant sans lui, et davantage. Ce qu'il rendait sur T1 et T6 ne se
  retrouve pas dans la seconde mesure (1,00 et 1,05 ; autre machine, autre profil) : la cause n'est pas cherchée.
  Le banc n'emploie de profil pour aucun portage : la mesure reste à côté.

**Le décodage de Java et de C#, essayé et retiré** (7 décembre 2026, v7.10 ;
[`results/witness7`](../../results/witness7), [`docs/V7.md`](../../docs/V7.md), 42 et 43). À la demande de l'auteur, le
décodage que Java et C# avaient reçu le matin a été porté ici.

* **Mesuré à part**, à un fil. Écrire deux valeurs par mot de 64 bits ne gagne rien (0,99 fois le temps) : le
  compilateur fait déjà cinq instructions par valeur, il en fait neuf pour deux. Les largeurs 1, 2 et 4 lues dans une
  table et la largeur 32 reprise mot à mot : 0,12 ns par valeur au lieu de 0,23 à 0,27. Le décodage aux positions
  retenues en une lecture de huit octets : 0,90 ns par position au lieu de 1,25.
* **Mesuré en campagne**, contre le portage du 6 décembre (témoin `go_v78` ; la ligne « Go » de cette campagne est le
  portage avec ses tables, au commit `882bd0b`) : T1 à 0,92 (0,92, 0,97 et 0,86 selon la passe), T6 à 1,04, 0,99 sur les
  douze requêtes ; au niveau spécialisé, où seule la lecture unique changeait, 0,99, T6 à 0,95.
* **Retiré.** La règle fixée avant la mesure voulait, sur T1 et T6 ensemble, un gain plus grand que l'écart des deux
  copies de C sur la même moyenne : 2,5 % pour 3,0 %. Le portage est revenu à son code du 6 décembre. Hors campagne, T1
  gagne de 7 à 9 % dans trois essais ; T6 n'y gagne pas, la moitié des relevés de sa boucle des positions retenues étant
  sur la lecture du mot, qu'elle attend. Trois passes ne départagent pas un gain de cette taille : c'est à l'auteur de
  dire s'il faut le remesurer.

**Le profil entier** (7 décembre 2026, v7.11 ; [`results/witness8`](../../results/witness8),
[`docs/V7.md`](../../docs/V7.md), 44 et 45). À la demande de l'auteur, les douze requêtes ont été profilées, à côté de
C.

* **Trouvé et repris : l'agrégation de T1.** Le rang d'une ligne y vient du vecteur de sélection ; par tranches, la
  boucle gardait deux vérifications de bornes, un test de pointeur, une adresse relue de la pile et deux instructions
  par lecture : 30 instructions par ligne, 19 par adresse (`unsafe`) ; à part, de 2,57 à 2,02 ns par ligne. Les trois
  expressions de T1, en une seule boucle : de 1,06 à 1,00 ns.
* **Mesuré à part**, en cinq passes, contre le portage du 6 décembre (témoin `go_v78`) : T1 à 0,87 (0,83, 0,91, 0,80,
  0,88 et 0,87 selon la passe), pour un seuil de 4,6 % donné par deux copies de C ; 1,00 sur les douze requêtes, et
  1,39 fois le temps de C après comme avant. Repris après la campagne, dix processus de chaque : 0,89. Le réglage reste.
* **Le placement du code compte autant.** L'option qui retire toutes les vérifications (`-B`), remise dans un essai de
  T1 : 1,05 fois le temps sur le portage d'avant, 0,96 sur celui-ci, dont la boucle n'avait plus de vérification à
  perdre. Elle déplace tout le code, et le compilateur n'aligne pas les boucles : sur T1, 4 à 5 % dans un sens ou dans
  l'autre. Sans vérifications des deux côtés, l'agrégation par adresse reste à 0,87 de l'autre.
* **Essayé, sans gain, et non gardé.** La sélection écrite par adresse, sans la vérification qui lui reste à chaque
  ligne : T6 à 0,97, quand le même binaire lancé deux fois est à 0,99.
* **Rien d'autre de propre au portage.** Le décodage aux positions retenues de T6 et la sonde de T9 attendent la
  mémoire ; les requêtes de chaînes passent leur temps dans la comparaison d'octets de la bibliothèque et dans le
  hachage, comme C ; le tri fait les trois quarts de TS, la recherche presque tout C20. Le reste de l'écart est du code
  scalaire : le décodage, les expressions, et le produit scalaire de VK (8,2 fois le temps de C).
* **Le niveau spécialisé n'a pas changé** : son binaire est le même, à l'octet près. Dans la campagne, lui et son
  témoin, deux constructions de la même source, s'écartent pourtant de 17 % sur T18, à chacune des cinq passes ; l'écart
  ne se retrouve pas ensuite, et sa cause n'est pas trouvée.

**VK sans vectoriseur, et les tables remesurées** (14 décembre 2026, v7.12 ;
[`results/witness9`](../../results/witness9), [`docs/V7.md`](../../docs/V7.md), 46 et 47). À la demande de l'auteur.

* **Une affirmation fausse, corrigée.** Cette liste disait que le compilateur ne fusionne pas la multiplication et
  l'addition en simple précision. Il les fusionne (`VFMADD231SS`), mais entre registres seulement : sa règle vient après
  celle qui fond une lecture dans la multiplication, et dans un produit scalaire les deux facteurs sont lus en mémoire.
* **Trois vecteurs à la fois.** Chaque composante de la requête, lue une fois, sert trois produits : sa lecture ne peut
  plus se fondre dans une multiplication, et la fusion se fait. Deux voies par vecteur : quatorze des quinze registres.
  À part, un fil : 26,2 ns par produit au lieu de 33,2. Deux vecteurs à quatre voies : le compilateur remonte les douze
  lectures, trois accumulateurs vont en pile, et c'est plus lent qu'avant (39,4 ns).
* **Mesuré à part**, cinq passes, contre le portage du 7 décembre (témoin `go_v711`) : VK à 0,79 fois son temps, avec un
  gain à chaque passe, pour un seuil de 1,6 % donné par deux copies de C ; rapporté à C, de 8,0 à 6,3.
* **Les tables reviennent.** Retirées le 7 décembre faute de gain établi en trois passes, elles sont remesurées en
  cinq : T1 à 0,94 (0,91, 0,94, 1,06, 0,96 et 0,75 selon la passe), pour un seuil de 3,3 %. La marge est mince, et le
  placement du code y a sa part ; hors campagne, quinze tours, T1 était à 0,93. La lecture unique aux positions
  retenues, retirée avec elles, n'est pas reprise.
* **Ailleurs** : 1,005 sur les dix autres requêtes ; reprises hors campagne, les quatre plus en retrait sont au temps du
  témoin (C12 85 ms pour 84, C16 231 pour 237, TS 282 pour 284, C20 178 pour 181).
