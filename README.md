# Quels langages servent le mieux le cœur d'un moteur OLAP ?

*Classement mesuré de 20 langages, 30 novembre 2026. Onze requêtes (dix de TPC-H et de ClickBench, et un grand
tri) sont écrites à la main dans chaque langage, selon une même architecture de moteur vectorisé, comme les écrirait
un développeur de moteur : table de hachage maison, arènes, mémoire hors tas, boucles sans vérification. La note
n'est faite que de mesures : le débit sur tous les cœurs de la machine. DuckDB et ClickHouse, sur les mêmes données
et la même machine, donnent un repère absolu ; ils ne sont pas des concurrents. Plan écrit avant les mesures et
procès-verbal de chaque étape : [`docs/V7.md`](docs/V7.md) ; spécification commune : [`olap/SPEC.md`](olap/SPEC.md) ;
l'étude d'avant (v1 à v6.1 : sept noyaux, un code naturel, une grille jugée) : [`docs/HISTORY.md`](docs/HISTORY.md).*

**En bref.** Quatorze langages sur vingt tiennent dans 11 % : écrits selon la même architecture, C, D, C++, Odin,
Chapel, C3, Fortran, Swift, Mojo, Rust, Nim, Ada, Zig et Julia donnent à peu près le même moteur, et la mesure ne
sépare que les extrémités de ce groupe. Les six autres sont derrière pour une raison que la mesure nomme : leur
compilateur ne vectorise pas les boucles, et le calcul d'expressions leur coûte de 1,8 à 2,5 fois le temps de C. Le
ramasse-miettes, lui, n'entre pas en jeu : toute la mémoire des données est hors du tas. Dix-huit langages ont aussi
un niveau spécialisé, en SIMD explicite, écrit avec leurs seuls moyens : onze s'y tiennent à 5 % dans la campagne, et
Chapel, mesuré à part, y est à hauteur de C.

**Depuis la première publication** (29 novembre, dix requêtes : [`docs/V7.md`](docs/V7.md), 21). Une onzième
requête, le tri ; le niveau spécialisé écrit dans onze langages de plus ; et deux corrections que ces travaux ont
fait trouver. Java lisait sa mémoire hors tas par l'API qui remplace `sun.misc.Unsafe` : avec `Unsafe`, il a quitté
le dernier rang pour l'étage de Pascal. Le décodage aux positions retenues n'était vectorisé qu'en C et dans les
langages qui partagent sa règle des types : D, Zig, Odin et Nim le disent maintenant autrement, et l'écart de T6 s'est
refermé. Cette campagne est la troisième ; la machine virtuelle a redémarré depuis la deuxième, et une requête n'y
dure plus le même temps avec les mêmes binaires : voir « Ce qui est sûr, et ce qui ne l'est pas ».

## Le classement

| Rang | Langage | Débit, portable, 4 fils | Temps rapporté au premier | Rang plausible | Devance le suivant | Étage | Portable, 1 fil | Spécialisé, 4 fils | Spécialisé, 1 fil |
|---:|---|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | C | 288 | 1,00 | 1 à 7 | 68 % | 1 | 72 | 362 | 96 |
| 2 | D | 283 | 1,01 | 1 à 9 | 65 % | 1 | 73 | 367 | 95 |
| 3 | C++ | 279 | 1,03 | 2 à 9 | 53 % | 1 | 71 | 362 | 94 |
| 4 | Odin | 279 | 1,03 | 1 à 11 | 57 % | 1 | 72 | 357 | 94 |
| 5 | Chapel | 278 | 1,03 | 2 à 11 | 36 % | 1 | 72 |  |  |
| 6 | C3 | 278 | 1,03 | 1 à 9 | 76 % | 1 | 71 | 338 | 86 |
| 7 | Fortran | 277 | 1,04 | 3 à 11 | 48 % | 1 | 70 |  |  |
| 8 | Swift | 275 | 1,04 | 2 à 11 | 66 % | 1 | 71 | 370 | 96 |
| 9 | Mojo | 275 | 1,05 | 3 à 12 | 48 % | 1 | 71 | 356 | 94 |
| 10 | Rust | 274 | 1,05 | 4 à 12 | 55 % | 1 | 69 | 360 | 92 |
| 11 | Nim | 274 | 1,05 | 5 à 11 | 98 % | 1 | 71 | 355 | 93 |
| 12 | Ada | 263 | 1,09 | 11 à 14 | 44 % | 1 | 67 | 354 | 92 |
| 13 | Zig | 263 | 1,10 | 11 à 14 | 90 % | 1 | 68 | 360 | 93 |
| 14 | Julia | 258 | 1,11 | 12 à 14 | 100 % | 1 | 70 | 356 | 96 |
| 15 | Haskell | 241 | 1,20 | 15 à 16 | 92 % | 2 | 62 | 248 | 65 |
| 16 | C# | 233 | 1,23 | 15 à 16 | 98 % | 2 | 60 | 310 | 83 |
| 17 | Go | 223 | 1,29 | 17 à 17 | 100 % | 3 | 55 | 263 | 66 |
| 18 | Pascal | 206 | 1,39 | 18 à 19 | 93 % | 4 | 54 |  |  |
| 19 | Java | 199 | 1,44 | 18 à 19 | 99 % | 4 | 54 | 264 | 66 |
| 20 | OxCaml | 187 | 1,54 | 20 à 20 |  | 5 | 47 | 254 | 65 |
| | *DuckDB* | *129* | | | | | *35* | | |
| | *ClickHouse* | *91* | | | | | *25* | | |

* **Débit** : millions de lignes de la table de faits traitées par seconde, en moyenne géométrique des onze
  requêtes ; quatre fils, niveau portable (la source n'emploie ni types vectoriels ni intrinsèques). C'est la note :
  elle fixe l'ordre.
* **Rang plausible** : du 5e au 95e centile du rang sur 20 000 variantes ; une variante retire au sort les processus
  mesurés, puis les poids des requêtes.
* **Devance le suivant** : la part des variantes où le langage a une meilleure note que celui de la ligne suivante.
* **Étage** : deux étages ne sont séparés que si chaque langage du premier devance chaque langage du second dans
  95 % des variantes au moins. Seul l'ordre des étages est établi.
* **Spécialisé** : mêmes plans, avec le SIMD explicite (AVX-512 ; AVX2 pour OxCaml), le préchargement et les
  écritures non temporelles ; écrit pour dix-huit langages, chacun avec ce qu'il sait écrire. Celui de Chapel, écrit
  après la campagne, est mesuré à part : il n'est pas dans ce tableau.
* *En italique* : les deux moteurs de référence, hors classement.

### Ce qui est sûr, et ce qui ne l'est pas

* **Cinq étages** : les quatorze premiers ; Haskell et C#, à 1,20 et 1,23 fois le temps du premier ; Go, à 1,29 ;
  Pascal et Java, à 1,39 et 1,44 ; OxCaml, à 1,54. Ce sont les étages de la campagne précédente.
* **Dans le premier étage, pas de coupure, mais presque une.** 11 % séparent C de Julia. Ada, Zig et Julia ferment
  l'étage : chacun des onze autres les devance dans 93 % des variantes au moins, et dans plus de 95 % sauf Mojo
  devant Ada et Zig. Entre les onze premiers, rien n'est établi : C devance D dans 68 % des variantes, et Nim, le
  onzième, dans 96 %.
* **Deux paires ne sont pas départagées** : Haskell et C# (Haskell devant dans 92 % des variantes) ; Pascal et Java
  (93 %).
* **L'ordre du premier étage ne se lit pas.** Quatorze langages ont exactement les mêmes binaires que dans la
  campagne précédente. Odin y passe pourtant de la 1re à la 4e place, C3 de la 3e à la 6e, Zig de la 9e à la 13e ;
  D monte de la 5e à la 2e, Fortran de la 12e à la 7e. Les étages, eux, n'ont pas bougé, et les notes de ces
  binaires changent de −5 % (Java) à +2 % (Fortran).
* **Une requête dépend du démarrage de la machine.** Pour le même binaire de C, à quatre fils, la recherche de
  sous-chaîne (C20) dure 114 ms au niveau portable ; elle en durait de 182 à 195 dans les quatre campagnes
  précédentes, faites sur trois autres démarrages de la machine virtuelle. Au niveau spécialisé, c'est l'inverse :
  55 ms, contre 40 à 45. Ni les binaires, ni les données, ni le noyau, ni le processeur annoncé, ni les grandes
  pages ne l'expliquent ; reste l'hôte, que la machine virtuelle ne voit pas, et la cause n'est pas établie
  ([`docs/V7.md`](docs/V7.md), 26, point 6). Ce qui tenait à cette requête ne se retrouve donc pas : Java, Haskell
  et Go y étaient à 0,80, 0,81 et 0,86 fois le temps de C dans la campagne précédente, ils y sont à 1,08, 0,99 et
  1,19 ; le niveau spécialisé rendait à C 1,38 fois son niveau portable, il lui rend 1,26 ; et c'est elle qui
  déplace Odin, C3 et Zig dans le premier étage : sans elle, aucun des trois ne bouge de plus de deux rangs.
* **Le bruit.** Entre deux passes, le temps d'une même cellule varie de 7,1 % en médiane, et de plus de 18,3 % une
  fois sur dix : la machine est partagée. Les variantes rééchantillonnent ces trois passes, faites d'une traite ;
  elles ne disent rien d'un autre jour ni d'une autre machine.

## Ce qui sépare les langages

Temps de chaque requête rapporté à celui de C, niveau portable, quatre fils ; au-dessous de 1,00, le langage est
plus rapide que C.

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | Moyenne géométrique | Plus grand écart |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 |  |
| D | 1,10 | 1,01 | 0,97 | 1,08 | 0,99 | 1,02 | 0,97 | 1,10 | 0,96 | 0,95 | 1,02 | 1,01 | C16 : 1,10 |
| C++ | 1,13 | 0,98 | 1,00 | 1,03 | 1,02 | 1,01 | 0,97 | 1,07 | 0,99 | 1,02 | 1,13 | 1,03 | C36 : 1,13 |
| Odin | 0,99 | 0,95 | 0,93 | 1,01 | 1,04 | 1,03 | 1,02 | 1,04 | 1,13 | 1,12 | 1,10 | 1,03 | C20 : 1,13 |
| Chapel | 1,29 | 1,12 | 0,93 | 1,05 | 1,01 | 1,02 | 0,97 | 1,05 | 0,97 | 0,96 | 1,05 | 1,03 | T1 : 1,29 |
| C3 | 1,09 | 1,00 | 0,98 | 1,07 | 1,02 | 1,03 | 0,99 | 1,07 | 1,13 | 0,94 | 1,09 | 1,03 | C20 : 1,13 |
| Fortran | 1,17 | 1,08 | 1,02 | 1,06 | 0,91 | 1,03 | 1,09 | 0,94 | 0,92 | 1,12 | 1,14 | 1,04 | T1 : 1,17 |
| Swift | 1,13 | 1,09 | 0,98 | 1,00 | 1,02 | 1,07 | 0,96 | 1,04 | 1,12 | 0,96 | 1,15 | 1,04 | C36 : 1,15 |
| Mojo | 1,07 | 1,11 | 0,98 | 1,04 | 0,94 | 1,08 | 0,99 | 1,06 | 1,00 | 1,01 | 1,29 | 1,05 | C36 : 1,29 |
| Rust | 1,15 | 0,98 | 0,96 | 1,10 | 1,01 | 1,04 | 0,99 | 1,09 | 1,00 | 1,01 | 1,22 | 1,05 | C36 : 1,22 |
| Nim | 1,17 | 1,12 | 0,96 | 1,05 | 0,97 | 1,12 | 1,01 | 1,01 | 1,04 | 0,98 | 1,15 | 1,05 | T1 : 1,17 |
| Ada | 1,10 | 1,22 | 1,00 | 1,12 | 1,02 | 1,09 | 1,16 | 1,03 | 1,00 | 1,09 | 1,23 | 1,09 | C36 : 1,23 |
| Zig | 1,19 | 1,09 | 1,01 | 1,08 | 1,03 | 1,07 | 1,10 | 1,01 | 1,08 | 1,11 | 1,31 | 1,10 | C36 : 1,31 |
| Julia | 1,29 | 1,10 | 1,05 | 1,15 | 0,99 | 1,11 | 1,04 | 1,09 | 1,02 | 1,09 | 1,36 | 1,11 | C36 : 1,36 |
| Haskell | 1,83 | 1,02 | 1,09 | 1,20 | 0,99 | 1,23 | 1,32 | 1,21 | 0,99 | 1,14 | 1,32 | 1,20 | T1 : 1,83 |
| C# | 1,92 | 1,43 | 1,11 | 1,26 | 1,11 | 1,31 | 1,12 | 1,06 | 1,03 | 1,00 | 1,47 | 1,23 | T1 : 1,92 |
| Go | 1,89 | 1,16 | 1,18 | 1,35 | 1,17 | 1,53 | 1,14 | 1,09 | 1,19 | 1,27 | 1,40 | 1,29 | T1 : 1,89 |
| Pascal | 1,92 | 1,43 | 1,21 | 1,33 | 1,31 | 1,25 | 1,45 | 1,31 | 1,32 | 1,21 | 1,74 | 1,39 | T1 : 1,92 |
| Java | 2,34 | 1,86 | 1,23 | 1,49 | 1,20 | 1,37 | 1,34 | 1,25 | 1,08 | 1,24 | 1,94 | 1,44 | T1 : 2,34 |
| OxCaml | 2,53 | 1,97 | 1,34 | 1,49 | 1,33 | 1,29 | 1,40 | 1,22 | 1,44 | 1,43 | 1,87 | 1,54 | T1 : 2,53 |

* **Le calcul d'expressions départage d'abord.** T1 décode six colonnes, calcule trois expressions par ligne et
  agrège : de 0,99 à 1,29 fois le temps de C dans le premier étage ; de 1,83 à 2,53 pour les six langages dont le
  compilateur ne vectorise pas les boucles.
* **T6, le filtre sélectif, tient au décodage.** De 0,95 (Odin) à 1,22 (Ada) dans le premier étage ; 1,02 pour
  Haskell, dont les routines engendrées, en ligne droite, sont vectorisées par LLVM ; 1,43 pour C# et Pascal, 1,86
  pour Java, 1,97 pour OxCaml. Trois écarts s'étaient refermés à la campagne précédente, quand le portage a dit au
  compilateur que ses pointeurs ne se recouvrent pas (D, Zig, Odin).
* **Les tables et les partitions départagent peu** les quatorze premiers (T9, T18, C4, C16 : de 0,93 à 1,15). Elles
  coûtent de 1,09 à 1,53 à Go, de 1,21 à 1,33 à Pascal, de 1,22 à 1,49 à OxCaml, de 1,23 à 1,49 à Java.
* **Le tri ne départage presque personne.** TS : de 0,91 (Fortran) à 1,04 dans le premier étage ; Haskell (0,99)
  y est au niveau de C ; C# 1,11, Go 1,17, Java 1,20, Pascal 1,31, OxCaml 1,33.
* **Les agrégations par chaîne** (C12, C33) coûtent de 1,14 à 1,45 à Haskell, Go, Pascal, OxCaml et Java ; C# y reste
  près de C (1,12 et 1,00).
* **La recherche de sous-chaîne** (C20) : de 0,92 (Fortran) à 1,13 dans le premier étage ; Haskell 0,99, C# 1,03,
  Java 1,08, Go 1,19, Pascal 1,32, OxCaml 1,44. Ces rapports dépendent du démarrage de la machine : voir « Ce
  qui est sûr ».
* **C36 dure 7,5 ms** à quatre fils : elle mesure surtout le lancement des fils et, pour Java (1,94) et Julia
  (1,36), la compilation à la volée.

### Les manques qui ont coûté

Un manque est une capacité absente qui a empêché de suivre l'architecture commune ou d'écrire un niveau. Temps
rapportés à C, quatre fils ; le détail est dans la liste de contrôle de chaque langage
(`olap/<langage>/CHECKLIST.md`).

| Langage | Manque | Ce qui est fait à la place | Coût mesuré |
|---|---|---|---|
| C#, Go, Pascal, OxCaml, Java | le compilateur ne vectorise pas les boucles | routines de décodage engendrées, boucles scalaires | T1 : 1,89 (Go), 1,92 (C#, Pascal), 2,34 (Java), 2,53 (OxCaml) |
| Haskell | boucles d'expressions non vectorisées ; pas de types valeur modifiables | décodage engendré, que LLVM vectorise ; structures en mémoire brute, relues à chaque opération | T1 : 1,83 ; C12, C16, C33 : 1,14 à 1,32 |
| Mojo | le compilateur ne déroule ni ne vectorise les boucles | blocs déroulés à la compilation, que son vectoriseur de code en ligne droite reprend | T1 : 1,07 ; T6 : 1,11 |
| Java | ni types valeur ni pointeurs | mémoire hors tas lue par `sun.misc.Unsafe`, que le JDK annonce retirer | avec l'API qui le remplace : note de 168 le 29 novembre, puis de 210 avec `Unsafe` ; le tri à 2,5 fois le temps de C au lieu de 1,2 |
| Java, Julia | compilation à la volée | échauffement avant la mesure | C36, 7,5 ms : 1,94 (Java), 1,36 (Julia) |
| Go | les sondes des tables ne sont pas intégrées en ligne | rien : aucune implémentation n'emploie de profil | non isolé ; C4 : 1,53 ; T18 : 1,35 |
| D, Zig, Odin, Nim | pas de règle des types qui dise, comme en C, que deux pointeurs ne se recouvrent pas | attribut de non-recouvrement sur le décodage aux positions retenues | T6 avant puis après, d'une campagne à la suivante : 1,24 et 1,10 (D), 1,12 et 1,04 (Zig), 1,05 et 0,98 (Odin) |
| Swift, C3, Julia, Chapel, Mojo, Ada | ni cette règle, ni équivalent de `restrict` | forme de décodage choisie par compilateur ; au niveau spécialisé, Julia, Swift et Ada écrivent ce décodage en SIMD explicite | portable, T1 : de 1,07 à 1,29 ; T6 : de 1,00 à 1,22 |
| Go, Java | ni écriture non temporelle ni préchargement | au niveau spécialisé, répartition et sondes du niveau portable | spécialisé : 1,38 et 1,37 fois le temps de C |
| C3 | ni compression des voies retenues, ni écriture non temporelle | sélection tassée par une table ; répartition du niveau portable | spécialisé : 1,07 fois le temps de C |
| OxCaml | vecteurs de 256 bits au plus, sans masque ni compression ; aucune bibliothèque livrée ne nomme leurs instructions | niveau spécialisé en AVX2, primitives du compilateur déclarées une à une ; agrégation de T1 scalaire | spécialisé : 1,43 fois le temps de C ; T1 : 1,92 |
| Haskell | des vecteurs sans comparaison, masque, décalage ni permutation | niveau spécialisé réduit à la recherche de sous-chaîne et au préchargement | spécialisé : 1,03 fois le portable, contre 1,3 environ pour un niveau complet |
| Fortran, Pascal | ni types vectoriels ni intrinsèques ; essai fait : gfortran n'atteint pas les primitives de GCC, et l'assembleur en ligne de FPC 3.2.2 ignore AVX-512 | pas de niveau spécialisé | ce niveau rend 1,26 fois le portable à C |
| Fortran | ni entiers non signés, ni fils dans le langage | arithmétique signée qui déborde (`-fwrapv`) ; OpenMP | aucun |
| Mojo | ni fils publics, ni variables globales, ni pointeur nul | module privé de l'exécutif ; état passé aux tâches ; adresses entières | aucun |

Ce que l'architecture met hors de cause : le ramasse-miettes de Julia, Haskell, OxCaml, D, Go, Java et C# n'a rien
à parcourir, toute la mémoire des données étant hors du tas.

## À côté de la note

### Niveau spécialisé et fils

| Langage | Portable / spécialisé, 4 fils | Portable / spécialisé, 1 fil | Un fil / 4 fils, portable | Spécialisé, 4 fils, rapporté à C |
|---|---:|---:|---:|---:|
| C | 1,26 | 1,33 | 3,99 | 1,00 |
| D | 1,30 | 1,30 | 3,90 | 0,99 |
| C++ | 1,30 | 1,33 | 3,93 | 1,00 |
| Odin | 1,28 | 1,31 | 3,88 | 1,01 |
| Chapel |  |  | 3,84 |  |
| C3 | 1,22 | 1,20 | 3,90 | 1,07 |
| Fortran |  |  | 3,95 |  |
| Swift | 1,34 | 1,35 | 3,88 | 0,98 |
| Mojo | 1,30 | 1,33 | 3,89 | 1,02 |
| Rust | 1,31 | 1,33 | 3,96 | 1,01 |
| Nim | 1,30 | 1,32 | 3,88 | 1,02 |
| Ada | 1,35 | 1,36 | 3,90 | 1,02 |
| Zig | 1,37 | 1,37 | 3,87 | 1,01 |
| Julia | 1,38 | 1,39 | 3,72 | 1,02 |
| Haskell | 1,03 | 1,05 | 3,85 | 1,46 |
| C# | 1,33 | 1,37 | 3,87 | 1,17 |
| Go | 1,18 | 1,20 | 4,04 | 1,38 |
| Pascal |  |  | 3,82 |  |
| Java | 1,33 | 1,21 | 3,68 | 1,37 |
| OxCaml | 1,35 | 1,38 | 4,00 | 1,43 |

* **À ce niveau, onze langages se tiennent à 5 %** : Swift, D, C, C++, Rust, Zig, Odin, Mojo, Julia, Nim et Ada, de
  354 à 370 millions de lignes par seconde. C3 est à 1,07 fois le temps de C, C# à 1,17, Java à 1,37, Go à 1,38,
  OxCaml à 1,43, Haskell à 1,46.
* **Il rend 1,26 à 1,38 fois le portable** à quatorze langages : C, Odin, D, C++, Mojo, Nim, Rust, C#, Java, Swift,
  Ada, OxCaml, Zig et Julia. Il rend 1,22 à C3 et 1,18 à Go, à qui manquent des primitives ; 1,03 à Haskell.
* **Il est écrit pour dix-huit langages, avec les moyens de chacun** : intrinsèques (C, C++, Rust, C#, Nim, et
  Chapel, qui déclare celles de clang), types vectoriels du langage ou de sa bibliothèque (Zig, Odin, C3, Go, Java,
  Mojo, Swift), primitives et fonctions intégrées du compilateur (Ada, OxCaml, Haskell), représentation
  intermédiaire de LLVM écrite en ligne (D, Julia). Jamais un noyau écrit dans un autre langage. Fortran et Pascal
  n'ont pas ce niveau, et l'essai a montré qu'ils ne peuvent pas l'écrire : gfortran n'atteint pas les primitives
  de GCC, et Pascal n'a que l'assembleur en ligne, qui ignore AVX-512 dans FPC 3.2.2.
* **Chapel, mesuré à part.** Son niveau a été écrit après la campagne : la raison d'abord donnée pour s'en passer,
  « ni types vectoriels ni intrinsèques », n'a pas résisté à l'essai. Mesuré le 30 novembre au soir à côté de C,
  sur un autre démarrage de la machine ([`docs/V7.md`](docs/V7.md), 28), il est à 0,98 fois le temps du niveau
  spécialisé de C à quatre fils et à 1,00 à un fil, de 0,91 (T1) à 1,05 (C12) selon la requête, et rend 1,33 fois
  son niveau portable. Ces rapports ne sont pas dans les tableaux, qui restent ceux de la campagne.
* **Les cinq niveaux écrits en dernier.** Julia, Swift et Ada écrivent tout, et sont à 2 % de C. OxCaml s'arrête à
  AVX2 et n'a pas l'agrégation de T1. Haskell n'a que l'arithmétique sur ses vecteurs : il y écrit la recherche de
  sous-chaîne, en obtenant la comparaison par un quotient, et le préchargement. Leurs niveaux portables n'ont pas
  changé.
* **Quatre fils valent de 3,7 à 4,0 fils** : à quatre cœurs, le cadre de parallélisme ne coûte rien à personne.

### Mémoire

| Langage | Mémoire de travail, maximum | Requête | Rapportée à C | Surcoût de départ |
|---|---:|---|---:|---:|
| C | 1 605 | C33 | 1,00 | 0 |
| D | 1 597 | C16 | 1,00 | 1 |
| C++ | 1 607 | C33 | 1,00 | 2 |
| Odin | 1 645 | C33 | 1,02 | 0 |
| Chapel | 1 615 | C16 | 1,01 | 5 |
| C3 | 1 595 | C16 | 0,99 | 0 |
| Fortran | 1 617 | C33 | 1,01 | 1 |
| Swift | 1 588 | C33 | 0,99 | 15 |
| Mojo | 1 618 | C33 | 1,01 | 8 |
| Rust | 1 609 | C16 | 1,00 | 9 |
| Nim | 1 587 | C33 | 0,99 | 0 |
| Ada | 1 569 | C16 | 0,98 | 1 |
| Zig | 1 586 | C33 | 0,99 | 6 |
| Julia | 1 680 | C33 | 1,05 | 293 |
| Haskell | 1 597 | C33 | 1,00 | 3 |
| C# | 1 641 | C33 | 1,02 | 32 |
| Go | 1 564 | C33 | 0,97 | 0 |
| Pascal | 1 608 | C33 | 1,00 | 0 |
| Java | 1 597 | C33 | 1,00 | 80 |
| OxCaml | 1 599 | C16 | 1,00 | 10 |

La mémoire de travail est la même pour tous, 1,6 à 1,7 Gio au plus fort : elle tient à l'architecture, arènes et
tampons hors du tas, pas au langage. Le langage se voit dans la mémoire de départ : 293 Mio de plus que C pour Julia,
80 pour Java, 32 pour C#, 15 pour Swift, 10 au plus pour les seize autres.

### Taille du code et échappatoires

| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites | dont propres à x86 |
|---|---:|---:|---:|---:|---|---:|---:|
| ada | 3046 | 476 | 0 | 20527 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 28 ; adresses : 46 ; fonctions importées : 49 | 329 | 38 |
| c | 1684 | 187 | 0 | 16914 | sans objet : le langage ne vérifie rien | 94 | 94 |
| c3 | 2441 | 255 | 0 | 16147 | conversions de pointeurs : 20 ; fonctions du système déclarées : 6 | 131 | 0 |
| chapel | 2161 | 348 | 0 | 16442 | pointeurs C : 256 ; déréférencements : 92 ; fonctions du système déclarées : 2 ; types et fonctions de l'en-tête de clang déclarés : 41 | 247 | 130 |
| cpp | 1616 | 189 | 0 | 15559 | reinterpret_cast : 29 | 85 | 85 |
| csharp | 1729 | 247 | 2213 | 16246 | unsafe : 14 ; stackalloc, fixed : 11 ; mémoire native, système : 2 | 192 | 44 |
| d | 2175 | 275 | 0 | 16124 | cast : 190 ; __gshared : 20 ; fonctions du système déclarées : 2 ; IR de LLVM en ligne : 12 | 109 | 9 |
| fortran | 2651 | 0 | 0 | 15555 | c_f_pointer, transfer : 51 ; fonctions du système : 2 | 0 | 0 |
| go | 2128 | 240 | 2247 | 15195 | unsafe : 85 ; mémoire hors tas, système : 2 | 86 | 86 |
| haskell | 2005 | 78 | 3010 | 17392 | accès par adresse : 500 ; fonctions C importées : 5 ; primitives non boxées : 173 | 62 | 0 |
| java | 1822 | 192 | 2743 | 15729 | accès par adresse (Unsafe, segment FFM) : 224 ; fonctions natives : 4 | 95 | 0 |
| julia | 2428 | 336 | 0 | 16916 | pointeurs bruts : 276 ; fonctions natives : 11 ; bornes non vérifiées : 76 ; IR de LLVM en ligne : 16 | 242 | 4 |
| mojo | 2384 | 0 | 0 | 15760 | pointeurs non vérifiés : 354 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 ; intrinsèque de LLVM par son nom, assembleur en ligne : 3 | 71 | 3 |
| nim | 1860 | 220 | 0 | 15804 | cast : 88 ; addr : 112 ; fonctions importées : 44 ; gcsafe forcé : 20 | 95 | 36 |
| odin | 2553 | 273 | 0 | 16388 | conversions de pointeurs : 59 ; fonctions du système déclarées : 11 | 65 | 1 |
| oxcaml | 2162 | 303 | 2791 | 18893 | accès par adresse : 243 ; primitives du compilateur : 54 ; fonctions C appelées directement : 6 ; Obj.magic : 1 | 247 | 35 |
| pascal | 2769 | 0 | 2440 | 14638 | pointeurs (^ et @) : 656 ; fonctions du système : 3 | 0 | 0 |
| rust | 2369 | 272 | 0 | 17799 | unsafe : 191 ; accès sans borne : 23 ; fonctions du système : 1 | 91 | 91 |
| swift | 2176 | 300 | 2488 | 17805 | pointeurs non vérifiés : 243 ; mémoire réinterprétée : 57 ; état partagé hors contrôle : 21 ; intrinsèques de clang, module Builtin : 60 | 156 | 58 |
| zig | 2114 | 2 | 0 | 16127 | conversions de pointeurs : 55 ; appels du système : 9 ; assembleur : 3 | 45 | 3 |

Lignes non vides hors commentaires ; octets du même texte compressé par zlib ; occurrences des constructions qui
sortent de ce que le langage vérifie ou gère (`olap/tools/count.py`). Les vingt textes pèsent de 13 à 18 Ko
compressés : écrire ce moteur demande à peu près le même volume de code dans chaque langage, et aucun portage ne se
passe d'échappatoire. Le niveau spécialisé de Mojo est dans le même fichier que son niveau portable, celui de Zig
presque entièrement : la troisième colonne ne les compte pas. La mesure est grossière ; elle ne départage que des
écarts francs.

## Le repère : DuckDB et ClickHouse

| Requête | 1 fil : meilleur écrit à la main | meilleur moteur | rapport | 4 fils : meilleur écrit à la main | meilleur moteur | rapport |
|---|---|---|---:|---|---|---:|
| T1 | Julia, spécialisé : 188,0 ms | DuckDB : 1 241,4 ms | 0,15 | Zig, spécialisé : 47,9 ms | DuckDB : 297,4 ms | 0,16 |
| T6 | Julia, spécialisé : 53,3 ms | DuckDB : 306,4 ms | 0,17 | C++, spécialisé : 13,6 ms | DuckDB : 80,6 ms | 0,17 |
| T9 | Ada, spécialisé : 956,2 ms | DuckDB : 3 169,2 ms | 0,30 | Swift, spécialisé : 245,5 ms | DuckDB : 839,9 ms | 0,29 |
| T18 | Odin, spécialisé : 1 192,2 ms | ClickHouse : 3 137,0 ms | 0,38 | Swift, spécialisé : 310,5 ms | DuckDB : 738,1 ms | 0,42 |
| TS | Mojo, spécialisé : 1 180,4 ms | DuckDB : 3 757,0 ms | 0,31 | Mojo, spécialisé : 318,7 ms | DuckDB : 969,6 ms | 0,33 |
| C4 | Odin, spécialisé : 219,8 ms | ClickHouse : 157,0 ms | 1,40 | D, spécialisé : 58,2 ms | ClickHouse : 48,0 ms | 1,21 |
| C12 | Swift, spécialisé : 224,2 ms | DuckDB : 443,0 ms | 0,51 | Swift, spécialisé : 60,2 ms | ClickHouse : 135,5 ms | 0,44 |
| C16 | C, spécialisé : 858,8 ms | ClickHouse : 1 042,0 ms | 0,82 | D, spécialisé : 216,9 ms | ClickHouse : 197,0 ms | 1,10 |
| C20 | Ada, spécialisé : 177,4 ms | DuckDB : 1 095,7 ms | 0,16 | Zig, spécialisé : 47,3 ms | DuckDB : 280,5 ms | 0,17 |
| C33 | C, spécialisé : 1 564,3 ms | DuckDB : 1 972,8 ms | 0,79 | Swift, spécialisé : 402,0 ms | DuckDB : 641,0 ms | 0,63 |
| C36 | C, spécialisé : 28,9 ms | DuckDB : 46,5 ms | 0,62 | C, portable : 7,5 ms | DuckDB : 20,2 ms | 0,37 |

* **Ils ne sont pas des concurrents** : une requête écrite à la main saute ce qu'un moteur doit gérer (analyse, plan,
  valeurs nulles, types quelconques, dépassements).
* **Le critère fixé avant les mesures est tenu** : sur chaque requête, à un fil et à quatre, le meilleur temps écrit à
  la main ne dépasse pas deux fois celui du meilleur moteur. Pire rapport : 1,40, sur C4 à un fil.
* **ClickHouse bat toutes les versions écrites à la main** sur C4, les valeurs distinctes, et, à quatre fils, sur C16.
* **Sur le tri**, les versions écrites à la main prennent le tiers du temps de DuckDB : elles trient des tuples de
  16 octets dont elles connaissent la forme, le moteur des lignes quelconques.
* **En moyenne géométrique**, les vingt langages au niveau portable devancent les deux moteurs : de 187 à 288 millions
  de lignes par seconde, contre 129 pour DuckDB et 91 pour ClickHouse.

## Ce qui est mesuré

* **Onze requêtes.** Quatre de TPC-H à l'échelle 10 (60 millions de lignes de `lineitem`) : Q1, agrégation à peu de
  groupes ; Q6, filtre très sélectif ; Q9, jointures ; Q18, agrégation à 15 millions de groupes. Six de ClickBench sur
  20 millions de lignes de sa table `hits` : valeurs distinctes (C4), agrégations par chaîne courte, par clé composée
  et par chaîne longue (C12, C16, C33), recherche de sous-chaîne dans 1,7 Gio de texte (C20), filtres puis agrégation
  (C36). Une du banc lui-même, TS : le tri des 15 millions de lignes de `orders` par prix décroissant, date et
  clé, aucune des deux suites n'ayant de grand tri. Les noms T1, T6, T9, T18 et C4 à C36 reprennent les numéros des
  deux bancs.
* **Un format de colonnes commun**, lu par tous : blocs de 65 536 lignes, entiers compactés bit à bit autour du
  minimum du bloc, dictionnaires, chaînes en longueurs et octets, minimum et maximum par bloc. Le décodage fait partie
  du temps mesuré ; la lecture des fichiers, non.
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
* **Chaque exécution rend le résultat de référence**, à l'octet près : celui de DuckDB, recoupé par ClickHouse.

## Comment c'est mesuré

* **Machine** : une machine virtuelle à 4 cœurs (un fil par cœur) sur un Xeon Emerald Rapids (famille 6, modèle 207,
  AVX-512), 15 Gio de mémoire. « Tous cœurs » vaut donc quatre fils.
* **Cellule** : un langage, un niveau, un nombre de fils, une requête. Un processus par cellule et par passe : il
  charge ses colonnes, s'échauffe (une exécution ; au moins trois et au moins une seconde pour Java, C#, Julia et les
  deux moteurs), puis répète la requête de 5 à 100 fois, environ trois secondes ; son temps est la médiane des
  répétitions.
* **Passes** : trois ; dans chacune, l'ordre des groupes (une requête à un nombre de fils), puis celui des langages
  dans le groupe, sont tirés au hasard. Le temps d'une cellule est la médiane de ses trois processus.
* **Constructions** : chaque implémentation est construite par son `build.sh` depuis les fichiers suivis par git ;
  l'empreinte de chaque binaire est relevée.
* **Note** : moyenne géométrique des onze débits (lignes de la table de faits par seconde), niveau portable, quatre
  fils, poids égaux.
* **Incertitude** : 20 000 variantes ; chacune retire au sort, avec remise, les trois processus de chaque cellule,
  puis tire les poids des requêtes (autour de l'égalité ; les cinq requêtes sur les données de TPC-H et les six de
  ClickBench à égalité ; une requête retirée).
* Les règles ont été écrites et poussées avant les mesures ([`docs/V7.md`](docs/V7.md), 9, 10, 20, 23 et 25).

## Limites

* **Une architecture.** Le banc compare des langages sur un moteur vectorisé à partitions ; un moteur qui compile
  chaque requête tirerait autre chose de certains langages.
* **Un auteur, une référence en C.** Les dix-neuf portages partent de la référence ; ses choix peuvent favoriser les
  langages proches de C. Un cas en a été trouvé : la règle des types de C suffisait à vectoriser le décodage aux
  positions retenues. Quatre portages ont dû le dire autrement (D, Zig, Odin, Nim) ; trois l'écrivent en SIMD
  explicite à leur niveau spécialisé (Julia, Swift, Ada) ; au niveau portable, Swift, C3, Julia, Chapel, Mojo et Ada
  n'ont pas de quoi le dire. Chaque portage a été réglé jusqu'à ce que ses écarts soient expliqués ou
  consignés, pas jusqu'à un effort égal. Des écarts restent sans cause établie : T1 en Julia et en Chapel (1,29),
  en Zig, en Nim et en Fortran (1,17 à 1,19) ; T6 en Ada (1,22).
* **Java est mesuré avec `sun.misc.Unsafe`**, l'outil des moteurs écrits en Java, que le JDK annonce retirer. Avec
  l'API qui le remplace, sa note était de 168 le 29 novembre ; elle est de 199 ici.
* **Une machine partagée**, quatre cœurs, un seul constructeur, trois passes d'une traite, et un hôte qui change
  d'un démarrage à l'autre : voir « Ce qui est sûr ». Rien n'est dit du passage à des dizaines de cœurs ni de NUMA.
* **Le niveau spécialisé n'est pas de la même étendue partout** : complet pour treize langages (dont Chapel, mesuré
  à part), partiel pour C3, Go, Java, OxCaml et Haskell, absent pour Fortran et Pascal, qui ne peuvent pas l'écrire
  avec les compilateurs du banc. Il se compare donc mal d'un langage à l'autre, et il n'entre pas dans la note.
* **Ce que les onze requêtes ne font pas travailler** : la virgule flottante (tout est en entiers exacts) ; la
  concurrence sous contention (la répartition l'évite, le seul atomique partagé est le compteur de morceaux) ;
  l'ordre au-delà d'un tri de clés numériques (ni fonction de fenêtre par partition, ni jointure par fusion, ni tri
  de chaînes) ; les latences de queue ; le coût d'un ramasse-miettes quand la mémoire ne peut pas rester hors du
  tas.
* **Un format maison**, simple à décoder dans vingt langages : il n'a ni les encodages ni les pages de Parquet.
* **Un cinquième de ClickBench**, et six de ses 43 requêtes : ces temps ne se comparent pas à ceux qu'il publie. Le
  tri n'est d'aucune suite : c'est une requête du banc.
* **Deux moteurs à leurs réglages par défaut**, dans une version, sur le stockage qu'ils choisissent.

## Vérifier et reproduire

Le garde-fou ne mesure et ne compile rien : il recalcule le rapport et l'analyse depuis les mesures brutes, à l'octet
près, vérifie les empreintes des résultats et la cohérence du dépôt.

```bash
sh tools/check.sh
```

Les vingt chaînes de compilation, les deux moteurs et les données (Ubuntu 24.04, en root ; environ deux heures et
50 Gio) :

```bash
sh env/install.sh
```

Construire une implémentation, puis vérifier ses onze résultats sur le petit jeu de données, à un fil et à quatre :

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

## Le dépôt

| Chemin | Contenu |
|---|---|
| [`olap/SPEC.md`](olap/SPEC.md) | spécification commune : contrat d'une implémentation, format des colonnes, primitives, plans physiques, niveaux, liste de contrôle |
| `olap/<langage>/` | les vingt implémentations, chacune avec son `build.sh`. [`olap/c`](olap/c) est la référence ; les dix-neuf portages tiennent une liste de contrôle (`CHECKLIST.md`) : ce qui est fait comme la référence, ce que le langage empêche, ce que le portage a appris |
| `olap/queries/`, `olap/expected/` | les onze requêtes en SQL ; leurs résultats de référence, aux deux échelles |
| `olap/tools/` | données (`make_data.py`, `msc.py`), moteurs de référence (`engines.py`), validation (`check.py`), campagne (`campaign.py`), analyse (`analyze.py`), taille du code (`count.py`) |
| `results/olap_e/` | la campagne publiée : mesures brutes, étalonnage, empreintes des binaires, rapport, analyse |
| `results/chapel_s/` | mesure à part du niveau spécialisé de Chapel, avec C pour témoin ([`docs/V7.md`](docs/V7.md), 28) |
| `results/olap_d/`, `results/olap_c/` | les campagnes d'avant : v7.1, douze niveaux spécialisés ([`docs/V7.md`](docs/V7.md), 24) ; v7, dix requêtes (21) |
| `results/olap_a/`, `results/olap_b/` | mesures des étapes A (référence C et moteurs) et B (première vague) |
| [`docs/V7.md`](docs/V7.md) | plan daté, puis procès-verbal de chaque étape |
| [`docs/HISTORY.md`](docs/HISTORY.md) | les étapes v1 à v6.1 et leur archive |
| `env/`, `tools/` | installation des chaînes et des données (`env/install.sh`), versions relevées (`env/toolchains.txt`), garde-fou (`tools/check.sh`) |
