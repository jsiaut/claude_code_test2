# Campagne witness7 : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide. Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la correction gagne.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,09 | 0,97 | 1,02 | 1,02 | 1,01 | 1,00 | 1,06 | 0,99 | 1,01 | 1,00 | 0,87 | 1,00 | 1,00 | 0,98 à 1,01 |
| C, copie 2 | C | 1,03 | 0,97 | 1,05 | 0,99 | 0,99 | 1,03 | 1,01 | 1,01 | 1,00 | 1,01 | 0,89 | 1,03 | 1,00 | 0,99 à 1,04 |
| Go | Go du 6 décembre | 0,92 | 1,04 | 0,97 | 0,96 | 0,98 | 0,99 | 1,00 | 0,99 | 1,04 | 1,02 | 1,00 | 1,03 | 0,99 | 0,97 à 1,00 |
| OxCaml | OxCaml du 6 décembre | 0,90 | 0,88 | 1,03 | 0,99 | 1,02 | 1,02 | 0,97 | 0,99 | 0,98 | 1,01 | 0,98 | 1,04 | 0,98 | 0,97 à 1,01 |

## Témoins : niveau spécialisé, 4 fils

Même lecture, pour les témoins construits aux deux niveaux.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Go, spécialisé | Go du 6 décembre, spécialisé | 0,99 | 0,95 | 0,96 | 1,02 | 0,99 | 0,97 | 1,00 | 1,03 | 0,95 | 1,00 | 0,93 | 1,04 | 0,99 | 0,96 à 0,98 |

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Go, portable | C, portable | 1,80 | 1,13 | 1,22 | 1,14 | 1,00 | 1,21 | 1,28 | 1,06 | 1,28 | 1,25 | 1,16 | 7,91 | 1,42 | 1,40 à 1,42 |
| OxCaml, portable | C, portable | 2,10 | 1,73 | 1,50 | 1,48 | 1,28 | 1,29 | 1,52 | 1,32 | 1,45 | 1,41 | 1,51 | 11,05 | 1,77 | 1,74 à 1,79 |
| Go, spécialisé | C, spécialisé | 1,81 | 1,22 | 1,20 | 1,28 | 1,17 | 1,18 | 1,33 | 1,22 | 1,61 | 1,45 | 1,11 | 1,39 | 1,32 | 1,30 à 1,33 |
| OxCaml, spécialisé | C, spécialisé | 2,08 | 1,62 | 1,39 | 1,59 | 1,35 | 1,29 | 1,64 | 1,32 | 1,70 | 1,45 | 1,40 | 1,80 | 1,54 | 1,51 à 1,59 |
| Go du 6 décembre | C, portable | 1,96 | 1,09 | 1,35 | 1,20 | 1,02 | 1,24 | 1,19 | 1,03 | 1,16 | 1,24 | 1,13 | 7,90 | 1,42 | 1,40 à 1,46 |
| OxCaml du 6 décembre | C, portable | 2,45 | 1,96 | 1,45 | 1,44 | 1,27 | 1,25 | 1,54 | 1,33 | 1,54 | 1,41 | 1,58 | 9,94 | 1,80 | 1,78 à 1,80 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| C | 79,3 | 27,3 | 286 | 338 | 341 | 58,8 | 67,5 | 246 | 107 | 453 | 7,6 | 147 |
| C, copie 1 | 77,2 | 26,6 | 293 | 345 | 344 | 59,8 | 67,3 | 244 | 109 | 454 | 7,1 | 139 |
| C, copie 2 | 77,5 | 26,8 | 296 | 347 | 346 | 62,5 | 68,5 | 259 | 106 | 457 | 7,5 | 145 |
| Go du 6 décembre | 142 | 29,9 | 361 | 407 | 352 | 69,9 | 82,7 | 255 | 130 | 546 | 8,6 | 1 214 |
| Go | 139 | 30,6 | 328 | 394 | 341 | 71,4 | 82,6 | 261 | 136 | 566 | 8,9 | 1 235 |
| Go du 6 décembre, spécialisé | 89,7 | 15,2 | 315 | 373 | 346 | 74,2 | 80,5 | 253 | 85,4 | 549 | 8,8 | 158 |
| Go, spécialisé | 98,3 | 14,2 | 295 | 373 | 345 | 66,5 | 75,5 | 267 | 81,1 | 553 | 8,8 | 164 |
| OxCaml du 6 décembre | 185 | 54,8 | 401 | 501 | 423 | 73,3 | 102 | 326 | 160 | 631 | 12,9 | 1 453 |
| OxCaml | 165 | 48,1 | 430 | 499 | 437 | 76,3 | 101 | 327 | 155 | 627 | 11,2 | 1 516 |

## Mesure

396 processus retenus sur 132 cellules, 3 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 10,3 %, maximum 33,4 %. Machine(s) : 56 (6/207/2, démarrage a40e35f0).
