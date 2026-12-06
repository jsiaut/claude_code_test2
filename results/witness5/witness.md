# Campagne witness5 : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide. Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la correction gagne.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 0,99 | 1,02 | 1,01 | 0,97 | 1,07 | 0,95 | 0,95 | 1,05 | 1,03 | 0,96 | 1,01 | 1,08 | 1,01 | 0,98 à 1,03 |
| C, copie 2 | C | 1,02 | 1,04 | 0,99 | 0,96 | 0,99 | 0,95 | 0,95 | 1,01 | 1,02 | 1,03 | 1,17 | 1,01 | 1,01 | 0,99 à 1,05 |
| Pascal | Pascal du 5 décembre | 0,73 | 0,59 | 0,90 | 0,94 | 0,99 | 1,04 | 0,86 | 0,91 | 1,01 | 0,94 | 0,96 | 0,74 | 0,87 | 0,86 à 0,90 |
| Pascal par LLVM 18 | Pascal | 1,19 | 1,26 | 1,02 | 1,02 | 1,04 | 0,97 | 0,99 | 1,14 | 0,98 | 1,05 | 0,97 | 0,89 | 1,04 | 1,03 à 1,05 |
| Java par OpenJDK 25 | Java | 0,79 | 0,89 | 1,04 | 1,01 | 0,88 | 0,97 | 1,12 | 1,01 | 1,00 | 1,05 | 1,03 | 1,05 | 0,98 | 0,94 à 1,00 |
| Java par GraalVM | Java | 0,72 | 0,75 | 0,94 | 0,90 | 0,76 | 0,87 | 0,95 | 0,89 | 0,99 | 1,04 | 3,27 | 1,31 | 1,01 | 0,98 à 1,03 |

## Témoins : niveau spécialisé, 4 fils

Même lecture, pour les témoins construits aux deux niveaux.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Java par OpenJDK 25, spécialisé | Java, spécialisé | 0,86 | 1,11 | 1,06 | 0,98 | 0,89 | 0,97 | 1,06 | 0,99 | 0,99 | 1,03 | 1,19 | 0,98 | 1,01 | 0,99 à 1,00 |
| Java par GraalVM, spécialisé | Java, spécialisé | 33,78 | 31,85 | 1,00 | 0,86 | 0,76 | 0,94 | 0,92 | 0,96 | 1,02 | 1,00 | 5,24 | 0,96 | 1,95 | 1,74 à 1,96 |

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Java, portable | C, portable | 2,71 | 1,75 | 1,35 | 1,35 | 1,27 | 1,25 | 1,28 | 1,22 | 0,87 | 1,21 | 1,70 | 7,55 | 1,60 | 1,54 à 1,62 |
| Pascal, portable | C, portable | 0,98 | 0,94 | 1,01 | 1,04 | 0,89 | 0,97 | 0,94 | 0,88 | 1,05 | 1,01 | 1,06 | 1,14 | 0,99 | 0,98 à 1,04 |
| Java, spécialisé | C, spécialisé | 2,44 | 1,49 | 1,28 | 1,68 | 1,19 | 1,59 | 1,53 | 1,30 | 1,18 | 1,49 | 1,44 | 1,47 | 1,48 | 1,47 à 1,51 |
| Pascal du 5 décembre | C, portable | 1,34 | 1,59 | 1,13 | 1,11 | 0,91 | 0,95 | 1,12 | 1,02 | 1,03 | 1,08 | 1,08 | 1,55 | 1,14 | 1,14 à 1,15 |
| Pascal par LLVM 18 | C, portable | 1,16 | 1,21 | 1,02 | 1,07 | 0,89 | 0,96 | 0,96 | 1,01 | 1,02 | 1,07 | 1,03 | 1,18 | 1,04 | 1,03 à 1,07 |
| Java par OpenJDK 25 | C, portable | 1,98 | 1,56 | 1,32 | 1,37 | 1,12 | 1,22 | 1,32 | 1,20 | 0,88 | 1,23 | 1,65 | 7,99 | 1,54 | 1,52 à 1,55 |
| Java par GraalVM | C, portable | 1,99 | 1,30 | 1,28 | 1,22 | 0,97 | 1,09 | 1,22 | 1,03 | 0,85 | 1,26 | 4,63 | 9,63 | 1,59 | 1,58 à 1,62 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| C | 83,2 | 24,9 | 305 | 359 | 318 | 65,7 | 80,4 | 265 | 189 | 512 | 7,8 | 155 |
| C, copie 1 | 77,5 | 26,1 | 323 | 356 | 341 | 65,0 | 73,6 | 280 | 197 | 515 | 7,6 | 161 |
| C, copie 2 | 84,8 | 26,3 | 302 | 370 | 315 | 62,3 | 76,2 | 276 | 193 | 530 | 8,5 | 151 |
| Pascal du 5 décembre | 110 | 39,8 | 342 | 400 | 279 | 62,3 | 90,0 | 275 | 195 | 561 | 8,6 | 263 |
| Pascal | 84,0 | 24,4 | 307 | 386 | 284 | 63,9 | 78,4 | 238 | 198 | 566 | 8,4 | 194 |
| Pascal par LLVM 18 | 96,3 | 30,1 | 312 | 416 | 283 | 61,9 | 77,5 | 266 | 197 | 554 | 8,2 | 177 |
| Java | 225 | 43,6 | 400 | 484 | 389 | 82,5 | 96,1 | 319 | 169 | 608 | 12,9 | 1 125 |
| Java par OpenJDK 25 | 171 | 38,8 | 416 | 488 | 363 | 80,0 | 106 | 318 | 166 | 634 | 12,1 | 1 233 |
| Java par GraalVM | 154 | 32,6 | 372 | 436 | 295 | 70,9 | 96,7 | 282 | 168 | 634 | 36,4 | 1 593 |
| Java, spécialisé | 123 | 18,6 | 342 | 514 | 419 | 85,8 | 92,1 | 295 | 53,6 | 627 | 11,5 | 206 |
| Java par OpenJDK 25, spécialisé | 105 | 21,3 | 370 | 505 | 354 | 90,8 | 97,9 | 292 | 52,1 | 684 | 14,3 | 174 |
| Java par GraalVM, spécialisé | 3 992 | 592 | 334 | 444 | 321 | 80,4 | 89,9 | 273 | 54,6 | 657 | 55,4 | 193 |

## Échauffement des implémentations compilées à la volée

Par implémentation et par niveau, sur ses requêtes : exécutions d'échauffement et temps qu'elles ont pris à l'étalonnage ; répétitions mesurées ; dérive pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes) : sa valeur la plus éloignée de 1, et la requête.

| Implémentation | Échauffements, du moins au plus | Leur durée, s, du moins au plus | Répétitions, du moins au plus | Dérive la plus forte |
|---|---|---|---|---|
| Java, portable | 3 à 13 | 1,02 à 4,12 | 5 à 158 | C16 : 1,29 |
| Java, spécialisé | 3 à 6 | 1,02 à 3,32 | 5 à 204 | VK : 1,33 |
| Java par OpenJDK 25, portable | 3 à 23 | 1,01 à 3,67 | 5 à 163 | T1 : 1,19 |
| Java par OpenJDK 25, spécialisé | 3 à 7 | 1,02 à 3,31 | 5 à 141 | C36 : 1,30 |
| Java par GraalVM, portable | 3 à 15 | 1,01 à 5,49 | 5 à 77 | C12 : 1,37 |
| Java par GraalVM, spécialisé | 3 à 3 | 1,24 à 11,11 | 5 à 57 | C36 : 3,67 |

## Mesure

468 processus retenus sur 156 cellules, 3 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 12,0 %, maximum 99,7 %. Machine(s) : 54 (6/207/2, démarrage f053ab7b).
