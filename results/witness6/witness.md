# Campagne witness6 : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide. Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la correction gagne.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,02 | 0,98 | 1,06 | 1,02 | 0,96 | 1,01 | 0,98 | 1,03 | 0,94 | 1,09 | 1,01 | 0,93 | 1,00 | 0,98 à 1,00 |
| C, copie 2 | C | 0,98 | 1,02 | 1,01 | 0,97 | 1,00 | 1,00 | 1,00 | 1,03 | 0,89 | 1,09 | 1,01 | 0,98 | 1,00 | 0,97 à 1,03 |
| Java | Java du 6 décembre | 0,66 | 0,62 | 1,00 | 1,00 | 0,99 | 1,04 | 0,90 | 1,03 | 0,98 | 0,96 | 0,88 | 1,03 | 0,91 | 0,91 à 0,95 |
| C# | C# du 6 décembre | 0,96 | 0,69 | 0,98 | 0,96 | 0,98 | 0,99 | 0,94 | 0,93 | 1,06 | 0,96 | 1,03 | 0,73 | 0,93 | 0,90 à 0,94 |

## Témoins : niveau spécialisé, 4 fils

Même lecture, pour les témoins construits aux deux niveaux.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Java, spécialisé | Java du 6 décembre, spécialisé | 0,82 | 0,92 | 0,99 | 1,02 | 0,99 | 1,10 | 1,05 | 0,92 | 1,00 | 1,04 | 1,03 | 1,11 | 1,00 | 0,97 à 1,03 |
| C#, spécialisé | C# du 6 décembre, spécialisé | 0,95 | 0,86 | 1,05 | 0,92 | 0,98 | 0,96 | 1,02 | 0,96 | 1,01 | 0,91 | 1,03 | 1,03 | 0,97 | 0,94 à 0,98 |

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C#, portable | C, portable | 1,63 | 1,01 | 1,17 | 1,21 | 1,05 | 1,28 | 1,07 | 1,05 | 1,15 | 1,14 | 1,18 | 6,67 | 1,35 | 1,32 à 1,38 |
| Java, portable | C, portable | 1,55 | 1,04 | 1,29 | 1,35 | 1,11 | 1,30 | 1,25 | 1,17 | 1,08 | 1,32 | 1,48 | 7,32 | 1,46 | 1,41 à 1,52 |
| C#, spécialisé | C, spécialisé | 1,51 | 1,19 | 1,17 | 1,27 | 1,02 | 1,10 | 1,15 | 1,02 | 1,06 | 1,01 | 1,13 | 1,19 | 1,14 | 1,15 à 1,15 |
| Java, spécialisé | C, spécialisé | 1,92 | 1,41 | 1,39 | 1,56 | 1,25 | 1,47 | 1,55 | 1,33 | 1,09 | 1,56 | 1,57 | 1,36 | 1,44 | 1,44 à 1,49 |
| Java du 6 décembre | C, portable | 2,33 | 1,81 | 1,31 | 1,27 | 1,12 | 1,25 | 1,42 | 1,12 | 1,07 | 1,30 | 1,66 | 7,30 | 1,59 | 1,55 à 1,61 |
| C# du 6 décembre | C, portable | 1,76 | 1,48 | 1,21 | 1,27 | 1,12 | 1,29 | 1,11 | 1,07 | 1,06 | 1,20 | 1,19 | 8,97 | 1,46 | 1,45 à 1,47 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| C | 102 | 35,3 | 372 | 479 | 452 | 78,4 | 95,5 | 340 | 152 | 598 | 9,3 | 182 |
| C, copie 1 | 111 | 34,7 | 403 | 492 | 451 | 78,3 | 92,1 | 356 | 142 | 653 | 9,7 | 170 |
| C, copie 2 | 99,7 | 38,8 | 375 | 468 | 452 | 78,1 | 96,7 | 363 | 135 | 649 | 9,7 | 178 |
| C# du 6 décembre | 180 | 54,2 | 492 | 613 | 505 | 100 | 107 | 379 | 160 | 715 | 12,2 | 1 629 |
| C# | 171 | 37,4 | 475 | 577 | 496 | 100 | 102 | 353 | 170 | 689 | 10,9 | 1 205 |
| C# du 6 décembre, spécialisé | 114 | 22,8 | 377 | 481 | 478 | 85,1 | 88,4 | 300 | 80,7 | 594 | 11,7 | 174 |
| C#, spécialisé | 109 | 18,8 | 397 | 521 | 450 | 82,8 | 87,0 | 285 | 74,8 | 540 | 11,8 | 179 |
| Java du 6 décembre | 230 | 64,0 | 508 | 614 | 543 | 96,8 | 135 | 375 | 162 | 821 | 16,0 | 1 327 |
| Java | 151 | 38,3 | 477 | 645 | 557 | 101 | 120 | 385 | 163 | 792 | 15,9 | 1 324 |
| Java du 6 décembre, spécialisé | 160 | 25,4 | 458 | 592 | 567 | 94,0 | 111 | 459 | 76,4 | 789 | 16,6 | 193 |
| Java, spécialisé | 139 | 22,3 | 517 | 626 | 562 | 103 | 117 | 392 | 80,4 | 838 | 17,0 | 213 |

## Échauffement des implémentations compilées à la volée

Par implémentation et par niveau, sur ses requêtes : exécutions d'échauffement et temps qu'elles ont pris à l'étalonnage ; répétitions mesurées ; dérive pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes) : sa valeur la plus éloignée de 1, et la requête.

| Implémentation | Échauffements, du moins au plus | Leur durée, s, du moins au plus | Répétitions, du moins au plus | Dérive la plus forte |
|---|---|---|---|---|
| Java, portable | 3 à 31 | 1,01 à 5,07 | 5 à 179 | C12 : 1,08 |
| Java, spécialisé | 3 à 6 | 1,01 à 4,22 | 5 à 169 | VK : 1,38 |
| C#, portable | 3 à 53 | 1,00 à 4,86 | 5 à 227 | C20 : 1,23 |
| C#, spécialisé | 3 à 55 | 1,01 à 2,76 | 5 à 206 | C20 : 1,10 |
| Java du 6 décembre, portable | 3 à 11 | 1,03 à 5,31 | 5 à 72 | C36 : 1,37 |
| Java du 6 décembre, spécialisé | 3 à 8 | 1,01 à 4,11 | 5 à 158 | C16 : 1,28 |
| C# du 6 décembre, portable | 3 à 67 | 1,01 à 6,88 | 5 à 238 | C16 : 0,92 |
| C# du 6 décembre, spécialisé | 3 à 58 | 1,00 à 2,04 | 5 à 229 | C20 : 1,11 |

## Mesure

432 processus retenus sur 144 cellules, 3 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 14,5 %, maximum 39,3 %. Machine(s) : 55 (6/207/2, démarrage 678545de).
