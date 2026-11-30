# Quels langages servent le mieux le cœur d'un moteur OLAP ?

*Classement mesuré de 20 langages, 30 novembre 2026. Onze requêtes (dix de TPC-H et de ClickBench, et un grand
tri) sont écrites à la main dans chaque langage, selon une même architecture de moteur vectorisé, comme les écrirait
un développeur de moteur : table de hachage maison, arènes, mémoire hors tas, boucles sans vérification. La note
n'est faite que de mesures : le débit sur tous les cœurs de la machine. DuckDB et ClickHouse, sur les mêmes données
et la même machine, donnent un repère absolu ; ils ne sont pas des concurrents. Plan écrit avant les mesures et
procès-verbal de chaque étape : [`docs/V7.md`](docs/V7.md) ; spécification commune : [`olap/SPEC.md`](olap/SPEC.md) ;
l'étude d'avant (v1 à v6.1 : sept noyaux, un code naturel, une grille jugée) : [`docs/HISTORY.md`](docs/HISTORY.md).*

**En bref.** Quatorze langages sur vingt tiennent dans 10 % : écrits selon la même architecture, Odin, C, C3, C++, D,
Chapel, Mojo, Swift, Zig, Rust, Nim, Fortran, Ada et Julia donnent à peu près le même moteur, et la mesure ne
sépare que les extrémités de ce groupe. Les six autres sont derrière pour une raison que la mesure nomme : leur
compilateur ne vectorise pas les boucles, et le calcul d'expressions leur coûte de 1,7 à 2,9 fois le temps de C. Le
ramasse-miettes, lui, n'entre pas en jeu : toute la mémoire des données est hors du tas.

**Depuis la première publication** (29 novembre, dix requêtes : [`docs/V7.md`](docs/V7.md), 21). Une onzième
requête, le tri ; le niveau spécialisé écrit dans cinq langages de plus ; et deux corrections que ces travaux ont
fait trouver. Java lisait sa mémoire hors tas par l'API qui remplace `sun.misc.Unsafe` : avec `Unsafe`, sa note passe
de 168 à 210 et il rejoint Pascal. Le décodage aux positions retenues n'était vectorisé qu'en C et dans les langages
qui partagent sa règle des types : D, Zig, Odin et Nim le disent maintenant autrement, et l'écart de T6 se referme.

## Le classement

| Rang | Langage | Débit, portable, 4 fils | Temps rapporté au premier | Rang plausible | Devance le suivant | Étage | Portable, 1 fil | Spécialisé, 4 fils | Spécialisé, 1 fil |
|---:|---|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | Odin | 288 | 1,00 | 1 à 3 | 56 % | 1 | 73 | 387 | 98 |
| 2 | C | 288 | 1,00 | 1 à 3 | 87 % | 1 | 71 | 396 | 103 |
| 3 | C3 | 283 | 1,02 | 2 à 5 | 68 % | 1 | 71 | 362 | 93 |
| 4 | C++ | 282 | 1,02 | 2 à 7 | 78 % | 1 | 71 | 392 | 102 |
| 5 | D | 280 | 1,03 | 3 à 11 | 50 % | 1 | 72 | 394 | 101 |
| 6 | Chapel | 279 | 1,03 | 4 à 10 | 52 % | 1 | 70 |  |  |
| 7 | Mojo | 278 | 1,04 | 4 à 9 | 74 % | 1 | 71 | 382 | 99 |
| 8 | Swift | 276 | 1,04 | 5 à 12 | 59 % | 1 | 70 |  |  |
| 9 | Zig | 274 | 1,05 | 6 à 12 | 62 % | 1 | 68 | 392 | 100 |
| 10 | Rust | 272 | 1,06 | 7 à 12 | 61 % | 1 | 68 | 388 | 101 |
| 11 | Nim | 272 | 1,06 | 8 à 13 | 61 % | 1 | 69 | 388 | 100 |
| 12 | Fortran | 272 | 1,06 | 8 à 13 | 88 % | 1 | 67 |  |  |
| 13 | Ada | 266 | 1,08 | 11 à 14 | 76 % | 1 | 67 |  |  |
| 14 | Julia | 263 | 1,10 | 13 à 14 | 100 % | 1 | 69 |  |  |
| 15 | Haskell | 248 | 1,16 | 15 à 16 | 95 % | 2 | 62 |  |  |
| 16 | C# | 241 | 1,20 | 15 à 16 | 100 % | 2 | 61 | 341 | 87 |
| 17 | Go | 224 | 1,29 | 17 à 17 | 100 % | 3 | 56 | 273 | 70 |
| 18 | Pascal | 212 | 1,36 | 18 à 19 | 78 % | 4 | 55 |  |  |
| 19 | Java | 210 | 1,37 | 18 à 19 | 100 % | 4 | 53 | 261 | 68 |
| 20 | OxCaml | 194 | 1,48 | 20 à 20 |  | 5 | 49 |  |  |
| | *DuckDB* | *135* | | | | | *37* | | |
| | *ClickHouse* | *93* | | | | | *25* | | |

* **Débit** : millions de lignes de la table de faits traitées par seconde, en moyenne géométrique des onze
  requêtes ; quatre fils, niveau portable (la source n'emploie ni types vectoriels ni intrinsèques). C'est la note :
  elle fixe l'ordre.
* **Rang plausible** : du 5e au 95e centile du rang sur 20 000 variantes ; une variante retire au sort les processus
  mesurés, puis les poids des requêtes.
* **Devance le suivant** : la part des variantes où le langage a une meilleure note que celui de la ligne suivante.
* **Étage** : deux étages ne sont séparés que si chaque langage du premier devance chaque langage du second dans
  95 % des variantes au moins. Seul l'ordre des étages est établi.
* **Spécialisé** : mêmes plans, avec le SIMD explicite (AVX-512), le préchargement et les écritures non temporelles ;
  écrit pour douze langages.
* *En italique* : les deux moteurs de référence, hors classement.

### Ce qui est sûr, et ce qui ne l'est pas

* **Cinq étages** : les quatorze premiers ; Haskell et C#, à 1,16 et 1,20 fois le temps du premier ; Go, à 1,29 ;
  Pascal et Java, à 1,36 et 1,37 ; OxCaml, à 1,48.
* **Dans le premier étage, pas de coupure.** 10 % séparent Odin de Julia, et chaque langage y a un voisin qu'il ne
  devance pas dans 95 % des variantes. Les extrémités, elles, sont séparées : Odin et C devancent chacun des dix
  derniers de l'étage, de D à Julia, dans plus de 98 % des variantes. Entre eux, rien n'est établi (Odin devant dans
  56 %) ; ils devancent C3 dans 92 et 87 % des variantes, C++ dans 96 et 93 %.
* **Deux paires ne sont pas départagées** : Haskell et C# (Haskell devant dans 94,9 % des variantes, juste sous le
  seuil) ; Pascal et Java (78 %).
* **L'ordre du premier étage ne se lit pas.** Entre la campagne du 29 novembre et celle-ci, Odin passe de la 7e à la
  1re place et D de la 3e à la 5e : une part vient des corrections, une part du bruit. Les étages, eux, n'ont changé
  que là où un portage a changé : Java a rejoint Pascal.
* **Le bruit.** Entre deux passes, le temps d'une même cellule varie de 5,9 % en médiane, et de plus de 14,6 % une
  fois sur dix : la machine est partagée. Les variantes rééchantillonnent ces trois passes, faites d'une traite ;
  elles ne disent rien d'un autre jour ni d'une autre machine.

## Ce qui sépare les langages

Temps de chaque requête rapporté à celui de C, niveau portable, quatre fils ; au-dessous de 1,00, le langage est
plus rapide que C.

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | Moyenne géométrique | Plus grand écart |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Odin | 1,02 | 0,98 | 1,00 | 1,02 | 1,01 | 1,05 | 0,97 | 0,99 | 0,92 | 1,00 | 1,02 | 1,00 | C4 : 1,05 |
| C | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 |  |
| C3 | 1,01 | 1,02 | 1,03 | 1,03 | 1,07 | 1,03 | 0,99 | 1,03 | 0,99 | 0,97 | 1,04 | 1,02 | TS : 1,07 |
| C++ | 1,14 | 0,96 | 0,97 | 1,03 | 1,03 | 1,05 | 1,00 | 1,00 | 0,99 | 0,98 | 1,09 | 1,02 | T1 : 1,14 |
| D | 1,02 | 1,10 | 1,02 | 1,02 | 1,01 | 1,05 | 1,00 | 0,96 | 1,02 | 1,04 | 1,06 | 1,03 | T6 : 1,10 |
| Chapel | 1,23 | 1,05 | 0,95 | 1,02 | 1,06 | 1,01 | 0,98 | 1,00 | 1,05 | 1,03 | 1,01 | 1,03 | T1 : 1,23 |
| Mojo | 1,09 | 1,15 | 0,99 | 0,98 | 0,99 | 1,10 | 1,04 | 1,03 | 0,95 | 1,05 | 1,06 | 1,04 | T6 : 1,15 |
| Swift | 1,19 | 1,04 | 0,95 | 1,04 | 1,01 | 1,05 | 0,99 | 1,06 | 1,10 | 0,98 | 1,09 | 1,04 | T1 : 1,19 |
| Zig | 1,08 | 1,04 | 0,99 | 1,13 | 1,06 | 1,02 | 1,05 | 0,96 | 0,99 | 1,09 | 1,19 | 1,05 | C36 : 1,19 |
| Rust | 1,05 | 1,15 | 0,96 | 1,05 | 1,03 | 1,07 | 1,00 | 1,04 | 1,06 | 1,05 | 1,22 | 1,06 | C36 : 1,22 |
| Nim | 1,16 | 1,04 | 0,99 | 1,10 | 1,03 | 1,09 | 1,05 | 1,07 | 1,00 | 1,06 | 1,09 | 1,06 | T1 : 1,16 |
| Fortran | 1,11 | 1,17 | 1,06 | 1,10 | 0,92 | 1,10 | 1,12 | 0,91 | 0,99 | 1,12 | 1,10 | 1,06 | T6 : 1,17 |
| Ada | 1,12 | 1,31 | 1,01 | 1,06 | 1,02 | 1,05 | 1,09 | 0,94 | 1,11 | 1,08 | 1,14 | 1,08 | T6 : 1,31 |
| Julia | 1,28 | 1,14 | 1,02 | 1,02 | 1,03 | 1,04 | 1,05 | 1,04 | 1,04 | 1,04 | 1,41 | 1,10 | C36 : 1,41 |
| Haskell | 1,67 | 0,94 | 1,06 | 1,09 | 1,00 | 1,25 | 1,36 | 1,27 | 0,81 | 1,25 | 1,31 | 1,16 | T1 : 1,67 |
| C# | 1,85 | 1,32 | 1,12 | 1,23 | 1,04 | 1,34 | 1,15 | 1,09 | 1,05 | 1,02 | 1,15 | 1,20 | T1 : 1,85 |
| Go | 1,80 | 1,24 | 1,22 | 1,32 | 1,23 | 1,54 | 1,31 | 1,17 | 0,86 | 1,29 | 1,36 | 1,28 | T1 : 1,80 |
| Pascal | 1,73 | 1,38 | 1,26 | 1,41 | 1,33 | 1,33 | 1,49 | 1,18 | 1,06 | 1,28 | 1,58 | 1,36 | T1 : 1,73 |
| Java | 2,89 | 1,63 | 1,19 | 1,37 | 1,19 | 1,36 | 1,30 | 1,15 | 0,80 | 1,27 | 1,70 | 1,37 | T1 : 2,89 |
| OxCaml | 2,27 | 1,70 | 1,35 | 1,54 | 1,39 | 1,26 | 1,49 | 1,23 | 1,14 | 1,47 | 1,73 | 1,48 | T1 : 2,27 |

* **Le calcul d'expressions départage d'abord.** T1 décode six colonnes, calcule trois expressions par ligne et
  agrège : de 1,01 à 1,28 fois le temps de C dans le premier étage ; de 1,67 à 2,89 pour les six langages dont le
  compilateur ne vectorise pas les boucles.
* **T6, le filtre sélectif, tient au décodage.** 0,94 pour Haskell, dont les routines engendrées, en ligne droite,
  sont vectorisées par LLVM ; de 0,96 à 1,31 dans le premier étage. Trois écarts se sont refermés quand le portage a
  dit au compilateur que ses pointeurs ne se recouvrent pas : D de 1,24 à 1,10, Zig de 1,12 à 1,04, Odin de 1,05 à
  0,98.
* **Les tables et les partitions départagent peu** les quatorze premiers (T9, T18, C4, C16 : de 0,91 à 1,13). Elles
  coûtent de 1,17 à 1,54 à Go, de 1,18 à 1,41 à Pascal, de 1,23 à 1,54 à OxCaml, de 1,15 à 1,37 à Java.
* **Le tri ne départage presque personne.** TS : de 0,92 (Fortran) à 1,07 dans le premier étage ; Haskell (1,00) et
  C# (1,04) y sont au niveau de C ; Java 1,19, Go 1,23, Pascal 1,33, OxCaml 1,39.
* **Les agrégations par chaîne** (C12, C33) coûtent de 1,25 à 1,49 à Haskell, Go, Pascal, OxCaml et Java ; C# y reste
  près de C (1,15 et 1,02).
* **Sur la recherche de sous-chaîne** (C20), Java (0,80), Haskell (0,81) et Go (0,86) battent C.
* **C36 dure 8 ms** à quatre fils : elle mesure surtout le lancement des fils et, pour Java (1,70) et Julia (1,41),
  la compilation à la volée.

### Les manques qui ont coûté

Un manque est une capacité absente qui a empêché de suivre l'architecture commune ou d'écrire un niveau. Temps
rapportés à C, quatre fils ; le détail est dans la liste de contrôle de chaque langage
(`olap/<langage>/CHECKLIST.md`).

| Langage | Manque | Ce qui est fait à la place | Coût mesuré |
|---|---|---|---|
| C#, Go, Pascal, OxCaml, Java | le compilateur ne vectorise pas les boucles | routines de décodage engendrées, boucles scalaires | T1 : 1,73 (Pascal), 1,80 (Go), 1,85 (C#), 2,27 (OxCaml), 2,89 (Java) |
| Haskell | boucles d'expressions non vectorisées ; pas de types valeur modifiables | décodage engendré, que LLVM vectorise ; structures en mémoire brute, relues à chaque opération | T1 : 1,67 ; C12, C16, C33 : 1,25 à 1,36 |
| Mojo | le compilateur ne déroule ni ne vectorise les boucles | blocs déroulés à la compilation, que son vectoriseur de code en ligne droite reprend | T1 : 1,09 ; T6 : 1,15 |
| Java | ni types valeur ni pointeurs | mémoire hors tas lue par `sun.misc.Unsafe`, que le JDK annonce retirer | avec l'API qui le remplace : note de 168 au lieu de 210 (campagne du 29 novembre) ; le tri à 2,5 fois le temps de C au lieu de 1,2 |
| Java, Julia | compilation à la volée | échauffement avant la mesure | C36, 8 ms : 1,70 (Java), 1,41 (Julia) |
| Go | les sondes des tables ne sont pas intégrées en ligne | rien : aucune implémentation n'emploie de profil | non isolé ; C4 : 1,54 ; T18 : 1,32 |
| D, Zig, Odin, Nim | pas de règle des types qui dise, comme en C, que deux pointeurs ne se recouvrent pas | attribut de non-recouvrement sur le décodage aux positions retenues | T6 avant puis après : 1,24 et 1,10 (D), 1,12 et 1,04 (Zig), 1,05 et 0,98 (Odin) |
| Swift, C3, Julia, Chapel, Mojo, Ada | ni cette règle, ni équivalent de `restrict` | forme de décodage choisie par compilateur | T1 : de 1,01 à 1,28 ; T6 : de 1,02 à 1,31 |
| Go, Java | ni écriture non temporelle ni préchargement | au niveau spécialisé, répartition et sondes du niveau portable | spécialisé : 1,22 (Go) et 1,24 (Java) fois le portable, contre 1,3 à 1,4 |
| C3 | ni compression des voies retenues, ni écriture non temporelle | sélection tassée par une table ; répartition du niveau portable | au niveau spécialisé : 1,09 fois le temps de C |
| Odin | pas de permutation d'octets sur 512 bits | décodage par tranches de 128 bits | spécialisé : 1,34 fois le portable, contre 1,38 pour C |
| Fortran, Pascal, Chapel | ni types vectoriels ni intrinsèques | pas de niveau spécialisé | ce niveau rend 1,4 fois le portable à C |
| Fortran | ni entiers non signés, ni fils dans le langage | arithmétique signée qui déborde (`-fwrapv`) ; OpenMP | aucun |
| Mojo | ni fils publics, ni variables globales, ni pointeur nul | module privé de l'exécutif ; état passé aux tâches ; adresses entières | aucun |

Ce que l'architecture met hors de cause : le ramasse-miettes de Julia, Haskell, OxCaml, D, Go, Java et C# n'a rien
à parcourir, toute la mémoire des données étant hors du tas.

## À côté de la note

### Niveau spécialisé et fils

| Langage | Portable / spécialisé, 4 fils | Portable / spécialisé, 1 fil | Un fil / 4 fils, portable | Spécialisé, 4 fils, rapporté à C |
|---|---:|---:|---:|---:|
| Odin | 1,34 | 1,34 | 3,94 | 1,02 |
| C | 1,38 | 1,46 | 4,08 | 1,00 |
| C3 | 1,28 | 1,30 | 3,96 | 1,09 |
| C++ | 1,39 | 1,42 | 3,96 | 1,01 |
| D | 1,41 | 1,41 | 3,91 | 1,00 |
| Chapel |  |  | 3,98 |  |
| Mojo | 1,38 | 1,39 | 3,90 | 1,04 |
| Swift |  |  | 3,93 |  |
| Zig | 1,43 | 1,46 | 4,02 | 1,01 |
| Rust | 1,43 | 1,48 | 3,99 | 1,02 |
| Nim | 1,43 | 1,45 | 3,96 | 1,02 |
| Fortran |  |  | 4,05 |  |
| Ada |  |  | 3,97 |  |
| Julia |  |  | 3,80 |  |
| Haskell |  |  | 3,98 |  |
| C# | 1,42 | 1,43 | 3,96 | 1,16 |
| Go | 1,22 | 1,25 | 4,00 | 1,45 |
| Pascal |  |  | 3,86 |  |
| Java | 1,24 | 1,28 | 3,95 | 1,52 |
| OxCaml |  |  | 4,00 |  |

* **Le niveau spécialisé rend 1,3 à 1,4 fois le portable** aux dix langages qui écrivent en AVX-512 tout ce que la
  référence spécialise, ou presque (C, C++, Rust, Zig, C#, D, Nim, Odin, Mojo, C3) ; 1,2 à Go et à Java, à qui
  manquent l'écriture non temporelle et le préchargement.
* **À ce niveau, huit langages se tiennent à 4 %** : C, D, C++, Zig, Rust, Nim, Odin et Mojo, de 382 à 396 millions
  de lignes par seconde. C3 est à 1,09 fois le temps de C, C# à 1,16, Go à 1,45, Java à 1,52.
* **Il est écrit pour douze langages.** Fortran, Pascal et Chapel n'en auraient pas : ni types vectoriels ni
  intrinsèques. Swift, Ada, Julia, OxCaml et Haskell pourraient en avoir un, qui reste à écrire.
* **Quatre fils valent de 3,8 à 4,1 fils** : à quatre cœurs, le cadre de parallélisme ne coûte rien à personne.

### Mémoire

| Langage | Mémoire de travail, maximum | Requête | Rapportée à C | Surcoût de départ |
|---|---:|---|---:|---:|
| Odin | 1 645 | C16 | 1,02 | 0 |
| C | 1 620 | C33 | 1,00 | 0 |
| C3 | 1 661 | C33 | 1,02 | 0 |
| C++ | 1 623 | C33 | 1,00 | 2 |
| D | 1 649 | C33 | 1,02 | 1 |
| Chapel | 1 621 | C33 | 1,00 | 5 |
| Mojo | 1 656 | C33 | 1,02 | 8 |
| Swift | 1 692 | C33 | 1,04 | 15 |
| Zig | 1 620 | C33 | 1,00 | 6 |
| Rust | 1 597 | C33 | 0,99 | 9 |
| Nim | 1 655 | C16 | 1,02 | 0 |
| Fortran | 1 593 | C33 | 0,98 | 1 |
| Ada | 1 651 | C33 | 1,02 | 1 |
| Julia | 1 680 | C33 | 1,04 | 294 |
| Haskell | 1 659 | C33 | 1,02 | 3 |
| C# | 1 640 | C33 | 1,01 | 32 |
| Go | 1 652 | C33 | 1,02 | 0 |
| Pascal | 1 619 | C16 | 1,00 | 0 |
| Java | 1 641 | C33 | 1,01 | 80 |
| OxCaml | 1 631 | C33 | 1,01 | 10 |

La mémoire de travail est la même pour tous, 1,6 à 1,7 Gio au plus fort : elle tient à l'architecture, arènes et
tampons hors du tas, pas au langage. Le langage se voit dans la mémoire de départ : 294 Mio de plus que C pour Julia,
80 pour Java, 32 pour C#, 15 pour Swift, 10 au plus pour les seize autres.

### Taille du code et échappatoires

| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites |
|---|---:|---:|---:|---:|---|---:|
| ada | 2326 | 0 | 0 | 15407 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 20 ; adresses : 15 ; fonctions importées : 6 | 0 |
| c | 1527 | 169 | 0 | 15186 | sans objet : le langage ne vérifie rien | 75 |
| c3 | 2177 | 219 | 0 | 14240 | conversions de pointeurs : 13 ; fonctions du système déclarées : 6 | 104 |
| chapel | 1592 | 0 | 0 | 11534 | pointeurs C : 138 ; déréférencements : 75 ; fonctions du système déclarées : 2 | 0 |
| cpp | 1453 | 171 | 0 | 13812 | reinterpret_cast : 22 | 66 |
| csharp | 1531 | 199 | 2213 | 14254 | unsafe : 14 ; stackalloc, fixed : 10 ; mémoire native, système : 2 | 125 |
| d | 1951 | 242 | 0 | 14191 | cast : 158 ; __gshared : 19 ; fonctions du système déclarées : 2 ; IR de LLVM en ligne : 11 | 88 |
| fortran | 2431 | 0 | 0 | 13895 | c_f_pointer, transfer : 45 ; fonctions du système : 2 | 0 |
| go | 1870 | 180 | 2247 | 13177 | unsafe : 66 ; mémoire hors tas, système : 2 | 57 |
| haskell | 1706 | 0 | 3010 | 14400 | accès par adresse : 451 ; fonctions C importées : 5 ; primitives non boxées : 24 | 0 |
| java | 1613 | 141 | 2743 | 13623 | accès par adresse (Unsafe, segment FFM) : 214 ; fonctions natives : 4 | 72 |
| julia | 1855 | 0 | 0 | 12134 | pointeurs bruts : 172 ; fonctions natives : 9 ; bornes non vérifiées : 72 | 0 |
| mojo | 2141 | 0 | 0 | 14038 | pointeurs non vérifiés : 294 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 ; intrinsèque de LLVM par son nom, assembleur en ligne : 3 | 63 |
| nim | 1687 | 196 | 0 | 14167 | cast : 70 ; addr : 105 ; fonctions importées : 37 ; gcsafe forcé : 19 | 79 |
| odin | 2303 | 243 | 0 | 14561 | conversions de pointeurs : 49 ; fonctions du système déclarées : 7 | 56 |
| oxcaml | 1659 | 0 | 2791 | 14016 | accès par adresse : 218 ; primitives du compilateur : 7 ; fonctions C appelées directement : 6 ; Obj.magic : 1 | 0 |
| pascal | 2502 | 0 | 2440 | 13048 | pointeurs (^ et @) : 609 ; fonctions du système : 3 | 0 |
| rust | 2153 | 245 | 0 | 16025 | unsafe : 172 ; accès sans borne : 23 ; fonctions du système : 1 | 72 |
| swift | 1648 | 0 | 2488 | 13470 | pointeurs non vérifiés : 141 ; mémoire réinterprétée : 38 ; état partagé hors contrôle : 19 | 0 |
| zig | 1905 | 2 | 0 | 14323 | conversions de pointeurs : 42 ; appels du système : 9 ; assembleur : 3 | 35 |

Lignes non vides hors commentaires ; octets du même texte compressé par zlib ; occurrences des constructions qui
sortent de ce que le langage vérifie ou gère (`olap/tools/count.py`). Les vingt textes pèsent de 11,5 à 16 Ko
compressés : écrire ce moteur demande à peu près le même volume de code dans chaque langage, et aucun portage ne se
passe d'échappatoire. Le niveau spécialisé de Mojo est dans le même fichier que son niveau portable, celui de Zig
presque entièrement : la troisième colonne ne les compte pas. La mesure est grossière ; elle ne départage que des
écarts francs.

## Le repère : DuckDB et ClickHouse

| Requête | 1 fil : meilleur écrit à la main | meilleur moteur | rapport | 4 fils : meilleur écrit à la main | meilleur moteur | rapport |
|---|---|---|---:|---|---|---:|
| T1 | Zig, spécialisé : 169,6 ms | DuckDB : 999,8 ms | 0,17 | Mojo, spécialisé : 44,9 ms | DuckDB : 281,0 ms | 0,16 |
| T6 | Nim, spécialisé : 57,9 ms | DuckDB : 275,7 ms | 0,21 | Nim, spécialisé : 14,4 ms | DuckDB : 70,0 ms | 0,21 |
| T9 | D, spécialisé : 894,7 ms | DuckDB : 3 277,3 ms | 0,27 | Odin, spécialisé : 251,1 ms | DuckDB : 849,5 ms | 0,30 |
| T18 | C, spécialisé : 1 086,8 ms | DuckDB : 3 234,7 ms | 0,34 | Mojo, spécialisé : 284,0 ms | DuckDB : 668,5 ms | 0,42 |
| TS | Mojo, spécialisé : 1 071,9 ms | DuckDB : 3 293,3 ms | 0,33 | Mojo, spécialisé : 258,4 ms | DuckDB : 922,5 ms | 0,28 |
| C4 | D, spécialisé : 205,4 ms | ClickHouse : 146,0 ms | 1,41 | Odin, spécialisé : 52,8 ms | ClickHouse : 44,0 ms | 1,20 |
| C12 | C, spécialisé : 216,7 ms | DuckDB : 452,1 ms | 0,48 | C, spécialisé : 56,9 ms | ClickHouse : 128,0 ms | 0,44 |
| C16 | D, spécialisé : 823,6 ms | ClickHouse : 1 055,0 ms | 0,78 | C, spécialisé : 208,7 ms | ClickHouse : 203,0 ms | 1,03 |
| C20 | Zig, spécialisé : 143,2 ms | DuckDB : 885,6 ms | 0,16 | Zig, spécialisé : 37,2 ms | DuckDB : 246,5 ms | 0,15 |
| C33 | D, spécialisé : 1 559,9 ms | DuckDB : 2 171,3 ms | 0,72 | C++, spécialisé : 401,8 ms | DuckDB : 649,2 ms | 0,62 |
| C36 | C, spécialisé : 29,7 ms | DuckDB : 49,4 ms | 0,60 | D, spécialisé : 7,5 ms | DuckDB : 22,6 ms | 0,33 |

* **Ils ne sont pas des concurrents** : une requête écrite à la main saute ce qu'un moteur doit gérer (analyse, plan,
  valeurs nulles, types quelconques, dépassements).
* **Le critère fixé avant les mesures est tenu** : sur chaque requête, à un fil et à quatre, le meilleur temps écrit à
  la main ne dépasse pas deux fois celui du meilleur moteur. Pire rapport : 1,41, sur C4 à un fil.
* **ClickHouse bat toutes les versions écrites à la main** sur C4, les valeurs distinctes, et, à quatre fils, sur C16.
* **Sur le tri**, les versions écrites à la main prennent le tiers du temps de DuckDB : elles trient des tuples de
  16 octets dont elles connaissent la forme, le moteur des lignes quelconques.
* **En moyenne géométrique**, les vingt langages au niveau portable devancent les deux moteurs : de 194 à 288 millions
  de lignes par seconde, contre 135 pour DuckDB et 93 pour ClickHouse.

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
  écrit dans douze langages.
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
* Les règles ont été écrites et poussées avant les mesures ([`docs/V7.md`](docs/V7.md), 9, 10, 20 et 23).

## Limites

* **Une architecture.** Le banc compare des langages sur un moteur vectorisé à partitions ; un moteur qui compile
  chaque requête tirerait autre chose de certains langages.
* **Un auteur, une référence en C.** Les dix-neuf portages partent de la référence ; ses choix peuvent favoriser les
  langages proches de C. La seconde campagne en a montré un cas : la règle des types de C suffisait à vectoriser le
  décodage aux positions retenues, et quatre portages ont dû le dire autrement ; Swift, C3, Chapel et Mojo n'ont pas
  de quoi le dire. Chaque portage a été réglé jusqu'à ce que ses écarts soient expliqués ou consignés, pas jusqu'à
  un effort égal. Des écarts restent sans cause établie : T1 en Julia, en Chapel, en Swift et en Nim (1,16 à
  1,28) ; T6 en Rust, en Fortran et en Ada (1,15 à 1,31).
* **Java est mesuré avec `sun.misc.Unsafe`**, l'outil des moteurs écrits en Java, que le JDK annonce retirer. Avec
  l'API qui le remplace, sa note était de 168 le 29 novembre, contre 210 ici.
* **Une machine partagée**, quatre cœurs, un seul constructeur, trois passes d'une traite : voir « Ce qui est sûr ».
  Rien n'est dit du passage à des dizaines de cœurs ni de NUMA.
* **Le niveau spécialisé manque à huit langages**, dont cinq pourraient l'avoir.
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
| `results/olap_d/` | la campagne publiée : mesures brutes, étalonnage, empreintes des binaires, rapport, analyse |
| `results/olap_c/` | la campagne de la v7, à dix requêtes ([`docs/V7.md`](docs/V7.md), 21) |
| `results/olap_a/`, `results/olap_b/` | mesures des étapes A (référence C et moteurs) et B (première vague) |
| [`docs/V7.md`](docs/V7.md) | plan daté, puis procès-verbal de chaque étape |
| [`docs/HISTORY.md`](docs/HISTORY.md) | les étapes v1 à v6.1 et leur archive |
| `env/`, `tools/` | installation des chaînes et des données (`env/install.sh`), versions relevées (`env/toolchains.txt`), garde-fou (`tools/check.sh`) |
