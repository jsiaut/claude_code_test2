# Quels langages servent le mieux le cœur d'un moteur OLAP ?

*Classement mesuré de 20 langages, 14 décembre 2026. Douze requêtes (dix de TPC-H et de ClickBench, un grand tri et une
recherche de plus proches voisins en virgule flottante) sont écrites à la main dans chaque langage, selon une même
architecture de moteur vectorisé, comme les écrirait un développeur de moteur : table de hachage maison, arènes, mémoire
hors tas, boucles sans vérification. La note n'est faite que de mesures : le débit sur tous les cœurs de la machine.
DuckDB et ClickHouse, sur les mêmes données et la même machine, donnent un repère absolu ; ils ne sont pas des
concurrents. Plan écrit avant les mesures et procès-verbal de chaque étape : [`docs/V7.md`](docs/V7.md) ; spécification
commune : [`olap/SPEC.md`](olap/SPEC.md) ; les étapes de l'étude, et celle d'avant (v1 à v6.1 : sept noyaux, un code
naturel, une grille jugée) : [`docs/HISTORY.md`](docs/HISTORY.md).*

**En bref.** Quinze langages sur vingt tiennent dans 11 % : écrits selon la même architecture, Pascal, C3, Odin, C, C++,
Swift, D, Fortran, Chapel, Mojo, Nim, Rust, Zig, Ada et Julia donnent à peu près le même moteur. Leur ordre n'est pas
établi. Deux copies du binaire de C, mesurées dans la campagne comme deux langages de plus, y ont un débit de 331 et
333, pour 324 à C lui-même : 2 et 3 % d'écart entre trois mesures du même binaire, quand 6 % séparent le premier du
dixième. À cette échelle, le compilateur pèse autant que le langage : la même source de C compilée par gcc au lieu de
clang perd 8 %. Pascal le montre dans l'autre sens : dix-huitième le 1er décembre par Free Pascal 3.2.2, il est en tête
du groupe par la version de développement du même compilateur et LLVM, son portage une fois profilé et réglé pour eux.
Cinq langages sont derrière. Haskell, Go, C# et Java, de 1,31 à 1,40 fois le temps du premier, ne sont pas départagés
entre eux ; OxCaml est dernier, à 1,64. Leur retard tient d'abord à ce que leur compilateur ne vectorise pas : sur le
produit scalaire en virgule flottante (VK), ils prennent de 4,9 à 7,9 fois le temps de C ; sur les onze autres requêtes,
Haskell, C# et Go sont à 11 ou 12 % de C, Java à 19 %, OxCaml à 36 %. Le ramasse-miettes, lui, n'entre pas en jeu :
toute la mémoire des données est hors du tas. Depuis le premier classement, deux relectures extérieures et un profil de
chacun des cinq derniers portages ont rendu, rapporté à C, 13 % à Go, 17 % à Java, 9 % à C# et 8 % à OxCaml ; aucun n'a
rejoint le groupe.

**D'où il vient.** Le premier classement de ce banc date du 1er décembre ([`results/olap_f`](results/olap_f) ;
[`docs/V7.md`](docs/V7.md), 30). Deux relectures extérieures, puis des demandes de l'auteur, l'ont mis à l'épreuve
pendant deux semaines : des affirmations fausses ont été corrigées, deux défauts du protocole et deux de l'outil de
mesure aussi, un compilateur a été changé, et les cinq derniers portages ont tous été profilés. Chaque changement a
d'abord été mesuré à part, contre le portage d'avant et contre deux copies de C, dans neuf petites campagnes (sections
31 à 47) ; le classement publié n'était pas retouché. Cette campagne-ci ([`results/olap_g`](results/olap_g) ; sections
46 à 48) mesure pour la première fois tout cela ensemble, en cinq passes au lieu de trois, avec ses témoins dans la
campagne même. La machine a changé entre-temps, processeur compris : ce qui tient au réglage et ce qui tient à la
machine sont séparés dans « D'une campagne à l'autre ».

**Depuis la campagne : VK récrite, pas encore reclassée.** Le 15 décembre, à la demande de l'auteur, une sonde a cherché
ce que la machine permet au-delà du niveau spécialisé de la référence ([`docs/V7.md`](docs/V7.md), 49). Sur VK, la forme
qu'elle a trouvée tenait dans le plan commun : les 64 vecteurs d'une tranche sont transposés une fois, puis leurs
produits avec plusieurs requêtes se calculent ensemble ([`olap/SPEC.md`](olap/SPEC.md), 4.9). La référence et les
dix-neuf portages l'ont prise, et une dixième mesure à part l'a jugée contre le code de la campagne
([`results/witness10`](results/witness10) ; sections 50 et 51). VK y prend 0,58 fois son temps dans la référence au
niveau portable et 0,50 au niveau spécialisé ; de 0,47 à 0,75 dans les quatorze portages dont le compilateur vectorise ;
0,75 en Go ; 0,87, 0,93 et 0,94 en C#, Java et OxCaml, un gain petit ou nul, qui ne se voit pas à chaque passe. Haskell
y perdait au niveau portable (1,37) et y garde son code d'avant. Le soir même, une passe de réglage a repris les six
portages que cette forme laissait derrière C au niveau portable, une cause par portage lue dans le code produit, et une
onzième mesure les a jugés ([`results/witness11`](results/witness11) ; sections 52 et 53) : les réglages de Fortran, de
Pascal, d'Ada et de Mojo restent (0,82, 0,88, 0,91 et 0,91 fois leur temps), comme celui d'Odin à son niveau spécialisé
(0,84) ; ceux de Swift et du niveau portable d'Odin, non établis, sont retirés. La machine était très agitée ce
soir-là, des binaires identiques s'y écartant de 7 à 9,5 % : les gains d'Ada et de Mojo sont de cette taille, et le
niveau portable de C#, de Java et d'OxCaml, remesuré à quinze passes, reste sans gain ni perte établis (0,93, 0,93 et
1,01). **Le classement et les tableaux de cette page restent ceux de la campagne du 14 décembre, qui a mesuré les
formes d'avant ; le code du dépôt est celui d'après**, comme le relevé de sa taille et le relevé ARM. Par le calcul, VK
étant une requête sur douze, la note de C monterait de 4,6 % et celles de Rust et de Zig de 6 à 7 % ; les quinze
premiers resteraient les mêmes, dans 11 %, et les cinq derniers s'en éloigneraient, de 1,37 à 1,71 fois le temps du
premier pour 1,31 à 1,64 aujourd'hui. Seule une campagne complète le dira.

## Le classement

| Rang | Rang au meilleur niveau | Langage | Débit, portable, 4 fils | Temps rapporté au premier | Rang plausible | Devance le suivant | Étage | Portable, 1 fil | Spécialisé, 4 fils | Spécialisé, 1 fil |
|---:|---:|---|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | 16 | Pascal | 336 | 1,00 | 1 à 4 | 77 % | 1 | 88 |  |  |
| 2 | 14 | C3 | 332 | 1,01 | 1 à 5 | 54 % | 1 | 82 | 400 | 106 |
| 3 | 3 | Odin | 330 | 1,02 | 1 à 6 | 77 % | 1 | 84 | 454 | 112 |
| 4 | 11 | C | 324 | 1,04 | 2 à 9 | 54 % | 1 | 82 | 447 | 118 |
| 5 | 2 | C++ | 323 | 1,04 | 3 à 8 | 85 % | 1 | 79 | 459 | 115 |
| 6 | 4 | Swift | 323 | 1,04 | 4 à 12 | 34 % | 1 | 82 | 453 | 118 |
| 7 | 5 | D | 322 | 1,04 | 4 à 10 | 54 % | 1 | 80 | 453 | 119 |
| 8 | 18 | Fortran | 321 | 1,05 | 4 à 11 | 66 % | 1 | 82 |  |  |
| 9 | 1 | Chapel | 318 | 1,06 | 5 à 12 | 46 % | 1 | 81 | 469 | 120 |
| 10 | 10 | Mojo | 318 | 1,06 | 5 à 12 | 87 % | 1 | 79 | 448 | 113 |
| 11 | 7 | Nim | 313 | 1,07 | 8 à 14 | 67 % | 1 | 80 | 452 | 117 |
| 12 | 6 | Rust | 309 | 1,09 | 10 à 15 | 27 % | 1 | 80 | 452 | 113 |
| 13 | 9 | Zig | 309 | 1,09 | 8 à 14 | 76 % | 1 | 79 | 450 | 114 |
| 14 | 8 | Ada | 307 | 1,09 | 10 à 15 | 88 % | 1 | 79 | 450 | 115 |
| 15 | 12 | Julia | 302 | 1,11 | 13 à 15 | 100 % | 1 | 79 | 433 | 114 |
| 16 | 17 | Haskell | 257 | 1,31 | 16 à 17 | 89 % | 2 | 66 | 323 | 79 |
| 17 | 15 | Go | 251 | 1,34 | 16 à 18 | 59 % | 2 | 62 | 349 | 89 |
| 18 | 13 | C# | 250 | 1,35 | 16 à 19 | 92 % | 2 | 61 | 404 | 104 |
| 19 | 20 | Java | 240 | 1,40 | 18 à 19 | 100 % | 2 | 62 | 309 | 80 |
| 20 | 19 | OxCaml | 205 | 1,64 | 20 à 20 |  | 3 | 52 | 318 | 81 |
| | | *DuckDB* | *138* | | | | | *37* | | |
| | | *ClickHouse* | *90* | | | | | *24* | | |

* **Débit** : millions de lignes de la table de faits traitées par seconde (pour VK, de couples d'une requête et d'un
  vecteur), en moyenne géométrique des douze requêtes ; quatre fils, niveau portable (la source n'emploie ni types
  vectoriels ni intrinsèques). C'est la note : elle fixe l'ordre.
* **Rang au meilleur niveau** : le rang du langage quand chacun est pris à son meilleur niveau, le spécialisé s'il en a
  un, le portable sinon (« Classement au meilleur niveau », plus bas). Pascal et Fortran, qui n'ont pas de niveau
  spécialisé, y sont 16e et 18e ; C3, dont le niveau est partiel, 14e ; C#, à qui ses vecteurs explicites rendent ce que
  son compilateur ne fait pas, 13e.
* **Rang plausible** : du 5e au 95e centile du rang sur 20 000 variantes ; une variante retire au sort les passes de
  chaque requête, les mêmes pour tous les langages, puis les poids des requêtes. Il ne couvre que cela : le bruit des
  passes et le choix des poids. Il ne dit rien de la qualité d'un portage ni du choix d'une chaîne de compilation, qui
  déplacent davantage : le 1er décembre, celui de Pascal était « 18 à 19 » ; un autre compilateur et un profil plus
  tard, il est « 1 à 4 ».
* **Devance le suivant** : la part des variantes où le langage a une meilleure note que celui de la ligne suivante.
* **Étage** : deux étages ne sont séparés que si chaque langage du premier devance chaque langage du second dans 95 %
  des variantes au moins. Seul l'ordre des étages est établi.
* **Spécialisé** : mêmes plans, avec le SIMD explicite (AVX-512 ; AVX2 pour OxCaml), le préchargement et les écritures
  non temporelles ; écrit pour dix-huit langages, chacun avec ce qu'il sait écrire.
* **Un fil** : ces colonnes viennent de trois passes, mesurées après les cinq passes à quatre fils ; elles sont données
  à côté et n'entrent dans aucune note.
* **Zig et Pascal** sont mesurés par la version de développement de leur compilateur, les dix-huit autres par une
  version publiée. Zig (0.18.0-dev.1298) : depuis la 0.16.0, ses versions stables coupent le vectoriseur de boucles de
  LLVM, pour contourner une régression que la 0.18 lève ; sa version stable est 8 % derrière, mesurée à part le
  2 décembre. Pascal (Free Pascal 3.3.1 arrêté à un commit, son générateur de code LLVM, le clang du banc) : la version
  publiée que le banc mesurait le 1er décembre, la 3.2.2 de 2021, n'a ni ce générateur ni AVX-512, et le même langage y
  était 18e (« D'une campagne à l'autre »).
* *En italique* : les deux moteurs de référence, hors classement.

### Ce qui est sûr, et ce qui ne l'est pas

* **Trois étages** : les quinze premiers ; Haskell, Go, C# et Java, de 1,31 à 1,40 fois le temps du premier ; OxCaml, à
  1,64. Le classement du 1er décembre en comptait six. Pascal a rejoint le premier ; Haskell, C#, Go et Java, qu'il
  séparait un à un, ne le sont plus : ils se sont rapprochés, Go et Java ayant le plus gagné, et la mesure de ce jour
  est plus bruitée.
* **Dans le premier étage, pas de coupure, et pas de premier.** 11 % séparent Pascal de Julia. Julia ferme l'étage :
  onze des quatorze autres la devancent dans plus de 95 % des variantes ; Nim dans 94,9 %, Ada et Rust dans 88 %. En
  tête, rien n'est établi : Pascal devance C3 dans 77 % des variantes, Odin dans 78 %, C dans 91 %.
* **Le plancher de bruit est dans la campagne.** Deux copies du binaire de C, construites sous d'autres noms et mesurées
  dans les mêmes groupes que lui, sont toutes deux à 0,98 fois son temps en moyenne géométrique, et de 0,87 à 1,14 sur
  une requête (« Les témoins de la campagne »). Leurs débits sont de 331 et 333, pour 324 à C : dans le classement,
  elles seraient 3e et 2e, et C est 4e. Un écart de 3 % sur la note, ou de 15 % sur une requête, ne dit donc rien de
  deux langages.
* **Dans le deuxième étage, un ordre mais pas de rangs.** Haskell devance Go dans 89 % des variantes et C# dans 92 % ;
  Go devance C# dans 59 %. Seul Java s'en détache un peu : Haskell et Go le devancent dans 99,7 % et 96 % des variantes,
  C# dans 92 %. Et cet ordre tient pour une part à l'état de la machine. Sur la recherche de sous-chaîne (C20), Java,
  Haskell et Go sont ici à 0,70, 0,75 et 0,79 fois le temps de C, ce qu'ils ne sont que dans un des deux comportements
  de la machine (ci-dessous) ; C# n'en profite pas (0,97). Sans C20, l'ordre serait Haskell, C#, Go et Java.
* **Les rapports entre langages dépendent du démarrage de la machine.** La machine virtuelle a deux comportements, fixés
  à son démarrage, que ni les binaires, ni les données, ni le processeur annoncé n'expliquent ; reste l'hôte, qu'elle ne
  voit pas ([`docs/V7.md`](docs/V7.md), 26, point 6, 30 et 32). La recherche de sous-chaîne les distingue : le binaire
  portable de C y met 210 ms à quatre fils dans cette campagne, 186 dans celle du 1er décembre, et 114 dans celle du
  30 novembre. Dans le comportement d'ici, Java, Haskell et Go sont devant C sur C20 ; dans l'autre, ils ne le sont
  plus : 1,08, 0,99 et 1,19 le 30 novembre, puis 1,14, 1,01 et 1,29 dans la mesure à part du 2 décembre.
* **Le bruit.** Entre les cinq passes à quatre fils, le temps d'une même cellule s'étale de 20,7 % en médiane, et de
  plus de 36,0 % une fois sur dix : la machine est partagée, et elle était agitée ce jour-là (13,7 % sur cinq passes le
  matin même, dans la mesure à part ; 15,3 % entre les trois passes à un fil, le soir). 50 % de cette variance est
  commune aux cellules d'une même requête mesurées dans la même passe : c'est l'état de la machine, pas un écart entre
  langages, et les variantes tirent donc les mêmes passes pour tous. Elles rééchantillonnent cinq passes faites d'une
  traite ; elles ne disent rien d'un autre jour ni d'une autre machine.

### D'une campagne à l'autre

Le classement du 1er décembre ([`results/olap_f`](results/olap_f) ; [`docs/V7.md`](docs/V7.md), 30) et celui-ci, côte à
côte. Entre les deux, six portages ont changé, et la machine aussi : un autre démarrage, et un autre processeur (famille
6, modèle 173 au lieu de 207). Un temps ne se transporte pas d'une campagne à l'autre ; un rapport à C, un peu mieux, et
les portages qui n'ont pas changé disent à combien près.

| Langage | Rang, `olap_f` | Rang, `olap_g` | Débit, `olap_f` | Débit, `olap_g` | Temps rapporté à C, `olap_f` | Temps rapporté à C, `olap_g` | Le second sur le premier | Binaire portable |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| Pascal | 18 | 1 | 205 | 336 | 1,57 | 0,96 | 0,61 | un autre |
| C3 | 2 | 2 | 323 | 332 | 1,00 | 0,98 | 0,98 | le même |
| Odin | 1 | 3 | 325 | 330 | 0,99 | 0,98 | 0,99 | le même |
| C | 3 | 4 | 322 | 324 | 1,00 | 1,00 |  | le même |
| C++ | 4 | 5 | 321 | 323 | 1,00 | 1,00 | 1,00 | le même |
| Swift | 6 | 6 | 315 | 323 | 1,02 | 1,00 | 0,98 | un autre |
| D | 5 | 7 | 317 | 322 | 1,02 | 1,01 | 0,99 | le même |
| Fortran | 9 | 8 | 311 | 321 | 1,03 | 1,01 | 0,98 | un autre |
| Chapel | 8 | 9 | 311 | 318 | 1,03 | 1,02 | 0,98 | le même |
| Mojo | 7 | 10 | 314 | 318 | 1,03 | 1,02 | 0,99 | le même |
| Nim | 11 | 11 | 309 | 313 | 1,04 | 1,04 | 0,99 | le même |
| Rust | 10 | 12 | 310 | 309 | 1,04 | 1,05 | 1,01 | le même |
| Zig | 13 | 13 | 304 | 309 | 1,06 | 1,05 | 0,99 | un autre |
| Ada | 12 | 14 | 304 | 307 | 1,06 | 1,05 | 1,00 | un autre |
| Julia | 14 | 15 | 298 | 302 | 1,08 | 1,07 | 0,99 | un autre |
| Haskell | 15 | 16 | 252 | 257 | 1,27 | 1,26 | 0,99 | un autre |
| Go | 17 | 17 | 217 | 251 | 1,48 | 1,29 | 0,87 | un autre |
| C# | 16 | 18 | 227 | 250 | 1,42 | 1,30 | 0,91 | un autre |
| Java | 19 | 19 | 197 | 240 | 1,63 | 1,35 | 0,83 | un autre |
| OxCaml | 20 | 20 | 188 | 205 | 1,71 | 1,58 | 0,92 | un autre |

* **Ce qui n'a pas changé ne bouge pas.** C et huit portages ont le même binaire portable, à l'octet près, que le
  1er décembre : C3, Odin, C++, D, Chapel, Mojo, Nim et Rust. Leur temps rapporté à C vaut de 0,98 à 1,01 fois ce qu'il
  était : sur les douze requêtes ensemble, un rapport à C se transporte d'une campagne à l'autre, et d'un processeur à
  l'autre, à 2 % près. Sur une requête, non : de 0,83 à 1,21 ([`results/olap_g/compare.md`](results/olap_g/compare.md)
  donne le tableau par requête).
* **Cinq autres n'ont pas changé de source** : Swift, Fortran, Zig, Ada et Julia. Leurs binaires diffèrent parce que
  chaque portage est construit pour le processeur de la machine, qui n'est plus le même (et l'empreinte de Julia n'est
  plus prise de la même façon : « Comment c'est mesuré »). De 0,98 à 1,00.
* **Pascal : 0,61.** Son compilateur a changé, de Free Pascal 3.2.2 à la version de développement et à LLVM (0,73 fois
  son temps, mesuré à part le 5 décembre), puis son portage a été profilé et réglé pour eux (0,87 le 6) : 0,64 annoncé,
  0,61 mesuré. Il passe de 1,57 à 0,96 fois le temps de C, et de la 18e place à la 1re. Sa place d'alors était celle
  d'un compilateur de 2021.
* **Go : 0,87 ; Java : 0,83 ; C# : 0,91 ; OxCaml : 0,92.** Les quatre ont été profilés et réglés entre les deux
  campagnes. Leurs mesures à part, multipliées, annonçaient 0,91, 0,89, 0,93 et 0,95 (« Ce que les mesures à part
  avaient établi ») : la campagne donne mieux, de 2 à 7 %, quand les portages inchangés bougent de 2 % au plus. Pour
  Java, 3 % tiennent au protocole, pas au portage : son temps sur C36 n'était pas établi le 1er décembre (« Comment
  c'est mesuré »). Le reste est sans cause cherchée. Aucun des quatre ne change d'étage.
* **Haskell : 0,99.** Sa construction corrigée, où LLVM vise enfin le processeur de la machine, lui rend 9 % sur T1
  (13 % mesurés à part) et rien sur la note. Sur VK, il passe de 3,66 à 4,86 fois le temps de C sans que sa source ait
  changé, et sa construction corrigée n'y faisait rien le 5 décembre (1,03) : cela tient à la machine, pas au portage.
* **Une requête seule ne se transporte pas, même à binaire égal.** VK en Rust : 1,14 fois le temps de C le 1er décembre,
  1,31 ici, par le même binaire ; en Zig, 1,16 puis 1,30. Dans cette campagne même, le rapport de Rust va de 1,14 à 1,70
  d'une passe à l'autre, et celui d'une copie de C de 0,84 à 1,45. Repris deux fois après la campagne, neuf tours
  chacune, il est à 1,20 puis 1,14 pour Rust, à 1,15 puis 1,12 pour Zig : ce qui les séparait du 1er décembre ne se
  retrouve pas. Deux autres formes de leur produit scalaire, essayées à cette occasion (seize voies ; deux chaînes de
  huit), prennent de 1,36 à 1,42 fois le temps de la forme actuelle, qui reste : leurs compilateurs les traduisent par
  des registres de 512 bits, plus lents ici, quand clang garde pour C deux chaînes de 256 bits.

### Cinq campagnes réunies

| Langage | `olap_c` | `olap_d` | `olap_e` | `olap_f` | `olap_g` | Réunies | Intervalle | Étendue des campagnes |
|---|---:|---:|---:|---:|---:|---:|---|---|
| Pascal |  |  |  |  | 0,96 | 0,96 | 0,94 à 1,00 | 0,96 à 0,96 |
| C3 | 1,01 | 1,01 | 1,04 | 0,99 | 0,97 | 1,00 | 0,98 à 1,02 | 0,97 à 1,04 |
| Odin | 1,04 | 1,00 | 1,03 | 0,99 | 0,98 | 1,01 | 0,99 à 1,03 | 0,98 à 1,04 |
| D | 1,02 | 1,03 | 1,02 | 1,02 | 1,01 | 1,02 | 1,00 à 1,04 | 1,01 à 1,03 |
| C++ | 1,03 | 1,02 | 1,03 | 1,01 | 1,00 | 1,02 | 1,00 à 1,03 | 1,00 à 1,03 |
| Chapel | 1,03 | 1,03 | 1,04 | 1,03 | 1,01 | 1,03 | 1,01 à 1,04 | 1,01 à 1,04 |
| Swift | 1,07 | 1,05 | 1,05 | 1,02 | 1,00 | 1,04 | 1,02 à 1,06 | 1,00 à 1,07 |
| Mojo | 1,04 | 1,04 | 1,06 | 1,03 | 1,02 | 1,04 | 1,02 à 1,06 | 1,02 à 1,06 |
| Rust | 1,07 | 1,06 | 1,05 | 1,03 | 1,03 | 1,05 | 1,03 à 1,07 | 1,03 à 1,07 |
| Zig | 1,05 | 1,05 | 1,10 | 1,05 | 1,02 | 1,05 | 1,03 à 1,08 | 1,02 à 1,10 |
| Fortran | 1,07 | 1,08 | 1,05 | 1,05 | 1,02 | 1,06 | 1,03 à 1,08 | 1,02 à 1,08 |
| Nim | 1,08 | 1,06 | 1,06 | 1,06 | 1,04 | 1,06 | 1,04 à 1,08 | 1,04 à 1,08 |
| Ada | 1,08 | 1,09 | 1,10 | 1,06 | 1,06 | 1,08 | 1,06 à 1,10 | 1,06 à 1,10 |
| Julia | 1,12 | 1,10 | 1,13 | 1,10 | 1,08 | 1,10 | 1,09 à 1,12 | 1,08 à 1,13 |
| C# |  |  |  |  | 1,12 | 1,12 | 1,09 à 1,17 | 1,12 à 1,12 |
| Go |  |  |  |  | 1,13 | 1,13 | 1,10 à 1,17 | 1,13 à 1,13 |
| Haskell |  |  |  |  | 1,13 | 1,13 | 1,10 à 1,19 | 1,13 à 1,13 |
| Java |  |  |  |  | 1,19 | 1,19 | 1,15 à 1,23 | 1,19 à 1,19 |
| OxCaml |  |  |  |  | 1,39 | 1,39 | 1,35 à 1,44 | 1,39 à 1,39 |

Temps rapporté à celui de C, niveau portable, quatre fils, sur les dix requêtes que les cinq campagnes complètes ont
toutes (du 29 novembre au 14 décembre ; les quatre premières sur un processeur, la cinquième sur un autre). Un langage
n'entre que par les campagnes où son portage et son compilateur étaient ceux d'aujourd'hui : Pascal, Go, Haskell, Java,
C# et OxCaml n'ont donc que la dernière. L'intervalle retire au sort les campagnes, puis les passes.

* **Réunies, les campagnes rangent le premier étage**, ce qu'aucune ne fait seule. Pour les treize portages qui y sont
  depuis la première, les rapports à C sont stables. C3, Odin et C++ ne se séparent pas de C (l'intervalle contient
  1,00). Les autres sont derrière lui : D de 2 %, Chapel de 3 %, Swift et Mojo de 4 %, Rust et Zig de 5 %, Fortran et
  Nim de 6 %, Ada de 8 %, Julia de 10 %.
* **La cinquième campagne, sur un autre processeur, garde cet ordre et décale tout le monde.** Les treize y sont à leur
  plus bas : de 0 à 3 % sous leur minimum des quatre premières. C y est mesuré un peu lent, ses deux copies le devançant
  de 2 % : le tableau entier s'en décale, pas l'ordre.
* **Ce que ce tableau ne dit pas.** Il n'a ni le tri ni VK, que les premières campagnes n'avaient pas. Il est rapporté à
  C, dont le temps bouge aussi. Et cinq campagnes sont peu : l'intervalle dit ce qu'elles ont de commun, pas ce que
  donnerait une sixième.

## Ce qui sépare les langages

Temps de chaque requête rapporté à celui de C, niveau portable, quatre fils ; au-dessous de 1,00, le langage est plus
rapide que C.

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Plus grand écart |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Pascal | 0,90 | 1,01 | 0,97 | 0,97 | 0,91 | 0,98 | 1,01 | 0,89 | 1,01 | 0,95 | 0,90 | 1,06 | 0,96 | VK : 1,06 |
| C3 | 0,99 | 0,98 | 0,98 | 1,02 | 1,00 | 1,00 | 1,02 | 1,05 | 0,93 | 0,95 | 0,81 | 1,00 | 0,98 | C16 : 1,05 |
| Odin | 0,83 | 1,03 | 0,95 | 1,07 | 0,96 | 0,95 | 1,10 | 1,07 | 0,86 | 0,99 | 0,97 | 1,04 | 0,98 | C12 : 1,10 |
| C | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 |  |
| C++ | 1,01 | 1,01 | 0,95 | 0,97 | 0,98 | 1,00 | 1,00 | 1,09 | 1,04 | 1,05 | 0,95 | 1,01 | 1,00 | C16 : 1,09 |
| Swift | 1,05 | 1,07 | 0,96 | 0,96 | 0,98 | 1,01 | 1,06 | 1,05 | 1,08 | 0,95 | 0,86 | 1,04 | 1,00 | C20 : 1,08 |
| D | 0,96 | 1,13 | 0,97 | 0,96 | 1,03 | 1,00 | 1,06 | 1,10 | 0,94 | 1,08 | 0,89 | 0,99 | 1,01 | T6 : 1,13 |
| Fortran | 1,01 | 1,04 | 1,10 | 0,95 | 0,89 | 1,00 | 1,09 | 0,92 | 0,95 | 1,12 | 1,03 | 1,02 | 1,01 | C33 : 1,12 |
| Chapel | 1,12 | 1,08 | 0,91 | 0,94 | 1,05 | 1,17 | 0,99 | 1,06 | 0,96 | 1,04 | 0,88 | 1,05 | 1,02 | C4 : 1,17 |
| Mojo | 1,01 | 1,26 | 0,94 | 1,04 | 0,94 | 0,99 | 1,08 | 1,02 | 0,86 | 1,01 | 1,08 | 1,04 | 1,02 | T6 : 1,26 |
| Nim | 1,02 | 1,09 | 0,99 | 1,03 | 0,98 | 1,15 | 1,02 | 1,17 | 0,98 | 1,06 | 0,89 | 1,07 | 1,04 | C16 : 1,17 |
| Rust | 0,95 | 1,15 | 1,01 | 1,02 | 1,00 | 1,02 | 0,98 | 1,16 | 0,96 | 1,07 | 0,99 | 1,31 | 1,05 | VK : 1,31 |
| Zig | 0,99 | 1,01 | 1,04 | 1,00 | 1,08 | 1,05 | 1,02 | 1,06 | 0,90 | 1,21 | 0,98 | 1,30 | 1,05 | VK : 1,30 |
| Ada | 1,11 | 1,30 | 1,03 | 0,99 | 1,01 | 1,09 | 1,09 | 0,92 | 1,03 | 0,98 | 1,08 | 1,05 | 1,05 | T6 : 1,30 |
| Julia | 1,13 | 1,20 | 1,05 | 0,99 | 0,97 | 1,00 | 1,07 | 1,14 | 0,99 | 1,01 | 1,28 | 1,07 | 1,07 | C36 : 1,28 |
| Haskell | 1,66 | 0,93 | 1,04 | 1,09 | 0,96 | 1,14 | 1,36 | 1,30 | 0,75 | 1,19 | 1,08 | 4,86 | 1,26 | VK : 4,86 |
| Go | 1,36 | 1,28 | 1,14 | 1,07 | 1,06 | 1,14 | 1,16 | 1,09 | 0,79 | 1,21 | 1,12 | 6,17 | 1,29 | VK : 6,17 |
| C# | 1,37 | 1,01 | 1,17 | 1,23 | 1,06 | 1,26 | 1,11 | 1,16 | 0,97 | 1,00 | 0,97 | 7,03 | 1,30 | VK : 7,03 |
| Java | 1,37 | 1,12 | 1,16 | 1,37 | 1,18 | 1,34 | 1,32 | 1,20 | 0,70 | 1,24 | 1,29 | 5,41 | 1,35 | VK : 5,41 |
| OxCaml | 1,67 | 1,49 | 1,34 | 1,32 | 1,16 | 1,26 | 1,64 | 1,34 | 1,05 | 1,46 | 1,41 | 7,90 | 1,58 | VK : 7,90 |

* **Le calcul d'expressions départage encore, moins qu'avant.** T1 décode six colonnes, calcule trois expressions par
  ligne et agrège : de 0,83 (Odin) à 1,13 (Julia) dans le premier étage ; 1,36 (Go), 1,37 (Java et C#), 1,66 (Haskell),
  1,67 (OxCaml) pour les cinq langages dont le compilateur ne vectorise pas ces boucles. Le 1er décembre, ces cinq-là y
  étaient de 1,80 à 2,95 fois le temps de C : c'est là, avec VK, que leurs profils ont le plus rendu. « Ne vectorise pas
  ces boucles » ne veut pas dire « ne vectorise rien » : HotSpot a un vectoriseur, qui ne prend ni le décodage ni le
  produit scalaire, et LLVM vectorise le décodage de Haskell. Le temps de C sur T1 est lui-même mal assuré ici : ses
  deux copies y sont à 0,89 et 0,93 fois son temps.
* **T6, le filtre sélectif, tient au décodage.** De 0,98 (C3) à 1,30 (Ada) dans le premier étage ; Haskell 0,93, C#
  1,01, Java 1,12, Go 1,28, OxCaml 1,49. Les routines de Haskell, engendrées en ligne droite, sont vectorisées par LLVM.
  C# et Java y étaient à 1,34 et 1,62 le 1er décembre : le décodage scalaire qui sort deux valeurs par écriture leur a
  rendu l'essentiel de cet écart.
* **Les tables et les partitions départagent peu** les quinze premiers (T9, T18, C4, C16 : de 0,89 à 1,17). Elles
  coûtent de 1,07 à 1,14 à Go, de 1,04 à 1,30 à Haskell, de 1,16 à 1,26 à C#, de 1,26 à 1,34 à OxCaml, de 1,16 à 1,37 à
  Java. Pour Go, c'était de 1,08 à 1,47 le 1er décembre : ses insertions n'étaient pas intégrées en ligne.
* **Le tri ne départage presque personne.** TS : de 0,89 (Fortran) à 1,08 (Zig) dans le premier étage ; Haskell 0,96, Go
  1,06, C# 1,06, OxCaml 1,16, Java 1,18.
* **Les agrégations par chaîne** (C12, C33) coûtent de 1,16 à 1,64 à Haskell, Go, Java et OxCaml ; C# y reste près de C
  (1,11 et 1,00).
* **La recherche de sous-chaîne** (C20) : de 0,86 (Odin) à 1,08 (Swift) dans le premier étage ; Java 0,70, Haskell 0,75,
  Go 0,79, C# 0,97, OxCaml 1,05. Ces rapports dépendent du démarrage de la machine : voir « Ce qui est sûr ».
* **C36 dure 8 ms** à quatre fils : elle mesure surtout le lancement des fils et, pour Java et Julia (1,29 et 1,28), ce
  qui reste de la compilation à la volée. Aucune cellule à quatre fils n'accélère plus pendant la mesure, ce qui n'était
  pas le cas le 1er décembre (« Comment c'est mesuré »). Une requête si courte se lit mal : les deux copies de C y sont
  à 0,94 et 0,87 fois son temps.
* **VK, le produit scalaire en virgule flottante**, écarte plus que toutes les autres : voir ci-dessous.

### Ce que la virgule flottante change

| Langage | Rang | Rang sans VK | Débit sans VK | Temps rapporté au premier, sans VK | VK, portable, 4 fils | VK, portable, 1 fil | VK, spécialisé, 4 fils | VK, spécialisé, 1 fil |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Pascal | 1 | 1 | 312 | 1,00 | 1,06 | 1,01 |  |  |
| C3 | 2 | 2 | 306 | 1,02 | 1,00 | 0,97 | 0,98 | 1,06 |
| Odin | 3 | 3 | 305 | 1,02 | 1,04 | 0,99 | 1,01 | 1,08 |
| C | 4 | 4 | 298 | 1,05 | 1,00 | 1,00 | 1,00 | 1,00 |
| C++ | 5 | 6 | 297 | 1,05 | 1,01 | 0,96 | 0,98 | 1,05 |
| Swift | 6 | 5 | 298 | 1,05 | 1,04 | 0,99 | 1,07 | 1,13 |
| D | 7 | 8 | 296 | 1,05 | 0,99 | 0,95 | 1,06 | 1,06 |
| Fortran | 8 | 7 | 296 | 1,05 | 1,02 | 0,96 |  |  |
| Chapel | 9 | 9 | 294 | 1,06 | 1,05 | 1,05 | 0,97 | 1,06 |
| Mojo | 10 | 10 | 293 | 1,06 | 1,04 | 0,98 | 0,99 | 1,15 |
| Nim | 11 | 13 | 289 | 1,08 | 1,07 | 0,93 | 0,99 | 1,02 |
| Rust | 12 | 11 | 291 | 1,07 | 1,31 | 1,20 | 1,04 | 1,16 |
| Zig | 13 | 12 | 290 | 1,08 | 1,30 | 1,15 | 1,03 | 1,15 |
| Ada | 14 | 14 | 283 | 1,10 | 1,05 | 1,02 | 1,04 | 1,12 |
| Julia | 15 | 15 | 278 | 1,12 | 1,07 | 1,25 | 1,07 | 1,12 |
| Haskell | 16 | 17 | 268 | 1,17 | 4,86 | 3,81 | 1,06 | 1,15 |
| Go | 17 | 18 | 266 | 1,17 | 6,17 | 6,81 | 1,40 | 1,35 |
| C# | 18 | 16 | 268 | 1,16 | 7,03 | 6,04 | 1,20 | 1,26 |
| Java | 19 | 19 | 250 | 1,25 | 5,41 | 4,69 | 1,24 | 1,61 |
| OxCaml | 20 | 20 | 219 | 1,43 | 7,90 | 7,96 | 1,78 | 1,67 |

* **VK écarte les langages plus qu'aucune autre requête.** Son noyau est un produit scalaire de 128 composantes en
  simple précision, que la référence écrit au niveau portable avec seize accumulateurs. Dans quinze langages, le
  compilateur le vectorise : de 0,99 (D) à 1,31 (Rust) fois le temps de C. Dans les cinq autres, non : Haskell 4,86,
  Java 5,41, Go 6,17, C# 7,03, OxCaml 7,90. Sur les onze autres requêtes, le plus grand écart à C est de 1,67 (OxCaml
  sur T1).
* **Sans vectoriseur, trois vecteurs à la fois.** Dans cette campagne, Go, Java et OxCaml calculent les produits d'une
  tranche trois par trois : chaque composante de la requête, lue une fois, sert trois produits. C'est, en code scalaire,
  la requête gardée dans les registres que les langages qui vectorisent ont depuis le 1er décembre. Mesurée à part, VK y
  prend 0,79, 0,73 et 0,87 fois son temps d'avant ; rapportés à C, ils sont ici à 6,2, 5,4 et 7,9, pour 8,3, 7,1 et 9,2
  le 1er décembre. C#, dont le produit était déjà fait de huit chaînes fusionnées, n'y gagne rien et ne change pas.
  Haskell reste à des registres de deux composantes, sans fusion de la multiplication et de l'addition.
* **Le niveau spécialisé referme l'essentiel de l'écart** : Haskell 1,06, C# 1,20, Java 1,24, Go 1,40, OxCaml 1,78. Les
  vecteurs explicites donnent à ces langages ce que leur compilateur ne fait pas seul ; OxCaml s'arrête à 256 bits. Le
  produit scalaire spécialisé de Haskell, récrit le 2 décembre avec la multiplication-addition fusionnée et les
  permutations que GHC offre, était à 1,60 le 1er décembre.
* **Dans la note, elle creuse le retard des cinq derniers sans changer leur étage.** Sans VK, Haskell est à 1,17 fois le
  temps du premier, Go à 1,17, C# à 1,16, Java à 1,25, OxCaml à 1,43 ; avec elle, à 1,31, 1,34, 1,35, 1,40 et 1,64.
  Cette requête sur douze porte 59 % du retard de C# sur C, 56 % de celui de Go, 53 % pour Haskell, 42 % pour Java, 32 %
  pour OxCaml. Parmi les quinze premiers, elle ne déplace personne de plus de deux rangs.
* **Le niveau portable n'y est pas écrit sans connaître son compilateur.** Seize accumulateurs écrits d'un seul tenant
  suffisent à C, C++, Nim, Fortran et Ada. Rust et Zig en prennent huit, avec l'opération fusionnée de leur
  bibliothèque ; Julia annote la boucle (`@simd`) ; D, Odin, Swift, Chapel, C3, Mojo et Pascal écrivent d'abord les
  seize voies en mémoire, puis les réduisent ; Go, Java et OxCaml, sans vectoriseur, prennent trois vecteurs à la fois.
  La règle admet ces formes, aucune ne nommant une instruction ([`olap/SPEC.md`](olap/SPEC.md), 4.9) ; « portable » veut
  donc dire « sans SIMD explicite », pas « écrit une fois pour tous les compilateurs ».
* **Les résultats ne dépendent pas de l'ordre des additions** : les composantes de SIFT1M sont de petits entiers, et
  toute somme partielle est exacte en simple précision. VK mesure le débit du calcul flottant, pas ses arrondis.
* **Depuis la campagne, VK n'est plus écrite ainsi** (15 décembre ; « Depuis la campagne », en tête). Les produits d'une
  tranche se font ensemble, devant la tranche transposée, aux deux niveaux de tous les portages sauf au niveau portable
  de Haskell ; les écritures décrites ci-dessus (seize voies d'un tenant ou en deux temps, trois vecteurs à la fois)
  sont celles que la campagne a mesurées ; le produit scalaire ne sert plus qu'aux normes. Là où le compilateur ne
  vectorise pas, la tranche est parcourue quatre vecteurs à la fois, deux requêtes de front, huit accumulateurs dans des
  registres. Dans la mesure à part, la référence ayant gagné plus qu'eux, les cinq derniers sont plus loin d'elle sur
  VK : Haskell 7,1 fois son temps (par son code d'avant), Java 7,7, Go 8,6, C# 11,8, OxCaml 13,7 au niveau portable ; au
  niveau spécialisé, C# 1,01 et Haskell 1,04, mais Java 1,42, Go 1,73 et OxCaml 3,05. Les quatorze portages qui
  vectorisent vont de 0,97 (D) à 1,35 (Fortran), Rust et Zig étant revenus à 1,09 et 1,02 ; six y sont à 1,15 ou plus
  (Swift, Pascal, Mojo, Ada, Odin, Fortran), dans une mesure où une requête seule ne se lit qu'à 15 % près. Sondés le
  soir même, chacun avait sa cause, lue dans le code produit : une transposition restée scalaire (Fortran, Ada), un
  compte des candidates mal compilé (Pascal, Swift), des normes calculées dans des registres de 512 bits, après quoi le
  reste ralentit (Pascal, Mojo), une tranche mal alignée (Odin). Après réglage, dans la onzième mesure : Fortran
  0,98 fois le temps de C, Ada 1,04, Mojo 1,05, Pascal 1,07 ; Swift reste à 1,16 et Odin vers 1,06, leur réglage du
  niveau portable n'étant pas établi ; ces rapports se lisent à 8 ou 10 % près. Ces écritures ont été réglées en un
  jour et un soir ; celles d'avant l'avaient été en deux semaines.

### Les témoins de la campagne

Un témoin est un portage construit autrement : un autre nom, d'autres options, un autre compilateur, la même source
([`olap/witness`](olap/witness)). Quatre sont mesurés dans la campagne même, à quatre fils, dans les mêmes groupes que
l'implémentation dont ils viennent : chaque rapport se lit passe par passe, et aucun n'entre dans le classement
([`results/olap_g/witness.md`](results/olap_g/witness.md), avec les temps). Niveau portable :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 0,89 | 0,98 | 0,99 | 1,06 | 0,99 | 1,05 | 0,99 | 1,14 | 0,93 | 0,91 | 0,94 | 0,96 | 0,98 | 0,95 à 1,02 |
| C, copie 2 | C | 0,93 | 0,96 | 1,07 | 1,00 | 0,99 | 1,06 | 1,02 | 1,05 | 0,93 | 0,90 | 0,87 | 0,98 | 0,98 | 0,96 à 1,00 |
| C par gcc 16 | C | 0,98 | 1,10 | 1,00 | 1,12 | 1,05 | 1,12 | 1,04 | 1,08 | 0,95 | 0,93 | 0,91 | 1,88 | 1,08 | 1,05 à 1,11 |
| Java par OpenJDK 25 | Java | 1,19 | 1,00 | 1,02 | 1,06 | 0,96 | 0,97 | 1,02 | 0,98 | 0,97 | 1,02 | 1,02 | 0,94 | 1,01 | 0,95 à 1,06 |

Niveau spécialisé, pour le seul témoin construit aux deux niveaux :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Java par OpenJDK 25, spécialisé | Java, spécialisé | 0,68 | 1,01 | 0,88 | 0,96 | 0,87 | 1,03 | 1,01 | 0,99 | 1,04 | 1,05 | 1,03 | 0,97 | 0,95 | 0,93 à 1,01 |

* **La mesure.** Les deux copies ont l'empreinte du binaire de C, à l'octet près. Elles sont toutes deux à 0,98 fois son
  temps en moyenne géométrique (0,95 à 1,02 et 0,96 à 1,00 selon la passe), et de 0,87 à 1,14 sur une requête. C'est le
  plancher de cette campagne. La section 46 attendait moins de 2 % : c'est 1,7 et 2,2 %.
* **Le compilateur.** La même source de C, par gcc 16 au lieu de clang 23 : 1,08 fois le temps, comme le 2 décembre sur
  l'autre processeur (1,08). VK (1,88) fait 70 % de l'écart ; ailleurs, de 0,91 à 1,12. Son débit, 306, le mettrait à la
  15e place sur vingt et un : ce que le classement range, ce sont des couples d'un langage et d'un compilateur.
* **La machine virtuelle de Java.** Par l'OpenJDK 25 au lieu du 27 : 1,01 au niveau portable (0,95 à 1,06 selon la
  passe), 0,95 au niveau spécialisé. Mesuré à part le 6 décembre, le 25 gagnait 2 % au niveau portable, par T1 surtout ;
  le portage a été réglé depuis, et T1 y est maintenant plus lente par le 25 (1,19). Au niveau spécialisé, écrit avec
  l'API vectorielle, T1 reste bien plus rapide par le 25 (0,68). L'auteur avait gardé le 27 le 7 décembre : au niveau de
  la note, la campagne ne lui donne pas tort ; au niveau spécialisé, le 25 vaudrait trois places à Java dans le
  classement au meilleur niveau.
* **Ce que les témoins ne changent pas.** Aucun n'entre dans le classement.

### Ce que les mesures à part avaient établi

Du 2 au 14 décembre, chaque correction et chaque option a été mesurée à part avant d'entrer dans un portage : quatre
fils, douze requêtes, trois passes (cinq à partir du 7 au soir), avec le portage d'avant pour témoin et deux copies de C
pour plancher. La règle, écrite avant chaque mesure : un changement reste s'il gagne, là où il agit, plus que l'écart
des deux copies. Rapports du temps d'après au temps d'avant, sur les douze requêtes, puis là où le changement agit ; les
tableaux entiers et les temps sont dans chaque répertoire, le récit dans [`docs/V7.md`](docs/V7.md), aux sections
citées. Les deux dernières lignes viennent après la campagne et ne portent que sur VK, la seconde en quinze passes : le
classement ne les a pas mesurées.

| Date | Mesure | Sections | Ce qui est comparé à l'état d'avant | Douze requêtes | Là où il agit | Suite |
|---|---|---|---|---:|---|---|
| 2 déc. | [`results/witness`](results/witness) | 31, 32 | C sans ses vectoriseurs | 1,24 | T1 1,80, VK 6,37, rien ailleurs | témoin |
|  |  |  | C par gcc 16 | 1,08 | VK 1,76, T1 1,26 | témoin, repris dans la campagne |
|  |  |  | Zig 0.17.0, version stable | 1,08 | VK 2,41 | Zig reste mesuré par sa version de développement |
|  |  |  | Go sans vérifications de bornes ; avec profil | 0,99 ; 0,94 |  | options écartées ; le profil compensait un défaut du portage, corrigé le 5 |
| 5 déc. | [`results/witness2`](results/witness2) | 33, 34 | Go, insertions intégrées en ligne | 0,93 | C4 0,78, T18 0,83 | gardé |
|  |  |  | Haskell, LLVM réglé pour le processeur | 1,00 | T1 0,87 | gardé ; un témoin et un essai rétractés |
|  |  |  | OxCaml avec son vectoriseur expérimental | 1,00 |  | écarté |
| 5 déc. | [`results/witness3`](results/witness3) | 35 à 37 | Pascal par Free Pascal 3.3.1 et LLVM | 0,73 | VK 0,19 ; par le générateur natif de la 3.3.1 : 0,91 | gardé, par exception comme Zig |
| 5 déc. | [`results/witness4`](results/witness4) | 36, 37 | C#, produit scalaire intégré en ligne | 1,00 | VK 0,95 | gardé |
| 6 déc. | [`results/witness5`](results/witness5) | 38, 39 | Pascal profilé et réglé pour LLVM | 0,87 | T6 0,59, T1 0,73, VK 0,74 | gardé |
|  |  |  | Java par l'OpenJDK 25 ; par GraalVM | 0,98 ; 1,01 | GraalVM, spécialisé : 1,95 | l'OpenJDK 27 est gardé ; le 25 repris dans la campagne |
| 7 déc. | [`results/witness6`](results/witness6) | 40, 41 | Java profilé ; C# profilé | 0,91 ; 0,93 | Java : T6 0,62, T1 0,66 ; C# : T6 0,69, VK 0,73 | gardés |
| 7 déc. | [`results/witness7`](results/witness7) | 42, 43 | décodage par paires et par tables : OxCaml ; Go | 0,98 ; 0,99 | OxCaml : T6 0,88, T1 0,90 ; Go : T1 0,92 | gardé en OxCaml ; retiré en Go, sous le seuil |
| 7 déc. | [`results/witness8`](results/witness8) | 44, 45 | profil entier : Go ; OxCaml | 1,00 ; 0,98 | Go : T1 0,87 ; OxCaml : T1 et T6 0,93, TS 0,94 | gardés |
| 14 déc. | [`results/witness9`](results/witness9) | 46, 47 | produit scalaire trois par trois : Go, Java, OxCaml ; tables de Go | 0,98 ; 0,98 ; 0,99 | VK 0,79, 0,73 et 0,87 ; Go : T1 0,94 | gardés ; C# essayé, sans gain |
| 15 déc. | [`results/witness10`](results/witness10) | 49 à 51 | la tranche transposée de VK, dans les vingt implémentations |  | VK : 0,58 au niveau portable de la référence, 0,50 au niveau spécialisé ; de 0,47 à 0,94 au niveau portable de dix-huit portages, 1,37 en Haskell ; de 0,42 à 0,82 au niveau spécialisé | gardée partout, sauf au niveau portable de Haskell ; après la campagne |
| 15 déc. | [`results/witness11`](results/witness11) | 52, 53 | VK réglée dans les six portages qui avaient reculé sur C ; le niveau portable de C#, de Java et d'OxCaml rejugé |  | VK, niveau portable : Fortran 0,82, Pascal 0,88, Ada 0,91, Mojo 0,91 ; Odin 0,89 et Swift 0,93, non établis ; C#, Java et OxCaml 0,93, 0,93 et 1,01, non établis. Niveau spécialisé : Odin 0,84 | quatre réglages gardés, et celui d'Odin au niveau spécialisé ; deux retirés ; la tranche reste à égalité en C#, Java et OxCaml ; après la campagne |

* **Le vectoriseur fait l'essentiel de l'écart sur deux requêtes.** Privé des siens, C perdait 24 % le 2 décembre :
  1,80 fois son temps sur T1, 6,4 fois sur VK, rien ailleurs. Sur VK, les cinq derniers sont ici de 4,9 à 7,9 ; sur T1,
  1,36 (Go), 1,37 (Java et C#), 1,66 (Haskell), 1,67 (OxCaml) : Go, C# et Java y font maintenant mieux que C sans
  vectoriseur, leur réglage ayant repris par l'écriture une part de ce que le compilateur ne fait pas (sous la réserve
  du processeur, qui a changé).
* **Un profil trouve ce que les temps ne montrent pas, et pas ce qu'un changement rendra.** Celui de Pascal a trouvé
  quatre causes qu'une phrase, « le compilateur ne vectorise pas », recouvrait ; ceux de Java et de C#, des
  vérifications de bornes et des écritures que leur compilateur à la volée compile mal. Mais des boucles récrites pour
  n'appeler rien, plus courtes d'un quart, prenaient le même temps : elles attendaient la mémoire. Seul le chronomètre
  tranche.
* **Ce qui a été essayé sans gain** : les vérifications de bornes coupées en Go, son profil à la compilation, le
  vectoriseur expérimental d'OxCaml, GraalVM, le décodage par paires en Go, le produit trois par trois en C#. Et le
  générateur de code par LLVM d'OxCaml, qui n'est pas une chaîne à cette version : il veut un compilateur reconstruit
  sans vérifications de pile et le LLVM modifié de ses auteurs, ne pose pas les points d'arrêt du ramasse-miettes et ne
  traduit pas les vecteurs ; rien n'a pu en être mesuré.
* **Deux portages avaient un défaut que rien ne signalait.** En Go, trois fonctions appelées une fois par ligne
  n'étaient pas intégrées en ligne, et la liste de contrôle donnait ce manque pour celui du langage. En Haskell, LLVM
  n'a jamais su pour quel processeur il compilait, alors qu'un essai et un témoin disaient l'avoir vérifié. Les deux ont
  été trouvés par une relecture extérieure, pas par l'auteur.

### Les manques qui ont coûté

Un manque est une capacité absente qui a empêché de suivre l'architecture commune ou d'écrire un niveau. Temps rapportés
à C dans cette campagne, quatre fils, sauf mention ; le détail est dans la liste de contrôle de chaque langage
(`olap/<langage>/CHECKLIST.md`).

| Langage | Manque | Ce qui est fait à la place | Coût mesuré |
|---|---|---|---|
| C#, Go, Java, OxCaml | le compilateur ne vectorise pas ces boucles (HotSpot a un vectoriseur, qui ne prend ni le décodage ni le produit scalaire ; OxCaml en a un expérimental, qui ne prend pas ces boucles : 1,00 fois le temps, mesuré à part) | routines de décodage engendrées, boucles scalaires ; en Java, en C# et en OxCaml, deux valeurs par écriture de 64 bits et des tables pour les largeurs 1, 2 et 4 (en Go, les tables seules) ; sur VK, trois vecteurs à la fois en Go, Java et OxCaml, huit chaînes fusionnées en C# | T1 : 1,36 (Go), 1,37 (Java et C#), 1,67 (OxCaml) ; VK : 5,4 (Java), 6,2 (Go), 7,0 (C#), 7,9 (OxCaml) ; C sans vectoriseur, mesuré à part : 1,80 et 6,4 |
| Java | les accès aux tableaux du tas sont vérifiés, et le compilateur à la volée ne retire la vérification que des parcours réguliers ; il déborde ses registres dans une boucle qui lit sept tableaux | accès sans vérification (`Unsafe`) dans l'agrégation de T1 et l'écriture des positions retenues | T1 : 1,37, T6 : 1,12 ; avant ce réglage et le décodage par paires, le 1er décembre : 2,95 et 1,62 |
| C# | le compilateur à la volée calcule à part l'adresse d'un champ écrit par `+=`, étend à chaque accès un rang de 32 bits et ne déroule ni ne fusionne les boucles | compteurs de la taille d'un pointeur, pointeurs qui avancent, expressions de T1 en une boucle | T1 : 1,37, T6 : 1,01 ; le 1er décembre : 1,90 et 1,34 |
| Go | les accès aux tranches sont vérifiés, et le compilateur garde la vérification quand le rang vient des données ; il ne fusionne pas les boucles et ne les aligne pas | l'agrégation de T1 lit ses vecteurs par adresse (`unsafe`), et ses trois expressions sont calculées en une boucle | T1 : 1,36 ; le 1er décembre : 1,80 |
| OxCaml | les entiers du langage portent une marque : une adresse tenue dans un entier la perd à chaque accès, et une comparaison rendue en booléen coûte plusieurs instructions ; le compilateur ne fusionne pas les boucles | sélection par le signe d'une soustraction, expressions de T1 en une boucle, adresses non boxées dans le tri, le hachage des chaînes et la recherche | T1 : 1,67, T6 : 1,49, TS : 1,16 ; le 1er décembre : 2,22, 1,73 et 1,27 |
| Haskell | boucles d'expressions non vectorisées, ou par registres de deux composantes ; pas de types valeur modifiables | décodage engendré, que LLVM vectorise ; structures en mémoire brute, relues à chaque opération | T1 : 1,66 ; VK : 4,86 ; C12, C16, C33 : 1,19 à 1,36 |
| Mojo | le compilateur ne déroule ni ne vectorise les boucles | blocs déroulés à la compilation, que son vectoriseur de code en ligne droite reprend | T1 : 1,01 ; T6 : 1,26 |
| Java | ni types valeur ni pointeurs | mémoire hors tas lue par `sun.misc.Unsafe`, que le JDK annonce retirer | avec l'API qui le remplace : note de 168 le 29 novembre, puis de 210 avec `Unsafe`, sur les requêtes d'alors ; le tri à 2,5 fois le temps de C au lieu de 1,2 |
| Java, Julia, C# | compilation à la volée | échauffement avant la mesure : une seconde au moins, trois exécutions au moins | C36, 8 ms : Java 1,29, Julia 1,28, C# 0,97 ; à froid : voir « Première exécution et démarrage » |
| Go | pas de directive d'intégration en ligne : le compilateur n'intègre une fonction que sous un coût fixe | l'insertion dans une table et l'écriture en partition sont écrites en deux temps aux sites d'appel : la recherche de la case, intégrée ; le cas rare, hors ligne | C4 : 1,14, T18 : 1,07 ; le 1er décembre, quand elles restaient des appels : 1,47 et 1,41 |
| D, Zig, Odin, Nim | pas de règle des types qui dise, comme en C, que deux pointeurs ne se recouvrent pas | attribut de non-recouvrement sur le décodage aux positions retenues et sur la requête de VK | T6 avant puis après, entre la première et la deuxième campagne : 1,24 et 1,10 (D), 1,12 et 1,04 (Zig), 1,05 et 0,98 (Odin) ; ici : D 1,13, Zig 1,01, Odin 1,03, Nim 1,09 |
| Swift, C3, Julia, Chapel, Mojo, Ada | ni cette règle, ni équivalent de `restrict` qui tienne | forme de décodage choisie par compilateur ; sur VK, la requête copiée dans des valeurs locales (C3 : fonctions gardées hors ligne) ; au niveau spécialisé, Julia, Swift et Ada écrivent le décodage en SIMD explicite | portable, T1 : de 0,99 à 1,13 ; T6 : de 0,98 à 1,30 |
| Pascal | ni règle des types ni attribut de non-recouvrement que son compilateur transmette à LLVM ; une variable de 64 bits ramenée à 32 bits est lue par moitiés | décodage par variables et tableaux locaux ; compteurs de 32 bits dans les boucles de sélection ; sur VK, requête copiée dans un tableau local et produit en deux temps | T1 : 0,90, T6 : 1,01, VK : 1,06 ; avant le réglage, mesuré à part : 1,34, 1,59 et 1,55 |
| D, Odin, Swift, Chapel, C3, Mojo | le vectoriseur n'assemble pas seize accumulateurs écrits d'un seul tenant | produit scalaire en deux temps : les voies en mémoire, puis leur réduction | VK, un fil, avant puis après, le 1er décembre : de 0,87 à 2,1 s, puis de 0,59 à 0,63 s |
| Go, Java | ni écriture non temporelle ni préchargement | au niveau spécialisé, répartition et sondes du niveau portable | spécialisé : 1,28 et 1,45 fois le temps de C |
| C3 | ni compression des voies retenues, ni écriture non temporelle | sélection tassée par une table ; répartition du niveau portable | spécialisé : 1,12 fois le temps de C |
| OxCaml | vecteurs de 256 bits au plus, sans masque ni compression ; aucune bibliothèque livrée ne nomme leurs instructions | niveau spécialisé en AVX2, primitives du compilateur déclarées une à une ; agrégation de T1 scalaire | spécialisé : 1,40 fois le temps de C ; T1 : 1,79 ; VK : 1,78 |
| Haskell | des vecteurs sans comparaison, masque, décalage, permutation par une variable ni compression | niveau spécialisé réduit à la recherche de sous-chaîne, au préchargement et au produit scalaire | spécialisé : 1,26 fois le portable (1,10 sans VK), contre 1,38 pour C ; VK : 1,06 |
| Fortran, Pascal | ni types vectoriels ni intrinsèques ; essai fait : gfortran n'atteint pas les primitives de GCC, et l'assembleur en ligne de Free Pascal 3.2.2 ignore AVX-512 (celui de sa version de développement le connaît, d'après ses sources ; non essayé) | pas de niveau spécialisé | ce niveau rend 1,38 fois le portable à C |
| Fortran | ni entiers non signés, ni fils dans le langage | arithmétique signée qui déborde (`-fwrapv`) ; OpenMP | aucun |
| Mojo | ni fils publics, ni variables globales, ni pointeur nul | module privé de l'exécutif ; état passé aux tâches ; adresses entières | aucun |

Ce que l'architecture met hors de cause : le ramasse-miettes de Julia, Haskell, OxCaml, D, Go, Java et C# n'a rien à
parcourir, toute la mémoire des données étant hors du tas.

## À côté de la note

### Niveau spécialisé et fils

| Langage | Portable / spécialisé, 4 fils | Portable / spécialisé, 1 fil | Un fil / 4 fils, portable | Spécialisé, 4 fils, rapporté à C |
|---|---:|---:|---:|---:|
| Pascal |  |  | 3,81 |  |
| C3 | 1,21 | 1,30 | 4,04 | 1,12 |
| Odin | 1,38 | 1,33 | 3,92 | 0,98 |
| C | 1,38 | 1,43 | 3,93 | 1,00 |
| C++ | 1,42 | 1,44 | 4,06 | 0,97 |
| Swift | 1,40 | 1,44 | 3,94 | 0,99 |
| D | 1,41 | 1,48 | 4,00 | 0,99 |
| Fortran |  |  | 3,93 |  |
| Chapel | 1,48 | 1,48 | 3,94 | 0,95 |
| Mojo | 1,41 | 1,43 | 4,03 | 1,00 |
| Nim | 1,45 | 1,46 | 3,90 | 0,99 |
| Rust | 1,46 | 1,41 | 3,85 | 0,99 |
| Zig | 1,46 | 1,44 | 3,91 | 0,99 |
| Ada | 1,46 | 1,46 | 3,91 | 0,99 |
| Julia | 1,43 | 1,45 | 3,83 | 1,03 |
| Haskell | 1,26 | 1,19 | 3,87 | 1,38 |
| Go | 1,39 | 1,43 | 4,03 | 1,28 |
| C# | 1,62 | 1,70 | 4,10 | 1,11 |
| Java | 1,29 | 1,30 | 3,88 | 1,45 |
| OxCaml | 1,55 | 1,55 | 3,92 | 1,40 |

* **À ce niveau, douze langages se tiennent à 8 %** : Chapel, C++, Odin, Swift, D, Rust, Nim, Ada, Zig, Mojo, C et
  Julia, de 433 à 469 millions de lignes par seconde ; onze à 5 %. C# est à 1,11 fois le temps de C, C3 à 1,12, Go à
  1,28, Haskell à 1,38, OxCaml à 1,40, Java à 1,45.
* **Il rend de 1,38 à 1,48 fois le portable** à ces douze langages. Il rend 1,21 à C3 ; 1,26 à Haskell, dont le niveau
  se réduit à la recherche de sous-chaîne, au préchargement et au produit scalaire de VK. Pour C#, OxCaml, Go et Java,
  VK porte une part du gain : il leur rend 1,62, 1,55, 1,39 et 1,29 avec elle, 1,42, 1,40, 1,24 et 1,14 sans elle (1,10
  pour Haskell).
* **Le niveau spécialisé de Java n'a pas suivi son niveau portable.** T1 y est plus lente qu'au niveau portable (127 ms
  pour 99,5) : le profil du 7 décembre a réglé l'agrégation scalaire du niveau portable, pas son écriture par l'API
  vectorielle, que l'OpenJDK 27 compile en outre moins bien que le 25 (0,68 fois le temps par le 25 : « Les témoins de
  la campagne »).
* **Il est écrit pour dix-huit langages, avec les moyens de chacun** : intrinsèques (C, C++, Rust, C#, Nim, et Chapel,
  qui déclare celles de clang), types vectoriels du langage ou de sa bibliothèque (Zig, Odin, C3, Go, Java, Mojo,
  Swift), primitives et fonctions intégrées du compilateur (Ada, OxCaml, Haskell), représentation intermédiaire de LLVM
  écrite en ligne (D, Julia). Jamais un noyau écrit dans un autre langage. Fortran et Pascal n'ont pas ce niveau :
  gfortran n'atteint pas les primitives de GCC, et Pascal n'a que l'assembleur en ligne, qui ignorait AVX-512 dans Free
  Pascal 3.2.2. Avec la version de développement, qui compile maintenant le portage, ce n'est pas essayé.
* **Quatre fils valent de 3,8 à 4,1 fils** (Pascal et C#) : à quatre cœurs, le cadre de parallélisme ne coûte presque
  rien à personne. Ce rapport porte aussi l'état de la machine : les passes à un fil ont été mesurées après celles à
  quatre fils, dans la soirée, et un rapport supérieur à 4 ne dit que cela.

### Classement au meilleur niveau

| Rang | Langage | Niveau | Débit, 4 fils | Temps rapporté au premier | Rang plausible | Rang de la note |
|---:|---|---|---:|---:|---|---:|
| 1 | Chapel | spécialisé | 469 | 1,00 | 1 à 4 | 9 |
| 2 | C++ | spécialisé | 459 | 1,02 | 1 à 8 | 5 |
| 3 | Odin | spécialisé | 454 | 1,03 | 2 à 10 | 3 |
| 4 | Swift | spécialisé | 453 | 1,04 | 2 à 10 | 6 |
| 5 | D | spécialisé | 453 | 1,04 | 2 à 11 | 7 |
| 6 | Rust | spécialisé | 452 | 1,04 | 2 à 11 | 12 |
| 7 | Nim | spécialisé | 452 | 1,04 | 3 à 10 | 11 |
| 8 | Ada | spécialisé | 450 | 1,04 | 4 à 11 | 14 |
| 9 | Zig | spécialisé | 450 | 1,04 | 3 à 11 | 13 |
| 10 | Mojo | spécialisé | 448 | 1,05 | 2 à 11 | 10 |
| 11 | C | spécialisé | 447 | 1,05 | 2 à 11 | 4 |
| 12 | Julia | spécialisé | 433 | 1,08 | 11 à 12 | 15 |
| 13 | C# | spécialisé | 404 | 1,16 | 13 à 14 | 18 |
| 14 | C3 | spécialisé | 400 | 1,17 | 13 à 14 | 2 |
| 15 | Go | spécialisé | 349 | 1,34 | 15 à 16 | 17 |
| 16 | Pascal | portable | 336 | 1,40 | 15 à 17 | 1 |
| 17 | Haskell | spécialisé | 323 | 1,45 | 17 à 19 | 16 |
| 18 | Fortran | portable | 321 | 1,46 | 17 à 20 | 8 |
| 19 | OxCaml | spécialisé | 318 | 1,47 | 17 à 20 | 20 |
| 20 | Java | spécialisé | 309 | 1,52 | 18 à 20 | 19 |

Le niveau spécialisé quand le langage en a un, le portable sinon : ce qu'un développeur de moteur livrerait dans chaque
langage, avec du SIMD explicite là où il sait l'écrire. Mêmes mesures, mêmes variantes. Le rang de ce classement est
repris dans le premier tableau, à côté du rang de la note.

* **Douze langages tiennent dans 8 %**, de Chapel (469) à Julia (433) ; C# et C3 suivent, à 1,16 et 1,17 fois le temps
  du premier.
* **Quatre déplacements disent ce que la note ne dit pas.** Pascal passe de la 1re à la 16e place et Fortran de la 8e à
  la 18e : ils n'ont pas de niveau spécialisé. C3 passe de la 2e à la 14e : son niveau est partiel. C# passe de la 18e à
  la 13e : ses vecteurs explicites lui rendent ce que son compilateur ne fait pas.
* **Le bas du tableau** : Go, à 1,34 fois le temps du premier ; puis Pascal, Haskell, Fortran, OxCaml et Java, de 1,40 à
  1,52, que les variantes ne rangent pas entre eux.
* **Java y tient à sa machine virtuelle.** Par l'OpenJDK 25, mesuré à côté, son niveau spécialisé aurait un débit de 326
  au lieu de 309 : la 17e place de ce classement au lieu de la 20e (« Les témoins de la campagne »).
* **Ce classement ne remplace pas la note.** Les niveaux spécialisés n'ont pas la même étendue partout : il mesure aussi
  ce que l'auteur a su écrire dans chaque langage.

### Mémoire

| Langage | Mémoire de travail, maximum | Requête | Rapportée à C | Surcoût de départ |
|---|---:|---|---:|---:|
| Pascal | 1 682 | C33 | 0,98 | 1 |
| C3 | 1 699 | C33 | 0,99 | 0 |
| Odin | 1 745 | C33 | 1,01 | 0 |
| C | 1 721 | C33 | 1,00 | 0 |
| C++ | 1 753 | C16 | 1,06 | 2 |
| Swift | 1 746 | C16 | 1,06 | 15 |
| D | 1 709 | C33 | 0,99 | 1 |
| Fortran | 1 647 | C33 | 0,96 | 1 |
| Chapel | 1 681 | C33 | 0,98 | 5 |
| Mojo | 1 738 | C33 | 1,01 | 8 |
| Nim | 1 689 | C16 | 1,02 | 0 |
| Rust | 1 715 | C16 | 1,04 | 9 |
| Zig | 1 850 | C33 | 1,08 | 6 |
| Ada | 1 681 | C16 | 1,02 | 1 |
| Julia | 1 820 | C33 | 1,06 | 293 |
| Haskell | 1 731 | C33 | 1,01 | 3 |
| Go | 1 696 | C16 | 1,03 | 0 |
| C# | 1 842 | C16 | 1,11 | 32 |
| Java | 1 755 | C33 | 1,02 | 74 |
| OxCaml | 1 693 | C33 | 0,98 | 10 |

La mémoire de travail est la même pour tous, 1,6 à 1,8 Gio au plus fort : elle tient à l'architecture, arènes et tampons
hors du tas, pas au langage. Le langage se voit dans la mémoire de départ : 293 Mio de plus que C pour Julia, 74 pour
Java, 32 pour C#, 15 pour Swift, 10 au plus pour les seize autres.

### Première exécution et démarrage

| Langage | Première exécution / temps à chaud | Pire requête | Démarrage, ms | Rapporté à C |
|---|---:|---|---:|---:|
| Pascal | 1,17 | C36 : 1,99 | 142 | 1,01 |
| C3 | 1,16 | C36 : 2,33 | 135 | 0,96 |
| Odin | 1,17 | C36 : 2,21 | 141 | 1,00 |
| C | 1,14 | C36 : 1,96 | 140 | 1,00 |
| C++ | 1,16 | C36 : 2,05 | 146 | 1,04 |
| Swift | 1,17 | C36 : 2,06 | 159 | 1,13 |
| D | 1,17 | C36 : 2,28 | 146 | 1,04 |
| Fortran | 1,16 | C36 : 2,14 | 146 | 1,04 |
| Chapel | 1,16 | C36 : 2,19 | 161 | 1,14 |
| Mojo | 1,18 | C36 : 2,33 | 158 | 1,13 |
| Nim | 1,17 | C36 : 2,22 | 148 | 1,06 |
| Rust | 1,14 | C36 : 2,09 | 144 | 1,03 |
| Zig | 1,15 | C36 : 1,93 | 139 | 0,99 |
| Ada | 1,16 | C36 : 2,01 | 159 | 1,14 |
| Julia | 13,32 | C36 : 182,29 | 2 337 | 16,66 |
| Haskell | 1,18 | C36 : 2,33 | 160 | 1,14 |
| Go | 1,19 | C36 : 2,29 | 141 | 1,01 |
| C# | 1,64 | C36 : 5,26 | 194 | 1,38 |
| Java | 3,57 | C36 : 27,98 | 350 | 2,49 |
| OxCaml | 1,15 | C36 : 1,89 | 172 | 1,22 |

La note est faite de temps à chaud : chaque processus s'échauffe avant d'être mesuré. Ce relevé dit ce que
l'échauffement écarte ; il n'entre pas dans la note.

* **Première exécution.** Les dix-sept langages compilés d'avance la paient de 1,14 à 1,19 fois leur temps à chaud, en
  moyenne géométrique des douze requêtes : à peu près le même prix pour tous, celui d'une mémoire et de caches encore
  froids. Leur pire requête est C36, qui dure 8 ms à chaud (de 1,9 à 2,3 fois). Les trois langages compilés à la volée
  paient en plus leur compilation : C# 1,64 fois (5,3 sur C36), Java 3,6 fois (28 sur C36), Julia 13,3 fois ; sa
  première exécution de C36 dure 182 fois son temps à chaud, 1,9 s pour 10 ms.
* **Démarrage** : lancement du processus, chargement des colonnes, création des fils, arrêt. 140 ms pour C, de 135 à
  194 ms pour dix-sept autres, 350 ms pour Java, 2,3 s pour Julia.
* **Ce que cela pèse.** Un moteur est un processus qui dure : ces coûts s'y paient une fois par forme de requête. Ils
  comptent pour un outil lancé à chaque requête ou une fonction sans serveur ; le démarrage de Julia y pèserait 17 fois
  celui de C, avant toute requête. Ni l'image compilée d'avance de Julia, ni les archives de classes de Java, ni la
  compilation d'avance de .NET n'ont été essayées.

### Taille du code et échappatoires

| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites | dont propres à x86 |
|---|---:|---:|---:|---:|---|---:|---:|
| ada | 3315 | 617 | 0 | 22316 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 37 ; adresses : 66 ; fonctions importées : 70 | 363 | 45 |
| c | 1803 | 260 | 0 | 18155 | sans objet : le langage ne vérifie rien | 151 | 151 |
| c3 | 2622 | 377 | 0 | 17304 | conversions de pointeurs : 20 ; fonctions du système déclarées : 6 | 191 | 0 |
| chapel | 2286 | 443 | 0 | 17470 | pointeurs C : 277 ; déréférencements : 92 ; fonctions du système déclarées : 2 ; types et fonctions de l'en-tête de clang déclarés : 55 | 302 | 180 |
| cpp | 1738 | 262 | 0 | 16839 | reinterpret_cast : 29 | 142 | 142 |
| csharp | 1905 | 331 | 1146 | 18050 | unsafe : 14 ; stackalloc, fixed : 12 ; mémoire native, système : 3 | 262 | 76 |
| d | 2326 | 370 | 0 | 17344 | cast : 197 ; __gshared : 20 ; fonctions du système déclarées : 2 ; IR de LLVM en ligne : 13 | 160 | 9 |
| fortran | 2697 | 0 | 0 | 15895 | c_f_pointer, transfer : 53 ; fonctions du système : 2 | 0 | 0 |
| go | 2368 | 321 | 2191 | 17017 | unsafe : 103 ; mémoire hors tas, système : 2 | 106 | 106 |
| haskell | 2169 | 191 | 3010 | 19196 | accès par adresse : 506 ; fonctions C importées : 5 ; primitives non boxées : 516 | 138 | 0 |
| java | 2031 | 305 | 1676 | 17982 | accès par adresse (Unsafe, segment FFM) : 252 ; fonctions natives : 4 | 146 | 0 |
| julia | 2558 | 415 | 0 | 18144 | pointeurs bruts : 302 ; fonctions natives : 11 ; bornes non vérifiées : 75 ; IR de LLVM en ligne : 19 | 257 | 4 |
| mojo | 2485 | 0 | 0 | 16659 | pointeurs non vérifiés : 381 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 ; intrinsèque de LLVM par son nom, assembleur en ligne : 3 | 87 | 3 |
| nim | 1984 | 299 | 0 | 16934 | cast : 88 ; addr : 125 ; fonctions importées : 58 ; gcsafe forcé : 20 | 129 | 49 |
| odin | 2703 | 362 | 0 | 17464 | conversions de pointeurs : 62 ; fonctions du système déclarées : 12 | 91 | 1 |
| oxcaml | 2350 | 385 | 2260 | 21372 | accès par adresse : 252 ; primitives du compilateur : 63 ; fonctions C appelées directement : 7 ; Obj.magic : 2 | 286 | 43 |
| pascal | 2910 | 0 | 3042 | 15379 | pointeurs (^ et @) : 659 ; fonctions du système : 3 | 0 | 0 |
| rust | 2547 | 390 | 0 | 19124 | unsafe : 199 ; accès sans borne : 23 ; fonctions du système : 1 | 151 | 151 |
| swift | 2293 | 366 | 2488 | 19036 | pointeurs non vérifiés : 264 ; mémoire réinterprétée : 57 ; état partagé hors contrôle : 21 ; intrinsèques de clang, module Builtin : 78 | 179 | 76 |
| zig | 2284 | 2 | 0 | 17389 | conversions de pointeurs : 58 ; appels du système : 9 ; assembleur : 3 | 60 | 3 |

Lignes non vides hors commentaires ; octets du même texte compressé par zlib ; occurrences des constructions qui
sortent de ce que le langage vérifie ou gère ; primitives vectorielles explicites, et celles qui nomment une
instruction de x86 (`olap/tools/count.py`). Les vingt textes pèsent de 16 à 22 Ko compressés : écrire ce moteur
demande à peu près le même volume de code dans chaque langage, et aucun portage ne se passe d'échappatoire. Le niveau
spécialisé de Mojo est dans le même fichier que son niveau portable, celui de Zig presque entièrement : la troisième
colonne ne les compte pas. La mesure est grossière ; elle ne départage que des écarts francs. Ce relevé et le suivant
décrivent le code du jour, celui d'après la révision de VK et sa passe de réglage (15 décembre) : elles ont ajouté
2 758 lignes écrites à la main aux 44 616 de la campagne, soit 6 %, dont 1 513 dans les fichiers des niveaux
spécialisés.

### Ce qui se recompilerait pour ARM

| Implémentation | Primitives vectorielles explicites | dont propres à x86 | Niveau portable pour aarch64 | Niveau spécialisé pour aarch64 |
|---|---:|---:|---|---|
| ada | 363 | 45 |  | non essayé : pas de compilateur croisé installé |
| c | 151 | 151 | non essayé : pas d'en-têtes de la bibliothèque C pour aarch64 | échoue : `/opt/llvm-23/lib/clang/23/include/immintrin.h:14:2: error: "This header is only meant to be used on x86 and x64 architecture"` |
| c3 | 191 | 0 | compile | compile |
| chapel | 302 | 180 |  | non essayé : l'exécutif n'est construit que pour x86-64 |
| cpp | 142 | 142 | non essayé : pas d'en-têtes de la bibliothèque C pour aarch64 | échoue : `/opt/llvm-23/lib/clang/23/include/immintrin.h:14:2: error: "This header is only meant to be used on x86 and x64 architecture"` |
| csharp | 262 | 76 |  | sans objet : le même code intermédiaire ; ses appels propres à x86 lèveraient une exception à l'exécution |
| d | 160 | 9 | compile | échoue : `LLVM ERROR: Do not know how to split the result of this operator!` |
| fortran | 0 | 0 |  | pas de niveau spécialisé |
| go | 106 | 106 | compile | échoue : `./special.go:65:19: undefined: archsimd.BroadcastInt32x16` |
| haskell | 138 | 0 |  | non essayé : pas de compilateur croisé installé |
| java | 146 | 0 |  | sans objet : le même code intermédiaire s'exécute sur ARM, et l'interface vectorielle du langage est portable |
| julia | 257 | 4 |  | non essayé : le code est compilé à l'exécution, il n'y a pas de compilation croisée |
| mojo | 87 | 3 | compile | échoue : `LLVM ERROR: Do not know how to split the result of this operator!` |
| nim | 129 | 49 | compile | échoue : `/opt/llvm-23/lib/clang/23/include/immintrin.h:14:2: error: "This header is only meant to be used on x86 and x64 architecture"` |
| odin | 91 | 1 | compile | échoue : `special.odin(446:3) Error: '_mm_sfence' is not declared by 'x86'` |
| oxcaml | 286 | 43 |  | non essayé : le compilateur installé ne vise que x86-64 |
| pascal | 0 | 0 |  | pas de niveau spécialisé |
| rust | 151 | 151 |  | non essayé : la bibliothèque standard de la cible n'est pas installée (`rustup target add`) |
| swift | 179 | 76 |  | non essayé : la bibliothèque standard de la cible n'est pas installée |
| zig | 60 | 3 | compile | échoue : `error: unknown asm constraint 'v'` |

Les niveaux spécialisés sont écrits pour le processeur du banc (AVX-512 ; AVX2 pour OxCaml). Ce relevé dit ce
qu'il en resterait sur ARM, sans rien exécuter : il n'y a pas de machine ARM ici. `olap/tools/count.py` compte, dans
chaque texte, les primitives vectorielles explicites et, parmi elles, les occurrences qui nomment une instruction de
x86 ; `olap/tools/arm.py` compile les deux niveaux pour aarch64 là où la chaîne installée sait le faire, le niveau
portable servant de témoin.

* **Un niveau spécialisé se recompile tel quel : celui de C3**, écrit tout entier avec les vecteurs du langage. Celui
  de Java ne nomme aucune instruction : son code intermédiaire s'exécuterait sur ARM. Celui de Haskell non plus, mais
  il n'a pas pu être essayé.
* **Cinq butent sur quelques lignes**, le reste étant écrit avec les vecteurs du langage : Odin sur une barrière
  d'écriture non temporelle, Zig sur ses trois blocs d'assembleur, Mojo et D sur les trois et les neuf instructions
  qu'ils nomment, où le générateur de code de LLVM s'arrête ; Julia en nomme quatre, sans essai possible.
* **Cinq ont une couche à réécrire**, que le reste du texte appelle : 43 primitives du compilateur pour OxCaml, 49
  intrinsèques importées pour Nim, 45 fonctions intégrées de GCC pour Ada, 76 appels pour C#, 76 pour Swift.
* **Cinq sont à réécrire en grande partie.** C, C++ et Rust nomment x86 à chaque ligne vectorielle, par les
  intrinsèques ; Chapel trois fois sur cinq (180 sur 302), par les intrinsèques de clang qu'il déclare. Go aussi à
  chaque ligne, mais par des types : son paquet vectoriel (`simd/archsimd`) a des types de 128 bits pour arm64, et
  le portage n'emploie que ceux de 256 et de 512 bits, que le paquet n'a que pour x86. Un paquet `simd` à largeur
  indifférente existe à côté, expérimental comme lui ; le portage ne l'a pas essayé.
* **Le niveau portable, celui de la note, compile pour ARM** dans les sept langages où l'essai était possible.

Le relevé compte des occurrences, pas un effort : une intrinsèque de x86 a souvent son équivalent sur ARM, une
compression de voies ou une écriture non temporelle pas toujours.

## Le repère : DuckDB, ClickHouse et, pour VK, FAISS

| Requête | 1 fil : meilleur écrit à la main | meilleur moteur | rapport | 4 fils : meilleur écrit à la main | meilleur moteur | rapport |
|---|---|---|---:|---|---|---:|
| T1 | C3, spécialisé : 158,5 ms | DuckDB : 973,4 ms | 0,16 | Chapel, spécialisé : 42,5 ms | DuckDB : 235,9 ms | 0,18 |
| T6 | C++, spécialisé : 44,1 ms | DuckDB : 236,0 ms | 0,19 | C, spécialisé : 12,3 ms | DuckDB : 62,1 ms | 0,20 |
| T9 | D, spécialisé : 777,5 ms | DuckDB : 2 532,7 ms | 0,31 | Chapel, spécialisé : 199,1 ms | DuckDB : 721,9 ms | 0,28 |
| T18 | D, spécialisé : 924,9 ms | DuckDB : 2 849,0 ms | 0,32 | Odin, spécialisé : 244,5 ms | DuckDB : 571,5 ms | 0,43 |
| TS | Mojo, spécialisé : 908,4 ms | DuckDB : 2 895,4 ms | 0,31 | Mojo, spécialisé : 221,2 ms | DuckDB : 842,1 ms | 0,26 |
| C4 | Ada, spécialisé : 172,5 ms | ClickHouse : 123,0 ms | 1,40 | Zig, spécialisé : 46,8 ms | ClickHouse : 36,5 ms | 1,28 |
| C12 | Chapel, spécialisé : 198,7 ms | DuckDB : 366,9 ms | 0,54 | Swift, spécialisé : 53,6 ms | ClickHouse : 116,0 ms | 0,46 |
| C16 | Ada, spécialisé : 683,4 ms | ClickHouse : 814,0 ms | 0,84 | Ada, spécialisé : 189,5 ms | ClickHouse : 182,0 ms | 1,04 |
| C20 | C3, spécialisé : 129,0 ms | DuckDB : 801,2 ms | 0,16 | Ada, spécialisé : 37,4 ms | DuckDB : 200,8 ms | 0,19 |
| C33 | D, spécialisé : 1 334,4 ms | DuckDB : 1 779,9 ms | 0,75 | Odin, spécialisé : 396,6 ms | DuckDB : 526,4 ms | 0,75 |
| C36 | Chapel, spécialisé : 26,2 ms | DuckDB : 41,0 ms | 0,64 | C++, spécialisé : 6,6 ms | DuckDB : 18,0 ms | 0,37 |
| VK | C, spécialisé : 410,3 ms | FAISS : 5 038,7 ms | 0,08 | Chapel, spécialisé : 106,5 ms | FAISS : 1 397,4 ms | 0,08 |

* **Ils ne sont pas des concurrents** : une requête écrite à la main saute ce qu'un moteur doit gérer (analyse, plan,
  valeurs nulles, types quelconques, dépassements).
* **Le critère fixé avant les mesures est tenu** : sur chaque requête, à un fil et à quatre, le meilleur temps écrit à
  la main ne dépasse pas deux fois celui du meilleur moteur. Pire rapport : 1,40, sur C4 à un fil.
* **ClickHouse bat toutes les versions écrites à la main** sur C4, les valeurs distinctes, et, à quatre fils, sur C16.
* **Sur le tri**, les versions écrites à la main prennent de 0,26 à 0,31 fois le temps de DuckDB : elles trient des
  tuples de 16 octets dont elles connaissent la forme, le moteur des lignes quelconques.
* **Sur VK, aucun des deux n'est un moteur de vecteurs** : DuckDB y met 3,4 s à quatre fils, ClickHouse 8,4 s, la
  référence en C 125 ms au niveau portable. FAISS, bibliothèque de référence de la recherche exacte, est là pour cela :
  1,40 s à ses réglages par défaut, soit 11 fois le temps de la référence. À ces réglages, son parcours n'est pas
  découpé en tranches qui tiennent dans le cache ; celui du banc l'est, et il ne fait que cette requête. FAISS a mieux :
  par son chemin BLAS, essayé hors campagne le 30 novembre, sur l'autre processeur, il mettait 0,43 s
  ([`docs/V7.md`](docs/V7.md), 29, point 2).
* **En moyenne géométrique**, les vingt langages au niveau portable devancent les deux moteurs : de 205 à 336 millions
  de lignes par seconde, contre 138 pour DuckDB et 90 pour ClickHouse.

## Ce qui est mesuré

* **Douze requêtes.** Quatre de TPC-H à l'échelle 10 (60 millions de lignes de `lineitem`) : Q1, agrégation à peu de
  groupes ; Q6, filtre très sélectif ; Q9, jointures ; Q18, agrégation à 15 millions de groupes. Six de ClickBench sur
  20 millions de lignes de sa table `hits` : valeurs distinctes (C4), agrégations par chaîne courte, par clé composée
  et par chaîne longue (C12, C16, C33), recherche de sous-chaîne dans 1,7 Gio de texte (C20), filtres puis agrégation
  (C36). Deux du banc lui-même, pour ce qu'aucune des deux suites ne fait travailler. TS, un grand tri : les
  15 millions de lignes de `orders` par prix décroissant, date et clé. VK, la virgule flottante : pour cent vecteurs
  de requête de SIFT1M, les dix plus proches parmi un million de vecteurs de 128 composantes, par parcours exhaustif,
  sans index ; son noyau est un produit scalaire en simple précision. Les noms T1, T6, T9, T18 et C4 à C36 reprennent
  les numéros des deux bancs.
* **Un format de colonnes commun**, lu par tous : blocs de 65 536 lignes ; chaque bloc d'entiers prend le plus petit
  de quatre encodages (compactage bit à bit autour du minimum, dictionnaire, plages de valeurs égales, deltas) ;
  chaînes en longueurs et octets ; vecteurs de flottants en clair ; minimum et maximum par bloc. Le décodage fait
  partie du temps mesuré ; la lecture des fichiers, non.
* **Une même architecture de moteur vectorisé**, écrite à la main dans chaque langage : vecteurs de 2 048 lignes,
  vecteurs de sélection, morceaux pris par des fils persistants, une table de hachage à adressage ouvert dont la
  fonction est fixée au bit près, répartition en 1 024 partitions pour les grandes tables, arènes par fil, pages
  larges. Un plan physique par requête, le même pour tous ([`olap/SPEC.md`](olap/SPEC.md)). C'est la méthode de
  Kersten et al. (PVLDB 2018) : mêmes algorithmes, mêmes structures, même cadre de parallélisme, pour que la
  variable étudiée soit le langage et son compilateur.
* **L'utilisateur de référence est un développeur de moteur.** Table de hachage maison, arènes, mémoire hors tas,
  boucles sans vérification et options de compilation qui les coupent sont admises et attendues ; elles sont comptées
  à côté de la note. Bibliothèque standard, plus l'infrastructure tierce (aucune n'a été employée) ; jamais une
  bibliothèque de requêtes ou de noyaux vectoriels.
* **Deux niveaux.** Portable : la source n'emploie ni types vectoriels, ni intrinsèques, ni préchargement ; le
  compilateur vectorise ce qu'il sait vectoriser ; c'est le niveau de la note. Spécialisé : les mêmes plans, avec le
  SIMD explicite (jusqu'à AVX-512), le préchargement et les écritures non temporelles que le langage offre ; il est
  écrit dans dix-huit langages, avec les seuls moyens de chacun.
* **Chaque exécution rend le résultat de référence**, à l'octet près : celui de DuckDB, recoupé par ClickHouse et,
  pour VK, par les voisins que SIFT1M fournit.

## Comment c'est mesuré

* **Machine** : une machine virtuelle à 4 cœurs (un fil par cœur) et 15 Gio de mémoire, sur un Xeon de la génération
  Granite Rapids (famille 6, modèle 173, AVX-512). « Tous cœurs » vaut donc quatre fils. Le classement du 1er décembre
  avait été mesuré sur un Emerald Rapids (modèle 207) : la machine a changé entre-temps, sans que le banc l'ait choisi.
* **Cellule** : un langage, un niveau, un nombre de fils, une requête. Un processus par cellule et par passe : il charge
  ses colonnes, s'échauffe, puis répète la requête pendant trois secondes environ, de 5 à 1 000 fois ; son temps est la
  médiane des répétitions. L'échauffement est d'une exécution pour un langage compilé d'avance ; pour Java, C#, Julia,
  leurs témoins et les moteurs, il dure une seconde au moins et trois exécutions au moins. Le processus donne aussi le
  temps de sa première exécution et sa durée entière : le froid se lit à côté de la note.
* **Passes** : cinq à quatre fils, mesurées d'abord, avec les témoins ; puis trois à un fil. Dans chacune, l'ordre des
  groupes (une requête à un nombre de fils), puis celui des implémentations dans le groupe, sont tirés au hasard. Le
  temps d'une cellule est la médiane de ses processus.
* **Constructions** : chaque implémentation est construite par son `build.sh` depuis les fichiers suivis par git, pour
  le processeur de la machine ; l'empreinte de chaque binaire est relevée (pour C#, Java et Julia, celle de ce que leur
  lanceur lance).
* **Note** : moyenne géométrique des douze débits (lignes de la table de faits par seconde ; pour VK, couples d'une
  requête et d'un vecteur), niveau portable, quatre fils, poids égaux.
* **Incertitude** : 20 000 variantes ; chacune retire au sort, avec remise, les cinq passes de chaque requête, les mêmes
  pour tous les langages, puis tire les poids des requêtes (autour de l'égalité ; les cinq requêtes sur les données de
  TPC-H et les six de ClickBench à égalité, VK gardant son poids ; une requête retirée). Le tirage est apparié parce que
  les cellules d'une requête mesurées dans la même passe partagent l'état de la machine : à quatre fils, 50 % de la
  variance entre passes leur est commune.
* **Les règles ont été écrites et poussées avant les mesures** ([`docs/V7.md`](docs/V7.md), 9, 10, 20, 23, 25, 29, 31 et
  46), les attentes aussi : celles de cette campagne, et ce qu'elle en a tenu, sont aux sections 46 et 48.
* **Ce que le protocole a corrigé depuis le 1er décembre** (31, 32, 36 et 37). L'échauffement des langages compilés à la
  volée était déduit d'un temps encore froid, et cent répétitions au plus ne donnaient que 0,7 s de mesure à C36 : le
  temps de Java sur C36 n'était pas établi (14,9 ms publiés, 10,7 une fois établi, et une note de 203 au lieu de 197).
  L'empreinte relevée pour C#, Java et Julia était celle du script qui les lance, pas celle du code. Un témoin d'un
  langage compilé à la volée était échauffé comme un langage compilé d'avance. Tout cela est corrigé dans l'outil, et le
  rapport signale toute cellule qui accélère encore pendant la mesure : aucune à quatre fils dans cette campagne. À un
  fil, il en signale trois (Julia, spécialisé, C20 ; Chapel, portable, T1 ; OxCaml, spécialisé, C20), et ce n'est pas un
  échauffement : les répétitions d'un même processus y sautent d'une vitesse à une autre, dans un binaire compilé
  d'avance comme dans les autres (T1 en Chapel : 290 ms, puis plus de 400, dans le même processus) ; la machine,
  partagée, en est la cause la plus probable. Les binaires de Go et l'assemblage de C# n'embarquent plus l'identifiant
  du commit ; l'empreinte d'un binaire Pascal dépend encore du jour où sa chaîne a été installée. Et le lanceur de Java
  ne retire plus une variable d'environnement que ceux de ses témoins laissaient : ils sont identiques.

## Limites

* **Une architecture.** Le banc compare des langages sur un moteur vectorisé à partitions ; un moteur qui compile chaque
  requête tirerait autre chose de certains langages.
* **Vingt couples d'un langage et d'un compilateur, à une date.** Ce qui est classé, c'est un langage dans un
  compilateur. La même source de C, par gcc au lieu de clang, s'écarte de 8 % ; Zig est mesuré par sa version de
  développement, et sa version stable était 8 % derrière le 2 décembre ; Pascal, par la version de développement de Free
  Pascal et LLVM, prend 0,61 fois le temps que lui donnait la version de 2021. Deux compilateurs sont sortis depuis que
  les chaînes ont été arrêtées, et ne sont pas mesurés : Free Pascal 3.2.4, du 8 novembre 2026, et OxCaml 5.4.0+ox9, qui
  apporte un type vectoriel de 512 bits derrière une option bêta (le banc mesure la 5.4.0-ox7, qui s'arrête à 256 bits).
* **La première place de Pascal n'est pas établie, et sa chaîne n'est pas une version publiée.** Elle est arrêtée à un
  commit de la branche de développement ; son générateur LLVM annonce LLVM 7 à 17 et tourne ici avec LLVM 23 ; il ne se
  lie que par l'éditeur de liens de LLVM. Pascal n'a pas de niveau spécialisé. Et sa première place tient à moins que le
  bruit : C3 et Odin le devancent dans 23 % et 22 % des variantes, et les deux copies de C ont un débit à moins de 2 %
  du sien.
* **Un auteur, une référence en C, aucune relecture par des experts.** Les dix-neuf portages partent de la référence ;
  ses choix peuvent favoriser les langages proches de C. Deux cas en ont été trouvés : la règle des types de C suffisait
  à vectoriser le décodage aux positions retenues, que d'autres ont dû dire autrement ou ne peuvent pas dire ; et sur
  VK, c'est un portage qui a corrigé la référence. Aucun portage n'a été relu par un expert de son langage, et deux
  relectures extérieures ont trouvé en deux jours ce que l'auteur n'avait pas vu : un niveau spécialisé de Haskell qui
  ignorait des primitives, trois appels non intégrés en Go, une construction de Haskell qui ne visait pas le processeur.
  Les cinq derniers portages du 1er décembre ont tous eu depuis un profil entier ; Ada, D, Zig, Rust et C++ n'en ont
  jamais eu, et les autres ne l'ont eu que sur une à quatre requêtes, pendant leur écriture. Des écarts d'une requête
  restent sans cause établie : T6 en Ada (1,30), Mojo (1,26), Julia (1,20) ; C4 en Chapel (1,17), Nim (1,15) ; C16 en
  Nim (1,17), Rust (1,16) ; C33 en Zig (1,21) ; VK en Rust et en Zig (1,31 et 1,30), où un contrôle après la campagne
  donne 1,14 et 1,12, et la révision du 15 décembre 1,09 et 1,02. Une requête seule ne se lit ici qu'à 15 % près.
* **Le classement date d'avant la révision de VK.** Le 15 décembre, le code de cette requête a changé dans les vingt
  implémentations ; ce que la note deviendrait n'est qu'un calcul (« Depuis la campagne », en tête). Les dix-neuf
  écritures ont été réglées en un jour, six d'entre elles reprises le soir même, quand celles d'avant l'avaient été en
  deux semaines : ce qui sépare aujourd'hui les portages sur VK peut tenir en partie à cela, et les huit autres
  portages qui vectorisent n'ont pas été sondés. Trois des décisions prises tiennent à une règle plus qu'à un gain
  établi : au niveau portable de C#, de Java et d'OxCaml, la forme est gardée à égalité, quinze passes n'y montrant ni
  gain ni perte. Et la mesure du soir touchait son plancher : des binaires identiques s'y écartaient de 7 à 9,5 %, les
  gains gardés d'Ada et de Mojo sont de cette taille, et deux réglages (Swift, Odin au niveau portable) sont retirés
  faute de preuve, pas par une preuve contraire.
* **Le niveau portable note aussi le vectoriseur.** Sur VK, cinq langages y paient de 4,9 à 7,9 fois le temps de C ;
  leur niveau spécialisé les ramène entre 1,06 et 1,78. Un développeur de moteur écrirait ce noyau en SIMD explicite ;
  la note reste au niveau portable, et un second classement, au meilleur niveau de chaque langage, est donné à côté.
* **Le niveau spécialisé n'est pas le plafond de la machine.** C'est le plan commun, écrit en SIMD. Une sonde faite hors
  campagne sur la seule référence ([`docs/V7.md`](docs/V7.md), 49) a écrit pour ce processeur des noyaux qui prenaient
  de 0,42 à 0,59 fois son temps sur T1, T6 et VK, les trois requêtes où le calcul domine. Sur VK, la forme tenait dans
  le plan : c'est la révision du 15 décembre. Sur T1 et T6, non : il faudrait ne plus décoder les colonnes en vecteurs,
  une autre architecture pour deux requêtes, et à plan gardé des primitives refaites n'y rendent que 3 à 18 %.
  L'assembleur n'y est pour rien : à forme égale, écrit en NASM ou en C, un noyau fait le même temps sur VK et sur T6
  (de 1 à 4 %). Les niveaux spécialisés des portages reprennent les formes de la référence : leur groupement autour
  d'elle dit qu'ils la traduisent bien, pas qu'elle est au plafond. Rien n'est dit des neuf autres requêtes.
* **Aucun portage n'est compilé avec un profil.** C# et Java en ont un à l'exécution, par construction ; Go en accepte
  un à la compilation, que le banc n'emploie pas : mesuré à part le 5 décembre, il ne rend rien au portage corrigé
  (1,01).
* **Java est mesuré avec `sun.misc.Unsafe`**, l'outil des moteurs écrits en Java, que le JDK annonce retirer. Avec l'API
  qui le remplace, sa note était de 168 le 29 novembre, et de 210 le lendemain avec `Unsafe`, sur les requêtes d'alors.
* **Java est mesuré par l'OpenJDK 27**, la dernière version publiée. L'OpenJDK 25, mesuré à côté dans la campagne, est à
  1,01 fois son temps au niveau portable et à 0,95 au niveau spécialisé (« Les témoins de la campagne »). Les processus
  de Java reçoivent aussi de la machine des options de diagnostic (`_JAVA_OPTIONS`, `JAVA_TOOL_OPTIONS`), que le lanceur
  n'écarte pas ; elles ne touchent pas le code du banc.
* **Une machine partagée**, quatre cœurs, un seul constructeur, cinq passes d'une traite, un hôte qui change d'un
  démarrage à l'autre et, cette fois, un autre processeur : voir « Ce qui est sûr » et « D'une campagne à l'autre ».
  Elle était agitée : 20,7 % d'écart médian entre les cinq passes d'une cellule. Rien n'est dit du passage à des
  dizaines de cœurs ni de NUMA.
* **Le niveau spécialisé n'est pas de la même étendue partout** : complet pour treize langages, partiel pour C3, Go,
  Java, OxCaml et Haskell, absent pour Fortran et Pascal. Il se compare donc mal d'un langage à l'autre, et il n'entre
  pas dans la note.
* **Une seule requête en virgule flottante**, d'une seule dimension, sur des composantes entières : VK mesure le débit
  du calcul flottant, pas ses arrondis ni ses cas particuliers.
* **Ce que les douze requêtes ne font pas travailler**, et qui pèse dans un moteur d'aujourd'hui : les valeurs nulles
  (aucune colonne n'en a) ; l'exécution plus grande que la mémoire (tout est chargé avant la mesure) ; le semi-structuré
  (JSON, types imbriqués) ; les fonctions de fenêtre, les jointures ASOF, le tri de chaînes ; la compression des chaînes
  (elles sont en clair) ; l'exécution sur ARM (le relevé ne fait que compiler) ; la concurrence à état partagé et sous
  contention ; les latences de queue ; le coût d'un ramasse-miettes quand la mémoire ne peut pas rester hors du tas.
  Hors sujet pour un classement de langages : l'optimiseur, le distribué, le GPU.
* **Un format maison**, simple à décoder dans vingt langages : quatre encodages d'entiers choisis par taille ; ni les
  pages, ni les encodages de chaînes de Parquet.
* **Un cinquième de ClickBench**, et six de ses 43 requêtes : ces temps ne se comparent pas à ceux qu'il publie. Le tri
  et VK ne sont d'aucune des deux suites ; VK emprunte ses vecteurs à SIFT1M.
* **Des repères à leurs réglages par défaut**, dans une version, sur le stockage qu'ils choisissent.

## Vérifier et reproduire

Le garde-fou ne mesure et ne compile rien : il recalcule les rapports et les analyses depuis les mesures brutes, à
l'octet près, vérifie les empreintes des résultats et la cohérence du dépôt.

```bash
sh tools/check.sh
```

Les chaînes de compilation des vingt langages et de leurs témoins, les deux moteurs, FAISS et les données (Ubuntu 24.04,
en root ; environ deux heures et demie et 50 Gio) :

```bash
sh env/install.sh
```

Construire une implémentation, puis vérifier ses douze résultats sur le petit jeu de données, à un fil et à quatre :

```bash
sh olap/c/build.sh
```

```bash
/opt/olap-venv/bin/python olap/tools/check.py olap/c/olap_p small 1 4
```

Mesurer comme la campagne publiée (étalonnage, cinq passes à quatre fils, puis trois à un fil ; sept heures environ ; la
commande reprend une campagne interrompue), puis analyser :

```bash
/opt/olap-venv/bin/python olap/tools/campaign.py run results/ma_campagne --passes=5 --side-passes=3
```

```bash
/opt/olap-venv/bin/python olap/tools/analyze.py results/ma_campagne
```

Mesurer des témoins, dans la campagne (`--impls`, avec les vingt langages et les moteurs) ou dans une campagne à part,
puis en tirer le tableau :

```bash
/opt/olap-venv/bin/python olap/tools/campaign.py run results/mes_temoins --threads=4 --passes=5 \
  --impls=c,c_copy1,c_copy2,c_gcc
```

```bash
/opt/olap-venv/bin/python olap/tools/witness.py results/mes_temoins
```

Mesurer un portage contre ce qu'il était à un commit : sa source d'alors, reprise par git, est construite à part par
son propre `build.sh`. Ici la référence sur VK, contre celle de la campagne publiée :

```bash
/opt/olap-venv/bin/python olap/tools/campaign.py run results/ma_mesure --threads=4 --passes=5 --queries=vk \
  --impls=c,c@5a47402,c_copy1,c_copy2
```

Rapprocher deux campagnes complètes ; réunir celles qui existent :

```bash
/opt/olap-venv/bin/python olap/tools/compare.py results/olap_f results/olap_g
```

```bash
/opt/olap-venv/bin/python olap/tools/pool.py results/olap_c results/olap_d results/olap_e results/olap_f results/olap_g
```

Refaire le relevé de portabilité vers ARM (compilations croisées, rien n'est exécuté ; deux minutes) :

```bash
python3 olap/tools/arm.py
```

## Le dépôt

| Chemin | Contenu |
|---|---|
| [`olap/SPEC.md`](olap/SPEC.md) | spécification commune : contrat d'une implémentation, format des colonnes, primitives, plans physiques, niveaux, liste de contrôle |
| `olap/<langage>/` | les vingt implémentations, chacune avec son `build.sh`. [`olap/c`](olap/c) est la référence ; les dix-neuf portages tiennent une liste de contrôle (`CHECKLIST.md`) : ce qui est fait comme la référence, ce que le langage empêche, ce que le portage a appris |
| `olap/queries/`, `olap/expected/` | les douze requêtes en SQL ; leurs résultats de référence, aux deux échelles |
| [`olap/witness/`](olap/witness) | les témoins : des portages construits autrement, hors classement ; quatre sont mesurés dans la campagne publiée (deux copies de C, C par gcc, Java par l'OpenJDK 25), les autres ont servi aux mesures à part et restent constructibles |
| `olap/tools/` | données (`make_data.py`, `msc.py`), moteurs de référence (`engines.py`), validation (`check.py`), campagne (`campaign.py`), analyse (`analyze.py`), témoins (`witness.py`), campagnes rapprochées (`compare.py`), campagnes réunies (`pool.py`), taille du code (`count.py`), essais de compilation pour ARM (`arm.py`) |
| [`results/olap_g/`](results/olap_g) | la campagne publiée : mesures brutes, étalonnage, empreintes des binaires, rapport, analyse, témoins, rapprochement avec la campagne d'avant, taille du code, relevé ARM |
| [`results/olap_f/`](results/olap_f) | le classement du 1er décembre (v7.4, douze requêtes, trois passes : [`docs/V7.md`](docs/V7.md), 30), avec son rapport et son analyse |
| `results/witness/` à `results/witness11/` | les onze campagnes à part, du 2 au 15 décembre ([`docs/V7.md`](docs/V7.md), 31 à 53) ; les deux dernières, d'après la campagne, ne mesurent que VK |
| `results/pool.md` | les cinq campagnes complètes réunies |
| `results/olap_e/`, `results/chapel_s/` | v7.2, onze requêtes ([`docs/V7.md`](docs/V7.md), 26), et la mesure à part du niveau spécialisé de Chapel (28) |
| `results/olap_d/`, `results/olap_c/` | plus anciennes : v7.1, douze niveaux spécialisés ([`docs/V7.md`](docs/V7.md), 24) ; v7, dix requêtes (21) |
| `results/olap_a/`, `results/olap_b/` | mesures des étapes A (référence C et moteurs) et B (première vague) |
| [`docs/V7.md`](docs/V7.md) | plan daté, puis procès-verbal de chaque étape |
| [`docs/HISTORY.md`](docs/HISTORY.md) | les étapes de la v7, et celles d'avant (v1 à v6.1) avec leur archive |
| `env/`, `tools/` | installation des chaînes et des données (`env/install.sh`), versions relevées (`env/toolchains.txt`), garde-fou (`tools/check.sh`) |
