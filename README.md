# Quels langages servent le mieux le cœur d'un moteur OLAP ?

*Classement mesuré de 20 langages, 1er décembre 2026 ; relu deux fois, corrigé et complété de témoins les 2 et
5 décembre. Douze requêtes (dix de TPC-H et de ClickBench, un grand tri et une recherche de plus proches voisins en
virgule flottante) sont écrites à la main dans chaque langage, selon une même architecture de moteur vectorisé, comme
les écrirait un développeur de moteur : table de hachage maison, arènes, mémoire hors tas, boucles sans vérification. La
note n'est faite que de mesures : le débit sur tous les cœurs de la machine. DuckDB et ClickHouse, sur les mêmes données
et la même machine, donnent un repère absolu ; ils ne sont pas des concurrents. Plan écrit avant les mesures et
procès-verbal de chaque étape : [`docs/V7.md`](docs/V7.md) ; spécification commune : [`olap/SPEC.md`](olap/SPEC.md) ;
l'étude d'avant (v1 à v6.1 : sept noyaux, un code naturel, une grille jugée) : [`docs/HISTORY.md`](docs/HISTORY.md).*

**En bref.** Quatorze langages sur vingt tiennent dans 9 % : écrits selon la même architecture, Odin, C3, C, C++, D,
Swift, Mojo, Chapel, Fortran, Rust, Nim, Ada, Zig et Julia donnent à peu près le même moteur. À cette échelle, le
compilateur pèse autant que le langage, et la mesure presque autant : la même source de C compilée par gcc au lieu de
clang perd 8 %, soit tout ce qui sépare le troisième du quatorzième ; Zig compilé par sa version stable, qui coupe un
vectoriseur, perd 8 % aussi ; et deux copies du même binaire de C, mesurées comme deux langages de plus, s'écartent déjà
de C de 2 % sur la note et de 15 % sur une requête. Les six autres langages sont derrière, à 1,3 à 1,7 fois le temps du
premier. Le vectoriseur en fait une part, que des témoins chiffrent : C privé du sien perd 24 %, soit de 41 à 62 % du
retard de C#, Go, Pascal, Java et OxCaml. Il fait l'essentiel de leur écart sur deux requêtes, le calcul d'expressions
et le produit scalaire, et presque rien sur les dix autres, où ils restent de 16 à 41 % derrière C. Le ramasse-miettes,
lui, n'entre pas en jeu : toute la mémoire des données est hors du tas. Et l'un des six n'y était pour rien : compilé
par la version de développement de Free Pascal et par LLVM, puis profilé et réglé pour eux, Pascal est mesuré à part au
temps de C. Sa 18e place était celle d'un compilateur de 2021. Java et C#, profilés à leur tour et réglés, gagnent 9 et
7 %, mesurés à part, et pas une place : leur écart est d'abord celui de leur compilateur. Le décodage qu'ils y ont reçu,
porté le même jour en OxCaml, lui rend de 10 à 12 % sur deux requêtes et le laisse dernier ; en Go, il ne passe pas le
seuil fixé d'avance, et il en est retiré. Profilés en entier à leur tour, Go gagne 13 % sur une requête et OxCaml 7 %
sur trois, mesurés à part : pas une place non plus.

**Depuis la publication du 1er décembre** ([`docs/V7.md`](docs/V7.md), 30). Une relecture extérieure, vérifiée
point par point (31 et 32), a trouvé cinq affirmations fausses ou trop larges, deux défauts du protocole et trois
témoins manquants. Les affirmations sont corrigées : Zig est mesuré par sa version de développement, et c'est dit ;
une option de Go coupe les vérifications de bornes ; son paquet vectoriel n'est pas réservé à x86 ; les vecteurs
de Haskell ont la multiplication-addition fusionnée et les permutations, et son produit scalaire spécialisé a été
récrit avec ; HotSpot a un vectoriseur. Le protocole est corrigé pour la suite, et ce que ses défauts ont changé
ici est mesuré : le temps de Java sur une requête, sans effet sur son rang. Huit témoins ont été mesurés à part.
L'incertitude est recalculée par un tirage apparié, qui garde l'ordre et sépare un étage de plus. Deux tableaux
s'ajoutent : les quatre campagnes réunies, et un classement au meilleur niveau de chaque langage.

**Seconde relecture, 5 décembre** ([`docs/V7.md`](docs/V7.md), 33 et 34). Elle a trouvé deux portages à qui manquait ce
que la référence a. En Go, trois fonctions appelées une fois par ligne n'étaient pas intégrées en ligne : récrites,
elles rendent 7 % au portage, aux deux niveaux (17 % sur T18, 22 % sur C4). En Haskell, LLVM n'a jamais su pour quel
processeur il compilait ; l'essai et le témoin qui disaient que cela ne changeait rien ne passaient leurs options qu'au
générateur de code, et sont rétractés. La construction corrigée rend 13 % sur T1, et rien de mesurable sur la note. Le
vectoriseur expérimental d'OxCaml, regardé de près, ne change que douze instructions : rien non plus. Ces mesures sont à
part, sur une autre machine que la campagne : **le classement publié n'est pas retouché**, et les deux portages corrigés
entreront dans la prochaine campagne. Trois textes changent ici : le tableau donne le rang de chaque langage à son
meilleur niveau à côté du rang publié ; le « rang plausible » dit ce qu'il ne couvre pas ; les limites de Pascal sont
dites pour ce qu'elles sont, celles de Free Pascal 3.2.2.

**Free Pascal de développement et intégration en ligne, 5 décembre** ([`docs/V7.md`](docs/V7.md), 35 à 37). Deux
vérifications de plus, demandées par l'auteur. L'intégration en ligne des appels chauds, qui manquait à Go, ne manque ni
à Java, ni à C#, ni à OxCaml : un seul appel par ligne reste en Java, sans coût mesurable, et un attribut oublié en C#
rend 5 % sur une requête, rien sur la note. Et la version de développement de Free Pascal, que la seconde relecture
demandait d'essayer : par son générateur de code LLVM, le portage Pascal prend 0,73 fois son temps d'avant, et 0,19 fois
sur VK. Sa 18e place était celle de Free Pascal 3.2.2 et de son générateur natif, pas celle du langage. Le portage se
compile maintenant par cette version, par exception comme Zig, et la prochaine campagne le mesurera ainsi. Deux défauts
de l'outil de mesure, trouvés en chemin, sont corrigés : voir « Comment c'est mesuré ». **Le classement publié, lui,
n'est toujours pas retouché.**

**Pascal au temps de C, 6 décembre** ([`docs/V7.md`](docs/V7.md), 38 et 39). Trois suites, à la demande de l'auteur. Le
portage Pascal, jamais profilé jusque-là, l'a été : il perdait son temps en quatre endroits que les temps seuls ne
montraient pas. Réglé, et compilé par le clang du banc, il prend 0,87 fois son temps de la veille, soit 0,99 fois le
temps de C ; sa note transposée le mettrait à la 5e place. Les binaires de Go et de C# n'embarquent plus l'identifiant
du commit. Java par GraalVM ne gagne rien (1,01 au niveau portable, 1,95 au niveau spécialisé), et l'OpenJDK 25 est à
0,98 fois le temps du 27 que le banc emploie. **Le classement publié n'est toujours pas retouché**, mais il ne dit plus
la place de Pascal. Des cinq portages restés derrière, deux n'avaient jamais été profilés, Java et C# : c'est l'objet du
lendemain.

**Java et C# profilés, 7 décembre** ([`docs/V7.md`](docs/V7.md), 40 et 41). À la demande de l'auteur, qui garde
l'OpenJDK 27 pour Java. Le profil trouve en Java des vérifications de bornes et des registres débordés dans deux
boucles, en C# des écritures que son compilateur à la volée compile mal, et dans les deux un décodage scalaire qui sort
une valeur à la fois. Réglés, Java prend 0,91 fois son temps de la veille et C# 0,93, mesurés à part ; sur le filtre
sélectif, les deux rejoignent C. Aucun ne change de place : sans le produit scalaire, que leurs compilateurs ne
vectorisent pas, ils sont à 1,26 et 1,17 fois le temps de C. **Le classement publié n'est toujours pas retouché.**

**Le même décodage en OxCaml et en Go, 7 décembre** ([`docs/V7.md`](docs/V7.md), 42 et 43). À la demande de l'auteur, et
le décodage seul : ces deux portages n'ont pas eu le profil entier de Java et de C#. OxCaml y gagne : T1 à 0,90 fois son
temps et T6 à 0,88, mesurés à part, 0,98 sur les douze requêtes ; il reste dernier. En Go, écrire deux valeurs à la fois
ne gagne rien, et des tables rendent 8 % sur T1 : sur T1 et T6 ensemble, 2,5 %, moins que l'écart de deux copies de C
(3,0 %). La règle fixée avant la mesure retire ce réglage, et le portage de Go est revenu à son code. **Le classement
publié n'est toujours pas retouché.**

**Go et OxCaml profilés en entier, 7 décembre** ([`docs/V7.md`](docs/V7.md), 44 et 45). À la demande de l'auteur : c'est
ce qui manquait à ces deux portages pour être à réglage égal avec Java et C#. Le profil des douze requêtes trouve peu.
En Go, une boucle : l'agrégation de T1, lue par adresse, rend 13 % sur cette requête, mesurée à part, et rien sur la
note. En OxCaml, cinq écritures : T1, T6 et le tri y gagnent 6 à 7 % chacun, les douze requêtes 2 % ; il reste dernier.
Les deux réglages passent la règle fixée avant la mesure, et restent. Les cinq derniers du classement publié ont
maintenant tous eu leur profil : Pascal en est sorti par son compilateur, et ce qui sépare encore de C les quatre autres
est ce que le leur ne fait pas. **Le classement publié n'est toujours pas retouché.**

## Le classement

| Rang | Rang au meilleur niveau | Langage | Débit, portable, 4 fils | Temps rapporté au premier | Rang plausible | Devance le suivant | Étage | Portable, 1 fil | Spécialisé, 4 fils | Spécialisé, 1 fil |
|---:|---:|---|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | 9 | Odin | 325 | 1,00 | 1 à 6 | 46 % | 1 | 81 | 426 | 111 |
| 2 | 13 | C3 | 323 | 1,01 | 1 à 5 | 48 % | 1 | 82 | 401 | 104 |
| 3 | 5 | C | 322 | 1,01 | 1 à 4 | 66 % | 1 | 81 | 433 | 113 |
| 4 | 3 | C++ | 321 | 1,01 | 1 à 5 | 90 % | 1 | 83 | 436 | 111 |
| 5 | 2 | D | 317 | 1,03 | 3 à 7 | 86 % | 1 | 81 | 439 | 111 |
| 6 | 4 | Swift | 315 | 1,03 | 5 à 10 | 64 % | 1 | 79 | 434 | 111 |
| 7 | 8 | Mojo | 314 | 1,04 | 5 à 11 | 59 % | 1 | 80 | 428 | 110 |
| 8 | 1 | Chapel | 311 | 1,04 | 5 à 11 | 56 % | 1 | 78 | 448 | 114 |
| 9 | 15 | Fortran | 311 | 1,04 | 6 à 11 | 65 % | 1 | 77 |  |  |
| 10 | 6 | Rust | 310 | 1,05 | 7 à 12 | 43 % | 1 | 77 | 433 | 111 |
| 11 | 7 | Nim | 309 | 1,05 | 7 à 12 | 97 % | 1 | 78 | 428 | 111 |
| 12 | 11 | Ada | 304 | 1,07 | 11 à 14 | 29 % | 1 | 76 | 414 | 108 |
| 13 | 10 | Zig | 304 | 1,07 | 11 à 13 | 93 % | 1 | 76 | 424 | 111 |
| 14 | 12 | Julia | 298 | 1,09 | 13 à 14 | 100 % | 1 | 78 | 411 | 110 |
| 15 | 19 | Haskell | 252 | 1,29 | 15 à 15 | 100 % | 2 | 64 | 292 | 73 |
| 16 | 14 | C# | 227 | 1,43 | 16 à 16 | 100 % | 3 | 58 | 365 | 96 |
| 17 | 16 | Go | 217 | 1,50 | 17 à 17 | 100 % | 4 | 55 | 303 | 78 |
| 18 | 20 | Pascal | 205 | 1,59 | 18 à 19 | 93 % | 5 | 52 |  |  |
| 19 | 18 | Java | 197 | 1,65 | 18 à 19 | 97 % | 5 | 53 | 293 | 78 |
| 20 | 17 | OxCaml | 188 | 1,72 | 20 à 20 |  | 6 | 47 | 294 | 76 |
| | | *DuckDB* | *119* | | | | | *34* | | |
| | | *ClickHouse* | *84* | | | | | *22* | | |

* **Débit** : millions de lignes de la table de faits traitées par seconde (pour VK, de couples d'une requête et
  d'un vecteur), en moyenne géométrique des douze requêtes ; quatre fils, niveau portable (la source n'emploie ni
  types vectoriels ni intrinsèques). C'est la note : elle fixe l'ordre.
* **Rang au meilleur niveau** : le rang du langage quand chacun est pris à son meilleur niveau, le spécialisé s'il
  en a un, le portable sinon (« Classement au meilleur niveau », plus bas). Haskell devant C#, et Pascal devant
  Java et OxCaml, ne valent qu'au niveau portable : au meilleur niveau, C# est 14e, OxCaml 17e, Java 18e, Haskell
  19e et Pascal 20e.
* **Rang plausible** : du 5e au 95e centile du rang sur 20 000 variantes ; une variante retire au sort les passes de
  chaque requête, les mêmes pour tous les langages, puis les poids des requêtes. Il ne couvre que cela : le bruit des
  passes et le choix des poids. Il ne dit rien de la qualité d'un portage ni du choix d'une chaîne de compilation, qui
  déplacent davantage : un choix d'interface a fait passer Java de 1,65 à 1,37 fois le temps de C
  ([`docs/V7.md`](docs/V7.md), 24) ; trois appels intégrés en ligne rendent 7 % à Go, qui passerait devant C# ; un autre
  compilateur, puis un profil, mettent Pascal au temps de C : il passerait de la 18e à la 5e place ; un profil rend 9 %
  à Java et 7 % à C#, sans les déplacer (mesures à part : « Seconde relecture », « Free Pascal de développement »,
  « Pascal au temps de C » et « Java et C# après un profil », plus bas). « 15 à 15 » dit que les passes ne déplacent pas
  Haskell, pas que sa place est sûre.
* **Devance le suivant** : la part des variantes où le langage a une meilleure note que celui de la ligne suivante.
* **Étage** : deux étages ne sont séparés que si chaque langage du premier devance chaque langage du second dans
  95 % des variantes au moins. Seul l'ordre des étages est établi.
* **Spécialisé** : mêmes plans, avec le SIMD explicite (AVX-512 ; AVX2 pour OxCaml), le préchargement et les
  écritures non temporelles ; écrit pour dix-huit langages, chacun avec ce qu'il sait écrire.
* **Zig** est mesuré par sa version de développement (0.18.0-dev.1298), les dix-neuf autres par une version
  publiée : depuis la 0.16.0, les versions stables de Zig coupent le vectoriseur de boucles de LLVM, pour
  contourner une régression que la 0.18 lève. Ce que la version stable donne est mesuré à part : voir « Les
  témoins ».
* **Pascal** est mesuré ici par Free Pascal 3.2.2 (2021) et son générateur de code natif. Depuis, le portage se compile
  par la version de développement (3.3.1), son générateur de code LLVM et le clang du banc, par exception comme Zig, et
  il a été réglé pour eux : mesuré à part, il prend 0,64 fois son temps d'ici, soit le temps de C. La prochaine campagne
  le mesurera ainsi : voir « Free Pascal de développement » et « Pascal au temps de C ».
* *En italique* : les deux moteurs de référence, hors classement.

### Ce qui est sûr, et ce qui ne l'est pas

* **Six étages** : les quatorze premiers ; Haskell, à 1,29 fois le temps du premier ; C#, à 1,43 ; Go, à 1,50 ;
  Pascal et Java, à 1,59 et 1,65 ; OxCaml, à 1,72. Le tirage apparié en sépare un de plus que le tirage d'avant, qui
  laissait OxCaml avec Pascal et Java ([`docs/V7.md`](docs/V7.md), 32).
* **Pascal et Java ne sont pas départagés**, et pas seulement par les variantes (Pascal devant dans 93 %). Le temps
  publié de Java sur C36 n'est pas un temps établi (voir « Comment c'est mesuré ») : au temps établi, sa note passe de
  197 à 203, celle de Pascal étant de 205. Leur écart, 1 %, est sous le plancher de bruit de la mesure. Avec sa nouvelle
  chaîne de compilation et son portage réglé, Pascal quitterait cet étage pour le premier (« Pascal au temps de C »).
* **Dans le premier étage, pas de coupure.** 9 % séparent Odin de Julia. Julia ferme l'étage : onze des treize
  autres la devancent dans 95 % des variantes au moins ; Ada dans 78 %, Zig dans 93 %. Entre les quatre premiers,
  rien n'est établi : Odin devance C3 dans 46 % des variantes, et C dans 44 %.
* **Le plancher de bruit.** Deux copies du binaire de C, construites sous d'autres noms et mesurées à part comme
  deux langages de plus, sont à 1,01 et 1,02 fois le temps de C en moyenne géométrique, et à 1,07 et 1,15 sur T1
  (« Les témoins »). Dans le classement, onze langages sont à moins de 5 % du premier : leurs écarts d'une ligne à
  la suivante sont de cet ordre.
* **L'ordre du premier étage ne se lit pas dans une campagne.** D'une campagne à la suivante, Odin passe de la 4e à
  la 1re place, C3 de la 6e à la 2e, C de la 1re à la 3e, D de la 2e à la 5e, Chapel de la 5e à la 8e. VK n'y est
  pour rien : sans elle, ces cinq langages sont 1er, 2e, 3e, 6e et 9e. Il se lit mieux dans les quatre campagnes
  réunies : voir ci-dessous.
* **Les rapports entre langages dépendent du démarrage de la machine.** La machine virtuelle a deux comportements, fixés
  à son démarrage ; sur neuf démarrages observés, cinq de l'un et quatre de l'autre. La campagne précédente était dans
  le premier, celle-ci est dans le second, la campagne des témoins de nouveau dans le premier. La recherche de
  sous-chaîne (C20) dure ici 186 ms pour le binaire portable de C à quatre fils, et 114 dans la campagne précédente ;
  Java, Haskell et Go y sont ici devant C (0,83, 0,79 et 0,88 fois son temps), et ne le sont plus dans les deux autres
  (1,08, 0,99 et 1,19 ; puis 1,14, 1,01 et 1,29). C20 n'est pas seule. Entre les deux campagnes précédentes, C et treize
  autres langages avaient les mêmes binaires portables (pour C# et Java, les mêmes sources : leur empreinte n'était que
  celle d'un lanceur), et 17 des 143 rapports à C de ces treize avaient changé de plus de 10 % ; pour 14 de ces 17,
  cette campagne est plus près de celle du même comportement. T1 en Java : 2,89 fois le temps de C, puis 2,34, 2,95 ici,
  et 2,46 dans la campagne des témoins. Ni les binaires, ni les données, ni le processeur annoncé ne l'expliquent ;
  reste l'hôte, que la machine virtuelle ne voit pas ([`docs/V7.md`](docs/V7.md), 26, point 6, 30 et 32).
* **Le bruit.** Entre deux passes, le temps d'une même cellule varie de 7,6 % en médiane, et de plus de 18,2 % une
  fois sur dix : la machine est partagée. À quatre fils, 58 % de cette variance est commune aux cellules d'une même
  requête mesurées dans la même passe : c'est l'état de la machine, pas un écart entre langages, et les variantes
  tirent donc les mêmes passes pour tous. Elles rééchantillonnent trois passes faites d'une traite ; elles ne
  disent rien d'un autre jour ni d'une autre machine.

### Quatre campagnes réunies

| Langage | `olap_c` | `olap_d` | `olap_e` | `olap_f` | Réunies | Intervalle | Étendue des campagnes |
|---|---:|---:|---:|---:|---:|---|---|
| C3 | 1,01 | 1,01 | 1,04 | 0,99 | 1,01 | 0,99 à 1,02 | 0,99 à 1,04 |
| Odin | 1,04 | 1,00 | 1,03 | 0,99 | 1,01 | 0,99 à 1,03 | 0,99 à 1,04 |
| D | 1,02 | 1,03 | 1,02 | 1,02 | 1,02 | 1,00 à 1,04 | 1,02 à 1,03 |
| C++ | 1,03 | 1,02 | 1,03 | 1,01 | 1,02 | 1,00 à 1,04 | 1,01 à 1,03 |
| Chapel | 1,03 | 1,03 | 1,04 | 1,03 | 1,03 | 1,01 à 1,05 | 1,03 à 1,04 |
| Mojo | 1,04 | 1,04 | 1,06 | 1,03 | 1,04 | 1,02 à 1,06 | 1,03 à 1,06 |
| Swift | 1,07 | 1,05 | 1,05 | 1,02 | 1,05 | 1,02 à 1,07 | 1,02 à 1,07 |
| Rust | 1,07 | 1,06 | 1,05 | 1,03 | 1,05 | 1,03 à 1,07 | 1,03 à 1,07 |
| Zig | 1,05 | 1,05 | 1,10 | 1,05 | 1,06 | 1,04 à 1,08 | 1,05 à 1,10 |
| Fortran | 1,07 | 1,08 | 1,05 | 1,05 | 1,06 | 1,04 à 1,09 | 1,05 à 1,08 |
| Nim | 1,08 | 1,06 | 1,06 | 1,06 | 1,06 | 1,04 à 1,08 | 1,06 à 1,08 |
| Ada | 1,08 | 1,09 | 1,10 | 1,06 | 1,08 | 1,06 à 1,10 | 1,06 à 1,10 |
| Julia | 1,12 | 1,10 | 1,13 | 1,10 | 1,11 | 1,09 à 1,13 | 1,10 à 1,13 |
| Haskell | 1,19 | 1,18 | 1,22 | 1,18 | 1,19 | 1,17 à 1,21 | 1,18 à 1,22 |
| C# | 1,18 | 1,21 | 1,25 | 1,22 | 1,22 | 1,19 à 1,24 | 1,18 à 1,25 |
| Go | 1,29 | 1,29 | 1,30 | 1,28 | 1,29 | 1,27 à 1,31 | 1,28 à 1,30 |
| Pascal | 1,37 | 1,36 | 1,40 | 1,34 | 1,37 | 1,34 à 1,39 | 1,34 à 1,40 |
| Java |  | 1,39 | 1,47 | 1,45 | 1,44 | 1,39 à 1,48 | 1,39 à 1,47 |
| OxCaml | 1,54 | 1,49 | 1,56 | 1,49 | 1,52 | 1,49 à 1,55 | 1,49 à 1,56 |

Temps rapporté à celui de C, niveau portable, quatre fils, sur les dix requêtes que les quatre campagnes complètes
ont toutes (du 29 novembre au 1er décembre ; trois dans un comportement de la machine, une dans l'autre ; les
portages ont changé de l'une à l'autre). L'intervalle retire au sort les campagnes, puis les passes.

* **Réunies, les campagnes rangent le premier étage.** Les rapports à C y sont stables : D 1,02 ou 1,03 dans les
  quatre, Go de 1,28 à 1,30, Julia de 1,10 à 1,13. C3 et Odin ne se séparent pas de C (1,01 ; l'intervalle contient
  1,00) ; D et C++ sont à la limite (1,02, de 1,00 à 1,04) ; Chapel, Mojo, Swift et Rust sont à 3 à 5 % ; Zig,
  Fortran et Nim à 6 % ; Ada à 8 % ; Julia à 11 %, de 9 à 13.
* **Derrière, les six mêmes dans le même ordre** : Haskell 1,19, C# 1,22, Go 1,29, Pascal 1,37, Java 1,44, OxCaml
  1,52. Haskell et C# y sont proches (1,19 et 1,22, des intervalles qui se recouvrent) : c'est VK, absente de ces
  dix requêtes, qui les écarte dans le classement.
* **Ce que ce tableau ne dit pas.** Il n'a ni le tri ni VK, que les premières campagnes n'avaient pas. Il est
  rapporté à C, dont le temps bouge aussi. Et quatre campagnes sont peu : l'intervalle dit ce qu'elles ont de
  commun, pas ce que donnerait une cinquième.

## Ce qui sépare les langages

Temps de chaque requête rapporté à celui de C, niveau portable, quatre fils ; au-dessous de 1,00, le langage est
plus rapide que C.

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Plus grand écart |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Odin | 0,99 | 1,03 | 0,99 | 0,96 | 0,99 | 1,03 | 1,03 | 0,98 | 0,88 | 0,98 | 1,00 | 1,04 | 0,99 | VK : 1,04 |
| C3 | 1,04 | 0,94 | 1,00 | 0,99 | 0,99 | 1,08 | 1,01 | 0,97 | 0,97 | 0,98 | 0,98 | 1,02 | 1,00 | C4 : 1,08 |
| C | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 |  |
| C++ | 1,07 | 0,97 | 1,02 | 1,00 | 0,99 | 1,00 | 0,99 | 1,02 | 0,95 | 1,03 | 1,05 | 0,95 | 1,00 | T1 : 1,07 |
| D | 1,04 | 1,11 | 0,99 | 1,00 | 1,01 | 1,02 | 0,95 | 1,03 | 0,98 | 1,08 | 1,02 | 0,98 | 1,02 | T6 : 1,11 |
| Swift | 1,13 | 1,04 | 0,97 | 1,01 | 0,98 | 1,05 | 0,97 | 1,06 | 1,08 | 1,01 | 0,95 | 1,03 | 1,02 | T1 : 1,13 |
| Mojo | 1,09 | 1,21 | 1,00 | 1,01 | 0,94 | 0,98 | 1,01 | 1,07 | 0,84 | 1,08 | 1,09 | 1,04 | 1,03 | T6 : 1,21 |
| Chapel | 1,28 | 1,07 | 1,01 | 1,02 | 1,04 | 0,97 | 1,00 | 0,99 | 1,02 | 1,01 | 0,95 | 1,08 | 1,03 | T1 : 1,28 |
| Fortran | 1,11 | 1,01 | 1,09 | 1,09 | 0,91 | 1,00 | 1,11 | 0,91 | 0,96 | 1,15 | 1,12 | 0,98 | 1,03 | C33 : 1,15 |
| Rust | 1,02 | 1,06 | 1,02 | 0,99 | 1,01 | 1,00 | 1,00 | 1,02 | 1,07 | 1,07 | 1,05 | 1,14 | 1,04 | VK : 1,14 |
| Nim | 1,13 | 1,05 | 1,03 | 1,11 | 0,98 | 1,04 | 1,08 | 1,05 | 0,98 | 1,09 | 1,04 | 0,93 | 1,04 | T1 : 1,13 |
| Ada | 1,10 | 1,33 | 1,02 | 1,02 | 1,01 | 1,04 | 1,07 | 0,88 | 1,07 | 1,03 | 1,09 | 1,09 | 1,06 | T6 : 1,33 |
| Zig | 1,09 | 1,06 | 1,02 | 1,04 | 1,08 | 1,03 | 1,11 | 0,95 | 1,03 | 1,15 | 1,02 | 1,16 | 1,06 | VK : 1,16 |
| Julia | 1,22 | 1,19 | 1,07 | 1,03 | 0,96 | 1,06 | 1,06 | 1,05 | 0,95 | 1,08 | 1,30 | 1,07 | 1,08 | C36 : 1,30 |
| Haskell | 1,82 | 0,97 | 1,05 | 1,12 | 0,99 | 1,14 | 1,41 | 1,22 | 0,79 | 1,23 | 1,26 | 3,66 | 1,27 | VK : 3,66 |
| C# | 1,90 | 1,34 | 1,16 | 1,27 | 1,08 | 1,31 | 1,16 | 1,07 | 1,10 | 1,03 | 1,10 | 8,16 | 1,42 | VK : 8,16 |
| Go | 1,80 | 1,25 | 1,17 | 1,41 | 1,14 | 1,47 | 1,31 | 1,08 | 0,88 | 1,34 | 1,32 | 8,32 | 1,48 | VK : 8,32 |
| Pascal | 1,82 | 1,41 | 1,23 | 1,34 | 1,31 | 1,27 | 1,52 | 1,15 | 1,04 | 1,33 | 1,50 | 9,06 | 1,57 | VK : 9,06 |
| Java | 2,95 | 1,62 | 1,32 | 1,40 | 1,25 | 1,28 | 1,33 | 1,13 | 0,83 | 1,37 | 2,11 | 7,06 | 1,63 | VK : 7,06 |
| OxCaml | 2,22 | 1,73 | 1,39 | 1,42 | 1,27 | 1,28 | 1,56 | 1,29 | 1,19 | 1,51 | 1,50 | 9,24 | 1,71 | VK : 9,24 |

* **Le calcul d'expressions départage d'abord.** T1 décode six colonnes, calcule trois expressions par ligne et agrège :
  de 0,99 à 1,28 fois le temps de C dans le premier étage ; de 1,80 à 2,95 pour les six langages dont le compilateur ne
  vectorise pas ces boucles. C lui-même, privé de ses vectoriseurs, y est à 1,80 (« Les témoins »). « Ne vectorise pas
  ces boucles » ne veut pas dire « ne vectorise rien » : HotSpot a un vectoriseur, et le couper coûte encore 14 % à Java
  sur T1 ; il ne prend ni le produit scalaire de VK, ni le décodage. Pascal n'est de ces six que par le générateur natif
  de Free Pascal : compilé par LLVM puis réglé, mesuré à part, il est sur T1 à 0,98 fois le temps de C. Java et C#,
  réglés et mesurés à part, y passent de 2,33 et 1,76 fois le temps de C à 1,55 et 1,63 : plus de la moitié du retard de
  Java sur T1 tenait à l'écriture de son portage. Go et OxCaml, profilés ensuite et mesurés à part eux aussi, y passent
  de 1,66 et 1,83 à 1,45 et 1,61.
* **T6, le filtre sélectif, tient au décodage.** De 0,94 (C3) à 1,33 (Ada) dans le premier étage ; 0,97 pour Haskell,
  dont les routines engendrées, en ligne droite, sont vectorisées par LLVM ; 1,25 pour Go, 1,34 pour C#, 1,41 pour
  Pascal, 1,62 pour Java, 1,73 pour OxCaml. Réglés et mesurés à part, C# et Java y sont au temps de C (1,01 et 1,04),
  comme Pascal (0,94).
* **Les tables et les partitions départagent peu** les quatorze premiers (T9, T18, C4, C16 : de 0,88 à 1,11). Elles
  coûtent de 1,08 à 1,47 à Go, de 1,15 à 1,34 à Pascal, de 1,28 à 1,42 à OxCaml, de 1,13 à 1,40 à Java. Pour Go, une
  part tenait au portage : ses insertions n'étaient pas intégrées en ligne, et la correction lui rend 17 % sur T18 et
  22 % sur C4 (« Seconde relecture »).
* **Le tri ne départage presque personne.** TS : de 0,91 (Fortran) à 1,08 (Zig) dans le premier étage ; Haskell
  (0,99) y est au niveau de C ; C# 1,08, Go 1,14, Java 1,25, OxCaml 1,27, Pascal 1,31.
* **Les agrégations par chaîne** (C12, C33) coûtent de 1,23 à 1,56 à Haskell, Go, Pascal, OxCaml et Java ; C# y reste
  près de C (1,16 et 1,03).
* **La recherche de sous-chaîne** (C20) : de 0,84 (Mojo) à 1,08 (Swift) dans le premier étage ; Haskell 0,79, Java
  0,83, Go 0,88, Pascal 1,04, C# 1,10, OxCaml 1,19. Ces rapports dépendent du démarrage de la machine : voir « Ce
  qui est sûr ».
* **C36 dure 7 ms** à quatre fils : elle mesure surtout le lancement des fils et, pour Java et Julia (1,30), la
  compilation à la volée. Le 2,11 de Java n'est pas un temps établi : c'est 1,52 une fois l'échauffement fini
  (« Comment c'est mesuré »).
* **VK, le produit scalaire en virgule flottante**, écarte plus que toutes les autres : voir ci-dessous.

### Ce que la virgule flottante change

| Langage | Rang | Rang sans VK | Débit sans VK | Temps rapporté au premier, sans VK | VK, portable, 4 fils | VK, portable, 1 fil | VK, spécialisé, 4 fils | VK, spécialisé, 1 fil |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Odin | 1 | 1 | 305 | 1,00 | 1,04 | 1,08 | 1,03 | 1,02 |
| C3 | 2 | 2 | 302 | 1,01 | 1,02 | 0,98 | 1,00 | 1,04 |
| C | 3 | 3 | 300 | 1,01 | 1,00 | 1,00 | 1,00 | 1,00 |
| C++ | 4 | 4 | 298 | 1,02 | 0,95 | 1,00 | 0,97 | 1,03 |
| D | 5 | 6 | 294 | 1,03 | 0,98 | 1,08 | 0,98 | 1,00 |
| Swift | 6 | 5 | 295 | 1,03 | 1,03 | 1,06 | 1,07 | 1,11 |
| Mojo | 7 | 7 | 293 | 1,04 | 1,04 | 1,11 | 1,01 | 1,04 |
| Chapel | 8 | 9 | 292 | 1,04 | 1,08 | 1,11 | 0,97 | 1,04 |
| Fortran | 9 | 10 | 289 | 1,05 | 0,98 | 1,11 |  |  |
| Rust | 10 | 8 | 292 | 1,04 | 1,14 | 1,23 | 1,05 | 1,09 |
| Nim | 11 | 12 | 286 | 1,07 | 0,93 | 0,95 | 0,97 | 1,05 |
| Ada | 12 | 13 | 285 | 1,07 | 1,09 | 1,12 | 1,02 | 1,07 |
| Zig | 13 | 11 | 286 | 1,07 | 1,16 | 1,16 | 1,06 | 1,10 |
| Julia | 14 | 14 | 278 | 1,10 | 1,07 | 1,12 | 1,04 | 1,09 |
| Haskell | 15 | 15 | 259 | 1,17 | 3,66 | 3,81 | 1,60 | 1,70 |
| C# | 16 | 16 | 248 | 1,23 | 8,16 | 8,84 | 1,13 | 1,24 |
| Go | 17 | 17 | 237 | 1,29 | 8,32 | 8,37 | 1,44 | 1,33 |
| Pascal | 18 | 18 | 224 | 1,36 | 9,06 | 9,75 |  |  |
| Java | 19 | 19 | 210 | 1,45 | 7,06 | 7,05 | 1,44 | 1,26 |
| OxCaml | 20 | 20 | 205 | 1,49 | 9,24 | 10,22 | 1,61 | 1,76 |

* **VK écarte les langages plus qu'aucune autre requête.** Son noyau est un produit scalaire de 128 composantes en
  simple précision, que la référence écrit au niveau portable avec seize accumulateurs. Dans quatorze langages, le
  compilateur le vectorise : de 0,93 (Nim) à 1,16 (Zig) fois le temps de C. Dans les six autres, non : Haskell est à
  3,66 (LLVM n'y assemble que des registres de deux composantes, sans fusionner la multiplication et l'addition),
  Java à 7,1, C# à 8,2, Go à 8,3, Pascal à 9,1, OxCaml à 9,2. Sur les onze autres requêtes, le plus grand écart à C
  est de 2,95 (Java sur T1).
* **Le niveau spécialisé referme presque tout l'écart** : C# y est à 1,13 fois le temps de C, Go et Java à 1,44,
  Haskell à 1,60, OxCaml à 1,61. Les vecteurs explicites donnent à ces langages ce que leur compilateur ne fait pas
  seul ; OxCaml s'arrête à 256 bits. Le temps de Haskell tenait au portage, pas au langage : son produit scalaire
  ignorait la multiplication-addition fusionnée et les permutations que GHC offre. Récrit avec elles et mesuré à
  part, il est à 1,10 fois le temps de C.
* **Dans la note, elle creuse le retard des six derniers sans changer leur ordre.** Sans VK, Haskell est à 1,17 fois
  le temps du premier ; avec elle, à 1,29. C# passe de 1,23 à 1,43, Go de 1,29 à 1,50, Pascal de 1,36 à 1,59, Java
  de 1,45 à 1,65, OxCaml de 1,49 à 1,72 : cette requête sur douze fait du quart (Java) aux deux cinquièmes (C#) de
  leur retard. Parmi les quatorze premiers, elle ne déplace personne de plus de deux rangs, et l'écart du groupe
  est le même sans elle (10 %) qu'avec elle (9 %).
* **Le niveau portable n'y est pas écrit sans connaître son compilateur.** Seize accumulateurs écrits d'un seul tenant
  suffisent à C, C++, Nim, Fortran et Ada. Rust et Zig en prennent huit, avec l'opération fusionnée de leur
  bibliothèque ; Julia annote la boucle (`@simd`) ; D, Odin, Swift, Chapel, C3 et Mojo écrivent d'abord les seize voies
  en mémoire, puis les réduisent. Écrits comme la référence, ces neuf langages prenaient de 1,3 à 3,5 fois leur temps
  d'aujourd'hui. La règle admet ces formes, aucune ne nommant une instruction ([`olap/SPEC.md`](olap/SPEC.md), 4.9) ;
  « portable » veut donc dire « sans SIMD explicite », pas « écrit une fois pour tous les compilateurs ». Haskell bute
  sur la même cause que D, Odin, Swift et Chapel, sans leur remède. L'essai du 1er décembre qui le disait était fait
  avec un LLVM réglé pour un processeur de base, et ne prouvait rien ; refait le 5 décembre avec LLVM réglé pour la
  machine, il donne la même réponse : l'écriture en deux temps y prend de 1,6 à 2,3 fois le temps de l'écriture
  actuelle, seize accumulateurs 1,5 fois (« Seconde relecture »). Pascal, depuis qu'il se compile par LLVM, prend la
  forme en deux temps lui aussi, avec l'opération fusionnée de sa bibliothèque et la requête copiée dans un tableau
  local : VK y passe de 9,1 à 1,14 fois le temps de C, mesuré à part.
* **Les résultats ne dépendent pas de l'ordre des additions** : les composantes de SIFT1M sont de petits entiers, et
  toute somme partielle est exacte en simple précision. VK mesure le débit du calcul flottant, pas ses arrondis.

### Les témoins : ce que pèsent la mesure, le vectoriseur et le compilateur

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,07 | 0,99 | 1,04 | 1,05 | 1,01 | 0,97 | 1,03 | 1,01 | 1,06 | 0,97 | 0,97 | 1,01 | 1,01 | 0,99 à 1,04 |
| C, copie 2 | C | 1,15 | 1,00 | 0,95 | 0,98 | 1,00 | 1,05 | 1,04 | 1,07 | 1,03 | 0,96 | 1,00 | 1,00 | 1,02 | 0,99 à 1,06 |
| C sans vectoriseur | C | 1,80 | 1,05 | 1,02 | 0,97 | 1,04 | 0,98 | 1,05 | 1,02 | 1,01 | 1,01 | 1,03 | 6,37 | 1,24 | 1,23 à 1,26 |
| C par gcc 16 | C | 1,26 | 1,14 | 1,00 | 0,98 | 1,01 | 1,05 | 1,02 | 1,02 | 0,93 | 0,90 | 1,07 | 1,76 | 1,08 | 1,05 à 1,11 |
| Zig 0.17.0, stable | Zig | 1,06 | 0,95 | 0,98 | 1,04 | 0,97 | 1,09 | 1,00 | 1,01 | 0,99 | 0,94 | 1,06 | 2,41 | 1,08 | 1,05 à 1,11 |
| Go sans vérifications de bornes | Go | 0,90 | 0,95 | 1,08 | 1,01 | 0,96 | 1,05 | 1,01 | 1,02 | 0,92 | 0,93 | 1,03 | 1,02 | 0,99 | 0,98 à 1,01 |
| Go avec profil | Go | 0,87 | 0,89 | 0,99 | 0,89 | 0,94 | 0,86 | 0,98 | 0,95 | 0,97 | 0,97 | 0,97 | 1,01 | 0,94 | 0,92 à 0,95 |
| Haskell, jeux d'instructions donnés à llc seul | Haskell | 1,16 | 0,94 | 1,06 | 1,02 | 1,00 | 1,03 | 1,00 | 0,98 | 1,04 | 1,10 | 1,06 | 1,02 | 1,03 | 0,99 à 1,06 |

Un témoin est un portage construit autrement : un autre nom, d'autres options, un autre compilateur, la même
source ([`olap/witness`](olap/witness)). Huit ont été mesurés à part le 2 décembre, à quatre fils, avec les
implémentations dont ils viennent : trois passes, sur un autre démarrage de la machine que la campagne publiée.
Chaque rapport se lit donc dans cette mesure, passe par passe, et aucun temps n'en sort
([`docs/V7.md`](docs/V7.md), 31 et 32).

* **La mesure.** Les deux copies ont l'empreinte du binaire de C, à l'octet près. Mesurées comme deux langages de
  plus, elles sont à 1,01 et 1,02 fois son temps en moyenne géométrique (jusqu'à 1,06 dans une passe), de 0,95 à
  1,07 sur onze requêtes, et à 1,07 et 1,15 sur T1. C'est le plancher : un écart de cet ordre entre deux langages
  ne dit rien d'eux.
* **Le vectoriseur.** Sans les vectoriseurs de clang, C perd 24 % : 1,80 fois son temps sur T1, 6,4 fois sur VK, et rien
  ailleurs (de 0,97 à 1,05). C'est la mesure qui manquait à « leur compilateur ne vectorise pas ». Sur T1 et VK, les
  cinq langages sans vectoriseur sont à 1,8 à 3,0 et à 7,1 à 9,2 fois le temps de C : l'essentiel de leur écart y est
  là, et le reste (Java et OxCaml sur T1, tous sur VK) tient à autre chose. Sur les dix autres requêtes, le vectoriseur
  n'explique rien, et ces langages y sont à 1,16 (C#), 1,22 (Go), 1,30 (Pascal), 1,33 (Java) et 1,41 (OxCaml) fois le
  temps de C. Sur la note entière, il fait 62 % du retard de C#, 55 % de celui de Go, 48 % pour Pascal, 45 % pour Java,
  41 % pour OxCaml. Pour Pascal, la contre-épreuve existe depuis le 5 décembre : compilé par LLVM, il regagne 27 %, pour
  moitié sur T1 et VK, pour moitié sur les dix autres requêtes (« Free Pascal de développement ») ; profilé et réglé le
  lendemain, il est au temps de C (« Pascal au temps de C »).
* **Le compilateur.** La même source de C, par gcc 16 au lieu de clang 23 : 8 % de plus en moyenne géométrique,
  1,26 fois sur T1, 1,76 sur VK, mais 0,90 sur C33 et 0,93 sur C20. Dans le classement, 8 % séparent C de Julia,
  la dernière du premier étage. La même source de Zig, par la version stable 0.17.0 au lieu de la 0.18 de
  développement : 8 % de plus, presque tout sur VK (2,4 fois) ; sur les onze autres requêtes, de 0,94 à 1,09, le
  vectoriseur de boucles que la version stable coupe ne manque pas. Ce que le classement range, ce sont des
  couples d'un langage et d'un compilateur.
* **Les options de Go.** Sans vérifications de bornes (`-gcflags=all=-B`), rien ne change : 0,99, dans le bruit. Le
  compilateur en garde pourtant 318 dans ce portage (319 dans le portage récrit), et l'option les retire toutes : leur
  coût ne se mesure pas, et l'option est écartée. La raison donnée ici jusqu'au 5 décembre, « le portage passe déjà par
  des pointeurs dans ses boucles », n'avait pas été vérifiée. Avec un profil des douze requêtes, Go gagnait 6 % : 0,86
  sur C4, 0,87 sur T1, 0,89 sur T6 et sur T18. Sur C4 et T18, le profil faisait intégrer en ligne des insertions que le
  portage laissait en appels : c'était un défaut du portage, corrigé depuis (« Seconde relecture »). Aucun portage
  n'emploie de profil ; C# et Java en ont un à l'exécution, par construction.
* **Les options de Haskell : un témoin rétracté.** La ligne « Haskell, jeux d'instructions donnés à llc seul » devait
  dire ce que gagne son niveau portable construit pour le processeur de la machine. Elle ne le dit pas : GHC ne passe
  ces options qu'au générateur de code, et les vectoriseurs de LLVM n'en savaient rien. Son 1,03 mesure le bruit ; la
  mesure qui répond est plus bas.
* **Ce que les témoins ne changent pas.** Aucun n'entre dans le classement, et aucune option n'est adoptée : la
  règle fixée d'avance demandait un gain supérieur à l'écart des deux copies.

### Seconde relecture : ce que deux corrections et trois options changent

Une seconde relecture, le 5 décembre, a demandé trois essais, chacun avec ses temps avant et après. Ils sont mesurés à
part, comme les témoins : quatre fils, douze requêtes, trois passes ([`results/witness2`](results/witness2), qui donne
aussi les temps en millisecondes ; [`docs/V7.md`](docs/V7.md), 33 et 34). **La machine n'est pas celle de la campagne
publiée** : au redémarrage, la machine virtuelle est passée sur un Xeon d'une autre génération (famille 6, modèle 173,
au lieu du modèle 207). Aucun temps ne sort donc de cette mesure ; les rapports, eux, se transportent mieux qu'attendu :
les portages d'avant y sont au même rapport de C que dans la campagne publiée (Go à 1,49 fois son temps pour 1,48,
Haskell à 1,29 pour 1,27, OxCaml à 1,74 pour 1,71). Pour « Go » et « Haskell », le portage corrigé est rapporté à ce
qu'il était : au-dessous de 1,00, la correction gagne. Niveau portable :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,01 | 1,03 | 1,05 | 0,99 | 1,02 | 1,01 | 0,98 | 0,99 | 1,07 | 1,00 | 1,06 | 1,01 | 1,02 | 1,01 à 1,02 |
| C, copie 2 | C | 0,99 | 1,04 | 1,02 | 0,99 | 1,00 | 1,01 | 0,99 | 1,01 | 1,01 | 0,99 | 1,01 | 1,00 | 1,00 | 1,00 à 1,01 |
| Go sans vérifications de bornes | Go | 0,99 | 0,95 | 1,00 | 1,00 | 0,99 | 0,99 | 0,97 | 1,01 | 1,09 | 0,97 | 1,01 | 0,99 | 1,00 | 0,98 à 1,00 |
| Go avec profil | Go | 1,00 | 1,05 | 1,02 | 1,04 | 1,03 | 0,97 | 0,99 | 1,03 | 1,05 | 0,99 | 1,00 | 0,95 | 1,01 | 1,00 à 1,02 |
| Go | Go d'avant | 1,00 | 1,03 | 0,98 | 0,83 | 0,93 | 0,78 | 0,92 | 0,87 | 0,98 | 0,92 | 0,98 | 0,99 | 0,93 | 0,92 à 0,94 |
| Haskell | Haskell d'avant | 0,87 | 0,98 | 1,03 | 1,01 | 0,98 | 1,04 | 0,99 | 1,00 | 1,00 | 1,04 | 1,01 | 1,03 | 1,00 | 0,99 à 1,01 |
| OxCaml avec son vectoriseur | OxCaml | 0,98 | 0,99 | 1,01 | 1,01 | 1,00 | 1,01 | 1,02 | 0,99 | 1,03 | 0,98 | 1,01 | 0,98 | 1,00 | 0,99 à 1,01 |

Niveau spécialisé, pour les deux portages corrigés :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Go, spécialisé | Go d'avant, spécialisé | 1,00 | 1,02 | 1,00 | 0,82 | 0,94 | 0,78 | 0,86 | 0,91 | 0,97 | 0,92 | 0,94 | 1,03 | 0,93 | 0,92 à 0,94 |
| Haskell, spécialisé | Haskell d'avant, spécialisé | 0,88 | 0,96 | 1,03 | 1,05 | 1,00 | 1,03 | 1,04 | 1,03 | 1,02 | 0,99 | 1,00 | 0,97 | 1,00 | 0,99 à 1,00 |

* **Go : trois appels par ligne, que la référence n'a pas.** Le compilateur de Go n'intègre une fonction que sous un
  coût de 80, et un appel qu'il n'intègre pas en vaut 57 : l'insertion dans une table et l'écriture d'un tuple dans une
  partition, `static inline` en C, restaient des appels dans huit requêtes sur douze. Écrites en deux temps aux sites
  d'appel (la recherche de la case, intégrée ; le cas rare, hors ligne), elles rendent 7 % aux deux niveaux : T18 de 395
  à 319 ms, C4 de 79,7 à 62,2 ms, C16 de 237 à 205 ms ; T1, T6 et VK, qui n'y passent pas, ne bougent pas. La liste de
  contrôle donnait ce manque comme celui du langage, sans remède hors profil : c'était le portage. Si ce gain vaut pour
  la campagne publiée, la note de Go passe de 217 à 233, devant C# (227), et son niveau spécialisé de 303 à 326, devant
  Fortran : son rang plausible, « 17 à 17 », ne couvrait pas cela.
* **Go : le profil et les bornes, sur le portage corrigé.** Le profil ne rend plus rien (1,01) : ce qu'il donnait sur C4
  et T18, le portage l'a sans lui ; ce qu'il donnait sur T1 et T6 le 2 décembre ne se retrouve pas ici, sans que la
  cause soit cherchée. Sans vérifications de bornes : 1,00. Le compilateur en garde 319, `-B` les retire toutes, et rien
  ne change : l'option est écartée.
* **Haskell : LLVM ne savait pas pour quel processeur il compilait.** GHC ne donne ses options de processeur qu'au
  générateur de code de LLVM ; l'optimiseur, où sont les vectoriseurs, travaillait pour un x86-64 de base, dans la
  campagne comme dans le témoin du 2 décembre. Avec des options qui l'atteignent, le binaire passe de 28 à 610
  instructions sur des registres larges, et T1 de 106 à 91,6 ms (0,87) ; les onze autres requêtes restent entre 0,98 et
  1,04, VK comprise, et la moyenne à 1,00. La correction est gardée parce qu'elle donne à Haskell ce qu'ont les douze
  autres portages compilés d'avance par LLVM ou GCC ; sur la note, elle ne change rien de mesurable. Les variantes du
  produit scalaire essayées le 1er décembre, refaites avec ces options, restent de 1,5 à 2,3 fois plus lentes que
  l'écriture actuelle : l'écart de Haskell sur VK n'est pas affaire d'options.
* **OxCaml : son vectoriseur expérimental.** Il assemble des écritures voisines en registres de 128 bits. À sa taille de
  bloc par défaut, il écarte les routines de décodage, trop longues ; à une taille qui les admet, il n'y trouve rien à
  assembler, et le binaire est le même à l'octet près. Il change douze instructions sur 249 000 : 1,00, de 0,98 à 1,03.
  L'option est écartée.
* **Le plancher de cette mesure.** Les deux copies de C sont à 1,02 et 1,00 fois son temps, et jusqu'à 1,07 sur une
  requête. Les 7 % de Go sont très au-dessus, les 13 % de Haskell sur T1 aussi ; rien d'autre ne l'est.
* **Ce que cela change.** Rien au classement publié, qui mesure les portages d'avant. Les deux corrections sont dans le
  dépôt et entreront dans la prochaine campagne ; les trois options sont écartées. L'essai de la version de
  développement de Free Pascal, demandé avec les autres, a eu lieu ensuite : voir ci-dessous.

### Free Pascal de développement, et l'intégration en ligne vérifiée

La seconde relecture demandait d'essayer la version de développement de Free Pascal, et sa conclusion laissait une
question : l'intégration en ligne des appels chauds, qui manquait à Go, manque-t-elle à Java, à C# et à OxCaml ? Les
deux réponses sont mesurées à part le 5 décembre, comme les précédentes : quatre fils, douze requêtes, trois passes
([`results/witness3`](results/witness3) et [`results/witness4`](results/witness4), avec les temps en millisecondes ;
[`docs/V7.md`](docs/V7.md), 35 à 37). La machine est de nouveau un Xeon de modèle 173, pas celui de la campagne
publiée : aucun temps n'en sort, et les portages d'avant y sont au rapport de C qu'ils ont dans la campagne (Pascal à
1,58 fois son temps pour 1,57, C# à 1,41 pour 1,42). « Pascal d'avant » est le portage de la campagne publiée, le même
binaire à l'octet près. Au-dessous de 1,00, le changement gagne. Pascal :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,00 | 0,98 | 1,00 | 0,97 | 0,99 | 1,00 | 1,03 | 0,97 | 0,96 | 1,02 | 0,86 | 1,01 | 0,98 | 0,98 à 1,01 |
| C, copie 2 | C | 0,99 | 0,99 | 1,00 | 1,03 | 1,00 | 1,02 | 1,02 | 0,95 | 1,08 | 0,99 | 0,98 | 1,00 | 1,00 | 0,97 à 1,01 |
| Pascal | Pascal d'avant | 0,81 | 1,03 | 0,87 | 0,78 | 0,70 | 0,81 | 0,78 | 0,83 | 1,04 | 0,84 | 0,72 | 0,19 | 0,73 | 0,73 à 0,74 |
| Pascal d'avant, par FPC 3.3.1 natif | Pascal d'avant | 1,05 | 0,98 | 0,92 | 0,91 | 0,83 | 0,96 | 0,94 | 0,92 | 0,85 | 0,87 | 0,83 | 0,93 | 0,91 | 0,91 à 0,93 |

* **Pascal : sa place était celle d'un compilateur.** La version de développement de Free Pascal (3.3.1) compile le
  portage sans retouche. Par son générateur de code natif, elle rend 9 % : 0,91 fois le temps de la 3.2.2. Par son
  générateur de code LLVM, avec le produit scalaire de VK récrit pour lui, le portage prend 0,73 fois son temps
  d'avant : T1 de 99,5 à 80,4 ms, T18 de 396 à 307, TS de 320 à 225, VK de 1 030 à 193 ; seules T6 et C20 ne bougent
  pas. Rapporté à C, Pascal passe de 1,58 à 1,16 fois son temps. Si ce gain vaut pour la campagne publiée, sa note passe
  de 205 à 279 : de la 18e à la 15e place, devant Haskell, à 7 % de Julia, qui ferme le premier étage.
* **Pas seulement le vectoriseur.** La moitié du gain vient de T1 et de VK, que LLVM vectorise. L'autre vient des dix
  requêtes où le vectoriseur n'explique rien : Pascal y passe de 1,32 à 1,09 fois le temps de C. Le témoin de C sans
  vectoriseur attribuait au vectoriseur 48 % du retard de Pascal ; le reste, que rien n'attribuait, tenait à son
  compilateur lui aussi, pour les deux tiers. Pour C#, Go, Java et OxCaml, cette contre-épreuve n'existe pas.
* **Ce qu'il a fallu régler.** Le générateur LLVM de Free Pascal annonce LLVM 7 à 17 : il est employé avec clang 18.
  L'éditeur de liens GNU refuse ce qu'il produit : il faut celui de LLVM. Il ne dit pas à LLVM pour quel processeur
  compiler, comme GHC plus haut : une option le lui dit. Et il garde par défaut les exceptions de la virgule flottante,
  ce qui interdit à LLVM de vectoriser un calcul flottant : une directive du langage, posée sur la section de VK, les
  lève sans rien réordonner. Le produit scalaire y est écrit en deux temps, comme en D, Odin, Swift et Chapel.
  L'installation est dans `env/install.sh`, rejouée de zéro.
* **Ce qui reste loin de C.** Le décodage et les expressions : T6 à 1,57 fois le temps de C, T1 à 1,40 ; et VK à 1,69.
  Les portages du premier étage compilés par LLVM sont à 1,3 au plus sur T1 et T6. Le portage Pascal n'était pas réglé
  pour LLVM au-delà de VK ; il l'a été le lendemain : voir ci-dessous.

C#, dans une seconde mesure à part : la première comparait deux protocoles d'échauffement, et sa ligne est écartée
(« Comment c'est mesuré »).

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,00 | 0,99 | 1,01 | 1,00 | 1,01 | 1,01 | 1,06 | 0,98 | 1,03 | 0,99 | 0,99 | 1,03 | 1,01 | 0,99 à 1,01 |
| C, copie 2 | C | 0,98 | 1,02 | 1,02 | 1,00 | 0,96 | 1,04 | 1,04 | 1,00 | 0,94 | 1,03 | 0,96 | 1,00 | 1,00 | 0,99 à 1,00 |
| C# | C# d'avant | 1,01 | 0,97 | 0,97 | 1,01 | 0,99 | 0,96 | 0,94 | 1,02 | 1,13 | 1,00 | 1,07 | 0,95 | 1,00 | 0,99 à 1,01 |

* **L'intégration en ligne ne manquait qu'à Go.** HotSpot, le compilateur à la volée de .NET et OxCaml intègrent ce que
  leurs portages appellent une fois par ligne : c'est lu dans le journal de compilation de HotSpot, dans le code que
  .NET produit et dans l'assembleur d'OxCaml. Deux exceptions. En Java, l'insertion par clé de chaîne reste un appel sur
  trois requêtes, selon l'ordre dans lequel le compilateur à la volée a compilé les méthodes ; forcée en ligne, elle ne
  rend rien (1,01), et rien n'est changé. En C#, le produit scalaire du niveau portable n'avait pas l'attribut de celui
  du niveau spécialisé : il l'a, et VK y gagne 5 % (de 968 à 928 ms). Sur la note, rien : 1,00.
* **Le plancher de ces mesures.** Les copies de C sont à 0,98 et 1,00 fois son temps dans la première, à 1,01 et 1,00
  dans la seconde. Requête par requête, c'est autre chose : une copie est à 0,86 sur C36, qui dure 6 ms ; et sur C20,
  les deux mêmes sources de C# donnent 0,86 dans la première mesure et 1,13 dans la seconde. À trois passes, un
  avant-après ne se lit pas requête par requête à moins de 15 %. Les gains de Pascal sont très au-dessus ; celui de C#
  sur VK se retrouve dans chaque essai (de 0,93 à 0,97).
* **Ce que cela change.** Rien au classement publié, qui a mesuré Pascal par Free Pascal 3.2.2. Le portage se compile
  maintenant par la version de développement et LLVM, par exception comme Zig ; les deux chaînes d'avant restent
  mesurables par des témoins. La prochaine campagne dira la place de Pascal.

### Pascal au temps de C, et Java par deux autres machines virtuelles

Trois suites de la mesure précédente, le 6 décembre : le portage Pascal profilé et réglé pour LLVM, les empreintes de Go
et de C#, Java par GraalVM ([`results/witness5`](results/witness5), avec les temps en millisecondes ;
[`docs/V7.md`](docs/V7.md), 38 et 39). Même mesure à part : quatre fils, douze requêtes, trois passes. La machine
annonce cette fois le processeur de la campagne publiée (modèle 207), et elle était bruyante : 12 % d'écart médian entre
passes d'une même cellule, au lieu de 4 à 5 % la veille ; les moyennes, elles, tiennent d'une passe à l'autre. « Pascal
du 5 décembre » est le portage de la mesure précédente. Au-dessous de 1,00, la première colonne gagne. Niveau portable :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 0,99 | 1,02 | 1,01 | 0,97 | 1,07 | 0,95 | 0,95 | 1,05 | 1,03 | 0,96 | 1,01 | 1,08 | 1,01 | 0,98 à 1,03 |
| C, copie 2 | C | 1,02 | 1,04 | 0,99 | 0,96 | 0,99 | 0,95 | 0,95 | 1,01 | 1,02 | 1,03 | 1,17 | 1,01 | 1,01 | 0,99 à 1,05 |
| Pascal | Pascal du 5 décembre | 0,73 | 0,59 | 0,90 | 0,94 | 0,99 | 1,04 | 0,86 | 0,91 | 1,01 | 0,94 | 0,96 | 0,74 | 0,87 | 0,86 à 0,90 |
| Pascal par LLVM 18 | Pascal | 1,19 | 1,26 | 1,02 | 1,02 | 1,04 | 0,97 | 0,99 | 1,14 | 0,98 | 1,05 | 0,97 | 0,89 | 1,04 | 1,03 à 1,05 |
| Java par OpenJDK 25 | Java | 0,79 | 0,89 | 1,04 | 1,01 | 0,88 | 0,97 | 1,12 | 1,01 | 1,00 | 1,05 | 1,03 | 1,05 | 0,98 | 0,94 à 1,00 |
| Java par GraalVM | Java | 0,72 | 0,75 | 0,94 | 0,90 | 0,76 | 0,87 | 0,95 | 0,89 | 0,99 | 1,04 | 3,27 | 1,31 | 1,01 | 0,98 à 1,03 |

* **Pascal est au temps de C.** Réglé, et compilé par le clang du banc au lieu du clang 18 de la veille, le portage
  prend 0,87 fois son temps du 5 décembre : T1 de 110 à 84,0 ms, T6 de 39,8 à 24,4, VK de 263 à 194. Rapporté à C dans
  cette mesure : 0,99, pour 1,14 au portage du 5 décembre ; il était à 1,58 dans la campagne publiée. Seule VK reste
  nettement au-dessus (1,14 ; de 1,11 à 1,35 selon la passe). Si ces gains valent pour la campagne publiée, sa note
  passerait de 205 à 319 : la 5e place, entre C++ et D, dans le premier étage.
* **Quatre causes, trouvées par un profil.** L'outil du noyau manquait ; le débogueur, attaché cent cinquante fois au
  binaire, a dit où passait le temps. Free Pascal ne dit rien à LLVM du recouvrement des pointeurs : chaque affectation
  du décodage relisait ses mots d'entrée après l'écriture d'avant, et rien n'était vectorisé ; ces mots lus d'abord dans
  des variables locales, LLVM vectorise les routines. Le décodage aux positions retenues, pour la même raison, passe par
  un tableau local. Un compteur de 64 bits ramené à 32 bits était lu par moitiés, et la boucle de sélection faisait 21
  instructions par ligne au lieu des 11 de C. Enfin LLVM 18 assemblait mal le décodage vectorisé : à source égale, il
  est 4 % derrière LLVM 23 (« Pascal par LLVM 18 »). Sur VK, l'opération fusionnée de la bibliothèque du langage et la
  requête copiée dans un tableau local font le reste. Tout cela est du réglage que la spécification laisse libre.
* **Ce que cela dit du classement.** La 18e place de Pascal ne tenait à rien du langage : elle était celle d'un
  compilateur de 2021 (0,73 par la version de développement et LLVM), puis d'un portage qui n'avait été ni profilé, ni
  réglé pour LLVM (0,87). Ses écarts étaient « expliqués » par une phrase, « le compilateur ne vectorise pas », qui
  était vraie et n'en expliquait pas la moitié. Onze des dix-neuf portages avaient été profilés pendant leur écriture,
  sur une à quatre requêtes ; Pascal, Java et C# ne l'étaient pas. Des cinq portages restés derrière, Haskell, OxCaml et
  Go l'ont donc été, et deux relectures y ont encore trouvé des manques : en Go, des appels non intégrés ; en Haskell,
  une construction qui ne visait pas le processeur de la machine. L'ordre de Haskell, C#, Go, Java et OxCaml peut donc
  encore tenir, pour une part, au réglage ; rien ne dit en revanche qu'ils y gagneraient ce que Pascal a gagné à changer
  de générateur de code.
* **Java : GraalVM ne gagne rien, l'OpenJDK 25 gagne 2 %.** L'OpenJDK 25 est à 0,98 fois le temps du 27 que le banc
  emploie : 0,79 sur T1, 0,88 sur TS, 0,89 sur T6 ; le ralentissement date du JDK 26 (essai hors campagne). GraalVM,
  bâti sur le JDK 25 et dont le compilateur Graal remplace C2, gagne sur huit requêtes, jusqu'à 28 % sur T1, où
  l'essentiel du gain est donc celui de la version ; il reperd tout sur deux : VK (1,31) et C36 (3,27, où il compile
  encore pendant la mesure). Au total : 1,01.

Niveau spécialisé, pour les deux témoins de Java :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Java par OpenJDK 25, spécialisé | Java, spécialisé | 0,86 | 1,11 | 1,06 | 0,98 | 0,89 | 0,97 | 1,06 | 0,99 | 0,99 | 1,03 | 1,19 | 0,98 | 1,01 | 0,99 à 1,00 |
| Java par GraalVM, spécialisé | Java, spécialisé | 33,78 | 31,85 | 1,00 | 0,86 | 0,76 | 0,94 | 0,92 | 0,96 | 1,02 | 1,00 | 5,24 | 0,96 | 1,95 | 1,74 à 1,96 |

* **Au niveau spécialisé, Graal ne suit pas.** T1 et T6, écrites avec l'API vectorielle, y sont plus de trente fois plus
  lentes : 3,99 s au lieu de 123 ms, 592 ms au lieu de 18,6. L'optimisation que Graal fait de cette API n'y prend pas :
  un essai de contrôle les trouve aussi lentes, et même plus, que cette optimisation coupée, quand VK en dépend (0,18 s
  avec, de 1,1 à 1,4 s sans) et quand le C2 du même JDK les rend en 0,1 s et 0,03 s. En moyenne : 1,95. L'OpenJDK 25 y
  est au temps du 27 (1,01).
* **Les empreintes.** Depuis ce jour, les binaires de Go et l'assemblage de C# n'embarquent plus l'identifiant du
  commit : leur code n'a pas changé, et leur empreinte ne change plus d'un commit à l'autre (vérifié). Pour C#, il a
  fallu couper l'interrogation de git par le SDK, qui inscrivait aussi l'adresse du dépôt dans les symboles.
* **Le plancher de cette mesure.** Les deux copies de C sont à 1,01 fois son temps, et l'une à 1,17 sur C36. Les 13 % de
  Pascal et les 4 % de LLVM 23 sont au-dessus du seuil (1 %) ; les 2 % de l'OpenJDK 25 le passent de peu, et une passe
  sur trois le met à 1,00.
* **Ce que cela change.** Rien au classement publié. Le portage Pascal est réglé et se compile par LLVM 23 ; les chaînes
  d'avant restent mesurables par des témoins. La machine virtuelle de Java n'est pas changée : la règle dite d'avance
  donnait l'OpenJDK 25, de peu, et écartait GraalVM ; l'auteur a gardé le 27 le 7 décembre, le 25 sera mesuré à côté
  dans la campagne complète. La correction des options Java de l'environnement est retirée du plan le même jour : elles
  ne touchent pas le code du banc ([`docs/V7.md`](docs/V7.md), 40).

### Java et C# après un profil

Les deux portages des cinq derniers qui n'avaient jamais eu de profil, le 7 décembre
([`results/witness6`](results/witness6), avec les temps en millisecondes ; [`docs/V7.md`](docs/V7.md), 40 et 41).
L'outil du noyau manque toujours : le débogueur relève les adresses, que la carte du code écrite par chaque machine
virtuelle rapporte aux méthodes. Même mesure à part : quatre fils, douze requêtes, trois passes, sur le processeur de la
campagne publiée. La machine était plus bruyante encore que la veille (14,5 % d'écart médian entre passes) : une requête
ne se lit qu'à 10 % près, les moyennes tiennent d'une passe à l'autre. « Java du 6 décembre » et « C# du 6 décembre »
sont les portages d'avant. Au-dessous de 1,00, la première colonne gagne. Niveau portable :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,02 | 0,98 | 1,06 | 1,02 | 0,96 | 1,01 | 0,98 | 1,03 | 0,94 | 1,09 | 1,01 | 0,93 | 1,00 | 0,98 à 1,00 |
| C, copie 2 | C | 0,98 | 1,02 | 1,01 | 0,97 | 1,00 | 1,00 | 1,00 | 1,03 | 0,89 | 1,09 | 1,01 | 0,98 | 1,00 | 0,97 à 1,03 |
| Java | Java du 6 décembre | 0,66 | 0,62 | 1,00 | 1,00 | 0,99 | 1,04 | 0,90 | 1,03 | 0,98 | 0,96 | 0,88 | 1,03 | 0,91 | 0,91 à 0,95 |
| C# | C# du 6 décembre | 0,96 | 0,69 | 0,98 | 0,96 | 0,98 | 0,99 | 0,94 | 0,93 | 1,06 | 0,96 | 1,03 | 0,73 | 0,93 | 0,90 à 0,94 |

* **Java : 0,91 fois son temps.** T1 à 0,66 et T6 à 0,62, sur les trois passes. L'agrégation de T1 prenait la moitié du
  temps de la requête, plus que toute la tâche de C : 52 instructions par ligne, dont huit vérifications de bornes,
  parce que le rang vient du vecteur de sélection et que sept tableaux débordent des registres. Sans vérification, 24.
  La boucle de sélection en faisait une vingtaine pour 11 en C.
* **C# : 0,93 fois son temps.** T6 à 0,69 et VK à 0,73, sur les trois passes. Son compilateur à la volée étendait à
  chaque accès le rang du produit scalaire, calculait à part l'adresse des champs de l'agrégation, et parcourait trois
  fois le vecteur pour trois expressions : compteurs de la taille d'un pointeur, pointeurs qui avancent, une seule
  boucle. T1 ne se lit pas dans cette campagne (0,79, 0,96 et 0,99 selon la passe) ; un essai de contrôle sur les mêmes
  binaires donne 0,85.
* **Le décodage scalaire, deux valeurs à la fois.** Ni HotSpot ni .NET ne vectorisent le décodage. Leurs routines
  sortaient une valeur par écriture : elles en sortent deux, par un mot de 64 bits, et lisent dans une table les valeurs
  des largeurs 1, 2 et 4. En Java, de 0,45 à 0,70 ns par valeur, le décodage passe à 0,15 à 0,45. C'est une écriture du
  décodage scalaire, pas une propriété de ces deux langages : elle a été portée le même jour en OxCaml et en Go (section
  suivante).
* **Aucun ne change de place.** Rapportés à C : Java de 1,59 à 1,46, C# de 1,46 à 1,35 ; sur T6, les deux le rejoignent
  (1,04 et 1,01). Leurs notes transposées, 216 et 244, laissent Java derrière Go et C# derrière Haskell. Ce qui reste
  est surtout VK, à 7,3 et 6,7 fois le temps de C : sans elle, Java est à 1,26 et C# à 1,17. Leur place est d'abord
  celle de leur compilateur ; le soupçon que l'ordre des derniers tienne au réglage n'est pas confirmé pour ces deux-là.
* **Ce qui n'a rien donné.** Les boucles à partitions et à tables de hachage : écrites pour n'appeler rien et garder
  leur état dans les registres, elles ont un code plus court d'un quart et prennent le même temps, parce qu'elles
  attendent la mémoire. Le produit scalaire écrit pour le vectoriseur de HotSpot : il le prend, et ses boucles d'entrée
  et de sortie, scalaires, reperdent le gain sur 128 composantes. Un relevé dit où passe le temps, pas ce qu'un
  changement rendra : seul le chronomètre tranche.

Niveau spécialisé, où seules deux primitives communes aux deux niveaux changent :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Java, spécialisé | Java du 6 décembre, spécialisé | 0,82 | 0,92 | 0,99 | 1,02 | 0,99 | 1,10 | 1,05 | 0,92 | 1,00 | 1,04 | 1,03 | 1,11 | 1,00 | 0,97 à 1,03 |
| C#, spécialisé | C# du 6 décembre, spécialisé | 0,95 | 0,86 | 1,05 | 0,92 | 0,98 | 0,96 | 1,02 | 0,96 | 1,01 | 0,91 | 1,03 | 1,03 | 0,97 | 0,94 à 0,98 |

* **Presque rien au niveau spécialisé** : 1,00 pour Java, 0,97 pour C#. T6, qui lit les valeurs aux positions retenues
  d'une seule lecture au lieu de deux, est à 0,92 et 0,86. Les autres écarts sont le bruit du jour : VK et C4, à 1,11 et
  1,10 en Java, exécutent le même code dans les deux constructions, et VK refaite sur quinze tours est à 0,97.
* **Le plancher de cette mesure.** Les deux copies de C sont à 1,00 fois son temps, et de 0,89 à 1,09 sur une requête ;
  d'une passe à l'autre, de 0,75 à 1,40. Les 9 % de Java et les 7 % de C# sont au-dessus du seuil (0,3 %) et tiennent
  sur les trois passes ; un écart de moins de 10 % sur une seule requête ne se lit pas.
* **Ce que cela change.** Rien au classement publié. Les deux portages sont réglés ; ceux du 6 décembre restent
  mesurables par des témoins. Go et OxCaml ont essayé le même décodage le jour même : section suivante.

### Le même décodage en OxCaml et en Go

Le décodage que Java et C# ont reçu le matin, porté le 7 décembre en OxCaml et en Go, à la demande de l'auteur, et rien
d'autre ([`results/witness7`](results/witness7), avec les temps en millisecondes ; [`docs/V7.md`](docs/V7.md), 42 et
43). Même mesure à part : quatre fils, douze requêtes, trois passes, sur le processeur de la campagne publiée ; 10,3 %
d'écart médian entre passes. « Go du 6 décembre » et « OxCaml du 6 décembre » sont les portages d'avant. La ligne « Go »
est le portage tel qu'il a été mesuré, avec ses tables : il a été retiré depuis. Au-dessous de 1,00, la première colonne
gagne. Niveau portable :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,09 | 0,97 | 1,02 | 1,02 | 1,01 | 1,00 | 1,06 | 0,99 | 1,01 | 1,00 | 0,87 | 1,00 | 1,00 | 0,98 à 1,01 |
| C, copie 2 | C | 1,03 | 0,97 | 1,05 | 0,99 | 0,99 | 1,03 | 1,01 | 1,01 | 1,00 | 1,01 | 0,89 | 1,03 | 1,00 | 0,99 à 1,04 |
| Go | Go du 6 décembre | 0,92 | 1,04 | 0,97 | 0,96 | 0,98 | 0,99 | 1,00 | 0,99 | 1,04 | 1,02 | 1,00 | 1,03 | 0,99 | 0,97 à 1,00 |
| OxCaml | OxCaml du 6 décembre | 0,90 | 0,88 | 1,03 | 0,99 | 1,02 | 1,02 | 0,97 | 0,99 | 0,98 | 1,01 | 0,98 | 1,04 | 0,98 | 0,97 à 1,01 |

* **OxCaml : T1 à 0,90 et T6 à 0,88, sur les trois passes.** Ses routines faisaient onze instructions par valeur, dont
  cinq accès à la pile ; par paires, onze pour deux valeurs. À un fil, à part : 0,30 ns par valeur en moyenne au lieu de
  0,45. Sur les douze requêtes, 0,98 ; rapporté à C, de 1,80 à 1,77. Il reste dernier : son écart est ailleurs, et
  d'abord sur T1, où il est encore à 2,1 fois le temps de C.
* **Go : écrire deux valeurs à la fois ne gagne rien.** Son compilateur fait déjà cinq instructions par valeur ; il en
  ferait neuf pour deux. Seules des tables y gagnent, aux largeurs 1, 2 et 4 : la moitié du temps de ces largeurs
  mesurées à part, et 8 % sur T1 dans la campagne (0,92, 0,97 et 0,86 selon la passe). T6 n'y gagne pas : sa boucle des
  positions retenues attend la mémoire.
* **Le réglage de Go est retiré.** La règle écrite avant la mesure voulait, sur T1 et T6 ensemble, un gain plus grand
  que l'écart des deux copies de C sur la même moyenne : 2,5 % pour 3,0 %. Le portage est revenu à son code du
  6 décembre. Cela ne dit pas que les tables ne servent pas : une mesure à trois passes, où une cellule bouge de 10 %
  d'une passe à l'autre, ne sait pas établir un gain de quelques pour cent.
* **Ce que cela change.** Rien au classement publié. Java, C#, OxCaml et Go, dont le décodage est scalaire, ont essayé
  la même écriture, et chacun garde ce que la mesure établit. Sur le reste, pas encore : Java et C# avaient eu un profil
  entier, Go et OxCaml le décodage seul. C'est l'objet de la section suivante.

Niveau spécialisé de Go, où seule changeait la lecture des valeurs aux positions retenues ; celui d'OxCaml n'a pas
changé, son binaire est le même :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Go, spécialisé | Go du 6 décembre, spécialisé | 0,99 | 0,95 | 0,96 | 1,02 | 0,99 | 0,97 | 1,00 | 1,03 | 0,95 | 1,00 | 0,93 | 1,04 | 0,99 | 0,96 à 0,98 |

* **0,99 sur les douze requêtes, T6 à 0,95 sur les trois passes.** Retirée avec le reste : la règle jugeait le réglage
  entier, au niveau portable.

### Go et OxCaml profilés en entier

Le profil entier que Java et C# avaient eu, donné le 7 décembre à Go et à OxCaml, à la demande de l'auteur
([`results/witness8`](results/witness8), avec les temps en millisecondes ; [`docs/V7.md`](docs/V7.md), 44 et 45). Même
mesure à part, avec cinq passes au lieu de trois : quatre fils, douze requêtes, sur le processeur de la campagne
publiée ; la machine était agitée, 16 % d'écart médian entre passes. « Go du 6 décembre » et « OxCaml d'avant le
profil » sont les portages d'avant. Au-dessous de 1,00, la première colonne gagne. Niveau portable :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 0,95 | 0,93 | 1,02 | 1,02 | 1,05 | 0,94 | 0,98 | 1,04 | 1,03 | 0,94 | 0,94 | 1,08 | 0,99 | 0,94 à 1,05 |
| C, copie 2 | C | 0,97 | 1,04 | 1,00 | 1,01 | 1,00 | 0,97 | 0,95 | 1,09 | 1,08 | 1,03 | 0,97 | 1,05 | 1,01 | 0,97 à 1,04 |
| Go | Go du 6 décembre | 0,87 | 1,00 | 1,00 | 0,97 | 1,00 | 0,98 | 0,95 | 1,04 | 1,04 | 1,11 | 1,04 | 1,00 | 1,00 | 0,96 à 1,04 |
| OxCaml | OxCaml d'avant le profil | 0,93 | 0,93 | 1,00 | 1,00 | 0,94 | 0,98 | 0,96 | 0,96 | 0,96 | 1,02 | 1,04 | 1,09 | 0,98 | 0,92 à 1,00 |

* **Go : une boucle, 13 % sur T1.** Le profil des douze requêtes ne trouve qu'un coût propre au portage. Dans la boucle
  d'agrégation de T1, le rang d'une ligne vient du vecteur de sélection : le compilateur y gardait deux vérifications de
  bornes et y relisait la pile, 30 instructions par ligne. Lue par adresse, 19. T1 est à 0,87 fois son temps, sur les
  cinq passes, et à 0,89 dans un contrôle après la campagne. Sur la note, rien : 1,00 sur les douze requêtes, 1,39 fois
  le temps de C après comme avant.
* **OxCaml : cinq écritures, 7 % sur trois requêtes.** Ses entiers portent une marque : une adresse tenue dans un entier
  la perd à chaque accès, et une comparaison rendue en booléen coûte plusieurs instructions. La sélection passe par le
  signe d'une soustraction, les trois expressions de T1 par une seule boucle, et le tri, le hachage des chaînes et la
  recherche par des adresses non boxées. T1 et T6 à 0,93, TS à 0,94 ; hors campagne, 0,83, 0,82 et 0,92. Sur les douze
  requêtes, 0,98 ; rapporté à C, de 1,74 à 1,68. Il reste dernier.
* **Les deux réglages restent.** La règle écrite avant la mesure voulait, sur les requêtes visées, un gain plus grand
  que l'écart des deux copies de C : 12,6 % pour 4,6 % en Go, 6,7 % pour 2,3 % en OxCaml. Deux requêtes dont le code n'a
  pas changé perdaient plus qu'une copie de C ne s'écarte, C33 en Go (1,11) et VK en OxCaml (1,09) : reprises après la
  campagne, elles sont à 0,91 et 0,99. C'était du bruit.
* **Ce que le profil n'a pas trouvé.** Ailleurs, Go, OxCaml et C passent leur temps aux mêmes endroits : le tri, la
  recherche, la comparaison d'octets, le produit scalaire. Ce qui les sépare y est ce que ces deux compilateurs ne font
  pas : vectoriser le décodage, les expressions et le produit scalaire. Sans VK, Go est à 1,18 fois le temps de C et
  OxCaml à 1,42 ; sur VK, à 8,2 et 10,4.
* **Ce que cela change.** Rien au classement publié. Mais les cinq derniers portages ont maintenant tous eu leur profil,
  et chacun garde ce que la mesure établit : le bas du tableau ne tient plus à un réglage oublié. Pascal en est sorti
  par son compilateur ; Java, C#, Go et OxCaml y restent par le leur.

Niveau spécialisé. Celui de Go n'a pas changé : ses deux lignes mesurent le même code, construit deux fois. Celui
d'OxCaml change par le tri, le hachage et la recherche, communs aux deux niveaux :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Go, spécialisé | Go du 6 décembre, spécialisé | 1,04 | 0,94 | 1,02 | 0,83 | 0,97 | 0,97 | 0,92 | 0,93 | 1,01 | 0,94 | 1,03 | 1,07 | 0,97 | 0,94 à 1,01 |
| OxCaml, spécialisé | OxCaml d'avant le profil, spécialisé | 0,95 | 0,93 | 0,92 | 1,07 | 0,93 | 0,99 | 1,04 | 0,93 | 1,04 | 0,99 | 0,97 | 1,07 | 0,99 | 0,96 à 1,02 |

* **OxCaml : 0,99 sur les douze requêtes, TS à 0,93.**
* **Go : le même code, et 0,83 sur T18.** Deux constructions de la même source, aux fonctions placées aux mêmes
  adresses, s'écartent de 17 % sur une requête, à chacune des cinq passes. Après la campagne, l'écart ne se retrouve pas
  (0,92 et 1,02 dans deux essais ; 432 et 424 ms processus par processus), et sa cause n'est pas trouvée. Les deux
  copies de C, elles, ne s'écartent que de 9 % au plus : dans une mesure à part, une requête isolée ne se lit qu'à 20 %
  près, et un écart n'y vaut que par sa cause dans le code et sa reprise hors campagne.

### VK sans vectoriseur, et les tables de Go

Dernière mesure à part avant la campagne complète, le 14 décembre, à la demande de l'auteur
([`results/witness9`](results/witness9), avec les temps en millisecondes ; [`docs/V7.md`](docs/V7.md), 46 et 47) : VK au
niveau portable pour les compilateurs qui ne vectorisent pas, et les tables de Go, retirées le 7. Quatre fils, douze
requêtes, cinq passes, sur un processeur d'un autre modèle que celui de la campagne publiée (6/173) ; 13,7 % d'écart
médian entre passes. « Go, Java et OxCaml du 7 décembre » sont les portages d'avant. Au-dessous de 1,00, la première
colonne gagne. Niveau portable :

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,03 | 0,96 | 1,02 | 1,00 | 1,00 | 0,99 | 0,99 | 1,00 | 1,06 | 1,01 | 0,94 | 0,98 | 1,00 | 0,97 à 1,03 |
| C, copie 2 | C | 1,01 | 0,98 | 0,97 | 1,02 | 0,99 | 0,97 | 1,00 | 1,07 | 1,02 | 1,00 | 0,97 | 0,99 | 1,00 | 1,00 à 1,02 |
| Go | Go du 7 décembre | 0,94 | 0,95 | 0,96 | 1,01 | 1,03 | 1,01 | 1,04 | 1,03 | 1,02 | 1,00 | 1,00 | 0,79 | 0,98 | 0,98 à 1,02 |
| Java | Java du 7 décembre | 1,00 | 1,03 | 1,00 | 0,98 | 0,99 | 1,02 | 1,03 | 1,07 | 0,97 | 1,01 | 0,97 | 0,73 | 0,98 | 0,97 à 1,02 |
| OxCaml | OxCaml du 7 décembre | 0,98 | 0,96 | 0,91 | 1,01 | 1,00 | 1,07 | 1,00 | 1,00 | 0,98 | 1,01 | 1,05 | 0,87 | 0,99 | 0,97 à 1,00 |

* **Trois vecteurs à la fois devant la requête.** Chaque composante de la requête, lue une fois, sert trois produits :
  c'est, en code scalaire, la requête gardée dans les registres que les langages qui vectorisent ont depuis le
  1er décembre. VK à 0,79 fois son temps en Go, 0,73 en Java, 0,87 en OxCaml, avec un gain à chaque passe, pour un seuil
  de 1,6 % donné par deux copies de C. Rapporté à C : de 8,0 à 6,3, de 7,4 à 5,9 et de 9,3 à 8,0. C# n'y gagne rien, à
  aucune des quatre découpes essayées : son produit était déjà fusionné, et il ne change pas.
* **Une affirmation fausse l'a fait trouver.** La liste de contrôle de Go disait que son compilateur ne fusionne pas la
  multiplication et l'addition en simple précision. Il les fusionne, mais entre registres seulement ; une composante
  employée trois fois ne peut plus se fondre dans une multiplication, et la fusion se fait.
* **Les tables de Go reviennent**, de peu : T1 à 0,94, pour un seuil de 3,3 %, et des passes de 0,75 à 1,06. Trois
  passes ne l'avaient pas établi le 7 décembre ; cinq le font, sans marge.
* **Le générateur de code par LLVM d'OxCaml n'est pas une chaîne** à cette version : il veut un compilateur reconstruit
  sans vérifications de pile et le LLVM modifié de ses auteurs, ne pose pas les points d'arrêt du ramasse-miettes et ne
  traduit pas les vecteurs. Rien n'a pu en être mesuré.
* **Le lanceur de Java** ne retire plus la variable d'environnement que ses témoins laissaient : ils sont identiques.

### Les manques qui ont coûté

Un manque est une capacité absente qui a empêché de suivre l'architecture commune ou d'écrire un niveau. Temps
rapportés à C, quatre fils ; le détail est dans la liste de contrôle de chaque langage
(`olap/<langage>/CHECKLIST.md`).

| Langage | Manque | Ce qui est fait à la place | Coût mesuré |
|---|---|---|---|
| C#, Go, Pascal, OxCaml, Java | le compilateur ne vectorise pas ces boucles (HotSpot a un vectoriseur, qui ne prend ni le décodage ni le produit scalaire ; OxCaml en a un expérimental, qui ne prend pas ces boucles : 1,00 fois le temps, mesuré à part ; pour Pascal, c'est vrai du générateur natif de Free Pascal, pas de son générateur LLVM : portage réglé, T1 à 0,98 et VK à 1,14 fois le temps de C, mesuré à part) | routines de décodage engendrées, boucles scalaires ; en Java, en C# et en OxCaml, depuis le 7 décembre, deux valeurs par écriture de 64 bits et des tables pour les largeurs 1, 2 et 4 (essayé en Go, sans gain établi) | T1 : 1,80 (Go), 1,82 (Pascal), 1,90 (C#), 2,22 (OxCaml), 2,95 (Java) ; VK : 7,1 (Java), 8,2 (C#), 8,3 (Go), 9,1 (Pascal), 9,2 (OxCaml) ; C sans vectoriseur : 1,80 et 6,4 |
| Java | les accès aux tableaux du tas sont vérifiés, et le compilateur à la volée ne retire la vérification que des parcours réguliers ; il déborde ses registres dans une boucle qui lit sept tableaux | accès sans vérification (`Unsafe`) dans l'agrégation de T1 et l'écriture des positions retenues, depuis le 7 décembre | mesuré à part, avec le décodage par paires : T1 0,66, T6 0,62 fois le temps d'avant |
| C# | le compilateur à la volée calcule à part l'adresse d'un champ écrit par `+=`, étend à chaque accès un rang de 32 bits et ne déroule ni ne fusionne les boucles | compteurs de la taille d'un pointeur, pointeurs qui avancent, expressions de T1 en une boucle, depuis le 7 décembre | mesuré à part, avec le décodage par paires : T6 0,69, VK 0,73 fois le temps d'avant |
| Go | les accès aux tranches sont vérifiés, et le compilateur garde la vérification quand le rang vient des données ; il ne fusionne pas les boucles et ne les aligne pas | depuis le 7 décembre, l'agrégation de T1 lit ses vecteurs par adresse (`unsafe`), et ses trois expressions sont calculées en une boucle | mesuré à part : T1 0,87 fois le temps d'avant ; rien sur les douze requêtes (1,00) |
| OxCaml | les entiers du langage portent une marque : une adresse tenue dans un entier la perd à chaque accès, et une comparaison rendue en booléen coûte plusieurs instructions ; le compilateur ne fusionne pas les boucles | depuis le 7 décembre : sélection par le signe d'une soustraction, expressions de T1 en une boucle, adresses non boxées dans le tri, le hachage des chaînes et la recherche | mesuré à part : T1 0,93, T6 0,93, TS 0,94 fois le temps d'avant ; 0,98 sur les douze requêtes |
| Haskell | boucles d'expressions non vectorisées, ou par registres de deux composantes ; pas de types valeur modifiables | décodage engendré, que LLVM vectorise ; structures en mémoire brute, relues à chaque opération | T1 : 1,82 dans la campagne, où LLVM compilait pour un processeur de base ; 0,87 fois ce temps une fois la construction corrigée, mesuré à part ; VK : 3,66 ; C12, C16, C33 : 1,22 à 1,41 |
| Mojo | le compilateur ne déroule ni ne vectorise les boucles | blocs déroulés à la compilation, que son vectoriseur de code en ligne droite reprend | T1 : 1,09 ; T6 : 1,21 |
| Java | ni types valeur ni pointeurs | mémoire hors tas lue par `sun.misc.Unsafe`, que le JDK annonce retirer | avec l'API qui le remplace : note de 168 le 29 novembre, puis de 210 avec `Unsafe` ; le tri à 2,5 fois le temps de C au lieu de 1,2 |
| Java, Julia, C# | compilation à la volée | échauffement avant la mesure | C36, 7 ms : 2,11 (Java), 1,30 (Julia) ; à froid : voir « Première exécution et démarrage » |
| Go | pas de directive d'intégration en ligne : le compilateur n'intègre une fonction que sous un coût fixe | jusqu'au 5 décembre, rien : l'insertion dans une table et l'écriture en partition restaient des appels, une fois par ligne ; depuis, elles sont écrites en deux temps aux sites d'appel | campagne publiée, portage d'avant : C4 1,47, T18 1,41 ; portage corrigé, mesuré à part : 0,78 et 0,83 fois le temps d'avant, 0,93 sur les douze requêtes |
| D, Zig, Odin, Nim | pas de règle des types qui dise, comme en C, que deux pointeurs ne se recouvrent pas | attribut de non-recouvrement sur le décodage aux positions retenues et sur la requête de VK | T6 avant puis après, entre la première et la deuxième campagne : 1,24 et 1,10 (D), 1,12 et 1,04 (Zig), 1,05 et 0,98 (Odin) |
| Swift, C3, Julia, Chapel, Mojo, Ada | ni cette règle, ni équivalent de `restrict` qui tienne | forme de décodage choisie par compilateur ; sur VK, la requête copiée dans des valeurs locales (C3 : fonctions gardées hors ligne) ; au niveau spécialisé, Julia, Swift et Ada écrivent le décodage en SIMD explicite | portable, T1 : de 1,04 à 1,28 ; T6 : de 0,94 à 1,33 |
| Pascal | ni règle des types ni attribut de non-recouvrement que son compilateur transmette à LLVM ; une variable de 64 bits ramenée à 32 bits est lue par moitiés | décodage par variables et tableaux locaux ; compteurs de 32 bits dans les boucles de sélection ; sur VK, requête copiée dans un tableau local et produit en deux temps | mesuré à part, portage réglé : T1 0,98, T6 0,94, VK 1,14 fois le temps de C ; avant le réglage : 1,34, 1,59 et 1,55 |
| D, Odin, Swift, Chapel, C3, Mojo | le vectoriseur n'assemble pas seize accumulateurs écrits d'un seul tenant | produit scalaire en deux temps : les voies en mémoire, puis leur réduction | VK, un fil, avant puis après : de 0,87 à 2,1 s, puis de 0,59 à 0,63 s |
| Go, Java | ni écriture non temporelle ni préchargement | au niveau spécialisé, répartition et sondes du niveau portable | spécialisé : 1,43 et 1,48 fois le temps de C |
| C3 | ni compression des voies retenues, ni écriture non temporelle | sélection tassée par une table ; répartition du niveau portable | spécialisé : 1,08 fois le temps de C |
| OxCaml | vecteurs de 256 bits au plus, sans masque ni compression ; aucune bibliothèque livrée ne nomme leurs instructions | niveau spécialisé en AVX2, primitives du compilateur déclarées une à une ; agrégation de T1 scalaire | spécialisé : 1,47 fois le temps de C ; T1 : 2,00 ; VK : 1,61 |
| Haskell | des vecteurs sans comparaison, masque, décalage, permutation par une variable ni compression | niveau spécialisé réduit à la recherche de sous-chaîne, au préchargement et au produit scalaire | spécialisé : 1,16 fois le portable (1,07 sans VK), contre 1,35 pour C ; VK : 1,60 dans la campagne, 1,10 une fois le produit scalaire récrit avec la fusion et les permutations à indices constants, que le portage ignorait |
| Fortran, Pascal | ni types vectoriels ni intrinsèques ; essai fait : gfortran n'atteint pas les primitives de GCC, et l'assembleur en ligne de FPC 3.2.2 ignore AVX-512 (celui de sa version de développement le connaît, d'après ses sources ; non essayé) | pas de niveau spécialisé | ce niveau rend 1,35 fois le portable à C |
| Fortran | ni entiers non signés, ni fils dans le langage | arithmétique signée qui déborde (`-fwrapv`) ; OpenMP | aucun |
| Mojo | ni fils publics, ni variables globales, ni pointeur nul | module privé de l'exécutif ; état passé aux tâches ; adresses entières | aucun |

Ce que l'architecture met hors de cause : le ramasse-miettes de Julia, Haskell, OxCaml, D, Go, Java et C# n'a rien
à parcourir, toute la mémoire des données étant hors du tas.

## À côté de la note

### Niveau spécialisé et fils

| Langage | Portable / spécialisé, 4 fils | Portable / spécialisé, 1 fil | Un fil / 4 fils, portable | Spécialisé, 4 fils, rapporté à C |
|---|---:|---:|---:|---:|
| Odin | 1,31 | 1,37 | 3,99 | 1,02 |
| C3 | 1,24 | 1,27 | 3,94 | 1,08 |
| C | 1,35 | 1,38 | 3,95 | 1,00 |
| C++ | 1,36 | 1,34 | 3,86 | 0,99 |
| D | 1,39 | 1,38 | 3,93 | 0,99 |
| Swift | 1,38 | 1,40 | 3,98 | 1,00 |
| Mojo | 1,36 | 1,38 | 3,93 | 1,01 |
| Chapel | 1,44 | 1,45 | 3,97 | 0,97 |
| Fortran |  |  | 4,05 |  |
| Rust | 1,40 | 1,43 | 4,00 | 1,00 |
| Nim | 1,38 | 1,42 | 3,95 | 1,01 |
| Ada | 1,36 | 1,43 | 4,00 | 1,05 |
| Zig | 1,40 | 1,46 | 4,01 | 1,02 |
| Julia | 1,38 | 1,42 | 3,83 | 1,05 |
| Haskell | 1,16 | 1,15 | 3,94 | 1,48 |
| C# | 1,61 | 1,66 | 3,92 | 1,19 |
| Go | 1,40 | 1,41 | 3,96 | 1,43 |
| Pascal |  |  | 3,96 |  |
| Java | 1,49 | 1,48 | 3,74 | 1,48 |
| OxCaml | 1,56 | 1,61 | 4,01 | 1,47 |

* **À ce niveau, douze langages se tiennent à 9 %** : Chapel, D, C++, Swift, C, Rust, Mojo, Nim, Odin, Zig, Ada et
  Julia, de 411 à 448 millions de lignes par seconde. C3 est à 1,08 fois le temps de C, C# à 1,19, Go à 1,43,
  OxCaml à 1,47, Haskell et Java à 1,48.
* **Il rend de 1,31 à 1,44 fois le portable** à ces douze langages. Il rend 1,24 à C3 ; 1,16 à Haskell, dont le
  niveau se réduit à la recherche de sous-chaîne, au préchargement et au produit scalaire de VK. Pour C#, OxCaml,
  Java et Go, VK porte une part du gain : il leur rend 1,61, 1,56, 1,49 et 1,40 avec elle, 1,38, 1,37, 1,32 et
  1,21 sans elle (1,07 pour Haskell).
* **Le niveau de Haskell était sous-écrit.** Le portage cherchait ses primitives vectorielles dans `GHC.Exts` ;
  `GHC.Prim` en a d'autres : multiplication-addition fusionnée, minimum, maximum, permutation à indices constants.
  Son produit scalaire, récrit avec la fusion et une réduction par permutations dans le registre, passe de 1,60 à
  1,10 fois le temps de C sur VK (mesuré à part). Les tableaux gardent le binaire de la campagne. Avec ces
  primitives, d'autres noyaux s'écriraient peut-être ; ce n'est pas essayé.
* **Il est écrit pour dix-huit langages, avec les moyens de chacun** : intrinsèques (C, C++, Rust, C#, Nim, et Chapel,
  qui déclare celles de clang), types vectoriels du langage ou de sa bibliothèque (Zig, Odin, C3, Go, Java, Mojo,
  Swift), primitives et fonctions intégrées du compilateur (Ada, OxCaml, Haskell), représentation intermédiaire de LLVM
  écrite en ligne (D, Julia). Jamais un noyau écrit dans un autre langage. Fortran et Pascal n'ont pas ce niveau, et
  l'essai a montré qu'ils ne pouvaient pas l'écrire avec les compilateurs de la campagne : gfortran n'atteint pas les
  primitives de GCC, et Pascal n'a que l'assembleur en ligne, qui ignore AVX-512 dans FPC 3.2.2. Avec la version de
  développement de Free Pascal, qui compile maintenant le portage, ce n'est pas essayé.
* **Chapel est maintenant dans la campagne** : 0,97 fois le temps du niveau spécialisé de C à quatre fils, 0,99 à
  un fil ; la mesure à part de la dernière fois donnait 0,98 et 1,00.
* **Quatre fils valent de 3,7 à 4 fils** : à quatre cœurs, le cadre de parallélisme ne coûte rien à personne.

### Classement au meilleur niveau

| Rang | Langage | Niveau | Débit, 4 fils | Temps rapporté au premier | Rang plausible | Rang de la note |
|---:|---|---|---:|---:|---|---:|
| 1 | Chapel | spécialisé | 448 | 1,00 | 1 à 1 | 8 |
| 2 | D | spécialisé | 439 | 1,02 | 2 à 7 | 5 |
| 3 | C++ | spécialisé | 436 | 1,03 | 2 à 7 | 4 |
| 4 | Swift | spécialisé | 434 | 1,03 | 2 à 8 | 6 |
| 5 | C | spécialisé | 433 | 1,04 | 3 à 9 | 3 |
| 6 | Rust | spécialisé | 433 | 1,04 | 2 à 8 | 10 |
| 7 | Nim | spécialisé | 428 | 1,05 | 3 à 10 | 11 |
| 8 | Mojo | spécialisé | 428 | 1,05 | 5 à 10 | 7 |
| 9 | Odin | spécialisé | 426 | 1,05 | 5 à 10 | 1 |
| 10 | Zig | spécialisé | 424 | 1,06 | 5 à 10 | 13 |
| 11 | Ada | spécialisé | 414 | 1,08 | 11 à 12 | 12 |
| 12 | Julia | spécialisé | 411 | 1,09 | 11 à 12 | 14 |
| 13 | C3 | spécialisé | 401 | 1,12 | 12 à 13 | 2 |
| 14 | C# | spécialisé | 365 | 1,23 | 14 à 14 | 16 |
| 15 | Fortran | portable | 311 | 1,44 | 15 à 16 | 9 |
| 16 | Go | spécialisé | 303 | 1,48 | 15 à 18 | 17 |
| 17 | OxCaml | spécialisé | 294 | 1,53 | 17 à 19 | 20 |
| 18 | Java | spécialisé | 293 | 1,53 | 16 à 19 | 19 |
| 19 | Haskell | spécialisé | 292 | 1,54 | 17 à 19 | 15 |
| 20 | Pascal | portable | 205 | 2,19 | 20 à 20 | 18 |

Le niveau spécialisé quand le langage en a un, le portable sinon : ce qu'un développeur de moteur livrerait dans chaque
langage, avec du SIMD explicite là où il sait l'écrire. Mêmes mesures, mêmes variantes. Le rang de ce classement est
repris dans le premier tableau, à côté du rang de la note.

* **Treize langages tiennent dans 12 %**, de Chapel (448) à C3 (401) ; douze dans 9 %.
* **Trois déplacements disent ce que la note ne dit pas.** Fortran passe de la 9e à la 15e place : il n'a pas de
  niveau spécialisé, et ne peut pas l'écrire avec le compilateur du banc. C3 passe de la 2e à la 13e : son niveau
  est partiel. C# passe de la 16e à la 14e : ses vecteurs explicites lui rendent ce que son compilateur ne fait pas.
* **Le bas du tableau se resserre** : Go, OxCaml, Java et Haskell sont à 1,48 à 1,54 fois le temps du premier. Deux
  corrections mesurées à part y déplaceraient deux langages : Haskell, dernier des quatre ici, passerait devant OxCaml
  et Java avec son produit scalaire corrigé (301 au lieu de 292) ; Go passerait devant Fortran avec ses insertions
  intégrées en ligne (326 au lieu de 303). Pascal, sans niveau spécialisé, ferme le classement. Avec sa nouvelle chaîne
  de compilation et son portage réglé, il ne le fermerait plus : 319 au lieu de 205, la 15e place, devant Fortran.
* **Ce classement ne remplace pas la note.** Les niveaux spécialisés n'ont pas la même étendue partout : il mesure
  aussi ce que l'auteur a su écrire dans chaque langage.

### Mémoire

| Langage | Mémoire de travail, maximum | Requête | Rapportée à C | Surcoût de départ |
|---|---:|---|---:|---:|
| Odin | 1 675 | C33 | 1,02 | 0 |
| C3 | 1 635 | C33 | 0,99 | 0 |
| C | 1 645 | C33 | 1,00 | 0 |
| C++ | 1 663 | C33 | 1,01 | 2 |
| D | 1 641 | C16 | 1,02 | 1 |
| Swift | 1 718 | C33 | 1,04 | 15 |
| Mojo | 1 646 | C33 | 1,00 | 8 |
| Chapel | 1 629 | C33 | 0,99 | 5 |
| Fortran | 1 665 | C33 | 1,01 | 1 |
| Rust | 1 636 | C33 | 1,00 | 9 |
| Nim | 1 665 | C33 | 1,01 | 0 |
| Ada | 1 625 | C33 | 0,99 | 1 |
| Zig | 1 710 | C33 | 1,04 | 6 |
| Julia | 1 685 | C33 | 1,02 | 294 |
| Haskell | 1 639 | C33 | 1,00 | 3 |
| C# | 1 678 | C33 | 1,02 | 32 |
| Go | 1 604 | C33 | 0,98 | 0 |
| Pascal | 1 645 | C16 | 1,02 | 0 |
| Java | 1 840 | C33 | 1,12 | 80 |
| OxCaml | 1 639 | C33 | 1,00 | 10 |

La mémoire de travail est la même pour tous, 1,6 à 1,8 Gio au plus fort : elle tient à l'architecture, arènes et
tampons hors du tas, pas au langage. Le langage se voit dans la mémoire de départ : 294 Mio de plus que C pour Julia,
80 pour Java, 32 pour C#, 15 pour Swift, 10 au plus pour les seize autres.

### Première exécution et démarrage

| Langage | Première exécution / temps à chaud | Pire requête | Démarrage, ms | Rapporté à C |
|---|---:|---|---:|---:|
| Odin | 1,20 | C36 : 2,84 | 146 | 1,07 |
| C3 | 1,18 | C36 : 2,47 | 144 | 1,05 |
| C | 1,19 | C36 : 2,20 | 137 | 1,00 |
| C++ | 1,21 | C36 : 2,96 | 147 | 1,07 |
| D | 1,25 | C36 : 5,68 | 142 | 1,04 |
| Swift | 1,29 | C36 : 5,81 | 159 | 1,16 |
| Mojo | 1,27 | C36 : 3,77 | 156 | 1,14 |
| Chapel | 1,28 | C36 : 4,57 | 182 | 1,33 |
| Fortran | 1,23 | C36 : 2,35 | 148 | 1,08 |
| Rust | 1,26 | C36 : 3,01 | 153 | 1,12 |
| Nim | 1,16 | C36 : 2,12 | 143 | 1,04 |
| Ada | 1,23 | C36 : 3,87 | 151 | 1,10 |
| Zig | 1,22 | C36 : 2,09 | 138 | 1,01 |
| Julia | 15,43 | C36 : 243,07 | 2 628 | 19,17 |
| Haskell | 1,21 | C36 : 3,17 | 162 | 1,18 |
| C# | 1,64 | C36 : 7,87 | 190 | 1,39 |
| Go | 1,18 | C36 : 2,29 | 141 | 1,03 |
| Pascal | 1,22 | C12 : 2,08 | 164 | 1,20 |
| Java | 3,64 | C36 : 22,12 | 379 | 2,76 |
| OxCaml | 1,19 | C36 : 2,20 | 186 | 1,36 |

La note est faite de temps à chaud : chaque processus s'échauffe avant d'être mesuré. Ce relevé dit ce que
l'échauffement écarte ; il n'entre pas dans la note.

* **Première exécution.** Les dix-sept langages compilés d'avance la paient de 1,16 à 1,29 fois leur temps à chaud,
  en moyenne géométrique des douze requêtes : à peu près le même prix pour tous, celui d'une mémoire et de caches
  encore froids. Leur pire requête est C36, qui dure 7 ms à chaud (de 2,1 à 5,8 fois ; C12 pour Pascal). Les trois
  langages compilés à la volée paient en plus leur compilation : C# 1,64 fois (7,9 sur C36), Java 3,6 fois (22 sur
  C36), Julia 15,4 fois ; sa première exécution de C36 dure 243 fois son temps à chaud, 2,2 s pour 9 ms.
* **Démarrage** : lancement du processus, chargement des colonnes, création des fils, arrêt. 137 ms pour C, de 138 à
  190 ms pour dix-sept autres, 379 ms pour Java, 2,6 s pour Julia.
* **Ce que cela pèse.** Un moteur est un processus qui dure : ces coûts s'y paient une fois par forme de requête. Ils
  comptent pour un outil lancé à chaque requête ou une fonction sans serveur ; le démarrage de Julia y pèserait
  dix-neuf fois celui de C, avant toute requête. Ni l'image compilée d'avance de Julia, ni les archives de classes de
  Java, ni la compilation d'avance de .NET n'ont été essayées.

### Taille du code et échappatoires

| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites | dont propres à x86 |
|---|---:|---:|---:|---:|---|---:|---:|
| ada | 3046 | 476 | 0 | 20527 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 28 ; adresses : 46 ; fonctions importées : 49 | 329 | 38 |
| c | 1684 | 187 | 0 | 16914 | sans objet : le langage ne vérifie rien | 94 | 94 |
| c3 | 2441 | 255 | 0 | 16147 | conversions de pointeurs : 20 ; fonctions du système déclarées : 6 | 131 | 0 |
| chapel | 2161 | 348 | 0 | 16442 | pointeurs C : 256 ; déréférencements : 92 ; fonctions du système déclarées : 2 ; types et fonctions de l'en-tête de clang déclarés : 41 | 247 | 130 |
| cpp | 1616 | 189 | 0 | 15559 | reinterpret_cast : 29 | 85 | 85 |
| csharp | 1761 | 247 | 1146 | 16715 | unsafe : 14 ; stackalloc, fixed : 11 ; mémoire native, système : 3 | 192 | 44 |
| d | 2175 | 275 | 0 | 16124 | cast : 190 ; __gshared : 20 ; fonctions du système déclarées : 2 ; IR de LLVM en ligne : 12 | 109 | 9 |
| fortran | 2651 | 0 | 0 | 15555 | c_f_pointer, transfer : 51 ; fonctions du système : 2 | 0 | 0 |
| go | 2247 | 240 | 2191 | 15968 | unsafe : 103 ; mémoire hors tas, système : 2 | 86 | 86 |
| haskell | 1994 | 67 | 3010 | 17312 | accès par adresse : 500 ; fonctions C importées : 5 ; primitives non boxées : 199 | 65 | 0 |
| java | 1880 | 192 | 1676 | 16597 | accès par adresse (Unsafe, segment FFM) : 264 ; fonctions natives : 4 | 95 | 0 |
| julia | 2428 | 336 | 0 | 16916 | pointeurs bruts : 276 ; fonctions natives : 11 ; bornes non vérifiées : 76 ; IR de LLVM en ligne : 16 | 242 | 4 |
| mojo | 2384 | 0 | 0 | 15760 | pointeurs non vérifiés : 354 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 ; intrinsèque de LLVM par son nom, assembleur en ligne : 3 | 71 | 3 |
| nim | 1860 | 220 | 0 | 15804 | cast : 88 ; addr : 112 ; fonctions importées : 44 ; gcsafe forcé : 20 | 95 | 36 |
| odin | 2553 | 273 | 0 | 16388 | conversions de pointeurs : 59 ; fonctions du système déclarées : 11 | 65 | 1 |
| oxcaml | 2243 | 304 | 2260 | 20044 | accès par adresse : 250 ; primitives du compilateur : 54 ; fonctions C appelées directement : 7 ; Obj.magic : 2 | 247 | 35 |
| pascal | 2833 | 0 | 3042 | 15210 | pointeurs (^ et @) : 661 ; fonctions du système : 3 | 0 | 0 |
| rust | 2369 | 272 | 0 | 17799 | unsafe : 191 ; accès sans borne : 23 ; fonctions du système : 1 | 91 | 91 |
| swift | 2176 | 300 | 2488 | 17805 | pointeurs non vérifiés : 243 ; mémoire réinterprétée : 57 ; état partagé hors contrôle : 21 ; intrinsèques de clang, module Builtin : 60 | 156 | 58 |
| zig | 2114 | 2 | 0 | 16127 | conversions de pointeurs : 55 ; appels du système : 9 ; assembleur : 3 | 45 | 3 |

Lignes non vides hors commentaires ; octets du même texte compressé par zlib ; occurrences des constructions qui
sortent de ce que le langage vérifie ou gère ; primitives vectorielles explicites, et celles qui nomment une
instruction de x86 (`olap/tools/count.py`). Les vingt textes pèsent de 15 à 21 Ko compressés : écrire ce moteur
demande à peu près le même volume de code dans chaque langage, et aucun portage ne se passe d'échappatoire. Le niveau
spécialisé de Mojo est dans le même fichier que son niveau portable, celui de Zig presque entièrement : la troisième
colonne ne les compte pas. La mesure est grossière ; elle ne départage que des écarts francs.

### Ce qui se recompilerait pour ARM

| Implémentation | Primitives vectorielles explicites | dont propres à x86 | Niveau portable pour aarch64 | Niveau spécialisé pour aarch64 |
|---|---:|---:|---|---|
| ada | 329 | 38 |  | non essayé : pas de compilateur croisé installé |
| c | 94 | 94 | non essayé : pas d'en-têtes de la bibliothèque C pour aarch64 | échoue : `/opt/llvm-23/lib/clang/23/include/immintrin.h:14:2: error: "This header is only meant to be used on x86 and x64 architecture"` |
| c3 | 131 | 0 | compile | compile |
| chapel | 247 | 130 |  | non essayé : l'exécutif n'est construit que pour x86-64 |
| cpp | 85 | 85 | non essayé : pas d'en-têtes de la bibliothèque C pour aarch64 | échoue : `/opt/llvm-23/lib/clang/23/include/immintrin.h:14:2: error: "This header is only meant to be used on x86 and x64 architecture"` |
| csharp | 192 | 44 |  | sans objet : le même code intermédiaire ; ses appels propres à x86 lèveraient une exception à l'exécution |
| d | 109 | 9 | compile | échoue : `LLVM ERROR: Do not know how to split the result of this operator!` |
| fortran | 0 | 0 |  | pas de niveau spécialisé |
| go | 86 | 86 | compile | échoue : `./special.go:64:19: undefined: archsimd.BroadcastInt32x16` |
| haskell | 65 | 0 |  | non essayé : pas de compilateur croisé installé |
| java | 95 | 0 |  | sans objet : le même code intermédiaire s'exécute sur ARM, et l'interface vectorielle du langage est portable |
| julia | 242 | 4 |  | non essayé : le code est compilé à l'exécution, il n'y a pas de compilation croisée |
| mojo | 71 | 3 | compile | échoue : `LLVM ERROR: Do not know how to split the result of this operator!` |
| nim | 95 | 36 | compile | échoue : `/opt/llvm-23/lib/clang/23/include/immintrin.h:14:2: error: "This header is only meant to be used on x86 and x64 architecture"` |
| odin | 65 | 1 | compile | échoue : `special.odin(343:3) Error: '_mm_sfence' is not declared by 'x86'` |
| oxcaml | 247 | 35 |  | non essayé : le compilateur installé ne vise que x86-64 |
| pascal | 0 | 0 |  | pas de niveau spécialisé |
| rust | 91 | 91 |  | non essayé : la bibliothèque standard de la cible n'est pas installée (`rustup target add`) |
| swift | 156 | 58 |  | non essayé : la bibliothèque standard de la cible n'est pas installée |
| zig | 45 | 3 | compile | échoue : `error: unknown asm constraint 'v'` |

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
* **Cinq ont une couche à réécrire**, que le reste du texte appelle : 35 primitives du compilateur pour OxCaml, 36
  intrinsèques importées pour Nim, 38 fonctions intégrées de GCC pour Ada, 44 appels pour C#, 58 pour Swift.
* **Cinq sont à réécrire en grande partie.** C, C++ et Rust nomment x86 à chaque ligne vectorielle, par les
  intrinsèques ; Chapel une fois sur deux (130 sur 247), par les intrinsèques de clang qu'il déclare. Go aussi à
  chaque ligne, mais par des types : son paquet vectoriel (`simd/archsimd`) a des types de 128 bits pour arm64, et
  le portage n'emploie que ceux de 256 et de 512 bits, que le paquet n'a que pour x86. Un paquet `simd` à largeur
  indifférente existe à côté, expérimental comme lui ; le portage ne l'a pas essayé.
* **Le niveau portable, celui de la note, compile pour ARM** dans les sept langages où l'essai était possible.

Le relevé compte des occurrences, pas un effort : une intrinsèque de x86 a souvent son équivalent sur ARM, une
compression de voies ou une écriture non temporelle pas toujours.

## Le repère : DuckDB, ClickHouse et, pour VK, FAISS

| Requête | 1 fil : meilleur écrit à la main | meilleur moteur | rapport | 4 fils : meilleur écrit à la main | meilleur moteur | rapport |
|---|---|---|---:|---|---|---:|
| T1 | Chapel, spécialisé : 169,8 ms | DuckDB : 1 004,3 ms | 0,17 | Chapel, spécialisé : 44,6 ms | DuckDB : 256,5 ms | 0,17 |
| T6 | Julia, spécialisé : 48,3 ms | DuckDB : 250,3 ms | 0,19 | Chapel, spécialisé : 12,4 ms | DuckDB : 70,6 ms | 0,18 |
| T9 | Odin, spécialisé : 848,1 ms | DuckDB : 2 998,0 ms | 0,28 | Rust, spécialisé : 230,2 ms | DuckDB : 802,4 ms | 0,29 |
| T18 | Julia, spécialisé : 1 057,7 ms | ClickHouse : 3 223,0 ms | 0,33 | Swift, spécialisé : 272,7 ms | DuckDB : 642,1 ms | 0,42 |
| TS | Mojo, spécialisé : 1 004,8 ms | DuckDB : 3 151,7 ms | 0,32 | Mojo, spécialisé : 255,5 ms | DuckDB : 829,5 ms | 0,31 |
| C4 | Chapel, spécialisé : 196,6 ms | ClickHouse : 138,0 ms | 1,42 | Swift, spécialisé : 50,7 ms | ClickHouse : 41,0 ms | 1,24 |
| C12 | Swift, spécialisé : 219,1 ms | DuckDB : 402,4 ms | 0,54 | Swift, spécialisé : 50,0 ms | ClickHouse : 114,5 ms | 0,44 |
| C16 | Ada, spécialisé : 774,5 ms | ClickHouse : 978,0 ms | 0,79 | Ada, spécialisé : 196,7 ms | ClickHouse : 183,0 ms | 1,07 |
| C20 | Ada, spécialisé : 138,6 ms | DuckDB : 850,3 ms | 0,16 | Zig, spécialisé : 37,8 ms | DuckDB : 239,9 ms | 0,16 |
| C33 | Swift, spécialisé : 1 465,8 ms | DuckDB : 2 100,0 ms | 0,70 | D, spécialisé : 391,2 ms | DuckDB : 617,5 ms | 0,63 |
| C36 | C, spécialisé : 24,7 ms | DuckDB : 44,0 ms | 0,56 | Chapel, portable : 6,7 ms | DuckDB : 18,0 ms | 0,37 |
| VK | C, spécialisé : 475,6 ms | FAISS : 4 987,5 ms | 0,10 | C++, spécialisé : 121,4 ms | FAISS : 1 227,4 ms | 0,10 |

* **Ils ne sont pas des concurrents** : une requête écrite à la main saute ce qu'un moteur doit gérer (analyse, plan,
  valeurs nulles, types quelconques, dépassements).
* **Le critère fixé avant les mesures est tenu** : sur chaque requête, à un fil et à quatre, le meilleur temps écrit à
  la main ne dépasse pas deux fois celui du meilleur moteur. Pire rapport : 1,42, sur C4 à un fil.
* **ClickHouse bat toutes les versions écrites à la main** sur C4, les valeurs distinctes, et, à quatre fils, sur C16.
* **Sur le tri**, les versions écrites à la main prennent le tiers du temps de DuckDB : elles trient des tuples de
  16 octets dont elles connaissent la forme, le moteur des lignes quelconques.
* **Sur VK, aucun des deux n'est un moteur de vecteurs** : DuckDB y met 6,0 s à quatre fils, ClickHouse 8,6 s, la
  référence en C 146 ms au niveau portable. FAISS, bibliothèque de référence de la recherche exacte, est là pour
  cela : 1,23 s à ses réglages par défaut, soit 8,4 fois le temps de la référence. À ces réglages, son parcours
  n'est pas découpé en tranches qui tiennent dans le cache ; celui du banc l'est, et il ne fait que cette requête.
  FAISS a mieux : par son chemin BLAS, essayé avant la campagne et hors d'elle, il mettait 0,43 s
  ([`docs/V7.md`](docs/V7.md), 29, point 2), deux à trois fois le temps de la référence.
* **En moyenne géométrique**, les vingt langages au niveau portable devancent les deux moteurs : de 188 à 325
  millions de lignes par seconde, contre 119 pour DuckDB et 84 pour ClickHouse.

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

* **Machine** : une machine virtuelle à 4 cœurs (un fil par cœur) sur un Xeon Emerald Rapids (famille 6, modèle 207,
  AVX-512), 15 Gio de mémoire. « Tous cœurs » vaut donc quatre fils.
* **Cellule** : un langage, un niveau, un nombre de fils, une requête. Un processus par cellule et par passe : il
  charge ses colonnes, s'échauffe (une exécution ; trois au moins pour Java, C#, Julia et les moteurs de référence),
  puis répète la requête de 5 à 100 fois, trois secondes au plus ; son temps est la médiane des répétitions. Il donne
  aussi le temps de sa première exécution et sa durée entière : le froid se lit à côté de la note.
* **Passes** : trois ; dans chacune, l'ordre des groupes (une requête à un nombre de fils), puis celui des langages
  dans le groupe, sont tirés au hasard. Le temps d'une cellule est la médiane de ses trois processus.
* **Constructions** : chaque implémentation est construite par son `build.sh` depuis les fichiers suivis par git ;
  l'empreinte de chaque binaire est relevée (pour C#, Java et Julia, c'était celle d'un lanceur : voir plus bas).
* **Note** : moyenne géométrique des douze débits (lignes de la table de faits par seconde ; pour VK, couples d'une
  requête et d'un vecteur), niveau portable, quatre fils, poids égaux.
* **Incertitude** : 20 000 variantes ; chacune retire au sort, avec remise, les trois passes de chaque requête, les
  mêmes pour tous les langages, puis tire les poids des requêtes (autour de l'égalité ; les cinq requêtes sur les
  données de TPC-H et les six de ClickBench à égalité, VK gardant son poids ; une requête retirée). Le tirage est
  apparié parce que les cellules d'une requête mesurées dans la même passe partagent l'état de la machine : à
  quatre fils, 58 % de la variance entre passes leur est commune.
* Les règles ont été écrites et poussées avant les mesures ([`docs/V7.md`](docs/V7.md), 9, 10, 20, 23, 25 et 29).
  Le tirage apparié fait exception : il vient d'une relecture, après la campagne, et a été fixé avant le recalcul
  (31 et 32), où les deux lectures sont données.
* **Deux défauts de ce protocole**, trouvés par une relecture après la campagne et corrigés dans l'outil pour la
  suite ([`docs/V7.md`](docs/V7.md), 31 et 32). Le nombre d'exécutions d'échauffement de Java, de C#, de Julia et
  des moteurs était déduit d'un temps encore froid : 32 de leurs 194 cellules se sont échauffées moins de 0,9 s,
  au lieu de la seconde visée. Une seule en est faussée : Java sur C36, dont les répétitions passent de 20 à 9,5 ms
  pendant la mesure ; son temps publié, 14,9 ms, vaut 10,7 ms une fois établi, et sa note 203 au lieu de 197. Le
  rapport signale maintenant toute cellule qui accélère encore pendant la mesure. Et cent répétitions au plus ne
  donnaient que 0,7 s de mesure à C36, qui dure 7 ms. L'outil échauffe désormais jusqu'à ce qu'une seconde soit
  écoulée, et mesure trois secondes quelle que soit la requête. Remesuré ainsi à part, Java est à 1,53 fois le
  temps de C sur C36, au lieu de 2,11 ; mais une seconde ne suffit pas toujours, et son niveau spécialisé y accélère
  encore de 1,33 fois pendant la mesure.
* **Deux défauts de l'outil, trouvés le 5 décembre** en relisant une mesure à part ([`docs/V7.md`](docs/V7.md), 36 et
  37), et corrigés. L'empreinte relevée pour C#, Java et Julia était celle du script qui les lance, pas celle du code :
  elle n'a pas changé d'une campagne à l'autre quand leurs sources changeaient. Pour ces trois langages, ce qui a été
  mesuré dans la campagne publiée n'est établi que par le commit et ses sources ; l'outil prend maintenant l'empreinte
  de ce que le lanceur lance. Et un témoin d'un langage compilé à la volée était échauffé comme un langage compilé
  d'avance : une mesure à part de C# a dû être refaite. Aucun des deux ne touche le classement, où Java, C# et Julia
  sont mesurés sous leur nom, par leur protocole.
* **Ce que disent les empreintes**, depuis le 6 décembre. Les binaires de Go et l'assemblage de C# n'embarquent plus
  l'identifiant du commit : leur empreinte ne dépend que de leurs sources, et leur code n'a pas changé. Celle d'un
  binaire Pascal dépend du jour où sa chaîne a été installée : Free Pascal y inscrit la date de construction du
  compilateur ([`docs/V7.md`](docs/V7.md), 38 et 39).

## Limites

* **Une architecture.** Le banc compare des langages sur un moteur vectorisé à partitions ; un moteur qui compile
  chaque requête tirerait autre chose de certains langages.
* **Vingt couples d'un langage et d'un compilateur, à une date.** Ce qui est classé, c'est un langage dans un
  compilateur. La même source de C, par gcc au lieu de clang, s'écarte de 8 % ; Zig est mesuré par sa version de
  développement, et sa version stable est 8 % derrière (« Les témoins ») ; Pascal, par la version de développement de
  son compilateur et LLVM, regagne 27 % (« Free Pascal de développement »). Java, par l'OpenJDK 25 au lieu du 27,
  regagne 2 %, et rien par GraalVM (« Pascal au temps de C »). Deux compilateurs sont sortis depuis que les chaînes de
  la campagne ont été arrêtées, et ne sont pas mesurés : Free Pascal 3.2.4, du 8 novembre 2026 (la campagne a mesuré la
  3.2.2, de 2021), et OxCaml 5.4.0+ox9, qui apporte un type vectoriel de 512 bits derrière une option bêta (le banc
  mesure la 5.4.0-ox7, qui s'arrête à 256 bits).
* **La place de Pascal n'est pas celle du langage.** Elle était celle de Free Pascal 3.2.2 (pas d'AVX-512, pas de
  vectorisation). Par la version de développement (3.3.1), son générateur LLVM et le clang du banc, et une fois profilé
  et réglé pour eux, le portage est mesuré à part au temps de C (« Pascal au temps de C ») ; la prochaine campagne le
  mesurera ainsi. Cette chaîne n'est pas une version publiée : elle est arrêtée à un commit ; son générateur LLVM
  annonce LLVM 7 à 17 et tourne ici avec LLVM 23 ; il ne se lie que par l'éditeur de liens de LLVM. Pascal n'a toujours
  pas de niveau spécialisé.
* **Un auteur, une référence en C, aucune relecture par des experts.** Les dix-neuf portages partent de la référence ;
  ses choix peuvent favoriser les langages proches de C. Deux cas en ont été trouvés. La règle des types de C suffisait
  à vectoriser le décodage aux positions retenues : quatre portages ont dû le dire autrement (D, Zig, Odin, Nim), trois
  l'écrivent en SIMD explicite à leur niveau spécialisé (Julia, Swift, Ada), et au niveau portable Swift, C3, Julia,
  Chapel, Mojo et Ada n'ont pas de quoi le dire. Sur VK, c'est un portage qui a corrigé la référence. Chaque portage a
  été réglé jusqu'à ce que ses écarts soient expliqués ou consignés, pas jusqu'à un effort égal, et aucun n'a été relu
  par un expert de son langage : une relecture extérieure, le 2 décembre, a trouvé en un jour que le niveau spécialisé
  de Haskell ignorait des primitives que son compilateur offre, et qu'une option de Go passait pour inexistante. Une
  seconde, le 5 décembre, a trouvé que trois appels par ligne n'étaient pas intégrés en Go, et que la construction de
  Haskell ne visait pas le processeur de la machine, alors qu'un essai et un témoin disaient l'avoir vérifié. Et le
  choix d'un compilateur pesait plus que tout cela : celui de Pascal lui coûtait un quart de son temps. Son portage
  n'avait jamais été profilé : un profil de deux requêtes y a trouvé quatre causes qui, avec le produit scalaire repris,
  lui coûtaient encore 13 %. Onze des dix-neuf portages l'avaient été pendant leur écriture, sur une à quatre requêtes.
  Java et C#, qui ne l'avaient jamais été, l'ont été le 7 décembre : ils y gagnent 9 et 7 %, sans changer de place
  (« Java et C# après un profil »). Le décodage qu'ils ont reçu alors a été porté en OxCaml, qui le garde, et en Go, qui
  ne le garde pas (« Le même décodage en OxCaml et en Go ») ; ces deux-là ont eu ensuite leur profil entier, qui trouve
  peu : 13 % sur T1 en Go, 7 % sur trois requêtes en OxCaml, et pas une place (« Go et OxCaml profilés en entier »). Les
  cinq derniers du classement publié ont ainsi tous été profilés. Ada, D, Zig, Rust et C++ n'ont jamais eu de profil.
  Des écarts restent sans cause établie : T1 en Chapel (1,28), en Julia (1,22), en Swift et en Nim (1,13) ; T6 en Ada
  (1,33) et en Julia (1,19).
* **Le niveau portable note aussi le vectoriseur.** Sur VK, six langages y paient de 3,7 à 9,2 fois le temps de C ; le
  niveau spécialisé ramène cinq d'entre eux entre 1,1 et 1,6 ; Pascal n'en a pas, et ce sont son nouveau compilateur et
  l'opération fusionnée de sa bibliothèque qui le ramènent à 1,14, au niveau portable, mesuré à part. Un développeur de
  moteur écrirait ce noyau en SIMD explicite ; la note reste au niveau portable, et un second classement, au meilleur
  niveau de chaque langage, est donné à côté.
* **Aucun portage n'est compilé avec un profil.** C# et Java en ont un à l'exécution, par construction ; Go en accepte
  un à la compilation, que le banc n'emploie pas : avec lui, le portage de la campagne gagnait 6 % ; le portage corrigé,
  rien (« Seconde relecture »).
* **Java est mesuré avec `sun.misc.Unsafe`**, l'outil des moteurs écrits en Java, que le JDK annonce retirer. Avec
  l'API qui le remplace, sa note était de 168 le 29 novembre, sur dix requêtes ; elle est ici de 210 sur les onze
  requêtes d'avant, et de 197 avec VK.
* **Java est mesuré par l'OpenJDK 27**, la dernière version publiée. L'OpenJDK 25 est 2 % devant lui sur ce banc, et
  21 % sur T1 : les versions 26 et 27 y sont plus lentes, sans que la cause soit cherchée (« Pascal au temps de C »).
  L'auteur a gardé le 27 ; le 25 sera mesuré à côté dans la campagne complète. Les processus de Java reçoivent aussi de
  la machine des options de diagnostic (`_JAVA_OPTIONS`) que le lanceur n'écarte pas ; elles ne touchent pas le code du
  banc. Et les témoins de Java sont lancés sans retirer une variable d'environnement que le lanceur du portage retire :
  sur quinze tours, cela ne change rien (1,00 fois le temps, quand le même lanceur lancé deux fois s'écarte de 2 %).
* **Une machine partagée**, quatre cœurs, un seul constructeur, trois passes d'une traite, et un hôte qui change d'un
  démarrage à l'autre : voir « Ce qui est sûr ». Le 5 décembre, elle a redémarré sur un processeur d'une autre
  génération (famille 6, modèle 173) : les mesures à part de ce jour ne se rapprochent de la campagne que par leurs
  rapports, jamais par leurs temps. Rien n'est dit du passage à des dizaines de cœurs ni de NUMA. Le bruit de la mesure
  change d'une machine à l'autre : 9,6 % d'écart médian entre passes le 2 décembre, de 4 à 5 % le 5, 12 % le 6, puis
  14,5 %, 10 % et 16 % dans les trois mesures du 7 ; ce dernier jour, deux copies du même binaire s'écartent de 0,75 à
  1,40 sur une requête d'une passe, et deux constructions du même code de 17 % sur une requête, à chacune des cinq
  passes, sans que rien ne s'en retrouve hors campagne (« Go et OxCaml profilés en entier »).
* **Un protocole qui avait deux défauts** dans la campagne publiée, et un outil qui en avait deux autres, trouvés le
  5 décembre : voir « Comment c'est mesuré ».
* **Le niveau spécialisé n'est pas de la même étendue partout** : complet pour treize langages, partiel pour C3, Go,
  Java, OxCaml et Haskell, absent pour Fortran et Pascal, qui ne pouvaient pas l'écrire avec les compilateurs de la
  campagne. Il se compare donc mal d'un langage à l'autre, et il n'entre pas dans la note.
* **Une seule requête en virgule flottante**, d'une seule dimension, sur des composantes entières : VK mesure le
  débit du calcul flottant, pas ses arrondis ni ses cas particuliers.
* **Ce que les douze requêtes ne font pas travailler**, et qui pèse dans un moteur d'aujourd'hui : les valeurs
  nulles (aucune colonne n'en a) ; l'exécution plus grande que la mémoire (tout est chargé avant la mesure) ; le
  semi-structuré (JSON, types imbriqués) ; les fonctions de fenêtre, les jointures ASOF, le tri de chaînes ; la
  compression des chaînes (elles sont en clair) ; l'exécution sur ARM (le relevé ne fait que compiler) ; la
  concurrence à état partagé et sous contention ; les latences de queue ; le coût d'un ramasse-miettes quand la
  mémoire ne peut pas rester hors du tas. Hors sujet pour un classement de langages : l'optimiseur, le distribué,
  le GPU.
* **Un format maison**, simple à décoder dans vingt langages : quatre encodages d'entiers choisis par taille ; ni
  les pages, ni les encodages de chaînes de Parquet.
* **Un cinquième de ClickBench**, et six de ses 43 requêtes : ces temps ne se comparent pas à ceux qu'il publie. Le
  tri et VK ne sont d'aucune des deux suites ; VK emprunte ses vecteurs à SIFT1M.
* **Des repères à leurs réglages par défaut**, dans une version, sur le stockage qu'ils choisissent.

## Vérifier et reproduire

Le garde-fou ne mesure et ne compile rien : il recalcule le rapport et l'analyse depuis les mesures brutes, à l'octet
près, vérifie les empreintes des résultats et la cohérence du dépôt.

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

Mesurer (étalonnage, puis trois passes ; la commande reprend une campagne interrompue), puis analyser :

```bash
/opt/olap-venv/bin/python olap/tools/campaign.py run results/ma_campagne --passes=3
```

```bash
/opt/olap-venv/bin/python olap/tools/analyze.py results/ma_campagne
```

Refaire le relevé de portabilité vers ARM (compilations croisées, rien n'est exécuté ; deux minutes) :

```bash
python3 olap/tools/arm.py
```

Mesurer les témoins dans une campagne à part, puis en tirer le tableau ; réunir les campagnes complètes :

```bash
/opt/olap-venv/bin/python olap/tools/campaign.py run results/mes_temoins --threads=4 \
  --impls=c,c_copy1,c_copy2,c_novec,c_gcc
```

```bash
/opt/olap-venv/bin/python olap/tools/witness.py results/mes_temoins
```

```bash
/opt/olap-venv/bin/python olap/tools/pool.py results/olap_c results/olap_d results/olap_e results/olap_f
```

## Le dépôt

| Chemin | Contenu |
|---|---|
| [`olap/SPEC.md`](olap/SPEC.md) | spécification commune : contrat d'une implémentation, format des colonnes, primitives, plans physiques, niveaux, liste de contrôle |
| `olap/<langage>/` | les vingt implémentations, chacune avec son `build.sh`. [`olap/c`](olap/c) est la référence ; les dix-neuf portages tiennent une liste de contrôle (`CHECKLIST.md`) : ce qui est fait comme la référence, ce que le langage empêche, ce que le portage a appris |
| `olap/queries/`, `olap/expected/` | les douze requêtes en SQL ; leurs résultats de référence, aux deux échelles |
| `olap/witness/` | les témoins : des portages construits autrement (C en double, C sans vectoriseur, C par gcc, Zig stable, Go sans vérifications de bornes, Go avec profil, OxCaml avec son vectoriseur, Go, Haskell, Pascal et C# tels qu'ils étaient avant le 5 décembre, Pascal par le générateur natif de Free Pascal 3.3.1, Pascal du 5 décembre et Pascal par LLVM 18, Java par l'OpenJDK 25 et par GraalVM, Java, C#, Go et OxCaml du 6 décembre, OxCaml d'avant son profil, Go, Java et OxCaml du 7 décembre, un témoin de Haskell rétracté) ; hors classement |
| `olap/tools/` | données (`make_data.py`, `msc.py`), moteurs de référence (`engines.py`), validation (`check.py`), campagne (`campaign.py`), analyse (`analyze.py`), campagnes réunies (`pool.py`), témoins (`witness.py`), taille du code (`count.py`), essais de compilation pour ARM (`arm.py`) |
| `results/olap_f/` | la campagne publiée : mesures brutes, étalonnage, empreintes des binaires, rapport, analyse, taille du code, relevé ARM |
| `results/witness/` à `results/witness9/`, `results/pool.md` | les neuf campagnes à part des témoins, du 2 au 14 décembre ([`docs/V7.md`](docs/V7.md), 31 à 47) ; les quatre campagnes complètes réunies |
| `results/olap_e/`, `results/chapel_s/` | la campagne d'avant (v7.2, onze requêtes : [`docs/V7.md`](docs/V7.md), 26) et la mesure à part du niveau spécialisé de Chapel (28) |
| `results/olap_d/`, `results/olap_c/` | plus anciennes : v7.1, douze niveaux spécialisés ([`docs/V7.md`](docs/V7.md), 24) ; v7, dix requêtes (21) |
| `results/olap_a/`, `results/olap_b/` | mesures des étapes A (référence C et moteurs) et B (première vague) |
| [`docs/V7.md`](docs/V7.md) | plan daté, puis procès-verbal de chaque étape |
| [`docs/HISTORY.md`](docs/HISTORY.md) | les étapes v1 à v6.1 et leur archive |
| `env/`, `tools/` | installation des chaînes et des données (`env/install.sh`), versions relevées (`env/toolchains.txt`), garde-fou (`tools/check.sh`) |
