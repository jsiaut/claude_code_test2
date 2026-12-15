# Banc OLAP (v7) : spécification commune

*Ce document dit ce que chaque implémentation doit faire, au même degré de détail pour tous les langages : format des
données, paramètres, primitives, table de hachage, plan physique de chaque requête, forme des résultats. Le plan daté
est [`docs/V7.md`](../docs/V7.md). L'implémentation de référence est [`c/olap.c`](c/olap.c) : en cas de doute, elle
fait foi. État : gelé le 28 novembre 2026, après la validation de la référence C contre DuckDB et ClickHouse ;
précisé le même jour par les six premiers portages (réglages libres, compilateur, marges), sans changement de plan ;
étendu le 29 novembre par une onzième requête, TS, un tri ([`docs/V7.md`](../docs/V7.md), 23) ; étendu le 30
novembre par une douzième, VK, les dix plus proches voisins, et par le format MSC2, à quatre encodages
([`docs/V7.md`](../docs/V7.md), 29) ; révisé le 15 décembre pour VK, dont les produits d'une tranche peuvent se faire
tous ensemble ([`docs/V7.md`](../docs/V7.md), 49 à 51).*

## 1. Contrat d'une implémentation

```
olap <requête> <fils> <répétitions> <répertoire des données> [--print]
```

* `requête` : `t1`, `t6`, `t9`, `t18`, `ts` (TPC-H ; le répertoire contient `lineitem/`, `orders/`, …), `c4`, `c12`,
  `c16`, `c20`, `c33`, `c36` (ClickBench ; le répertoire contient `hits/`) ou `vk` (SIFT1M ; le répertoire contient
  `base/` et `query/`).
* Le processus charge en mémoire les colonnes que lit la requête (4.6), crée ses fils, puis exécute la requête
  `répétitions` fois. Chaque exécution part des octets du format et fabrique toutes ses structures ; la mémoire des
  arènes peut être gardée d'une exécution à l'autre. La mesure écarte les premières exécutions (échauffement).
* Pour chaque exécution, une ligne : `RESULT;<requête>;<niveau>;<fils>;<rang>;<secondes>;<empreinte>`. Le niveau est
  `p` (portable) ou `s` (spécialisé) ; l'empreinte est le FNV-1a 64 bits, en 16 chiffres hexadécimaux, du résultat
  canonique (section 6). Avec `--print`, le résultat canonique de la dernière exécution suit.
* Le temps mesuré couvre la requête entière, de la première ligne décodée au résultat formaté. Il ne couvre ni le
  chargement des fichiers ni la création des fils.

## 2. Format des colonnes

MSC2. Un fichier par colonne (`<table>/<colonne>.msc`), petit-boutiste, en blocs de 65 536 lignes décodables séparément.

| Position | Type | Contenu |
|---|---|---|
| 0 | 4 octets | `MSC2` |
| 4 | u32 | genre : 0 entiers, 1 chaînes en dictionnaire, 2 chaînes en clair, 3 vecteurs de flottants |
| 8 | u32 | type décodé : 0 si toutes les valeurs tiennent sur 32 bits signés, 1 sinon, 2 flottants de 32 bits |
| 12 | u32 | lignes par bloc : 65 536 |
| 16 | u64 | nombre de lignes |
| 24 | u64 | nombre de blocs |
| 32 | u64 | position du répertoire des blocs |
| 40 | u64 | position de la zone des valeurs |
| 48 | u64 | position de la zone annexe |
| 56 | u64 | genre 1 : entrées du dictionnaire ; genre 2 : octets des chaînes ; genre 3 : dimension des vecteurs |

* **Répertoire** : 48 octets par bloc : `i64` minimum, `i64` maximum, `u64` position des données du bloc dans la zone
  des valeurs, `u64` position des octets du bloc dans la zone annexe (genre 2), `u32` largeur en bits, `u32` lignes du
  bloc, `u32` encodage, `u32` paramètre de l'encodage.
* **Zone des valeurs** : les données de chaque bloc, à la suite, par mots de 64 bits. Elle est suivie de 8 octets nuls.
* **Encodages.** Chaque bloc d'entiers, de codes ou de longueurs prend le plus petit des quatre ; à égalité, le premier
  de la liste.
  * **0, autour du minimum** : les valeurs moins le minimum du bloc, sur `largeur` bits chacune (0 à 32), mises bout à
    bout, bit de poids faible d'abord. Un groupe de 64 valeurs occupe donc `largeur` mots ; le dernier groupe d'un bloc
    est complété par des zéros. Largeur 0 : toutes les valeurs valent le minimum. Largeur 64 (type 1) : les valeurs
    telles quelles, une par mot ; ces blocs n'ont que cet encodage.
  * **1, dictionnaire** : `i32 valeurs[paramètre]`, les valeurs distinctes du bloc, triées, complétées à un mot ; puis
    le rang de chaque valeur dans ce dictionnaire, compacté comme en 0 sur `largeur` bits, sans minimum.
  * **2, plages** : `u32 jalons[32]`, `i32 valeur[paramètre]`, `u32 fin[paramètre]`, complétés à un mot. La plage `r`
    couvre les lignes de `fin[r − 1]` (0 pour la première) à `fin[r]` exclue ; `jalons[j]` est la plage de la ligne
    `2048 j`.
  * **3, deltas** : `i32 premiers[32]`, `i32` plus petit écart, 4 octets nuls ; puis, compacté comme en 0 sur `largeur`
    bits, l'écart de chaque ligne à la précédente moins le plus petit écart. `premiers[j]` est la valeur de la ligne
    `2048 j`, dont l'écart n'est pas lu (il est écrit nul).
* **Genre 1** : les valeurs sont des codes ; la zone annexe porte `u32 positions[entrées + 1]`, puis les octets des
  entrées, triées.
* **Genre 2** : les valeurs sont les longueurs ; la zone annexe porte les octets des chaînes dans l'ordre des lignes,
  suivis de 8 octets nuls. La position d'une chaîne est la position des octets de son bloc plus la somme des longueurs
  qui la précèdent dans le bloc.
* **Genre 3** : la zone des valeurs commence à un multiple de 64 octets et porte les vecteurs, à la suite, en clair :
  `dimension` flottants de 32 bits par ligne.
* **Cartes de zones** : le minimum et le maximum d'un bloc (valeurs, codes ou longueurs), quel que soit son encodage.
* **Unités** : clés et compteurs tels quels ; montants de TPC-H en centièmes (`l_quantity` compris : 1700 pour 17) ;
  `l_discount` et `l_tax` en centièmes (0 à 10) ; dates en jours depuis le 1er janvier 1970.

Colonnes : `lineitem` (`l_orderkey`, `l_partkey`, `l_suppkey`, `l_quantity`, `l_extendedprice`, `l_discount`, `l_tax`,
`l_returnflag` et `l_linestatus` en dictionnaire, `l_shipdate`), `orders` (`o_orderkey`, `o_custkey`, `o_orderdate`,
`o_totalprice`), `part` (`p_partkey`, `p_name` en clair), `partsupp` (`ps_partkey`, `ps_suppkey`, `ps_supplycost`),
`supplier` (`s_suppkey`, `s_nationkey`), `nation` (`n_nationkey`, `n_name` en dictionnaire), `customer` (`c_custkey`,
`c_name` en clair), `hits` (`UserID` sur 64 bits, `SearchPhrase` et `URL` en clair, `CounterID`, `EventDate`,
`DontCountHits`, `IsRefresh`), `base` et `query` (`vec` : les vecteurs de SIFT1M, 128 composantes).

Sur les données du banc, le choix par taille retient les deltas pour les clés triées (`l_orderkey`, `o_orderkey`,
`ps_partkey`, `p_partkey`, `c_custkey`, `s_suppkey`), le dictionnaire pour `l_quantity` et pour la plupart des blocs de
longueurs de `URL` et de `SearchPhrase`, les plages pour une part des blocs de `CounterID`, d'`EventDate`, de
`DontCountHits`, d'`IsRefresh` et des longueurs de `SearchPhrase`.

## 3. Paramètres

| Paramètre | Valeur |
|---|---|
| Lignes d'un bloc, qui est aussi un morceau | 65 536 |
| Lignes d'un vecteur | 2 048 |
| Partitions des grandes tables | 1 024 : les 10 bits de poids fort du hachage |
| Morceau d'un tampon de partition | 16 384 octets utiles |
| Table de hachage : remplissage au plus | la moitié |
| Filtre de Bloom | 16 bits par clé au moins, deux bits par clé dans un même mot de 64 bits |
| Bloc d'arène | 32 Mio |
| Mémoire | zones alignées sur 2 Mio, en pages larges |
| Lignes entre deux jalons d'un bloc en plages ou en deltas | 2 048 : le vecteur |
| VK : voisins gardés par requête | 10 |
| VK : vecteurs de base d'une tranche | 64 (32 Kio) |
| VK : voies du produit scalaire | 16 |
| VK : requêtes menées de front devant une tranche transposée | 2 au niveau portable, 4 au niveau spécialisé, dans la référence ; un portage règle ce nombre (4.9) |

Mesurés sur la référence C avant le gel : 256 à 4 096 partitions (T18 gagne 12 % de 256 à 1 024, le reste ne bouge
pas) ; vecteurs de 1 024 à 4 096 lignes (aucun effet mesurable) ; pages larges (4.6). Pour VK, le 30 novembre :
tranches de 16, 32 ou 64 vecteurs de base, même temps ; de 128 ou sans tranche, 25 % de plus. Devant une tranche
transposée, le 15 décembre, au niveau portable : une requête à la fois, 0,87 fois le temps d'avant par clang et 1,04
par gcc ; deux de front, de 0,75 à 0,80 et de 0,70 à 0,82 ; quatre, 0,85 et 0,75. Au niveau spécialisé : deux de
front, 0,59 ; quatre, de 0,51 à 0,53.

## 4. Primitives

### 4.1 Décodage

* `unpack_bits(mots, largeur, n, base)` : n valeurs de `largeur` bits compactées à partir d'un mot, chacune augmentée de
  `base`. Le décodage travaille par groupes de 64 valeurs, dont les positions dans leurs `largeur` mots sont des
  constantes. Une routine par largeur, engendrée par le mécanisme du langage (macro, générique, calcul à la
  compilation). Un langage sans tel mécanisme écrit la boucle générale : c'est un manque.
* L'écriture du corps de ces routines est libre : c'est du réglage. La référence lit un mot par valeur quand la largeur
  divise 64 et, sinon, combine toujours deux mots, le groupe étant déroulé en entier : son compilateur vectorise ces
  deux formes (de 0,1 à 0,8 ns par valeur), pas celle qui teste si la valeur chevauche deux mots (jusqu'à 1,6 ns). Un
  langage dont le compilateur ne vectorise ni ne déroule ces boucles (Go, Java, C#) engendre le texte des routines par
  un programme, livré avec son produit : les 64 affectations d'un groupe, à positions constantes. Là où le code reste
  scalaire, une routine peut sortir deux valeurs par écriture de 64 bits (la paire est prise d'un seul décalage, ses
  deux valeurs écartées à 32 bits l'une de l'autre) et lire dans une table les valeurs des largeurs 1, 2 et 4, un octet
  d'entrée à la fois. Depuis le 7 décembre 2026 : Java et C#, de 0,15 à 0,45 ns par valeur au lieu de 0,45 à 0,7 ;
  OxCaml, 0,30 ns en moyenne au lieu de 0,45. En Go, dont le code scalaire est déjà court, les paires ne gagnent rien ;
  les tables des largeurs 1, 2 et 4, retirées le 7 décembre faute de gain établi en trois passes, sont revenues le 14,
  remesurées en cinq : 0,94 fois le temps sur T1 ([`docs/V7.md`](../docs/V7.md), 43, 46 et 47).
* `unpack(colonne, bloc, début, n)` : n valeurs de 32 bits à partir de la ligne `début` du bloc, multiple de 64, et de
  2 048 si le bloc est en plages ou en deltas. Selon l'encodage du bloc :
  * autour du minimum : `unpack_bits`, la base étant le minimum ;
  * dictionnaire : `unpack_bits` des rangs, sans base, puis chaque rang est remplacé par sa valeur ;
  * plages : à partir de la plage que donne le jalon de `début`, chaque plage remplit ses lignes ;
  * deltas : par vecteur de 2 048 lignes, `unpack_bits` des écarts, la base étant le plus petit écart, puis somme
    préfixe à partir de la valeur du jalon.
* `unpack_sel(colonne, bloc, positions, n)` : les valeurs aux positions données (lignes dans le bloc), dans l'ordre.
  Autour du minimum, boucle générale : la valeur de la ligne p occupe les bits `p × largeur` et suivants. Elle se lit
  dans les deux mots qui la portent, comme le fait la référence, ou d'une seule lecture de huit octets à l'octet où elle
  commence : elle y tient, 32 bits au plus après un décalage de 7 bits au plus. Dictionnaire : les rangs par la même
  boucle, puis leurs valeurs. Plages et deltas : le vecteur de 2 048 lignes qui porte la position est décodé en entier
  dans un vecteur de travail du fil, et la valeur y est prise ; il n'est redécodé que quand la position change de
  vecteur.
* Colonnes sur 64 bits et vecteurs de flottants : aucune copie, la requête lit la zone des valeurs.

### 4.2 Hachage

Multiplications et décalages sur 64 bits non signés ; `rotl` est une rotation à gauche.

```
K1 = 0x9E3779B97F4A7C15    K2 = 0xC2B2AE3D27D4EB4F

hash64(k):            k = k * K1 ; rend k xor (k >> 32)

hash_bytes(p, n):     h1 = K1 xor n ; h2 = K2
                      tant que n >= 16 : h1 = (rotl(h1, 5) xor mot(p)) * K1
                                         h2 = (rotl(h2, 5) xor mot(p + 8)) * K2 ; p += 16 ; n -= 16
                      si n >= 8 :        h1 = (rotl(h1, 5) xor mot(p)) * K1 ; p += 8 ; n -= 8
                      si n > 0 :         h2 = (rotl(h2, 5) xor (mot(p) limité à ses n premiers octets)) * K2
                      h = (h1 xor rotl(h2, 32)) * K1 ; h = h xor (h >> 32) ; rend h, ou 1 si h vaut 0

clé (entier u, chaîne s) :  h = hash64(hash_bytes(s) xor (u * K2)) ; rend h, ou 1 si h vaut 0
```

`mot(p)` lit 8 octets petit-boutistes à partir de p, sans alignement ; le format garantit 8 octets lisibles après la
fin des chaînes. Une clé va dans la partition `h >> 54` et, dans une table de capacité c, à la case `h mod c`.

### 4.3 Table de hachage

Adressage ouvert, sondage linéaire (case suivante, modulo la capacité), capacité en puissance de deux, clé et valeur
dans la même case.

* **Clés entières** : cases de 16 octets (`i64` clé, `i64` valeur). Une case vide a la clé −1 ; les clés sont
  positives ou nulles, sauf dans C4, qui compte −1 à part.
* **Clés faites d'un entier et d'une chaîne** : cases de 32 octets (`u64` hachage, `i64` entier, `u64` position de la
  chaîne, `u32` longueur, `u32` compte). Une case vide a le hachage 0. Deux clés sont égales si le hachage, l'entier,
  la longueur et les octets le sont.
* **Capacité** : `cap(n)` est la plus petite puissance de deux qui vaut au moins 2n, et au moins 16. Une table bâtie
  d'un coup sur n clés a la capacité `cap(n)`. Une table d'agrégation qui recevra n tuples part de `cap(n / 8)`
  (division entière) et double avant l'insertion qui la remplirait à plus de la moitié ; ses cases sont alors
  replacées dans l'ordre des cases de l'ancienne table.
* **Jointure à clés répétées** : la table donne, pour une clé, le rang de son dernier tuple ; un tableau `suivant`
  chaîne les tuples de même clé.

### 4.4 Filtre de Bloom

Devant toute sonde de semi-jointure. Pour n clés : la plus petite puissance de deux de mots de 64 bits qui en donne
au moins n / 4, et au moins 64. Une clé de hachage h pose les bits `h mod 64` et `(h >> 6) mod 64` du mot
`(h >> 12) mod mots`. Un refus est sûr ; une acceptation se confirme dans la table.

### 4.5 Partitions

Chaque fil a, pour chaque partition, une liste de morceaux de 16 384 octets pris dans son arène ; un tuple va à la
suite du dernier morceau de sa partition. Quand toute la table est répartie, chaque partition est traitée par un seul
fil, qui lit ses tuples fil après fil, dans l'ordre de leurs morceaux.

### 4.6 Fils, morceaux, arènes

* Les fils sont créés une fois par processus et attendent, bloqués, entre deux phases. Le fil principal travaille
  aussi : avec un fil, tout s'exécute dans le fil principal.
* Une phase parallèle distribue des morceaux (les blocs d'une colonne, ou les partitions) par un compteur partagé :
  chaque fil prend le suivant tant qu'il en reste. C'est la seule opération atomique.
* Chaque fil garde son état (agrégats, listes, tampons de partition) ; le fil principal fusionne à la fin de la phase.
* Chaque fil a une arène : allocation par déplacement d'un pointeur dans des blocs de 32 Mio, remise à zéro au début
  de chaque exécution.
* **Pages larges.** Les colonnes sont lues en entier dans la mémoire du processus ; cette mémoire, les blocs des
  arènes et les vecteurs de travail viennent du système par zones alignées sur 2 Mio, signalées comme pages larges
  (`madvise(MADV_HUGEPAGE)` sous Linux). Mesuré sur la référence, face à des pages de 4 Kio : de 10 à 26 % de temps en
  moins à un fil sur les requêtes à partitions, jusqu'à 11 % à quatre fils ; pour les colonnes, de 19 à 29 % sur C33 à
  un fil et de 8 à 14 % sur C20 à quatre fils ; des temps plus réguliers d'une exécution à l'autre.

### 4.7 Sélection, recherche, dates

* **Vecteur de sélection** : les positions retenues, écrites sans branchement (`sel[k] = i ; k += condition`).
* **Cartes de zones** : un bloc que ses bornes excluent n'est pas lu ; un bloc qu'elles retiennent en entier n'évalue
  pas le filtre.
* **Sous-chaîne** (T9, C20) : les octets d'un bloc sont parcourus d'un trait, par mots de 8 octets. Une position est
  candidate si elle porte le premier octet de l'aiguille et si la position décalée de sa longueur moins un porte le
  dernier ; les candidates sont comparées à l'aiguille. Une occurrence compte si elle tient dans une ligne ; une ligne
  compte une fois, et la suite de la ligne est sautée. Les mots sans candidate, l'immense majorité, se parcourent
  par une boucle serrée qui ne s'arrête qu'à une candidate.
* **Année d'une date** : par une table des premiers jours de chaque année depuis 1970.

### 4.8 Tri d'une partition

TS trie des tuples de 16 octets : deux entiers signés de 64 bits, une clé de tri puis une clé de commande, comparés
dans cet ordre. Le tri est écrit dans chaque langage, sans tri de bibliothèque, et c'est le même :

* tri rapide tant que la tranche a plus de 24 éléments : le premier, le médian et le dernier éléments sont mis en
  ordre ; le pivot est la valeur du médian ; partition de Hoare (`i` avance tant que l'élément est avant le pivot,
  `j` recule tant que le pivot est avant l'élément, les deux éléments sont échangés tant que `i < j`) ; la plus petite
  des deux parts est triée par un appel, la plus grande par le tour suivant ;
* tri par insertion à 24 éléments ou moins.

### 4.9 Produit scalaire, dix meilleurs

VK calcule en simple précision, sur des vecteurs de 128 composantes. Les produits d'une requête et des vecteurs d'une
tranche s'écrivent de deux manières : un vecteur à la fois, par le produit scalaire à seize voies et ses variantes, ou
tous ensemble, par la tranche transposée. La référence prend la seconde ; les normes gardent le produit scalaire.

* **Produit scalaire** : seize voies. Seize accumulateurs partent de zéro ; la composante `k` des deux vecteurs ajoute
  son produit à l'accumulateur `k mod 16` ; puis réduction par moitiés : les accumulateurs `j` et `j + 8`
  s'additionnent, puis `j` et `j + 4`, `j` et `j + 2`, `0` et `1`. Au niveau portable, la source l'écrit ainsi, sans
  type vectoriel : c'est la forme qu'un compilateur vectorise sans avoir le droit de réordonner des additions
  flottantes, et les options de construction ne changent pas. Un portage prend huit ou quatre accumulateurs quand son
  compilateur les compile mieux que seize, ou lui laisse ce choix quand le langage a pour cela une annotation qui ne
  dépend d'aucune famille de processeurs (`@simd` en Julia) ; il le consigne. La multiplication et l'addition peuvent
  être fusionnées : par le compilateur quand le langage le lui permet (C), ou par l'opération fusionnée de la
  bibliothèque standard quand elle ne dépend d'aucune famille de processeurs. Les composantes de SIFT1M sont des
  entiers de 0 à 218 : toute somme partielle est un entier exact, quels que soient le nombre de voies, l'ordre des
  additions et la fusion ou non de la multiplication et de l'addition.
* **Requête dans les registres** : la requête est la même devant tous les vecteurs d'une tranche. La boucle « une
  requête devant une tranche » est une fonction dont les pointeurs (requête, vecteurs, normes, dix meilleurs) sont
  déclarés sans recouvrement : le compilateur peut alors garder les composantes de la requête dans des registres d'un
  vecteur à l'autre, au lieu de les relire après chaque écriture possible dans les dix meilleurs (16 chargements par
  produit au lieu de 32 ; en C, VK y gagne 13 % au niveau portable et 8 % au niveau spécialisé). Un portage le dit
  dans sa langue (`restrict`, `noalias`, références exclusives) ; à défaut, il copie la requête dans un tableau
  local, ou, au niveau spécialisé, charge lui-même ses registres avant la tranche ; il le consigne.
  Depuis le 15 décembre 2026, aucun portage n'emploie plus ce réglage : devant la tranche transposée, chaque composante
  de la requête n'est lue qu'une fois par ligne.
* **Produits en deux temps** : quand son compilateur ne vectorise pas le produit écrit d'un seul tenant, un portage
  peut, au niveau portable, écrire les seize voies de chaque produit d'une tranche en mémoire, puis les réduire par
  moitiés au moment de la comparaison ; il le consigne. L'ordre des comparaisons et les résultats ne changent pas.
  Pour ses normes, la référence garde la forme d'un seul tenant.
  Depuis le 15 décembre 2026, cette forme ne calcule plus que des normes (D, Odin, C3, Pascal).
* **Plusieurs vecteurs à la fois** : quand son compilateur ne vectorise pas le produit, un portage peut, au niveau
  portable, mener de front les produits de la requête et de deux ou trois vecteurs de la tranche : chaque composante
  de la requête, lue une fois, sert tous ces produits, et chaque vecteur garde ses accumulateurs, deux ou plus. C'est,
  en code scalaire, ce que la requête gardée dans les registres donne au code vectorisé. Il le consigne. L'ordre des
  comparaisons et les résultats ne changent pas.
  Go, Java et OxCaml ont eu cette forme du 14 au 15 décembre 2026 ; la tranche transposée, parcourue quatre vecteurs à
  la fois, l'a remplacée (ci-dessous).
* **Tranche transposée** (depuis le 15 décembre 2026 ; [`docs/V7.md`](../docs/V7.md), 49 à 51) : le même calcul, tranche
  par tranche. Les 64 vecteurs d'une tranche sont recopiés une fois, composante par composante : 128 lignes de
  64 valeurs, 32 Kio, propres au fil, la ligne `k` portant la composante `k` des 64 vecteurs ; une tranche incomplète
  est complétée par des zéros. La copie va ligne par ligne, écritures à la suite, et les normes de la tranche sont
  calculées juste avant elle, qui trouve alors la tranche dans le cache de premier niveau : au niveau portable de la
  référence, 5 % puis 13 % de moins sur VK que la copie vecteur par vecteur et que les normes de tout le morceau
  d'abord. Pour une requête, 64 accumulateurs partent de zéro ; la composante `k` de la requête multiplie la ligne `k`,
  qui s'ajoute aux accumulateurs : après 128 lignes, l'accumulateur `j` est le produit scalaire de la requête et du
  vecteur `j`. Il n'y a ni voies ni réduction : la boucle sur les 64 valeurs d'une ligne se vectorise sans réordonner
  d'additions, et les résultats sont ceux du produit vecteur par vecteur, toute somme partielle étant un entier exact.
  Les 64 distances sont alors calculées ; un compte dit combien ne dépassent pas la distance du dixième meilleur : nul,
  presque toujours, et la tranche est finie pour cette requête ; sinon les 64 couples (distance, identifiant) sont
  présentés aux dix meilleurs dans l'ordre des identifiants. Plusieurs requêtes sont menées de front, chaque ligne, lue
  une fois, les servant toutes : deux au niveau portable, où le compilateur de la référence garde alors seize
  accumulateurs de huit voies dans ses registres ; quatre au niveau spécialisé, où la transposition se fait dans les
  registres et où la comparaison rend un masque. C'est la forme de la référence aux deux niveaux. Un portage règle pour
  son compilateur le nombre de requêtes menées de front (deux au niveau spécialisé de Go, une à celui d'OxCaml, dont les
  registres ont 256 bits) et la manière de trouver les candidates (un compte, un masque, le minimum des 64 distances) ;
  il le consigne. Quand son compilateur ne vectorise pas la ligne, 64 accumulateurs en mémoire coûtent plus que le
  produit vecteur par vecteur (1,4 fois son temps en C sans vectorisation, 1,5 en Go, de 2,5 à 3 en Java) : le portage
  parcourt alors la tranche quatre vecteurs à la fois, voisins dans chaque ligne, deux requêtes de front, avec huit
  accumulateurs dans des registres ; chaque case de la tranche, lue une fois, sert les deux requêtes (Go, Java, C#,
  OxCaml). Un portage prend la tranche transposée là où il y gagne et garde ailleurs le produit vecteur par vecteur ; il
  le consigne. Mesurée à part le 15 décembre 2026 contre le code d'avant, à quatre fils, elle ramène VK à 0,58 fois son
  temps dans la référence au niveau portable et à 0,50 au niveau spécialisé ; tous les portages la gardent à leurs deux
  niveaux, sauf Haskell au niveau portable, où elle perdait (1,37) et qui garde le produit vecteur par vecteur. Au
  niveau portable de C#, de Java et d'OxCaml, ni gain ni perte ne sont établis, à cinq passes le matin comme à quinze
  le soir (0,93, 0,93 et 1,01) : elle y reste à égalité, le portage n'ayant alors qu'une écriture de VK.
* **Ce que la tranche demande au niveau portable** (réglages du 15 décembre 2026 ; [`docs/V7.md`](../docs/V7.md), 52
  et 53) : trois faits mesurés sur la référence, et une cause par portage, lue dans le code produit. Là où la ligne
  est vectorisée, la tranche, les normes et les distances sont alignées sur 64 octets, par l'arène du fil, qui aligne
  ainsi tout ce qu'elle rend, ou par une déclaration du langage (D, C3) : décalée de 8 ou de 24 octets, la tranche
  coûte 7 % à la référence ; décalée de 32, rien. Des normes calculées dans des registres de 512 bits, le reste allant
  par 256 bits, ralentissent VK de 7 à 11 % à un fil et de 3 à 9 % à quatre (cause non établie) : un portage dont le
  compilateur les choisit prend huit voies pour le produit scalaire de ses normes (Pascal, Mojo). La transposition est
  laissée au compilateur, qui dans la référence regroupe les lectures d'une ligne, huit par instruction ; un portage
  dont le compilateur ne le fait pas d'une boucle à pas constant lit une tranche complète par une table des rangs de
  ses vecteurs (Fortran, Ada, où 22 % et 20 % du temps de VK allaient à une transposition scalaire), ou la copie sans
  test par valeur quand ce test lui fait prendre des masques de 512 bits (Pascal) ; une tranche incomplète garde la
  boucle à test. Le compte des candidates s'écrit sous la forme que le compilateur vectorise (un compteur de 64 bits en
  Pascal). Mesurés à part contre le code d'avant, quinze passes à quatre fils : Fortran 0,82, Pascal 0,88, Ada 0,91 et
  Mojo 0,91 au niveau portable, Odin 0,84 au niveau spécialisé par le seul alignement ; ces réglages restent. Cette
  mesure ne lit rien sous 8 à 10 % : les gains d'Ada et de Mojo sont de cette taille, et deux autres réglages, non
  établis, sont retirés (la copie sans test en Odin, 0,89 ; un filtre par le minimum des distances en Swift, 0,93).
* **Dix meilleurs** : un tableau de dix couples (distance, identifiant), trié par distance croissante puis identifiant
  croissant, qui part de dix couples (infini, plus grand entier). Un candidat qui précède le dernier est inséré à sa
  place par décalage.

## 5. Plans physiques

« Parcours » : phase parallèle sur les blocs, vecteur par vecteur. « Sonde » : filtre de Bloom, puis table.
L'arithmétique est entière et exacte.

### T1 (TPC-H Q1) — agrégation à peu de groupes, calcul d'expressions

1. Parcours de `lineitem`. Carte de zones sur `l_shipdate` (≤ 2 septembre 1998).
2. Décodage complet de `l_returnflag`, `l_linestatus`, `l_quantity`, `l_extendedprice`, `l_discount`, `l_tax` ;
   de `l_shipdate` si le bloc n'est pas retenu en entier, avec un vecteur de sélection.
3. Trois primitives sur le vecteur entier : `prix × (100 − remise)` ; ce produit `× (100 + taxe)` ; le groupe,
   `code de l_returnflag × 2 + code de l_linestatus`.
4. Agrégation dans un tableau de six cases indexé par le groupe, propre au fil : cinq sommes et un compte.

### T6 (TPC-H Q6) — filtre très sélectif

1. Parcours de `lineitem`. Carte de zones sur `l_shipdate` (année 1994).
2. `l_shipdate` décodé en entier ; sélection. Puis, aux seules positions retenues, dans cet ordre : `l_discount`
   (5 à 7) ; `l_quantity` (< 2400) ; `l_extendedprice`. Somme de `prix × remise`.

### T9 (TPC-H Q9) — jointures

1. Parcours de `part` : recherche de « green » dans `p_name` ; `p_partkey` aux lignes retenues. Table et filtre de
   Bloom des pièces, bâtis par le fil principal.
2. Parcours de `partsupp` : sonde par `ps_partkey` ; aux lignes retenues, `ps_suppkey` et `ps_supplycost`. Table
   `(pièce × 2^32 + fournisseur) → coût`, bâtie par le fil principal.
3. `supplier` : table `fournisseur → nation`, par le fil principal.
4. Parcours de `lineitem` : sonde par `l_partkey` ; aux lignes retenues, `l_suppkey`, `l_orderkey`, `l_quantity`,
   `l_extendedprice`, `l_discount` ; coût et nation par les deux tables ; montant `prix × (100 − remise) − coût ×
   quantité`. Tuples (commande, nation, montant) répartis par le hachage de la commande.
5. Parcours de `orders` : `o_orderkey` et `o_orderdate` en entier ; tuples (commande, date) répartis de même.
6. Par partition : table des tuples de `lineitem` (clés répétées), sondée par les tuples de `orders` ; pour chaque
   correspondance, agrégat `(nation × 2^16 + année) → somme` dans une table propre au fil.
7. Fusion ; nom des nations ; tri par nom, puis par année décroissante.

### T18 (TPC-H Q18) — agrégation à beaucoup de groupes

1. Parcours de `lineitem` : `l_orderkey` et `l_quantity` en entier ; tuples (commande, quantité) répartis.
2. Par partition : agrégation `commande → somme` ; les commandes dont la somme passe 30 000 sont gardées.
3. Table et filtre de ces commandes, par le fil principal.
4. Parcours de `orders` : sonde par `o_orderkey` ; aux lignes retenues, client, date, prix.
5. Table et filtre des clients ; parcours de `customer` : sonde par `c_custkey` ; position et longueur du nom.
6. Second parcours de `lineitem` : sonde par `l_orderkey` ; aux lignes retenues, quantité ; somme par commande.
7. Tri par prix décroissant, date, commande ; cent premières lignes.

### TS — tri de toute la table `orders`

Ordre : `o_totalprice` décroissant, `o_orderdate`, `o_orderkey`. Ce n'est pas une requête de TPC-H : c'est la clause
d'ordre de Q18, appliquée à toute la table.

1. Parcours de `orders` : prix, date et clé en entier. Chaque ligne devient un tuple (4.8) : clé de tri
   `(prix maximal − prix) × 65 536 + date`, puis `o_orderkey`. Les tuples sont répartis **par plages de prix** : la
   partition est `(prix maximal − prix) >> d`, où `d` est le plus petit décalage qui range l'écart entre le prix
   maximal et le prix minimal sous 1 024. Les deux bornes viennent des cartes de zones. Les partitions sont ainsi
   ordonnées entre elles.
2. Le fil principal cumule les effectifs des partitions : rang de départ de chacune.
3. Par partition : ses tuples sont recopiés dans un tableau contigu et triés (4.8). Le fil parcourt le tableau trié
   avec le rang de chaque ligne (à partir de 1) et tient, par bloc de 10 000 rangs consécutifs, la somme des
   `rang × (o_orderkey mod 1000)` et la dernière ligne du bloc.
4. Fusion : sommes des fils additionnées ; une ligne par bloc.

### C4 — valeurs distinctes

1. Parcours de `hits` : `UserID`, réparti par son hachage.
2. Par partition : ensemble des valeurs (table à clés entières) ; somme des tailles.

### C12, C16, C33, C36 — agrégations par chaîne

1. Parcours de `hits` : longueurs de la chaîne (`SearchPhrase` pour C12 et C16, `URL` pour C33 et C36) et positions.
   Lignes retenues : C12, longueur non nulle ; C16 et C33, toutes ; C36, carte de zones sur `CounterID` (62) et sur
   `EventDate` (juillet 2013), puis `CounterID` en entier et, aux positions retenues, `EventDate`, `DontCountHits`
   (0), `IsRefresh` (0), longueur non nulle.
2. Hachage des chaînes retenues (C16 : clé faite de `UserID` et de la chaîne) ; tuples (hachage, entier, position,
   longueur) répartis.
3. Par partition : agrégation dans la table à clés de chaînes ; chaque fil garde ses dix premiers groupes.
4. Fusion des dix premiers.

### C20 — recherche de sous-chaîne

Parcours de `hits` : longueurs de `URL` ; recherche de « google » dans les octets du bloc ; compte des lignes.

### VK — les dix plus proches voisins

Pour chaque vecteur de `query`, les dix vecteurs de `base` les plus proches en distance euclidienne au carré, les
ex æquo départagés par l'identifiant croissant ; l'identifiant d'un vecteur est son rang dans sa table, à partir de 0.
Parcours exhaustif, sans index. Ce n'est une requête ni de TPC-H ni de ClickBench.

1. Le fil principal calcule la norme au carré de chaque vecteur de requête (4.9).
2. Parcours de `base` par morceaux de 2 048 vecteurs, pris par le compteur partagé. Par morceau, par tranche de
   64 vecteurs : la norme au carré de chaque vecteur de la tranche ; puis, pour chaque requête, ses produits scalaires
   avec les vecteurs de la tranche, un vecteur à la fois ou tous ensemble (4.9) ; puis, pour chaque vecteur de la
   tranche, dans l'ordre, la distance `norme de la requête + norme du vecteur − 2 × produit`, et l'insertion dans les
   dix meilleurs de la requête, propres au fil, si le couple (distance, identifiant) précède leur dernier. La tranche,
   transposée ou non, tient dans le cache de premier niveau, où elle est relue pour chaque requête. Les normes peuvent
   aussi se calculer pour tout le morceau avant ses tranches, comme le faisait la référence jusqu'au 15 décembre 2026.
3. Fusion : pour chaque requête, les dix meilleurs de tous les fils.

### Ce que les plans ne font pas

Ils n'exploitent ni la densité des clés de TPC-H (aucun adressage direct par la clé) ni l'ordre de `lineitem` par
commande (ni agrégation en flux, ni fusion de clés consécutives). TS trie chaque partition en entier, par
comparaison : ni sélection du k-ième, ni tri par base. Les clés de regroupement de T1 sont des codes de
dictionnaire : leur densité est une propriété du format.

## 6. Résultats canoniques

Une ligne par ligne de résultat, champs séparés par `|`, fin de ligne `\n`, octets des chaînes tels quels.

| Requête | Champs | Ordre |
|---|---|---|
| T1 | `l_returnflag`, `l_linestatus`, somme des quantités, des prix, des `prix × (100 − remise)`, des `prix × (100 − remise) × (100 + taxe)`, des remises, compte | les deux premiers champs |
| T6 | somme des `prix × remise` | |
| T9 | nation, année, somme des montants | nation, puis année décroissante |
| T18 | nom du client, client, commande, date, prix, somme des quantités | prix décroissant, date, commande ; 100 lignes |
| TS | rang de la dernière ligne du bloc, sa commande, son prix, sa date, somme du bloc | rang ; une ligne par bloc de 10 000 rangs |
| C4 | nombre de valeurs distinctes | |
| C12, C33, C36 | chaîne, compte | compte décroissant, puis chaîne ; 10 lignes |
| C16 | `UserID`, chaîne, compte | compte décroissant, `UserID`, chaîne ; 10 lignes |
| C20 | nombre de lignes | |
| VK | requête, rang (de 1 à 10), identifiant du voisin, distance au carré | requête, puis rang ; 10 lignes par requête |

Les chaînes se comparent octet par octet. Les résultats de référence sont dans [`expected/`](expected) : calculés par
DuckDB sous cette forme et recoupés par ClickHouse ([`tools/engines.py`](tools/engines.py)). Les moyennes de Q1 se
déduisent de ses sommes et de son compte. Les distances de VK sont des entiers ; à pleine échelle, elles sont aussi
celles des voisins fournis avec SIFT1M.

## 7. Niveaux et règles

* **Portable** (`p`) : aucune vectorisation explicite ni construction propre à une famille de processeurs : ni
  intrinsèques, ni types vectoriels, ni préchargement, ni assembleur.
* **Spécialisé** (`s`) : même plan, mêmes structures, mêmes fonctions de hachage ; les primitives peuvent employer le
  SIMD explicite, le préchargement, les écritures non temporelles et les instructions de la cible. La référence C
  ([`c/olap_special.h`](c/olap_special.h), AVX-512) spécialise : le décodage (seize valeurs à la fois, par permutation
  d'octets et décalages variables) ; la sélection (compression des positions retenues) ; l'agrégation de T1 (sommes
  masquées par groupe) ; la recherche de sous-chaîne (64 positions à la fois) ; la répartition (un tampon de 64 octets
  par partition, vidé par une écriture non temporelle) ; le préchargement des cases et des octets à venir dans les
  agrégations et les jointures par partition ; VK (les normes par un produit scalaire à seize voies dans un registre,
  multiplication et addition fusionnées ; la tranche transposée dans les registres, quatre requêtes de front, les
  candidates par le masque d'une comparaison) ; la somme préfixe des blocs en deltas (seize valeurs à la fois, par
  décalages de voies : 5 à 6 % de moins sur T18). Le tri de TS (4.8) n'est pas spécialisé : à ce niveau, TS prend la
  répartition du niveau et garde son tri. Le remplissage des plages ne l'est pas non plus : écrit par registres entiers,
  il rend 2 % au plus et demande une marge à chaque vecteur de travail. Une implémentation spécialise ce que son langage
  permet d'écrire ; là où le compilateur ne vectorise pas de lui-même, elle écrit aussi en SIMD explicite les
  expressions et les hachages par vecteur, que la référence laisse à son compilateur aux deux niveaux.
* **Ce que le niveau spécialisé n'est pas.** C'est le plan commun, écrit avec les instructions de la cible : ce n'est
  pas le plafond de la machine. Sondées le 15 décembre 2026 sur la référence ([`docs/V7.md`](../docs/V7.md), 49), les
  trois requêtes où le calcul domine laissaient de 0,42 à 0,59 fois leur temps à un noyau écrit pour la machine. Sur VK,
  cette forme reste dans le plan : c'est la tranche transposée (4.9). Sur T1 et T6 elle en sort, les colonnes compactées
  n'y étant plus décodées en vecteurs de 32 bits ; à plan gardé, des primitives refaites n'y rendent que 3 à 18 %.
* **Compilateur.** Un langage qui en a plusieurs est mesuré avec celui de la référence quand il le partage (C et C++
  par clang) ; l'autre se construit par `MS_CC=gcc` et se mesure à part.
* **Marge de lecture.** Une implémentation peut charger chaque colonne avec 64 octets nuls de marge et donner 16
  cases de marge à ses vecteurs de travail, pour que ses pas vectoriels lisent et écrivent des registres entiers.
* Bibliothèque standard, plus l'infrastructure tierce déclarée : allocateur, réserve de fils, fonction de hachage
  (elle doit rendre les valeurs de 4.2). Aucune bibliothèque de requêtes, de trames de données ou de noyaux
  vectoriels.
* Code sans vérification, mémoire hors tas, arènes, FFI vers le système : admis, et comptés
  ([`docs/V7.md`](../docs/V7.md), 10).

## 8. Liste de contrôle d'une implémentation

Chaque implémentation tient cette liste dans un fichier `CHECKLIST.md` de son répertoire : pour chaque ligne, « comme
la référence », ou ce que le langage empêche et ce qui est fait à la place.

| Famille | Point | Requêtes |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | toutes |
| Calcul d'expressions | décodage aux seules positions retenues | T6, T9, T18, C36 |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | toutes sauf C4 et VK |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | VK |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | VK |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | VK |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | T1, T6, T9 |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | T9, C20 |
| Localité | cartes de zones : blocs sautés, filtres évités | T1, T6, C36 |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | C4, C16, C12, C33, C36 |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | toutes |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | VK |
| Agrégation | tableau indexé par les codes de deux petites clés | T1 |
| Agrégation | répartition puis table par partition, qui tient dans le cache | T18, C4, C12, C16, C33, C36 |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | toutes sauf T1, T6, C20 |
| Jointure | filtre de Bloom devant la sonde | T9, T18 |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | T9 |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | TS |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | TS |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | VK |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | toutes |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | toutes |
