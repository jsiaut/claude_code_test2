# Quels langages servent le mieux le cœur d'un moteur OLAP ?

*Classement mesuré de 20 langages, 29 novembre 2026. Dix requêtes de TPC-H et de ClickBench sont écrites à la main
dans chaque langage, selon une même architecture de moteur vectorisé, comme les écrirait un développeur de moteur :
table de hachage maison, arènes, mémoire hors tas, boucles sans vérification. La note n'est faite que de mesures : le
débit sur tous les cœurs de la machine. DuckDB et ClickHouse, sur les mêmes données et la même machine, donnent un
repère absolu ; ils ne sont pas des concurrents. Plan écrit avant les mesures et procès-verbal de chaque étape :
[`docs/V7.md`](docs/V7.md) ; spécification commune : [`olap/SPEC.md`](olap/SPEC.md) ; l'étude d'avant (v1 à v6.1 :
sept noyaux, un code naturel, une grille jugée) : [`docs/HISTORY.md`](docs/HISTORY.md).*

**En bref.** Quatorze langages sur vingt tiennent dans 12 % : écrits selon la même architecture, C, C3, D, Chapel,
C++, Mojo, Odin, Zig, Swift, Rust, Fortran, Ada, Nim et Julia donnent à peu près le même moteur, et la mesure ne
sépare que les extrémités de ce groupe. Les six autres sont derrière pour une raison que la mesure nomme : leur
compilateur ne vectorise pas les boucles, et le calcul d'expressions leur coûte de 1,7 à 2,8 fois le temps de C. Le
ramasse-miettes, lui, n'entre pas en jeu : toute la mémoire des données est hors du tas.

## Le classement

| Rang | Langage | Débit, portable, 4 fils | Temps rapporté au premier | Rang plausible | Devance le suivant | Étage | Portable, 1 fil | Spécialisé, 4 fils | Spécialisé, 1 fil |
|---:|---|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | C | 277 | 1,00 | 1 à 5 | 61 % | 1 | 73 | 394 | 102 |
| 2 | C3 | 274 | 1,01 | 1 à 6 | 74 % | 1 | 72 |  |  |
| 3 | D | 272 | 1,02 | 1 à 8 | 46 % | 1 | 72 |  |  |
| 4 | Chapel | 270 | 1,03 | 1 à 7 | 60 % | 1 | 70 |  |  |
| 5 | C++ | 268 | 1,03 | 2 à 9 | 74 % | 1 | 72 | 397 | 104 |
| 6 | Mojo | 266 | 1,04 | 3 à 11 | 34 % | 1 | 71 |  |  |
| 7 | Odin | 265 | 1,04 | 1 à 10 | 80 % | 1 | 72 |  |  |
| 8 | Zig | 265 | 1,05 | 5 à 13 | 59 % | 1 | 67 | 381 | 100 |
| 9 | Swift | 259 | 1,07 | 6 à 13 | 53 % | 1 | 70 |  |  |
| 10 | Rust | 258 | 1,07 | 6 à 13 | 68 % | 1 | 68 | 382 | 103 |
| 11 | Fortran | 257 | 1,07 | 7 à 14 | 47 % | 1 | 68 |  |  |
| 12 | Ada | 257 | 1,08 | 7 à 13 | 62 % | 1 | 67 |  |  |
| 13 | Nim | 256 | 1,08 | 8 à 14 | 90 % | 1 | 67 |  |  |
| 14 | Julia | 248 | 1,12 | 12 à 14 | 100 % | 1 | 70 |  |  |
| 15 | C# | 234 | 1,18 | 15 à 16 | 36 % | 2 | 61 | 326 | 88 |
| 16 | Haskell | 233 | 1,19 | 15 à 16 | 100 % | 2 | 62 |  |  |
| 17 | Go | 215 | 1,29 | 17 à 17 | 99 % | 3 | 55 | 260 | 70 |
| 18 | Pascal | 202 | 1,37 | 18 à 18 | 100 % | 4 | 55 |  |  |
| 19 | OxCaml | 180 | 1,54 | 19 à 20 | 88 % | 5 | 48 |  |  |
| 20 | Java | 168 | 1,65 | 19 à 20 |  | 5 | 50 | 228 | 61 |
| | *DuckDB* | *137* | | | | | *37* | | |
| | *ClickHouse* | *93* | | | | | *25* | | |

* **Débit** : millions de lignes de la table de faits traitées par seconde, en moyenne géométrique des dix requêtes ;
  quatre fils, niveau portable (la source n'emploie ni types vectoriels ni intrinsèques). C'est la note : elle fixe
  l'ordre.
* **Rang plausible** : du 5e au 95e centile du rang sur 20 000 variantes ; une variante retire au sort les processus
  mesurés, puis les poids des requêtes.
* **Devance le suivant** : la part des variantes où le langage a une meilleure note que celui de la ligne suivante.
* **Étage** : deux étages ne sont séparés que si chaque langage du premier devance chaque langage du second dans
  95 % des variantes au moins. Seul l'ordre des étages est établi.
* **Spécialisé** : mêmes plans, avec le SIMD explicite (AVX-512), le préchargement et les écritures non temporelles ;
  écrit pour sept langages seulement.
* *En italique* : les deux moteurs de référence, hors classement.

### Ce qui est sûr, et ce qui ne l'est pas

* **Cinq étages** : les quatorze premiers ; C# et Haskell, à 1,2 fois le temps de C ; Go, à 1,3 ; Pascal, à 1,4 ;
  OxCaml et Java, à 1,5 et 1,65.
* **Dans le premier étage, pas de coupure.** 12 % séparent C de Julia, et chaque langage y a un voisin qu'il ne
  devance pas dans 95 % des variantes. Les extrémités, elles, sont séparées : C devance chacun des sept derniers de
  l'étage, de Zig à Julia, dans 99 % des variantes au moins ; il ne devance C3 que dans 61 %, D et Chapel dans 83 %,
  C++ et Odin dans 87 %.
* **Deux paires ne sont pas départagées** : C# et Haskell (C# n'est devant que dans 36 % des variantes, bien que sa
  note soit la meilleure des deux à poids égaux) ; OxCaml et Java (88 %).
* **Le bruit est grand.** Entre deux passes, le temps d'une même cellule varie de 9,5 % en médiane, et de plus de
  21 % une fois sur dix : la machine est partagée. Les variantes rééchantillonnent ces trois passes, faites d'une
  traite ; elles ne disent rien d'un autre jour ni d'une autre machine, où l'ordre à l'intérieur d'un étage peut
  changer.

## Ce qui sépare les langages

Temps de chaque requête rapporté à celui de C, niveau portable, quatre fils ; au-dessous de 1,00, le langage est
plus rapide que C.

| Langage | T1 | T6 | T9 | T18 | C4 | C12 | C16 | C20 | C33 | C36 | Moyenne géométrique | Plus grand écart |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 |  |
| C3 | 1,08 | 1,03 | 1,02 | 1,00 | 1,03 | 1,04 | 0,99 | 1,01 | 0,89 | 1,01 | 1,01 | T1 : 1,08 |
| D | 1,08 | 1,24 | 1,00 | 0,96 | 0,97 | 0,98 | 1,01 | 1,02 | 0,96 | 0,98 | 1,02 | T6 : 1,24 |
| Chapel | 1,20 | 1,06 | 0,95 | 0,96 | 0,98 | 1,02 | 0,99 | 1,07 | 1,04 | 1,01 | 1,03 | T1 : 1,20 |
| C++ | 1,09 | 1,02 | 1,00 | 0,96 | 1,09 | 1,08 | 1,02 | 0,97 | 1,04 | 1,06 | 1,03 | C4 : 1,09 |
| Mojo | 1,11 | 1,18 | 1,02 | 1,02 | 0,95 | 1,04 | 1,01 | 0,97 | 1,02 | 1,12 | 1,04 | T6 : 1,18 |
| Odin | 1,02 | 1,05 | 1,01 | 1,12 | 1,12 | 1,06 | 1,02 | 0,99 | 0,96 | 1,08 | 1,04 | T18 : 1,12 |
| Zig | 1,08 | 1,12 | 1,02 | 1,07 | 1,01 | 1,00 | 0,92 | 1,07 | 1,04 | 1,14 | 1,05 | C36 : 1,14 |
| Swift | 1,14 | 1,11 | 1,00 | 0,97 | 1,21 | 1,11 | 1,04 | 1,10 | 0,98 | 1,06 | 1,07 | C4 : 1,21 |
| Rust | 1,09 | 1,16 | 1,01 | 0,99 | 1,03 | 1,00 | 1,15 | 1,13 | 1,09 | 1,09 | 1,07 | T6 : 1,16 |
| Fortran | 1,17 | 1,21 | 1,15 | 1,03 | 0,99 | 1,03 | 0,96 | 0,98 | 1,17 | 1,10 | 1,07 | T6 : 1,21 |
| Ada | 1,17 | 1,32 | 1,05 | 0,99 | 0,99 | 1,02 | 0,90 | 1,10 | 1,02 | 1,27 | 1,08 | T6 : 1,32 |
| Nim | 1,21 | 1,07 | 1,10 | 1,01 | 1,01 | 1,06 | 1,06 | 1,08 | 1,05 | 1,17 | 1,08 | T1 : 1,21 |
| Julia | 1,41 | 1,16 | 1,09 | 1,00 | 0,99 | 1,06 | 1,11 | 1,00 | 1,03 | 1,42 | 1,12 | C36 : 1,42 |
| C# | 1,76 | 1,31 | 1,24 | 1,10 | 1,19 | 1,16 | 1,06 | 1,11 | 0,95 | 1,12 | 1,18 | T1 : 1,76 |
| Haskell | 1,71 | 0,93 | 1,23 | 1,04 | 1,07 | 1,34 | 1,34 | 0,87 | 1,27 | 1,30 | 1,19 | T1 : 1,71 |
| Go | 1,82 | 1,26 | 1,27 | 1,30 | 1,44 | 1,28 | 1,09 | 0,89 | 1,40 | 1,32 | 1,29 | T1 : 1,82 |
| Pascal | 1,95 | 1,45 | 1,24 | 1,43 | 1,15 | 1,51 | 1,21 | 1,10 | 1,23 | 1,64 | 1,37 | T1 : 1,95 |
| OxCaml | 2,59 | 1,76 | 1,37 | 1,47 | 1,14 | 1,54 | 1,30 | 1,37 | 1,57 | 1,65 | 1,54 | T1 : 2,59 |
| Java | 2,80 | 1,68 | 1,65 | 1,35 | 1,33 | 1,70 | 1,29 | 0,98 | 1,51 | 3,22 | 1,65 | C36 : 3,22 |

* **Le calcul d'expressions départage d'abord.** T1 décode six colonnes, calcule trois expressions par ligne et
  agrège : de 1,02 à 1,21 fois le temps de C dans le premier étage, Julia mise à part (1,41) ; de 1,71 à 2,80 pour
  les six langages dont le compilateur ne vectorise pas les boucles.
* **T6, le filtre sélectif, tient à la forme du décodage** : 0,93 pour Haskell, dont les routines engendrées, en
  ligne droite, sont vectorisées par LLVM ; de 1,02 à 1,32 dans le premier étage.
* **Les tables et les partitions départagent peu** les quatorze premiers (T9, T18, C4, C16 : de 0,90 à 1,21). Elles
  coûtent de 1,09 à 1,44 à Go, de 1,15 à 1,43 à Pascal, de 1,14 à 1,47 à OxCaml, de 1,29 à 1,65 à Java.
* **Les agrégations par chaîne** (C12, C33) coûtent de 1,2 à 1,7 à Haskell, Go, Pascal, OxCaml et Java ; C# y reste
  près de C (1,16 et 0,95).
* **Sur la recherche de sous-chaîne** (C20), Haskell (0,87) et Go (0,89) battent C.
* **C36 dure 8 ms** à quatre fils : elle mesure surtout le lancement des fils et, pour Java (3,22) et Julia (1,42),
  la compilation à la volée.

### Les manques qui ont coûté

Un manque est une capacité absente qui a empêché de suivre l'architecture commune ou d'écrire un niveau. Temps
rapportés à C, quatre fils ; le détail est dans la liste de contrôle de chaque langage
(`olap/<langage>/CHECKLIST.md`).

| Langage | Manque | Ce qui est fait à la place | Coût mesuré |
|---|---|---|---|
| C#, Go, Pascal, OxCaml, Java | le compilateur ne vectorise pas les boucles | routines de décodage engendrées, boucles scalaires | T1 : 1,76 (C#), 1,82 (Go), 1,95 (Pascal), 2,59 (OxCaml), 2,80 (Java) |
| Haskell | boucles d'expressions non vectorisées ; pas de types valeur modifiables | décodage engendré, que LLVM vectorise ; structures en mémoire brute, relues à chaque opération | T1 : 1,71 ; C12, C16, C33 : 1,27 à 1,34 |
| Mojo | le compilateur ne déroule ni ne vectorise les boucles | blocs déroulés à la compilation, que son vectoriseur de code en ligne droite reprend | T1 : 1,11 et T6 : 1,18 ; 1,27 et 1,54 écrits comme la référence, à un fil |
| Java | ni types valeur ni pointeurs | tables, tuples et tampons lus par décalages dans de la mémoire hors tas | non isolé ; T9 : 1,65 ; C12 : 1,70 |
| Java, Julia | compilation à la volée | échauffement avant la mesure | C36, 8 ms : 3,22 (Java), 1,42 (Julia) |
| Go | les sondes des tables ne sont pas intégrées en ligne | rien : aucune implémentation n'emploie de profil | non isolé ; C4 : 1,44 ; T18 : 1,30 |
| Swift, C3, Julia, Chapel, Mojo, Ada | pas d'équivalent de `restrict` | forme de décodage choisie par compilateur | T1 : de 1,08 à 1,41 ; T6 : de 1,03 à 1,32 |
| Go, Java | ni écriture non temporelle ni préchargement | au niveau spécialisé, répartition et sondes du niveau portable | spécialisé : 1,21 (Go) et 1,36 (Java) fois le portable, contre 1,4 à 1,5 |
| Fortran, Pascal, Chapel | ni types vectoriels ni intrinsèques | pas de niveau spécialisé | ce niveau rend 1,4 fois le portable à C |
| Fortran | ni entiers non signés, ni fils dans le langage | arithmétique signée qui déborde (`-fwrapv`) ; OpenMP | aucun |
| Mojo | ni fils publics, ni variables globales, ni pointeur nul | module privé de l'exécutif ; état passé aux tâches ; adresses entières | aucun |

Ce que l'architecture met hors de cause : le ramasse-miettes de Julia, Haskell, OxCaml, D, Go, Java et C# n'a rien
à parcourir, toute la mémoire des données étant hors du tas.

## À côté de la note

### Niveau spécialisé et fils

| Langage | Portable / spécialisé, 4 fils | Portable / spécialisé, 1 fil | Un fil / 4 fils, portable | Spécialisé, 4 fils, rapporté à C |
|---|---:|---:|---:|---:|
| C | 1,42 | 1,41 | 3,81 | 1,00 |
| C3 |  |  | 3,78 |  |
| D |  |  | 3,80 |  |
| Chapel |  |  | 3,85 |  |
| C++ | 1,48 | 1,44 | 3,70 | 0,99 |
| Mojo |  |  | 3,72 |  |
| Odin |  |  | 3,68 |  |
| Zig | 1,44 | 1,50 | 3,96 | 1,03 |
| Swift |  |  | 3,70 |  |
| Rust | 1,48 | 1,52 | 3,81 | 1,03 |
| Fortran |  |  | 3,79 |  |
| Ada |  |  | 3,85 |  |
| Nim |  |  | 3,81 |  |
| Julia |  |  | 3,53 |  |
| C# | 1,39 | 1,45 | 3,85 | 1,21 |
| Haskell |  |  | 3,76 |  |
| Go | 1,21 | 1,26 | 3,89 | 1,51 |
| Pascal |  |  | 3,70 |  |
| OxCaml |  |  | 3,78 |  |
| Java | 1,36 | 1,24 | 3,38 | 1,73 |

* **Le niveau spécialisé rend 1,4 à 1,5 fois le portable** à C, C++, Rust, Zig et C#, qui écrivent tout AVX-512 ;
  1,2 à 1,4 à Go et à Java, à qui manquent l'écriture non temporelle et le préchargement. À ce niveau, C, C++, Rust
  et Zig se tiennent à 3 %.
* **Il n'est écrit que pour ces sept langages**, ceux dans lesquels s'écrivent les moteurs. Fortran, Pascal et Chapel
  n'en auraient pas ; les dix autres pourraient en avoir un, qui reste à écrire ([`docs/V7.md`](docs/V7.md), 19).
* **Quatre fils valent de 3,4 à 4,0 fils** : à quatre cœurs, le cadre de parallélisme ne coûte rien à personne.

### Mémoire

| Langage | Mémoire de travail, maximum | Requête | Rapportée à C | Surcoût de départ |
|---|---:|---|---:|---:|
| C | 1 695 | C33 | 1,00 | 0 |
| C3 | 1 641 | C33 | 0,97 | 0 |
| D | 1 659 | C33 | 0,98 | 1 |
| Chapel | 1 723 | C33 | 1,02 | 4 |
| C++ | 1 624 | C33 | 0,96 | 2 |
| Mojo | 1 662 | C33 | 0,98 | 8 |
| Odin | 1 633 | C33 | 0,96 | 0 |
| Zig | 1 624 | C33 | 0,96 | 6 |
| Swift | 1 666 | C33 | 0,98 | 14 |
| Rust | 1 694 | C33 | 1,00 | 9 |
| Fortran | 1 679 | C33 | 0,99 | 1 |
| Ada | 1 657 | C33 | 0,98 | 1 |
| Nim | 1 663 | C33 | 0,98 | 0 |
| Julia | 1 704 | C33 | 1,01 | 294 |
| C# | 1 629 | C33 | 0,96 | 32 |
| Haskell | 1 658 | C33 | 0,98 | 3 |
| Go | 1 628 | C33 | 0,96 | 0 |
| Pascal | 1 622 | C33 | 0,96 | 0 |
| OxCaml | 1 652 | C33 | 0,98 | 10 |
| Java | 1 660 | C33 | 0,98 | 80 |

La mémoire de travail est la même pour tous, 1,6 à 1,7 Gio au plus fort : elle tient à l'architecture, arènes et
tampons hors du tas, pas au langage. Le langage se voit dans la mémoire de départ : 294 Mio de plus que C pour Julia,
80 pour Java, 32 pour C#, 14 pour Swift, 10 au plus pour les seize autres.

### Taille du code et échappatoires

| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites |
|---|---:|---:|---:|---:|---|---:|
| ada | 2122 | 0 | 0 | 14239 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 19 ; adresses : 14 ; fonctions importées : 5 | 0 |
| c | 1414 | 169 | 0 | 14113 | sans objet : le langage ne vérifie rien | 75 |
| c3 | 1785 | 0 | 0 | 11433 | conversions de pointeurs : 12 ; fonctions du système déclarées : 6 | 0 |
| chapel | 1444 | 0 | 0 | 10588 | pointeurs C : 130 ; déréférencements : 73 ; fonctions du système déclarées : 2 | 0 |
| cpp | 1347 | 171 | 0 | 12911 | reinterpret_cast : 22 | 66 |
| csharp | 1414 | 199 | 2213 | 13177 | unsafe : 14 ; stackalloc, fixed : 10 ; mémoire native, système : 2 | 125 |
| d | 1568 | 0 | 0 | 11207 | cast : 120 ; __gshared : 17 ; fonctions du système déclarées : 2 | 0 |
| fortran | 2221 | 0 | 0 | 12828 | c_f_pointer, transfer : 38 ; fonctions du système : 2 | 0 |
| go | 1726 | 180 | 2247 | 12232 | unsafe : 65 ; mémoire hors tas, système : 2 | 57 |
| haskell | 1555 | 0 | 3010 | 13189 | accès par adresse : 393 ; fonctions C importées : 5 ; primitives non boxées : 24 | 0 |
| java | 1457 | 141 | 2743 | 12486 | accès par adresse : 177 ; fonctions natives : 4 | 72 |
| julia | 1674 | 0 | 0 | 11126 | pointeurs bruts : 162 ; fonctions natives : 9 ; bornes non vérifiées : 65 | 0 |
| mojo | 1746 | 0 | 0 | 11329 | pointeurs non vérifiés : 249 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 | 0 |
| nim | 1358 | 0 | 0 | 11430 | cast : 51 ; addr : 83 ; fonctions importées : 4 ; gcsafe forcé : 17 | 0 |
| odin | 1886 | 0 | 0 | 11893 | conversions de pointeurs : 34 ; fonctions du système déclarées : 7 | 0 |
| oxcaml | 1488 | 0 | 2791 | 12781 | accès par adresse : 174 ; primitives du compilateur : 7 ; fonctions C appelées directement : 6 ; Obj.magic : 1 | 0 |
| pascal | 2258 | 0 | 2440 | 11882 | pointeurs (^ et @) : 558 ; fonctions du système : 3 | 0 |
| rust | 1999 | 245 | 0 | 15033 | unsafe : 162 ; accès sans borne : 23 ; fonctions du système : 1 | 72 |
| swift | 1504 | 0 | 2488 | 12500 | pointeurs non vérifiés : 137 ; mémoire réinterprétée : 37 ; état partagé hors contrôle : 18 | 0 |
| zig | 1738 | 2 | 0 | 13294 | conversions de pointeurs : 42 ; appels du système : 9 ; assembleur : 3 | 35 |

Lignes non vides hors commentaires ; octets du même texte compressé par zlib ; occurrences des constructions qui
sortent de ce que le langage vérifie ou gère (`olap/tools/count.py`). Les vingt textes pèsent de 10,6 à 15 Ko
compressés : écrire ce moteur demande à peu près le même volume de code dans chaque langage, et aucun portage ne se
passe d'échappatoire. La mesure est grossière ; elle ne départage que des écarts francs.

## Le repère : DuckDB et ClickHouse

| Requête | 1 fil : meilleur écrit à la main | meilleur moteur | rapport | 4 fils : meilleur écrit à la main | meilleur moteur | rapport |
|---|---|---|---:|---|---|---:|
| T1 | Zig, spécialisé : 179,0 ms | DuckDB : 1 020,7 ms | 0,18 | Zig, spécialisé : 46,7 ms | DuckDB : 278,8 ms | 0,17 |
| T6 | Rust, spécialisé : 58,3 ms | DuckDB : 292,9 ms | 0,20 | Rust, spécialisé : 15,6 ms | DuckDB : 74,3 ms | 0,21 |
| T9 | C++, spécialisé : 945,5 ms | DuckDB : 3 476,5 ms | 0,27 | C++, spécialisé : 261,3 ms | DuckDB : 938,2 ms | 0,28 |
| T18 | C++, spécialisé : 1 155,7 ms | ClickHouse : 3 516,0 ms | 0,33 | C, spécialisé : 298,6 ms | DuckDB : 684,5 ms | 0,44 |
| C4 | C, spécialisé : 214,6 ms | ClickHouse : 150,0 ms | 1,43 | Zig, spécialisé : 57,8 ms | ClickHouse : 47,5 ms | 1,22 |
| C12 | C++, spécialisé : 231,5 ms | DuckDB : 467,1 ms | 0,50 | C, spécialisé : 58,8 ms | DuckDB : 136,5 ms | 0,43 |
| C16 | Zig, spécialisé : 838,0 ms | ClickHouse : 1 104,0 ms | 0,76 | C++, spécialisé : 217,3 ms | ClickHouse : 195,0 ms | 1,11 |
| C20 | Zig, spécialisé : 153,5 ms | DuckDB : 1 016,6 ms | 0,15 | Zig, spécialisé : 40,2 ms | DuckDB : 256,0 ms | 0,16 |
| C33 | C, spécialisé : 1 646,7 ms | DuckDB : 2 278,2 ms | 0,72 | C, spécialisé : 429,4 ms | DuckDB : 728,2 ms | 0,59 |
| C36 | C++, spécialisé : 31,8 ms | DuckDB : 46,1 ms | 0,69 | C++, spécialisé : 7,8 ms | DuckDB : 23,7 ms | 0,33 |

* **Ils ne sont pas des concurrents** : une requête écrite à la main saute ce qu'un moteur doit gérer (analyse, plan,
  valeurs nulles, types quelconques, dépassements).
* **Le critère fixé avant les mesures est tenu** : sur chaque requête, à un fil et à quatre, le meilleur temps écrit à
  la main ne dépasse pas deux fois celui du meilleur moteur. Pire rapport : 1,43, sur C4 à un fil.
* **ClickHouse bat toutes les versions écrites à la main** sur C4, les valeurs distinctes, et, à quatre fils, sur C16.
* **En moyenne géométrique**, les vingt langages au niveau portable devancent les deux moteurs : de 168 à 277 millions
  de lignes par seconde, contre 137 pour DuckDB et 93 pour ClickHouse.

## Ce qui est mesuré

* **Dix requêtes.** Quatre de TPC-H à l'échelle 10 (60 millions de lignes de `lineitem`) : Q1, agrégation à peu de
  groupes ; Q6, filtre très sélectif ; Q9, jointures ; Q18, agrégation à 15 millions de groupes. Six de ClickBench sur
  20 millions de lignes de sa table `hits` : valeurs distinctes (C4), agrégations par chaîne courte, par clé composée
  et par chaîne longue (C12, C16, C33), recherche de sous-chaîne dans 1,7 Gio de texte (C20), filtres puis agrégation
  (C36). Les noms T1, T6, T9, T18 et C4 à C36 reprennent les numéros des deux bancs.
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
  SIMD explicite (jusqu'à AVX-512), le préchargement et les écritures non temporelles que le langage offre.
* **Chaque exécution rend le résultat de référence** : celui de DuckDB, recoupé par ClickHouse. La campagne en
  vérifie l'empreinte à chaque répétition.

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
* **Note** : moyenne géométrique des dix débits (lignes de la table de faits par seconde), niveau portable, quatre
  fils, poids égaux.
* **Incertitude** : 20 000 variantes ; chacune retire au sort, avec remise, les trois processus de chaque cellule,
  puis tire les poids des requêtes (autour de l'égalité ; TPC-H et ClickBench à égalité ; une requête retirée).
* Les règles ont été écrites et poussées avant les mesures ([`docs/V7.md`](docs/V7.md), 9, 10 et 20).

## Limites

* **Une architecture.** Le banc compare des langages sur un moteur vectorisé à partitions ; un moteur qui compile
  chaque requête tirerait autre chose de certains langages.
* **Un auteur, une référence en C.** Les dix-neuf portages partent de la référence ; ses choix peuvent favoriser les
  langages proches de C. Chaque portage a été réglé jusqu'à ce que ses écarts soient expliqués ou consignés, pas
  jusqu'à un effort égal. Des écarts restent sans cause établie : T1 en Chapel, en Nim et en Swift (1,14 à 1,21) ;
  T6 en D, à 1,06 pendant le portage et à 1,24 dans la campagne.
* **Une machine partagée**, quatre cœurs, un seul constructeur, trois passes d'une traite : voir « Ce qui est sûr ».
  Rien n'est dit du passage à des dizaines de cœurs ni de NUMA.
* **Le niveau spécialisé manque à treize langages** : écart au plan, déclaré avant la campagne.
* **Ce que les dix requêtes ne font pas travailler** : la virgule flottante (tout est en entiers exacts) ; la
  concurrence sous contention (la répartition l'évite, le seul atomique partagé est le compteur de morceaux) ;
  l'ordre (ni grand tri, ni fonction de fenêtre, ni jointure par fusion) ; les latences de queue ; le coût d'un
  ramasse-miettes quand la mémoire ne peut pas rester hors du tas.
* **Un format maison**, simple à décoder dans vingt langages : il n'a ni les encodages ni les pages de Parquet.
* **Un cinquième de ClickBench**, et six de ses 43 requêtes : ces temps ne se comparent pas à ceux qu'il publie.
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

Construire une implémentation, puis vérifier ses dix résultats sur le petit jeu de données, à un fil et à quatre :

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
| `olap/queries/`, `olap/expected/` | les dix requêtes en SQL ; leurs résultats de référence, aux deux échelles |
| `olap/tools/` | données (`make_data.py`, `msc.py`), moteurs de référence (`engines.py`), validation (`check.py`), campagne (`campaign.py`), analyse (`analyze.py`), taille du code (`count.py`) |
| `results/olap_c/` | la campagne publiée : mesures brutes, étalonnage, empreintes des binaires, rapport, analyse |
| `results/olap_a/`, `results/olap_b/` | mesures des étapes A (référence C et moteurs) et B (première vague) |
| [`docs/V7.md`](docs/V7.md) | plan daté, puis procès-verbal de chaque étape |
| [`docs/HISTORY.md`](docs/HISTORY.md) | les étapes v1 à v6.1 et leur archive |
| `env/`, `tools/` | installation des chaînes et des données (`env/install.sh`), versions relevées (`env/toolchains.txt`), garde-fou (`tools/check.sh`) |
