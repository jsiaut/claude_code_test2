# Campagne witness : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide.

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

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C#, portable | C, portable | 1,93 | 1,47 | 1,24 | 1,27 | 1,04 | 1,24 | 1,21 | 1,14 | 1,13 | 1,05 | 1,18 | 9,14 | 1,47 | 1,46 à 1,51 |
| Go, portable | C, portable | 2,13 | 1,24 | 1,14 | 1,30 | 1,14 | 1,51 | 1,29 | 1,11 | 1,29 | 1,33 | 1,29 | 8,67 | 1,54 | 1,49 à 1,55 |
| Haskell, portable | C, portable | 1,72 | 1,07 | 1,10 | 1,15 | 0,92 | 1,20 | 1,41 | 1,23 | 1,01 | 1,09 | 1,29 | 3,92 | 1,31 | 1,27 à 1,34 |
| Java, portable | C, portable | 2,46 | 1,78 | 1,25 | 1,37 | 1,15 | 1,29 | 1,44 | 1,06 | 1,14 | 1,20 | 1,53 | 7,61 | 1,59 | 1,56 à 1,59 |
| Julia, portable | C, portable | 1,28 | 1,08 | 1,12 | 0,97 | 1,00 | 1,06 | 1,11 | 1,01 | 1,12 | 0,95 | 1,41 | 1,26 | 1,11 | 1,08 à 1,13 |
| Zig, portable | C, portable | 1,29 | 1,07 | 1,02 | 1,02 | 1,05 | 1,03 | 1,14 | 0,97 | 1,07 | 1,11 | 1,23 | 1,27 | 1,10 | 1,08 à 1,12 |
| C#, spécialisé | C, spécialisé | 1,77 | 1,32 | 1,19 | 1,15 | 1,05 | 1,10 | 1,08 | 1,08 | 1,21 | 1,05 | 1,19 | 1,31 | 1,19 | 1,17 à 1,22 |
| Go, spécialisé | C, spécialisé | 2,05 | 1,31 | 1,30 | 1,48 | 1,22 | 1,55 | 1,26 | 1,35 | 1,67 | 1,53 | 1,36 | 1,31 | 1,43 | 1,42 à 1,45 |
| Haskell, spécialisé | C, spécialisé | 2,61 | 2,58 | 1,24 | 1,30 | 1,04 | 1,35 | 1,48 | 1,37 | 1,87 | 1,32 | 1,19 | 1,10 | 1,47 | 1,45 à 1,48 |
| Java, spécialisé | C, spécialisé | 2,19 | 1,47 | 1,39 | 1,38 | 1,30 | 1,46 | 1,39 | 1,45 | 1,16 | 1,32 | 1,49 | 1,31 | 1,43 | 1,40 à 1,49 |
| Julia, spécialisé | C, spécialisé | 1,04 | 0,94 | 1,07 | 1,09 | 1,00 | 0,95 | 0,99 | 1,06 | 1,01 | 1,02 | 1,38 | 1,17 | 1,05 | 1,05 à 1,07 |
| Zig, spécialisé | C, spécialisé | 1,00 | 0,96 | 1,00 | 1,01 | 1,00 | 1,02 | 1,06 | 1,02 | 0,90 | 1,07 | 1,18 | 1,10 | 1,02 | 1,00 à 1,03 |
| Zig 0.17.0, stable | C, portable | 1,37 | 1,01 | 1,01 | 1,06 | 1,02 | 1,13 | 1,14 | 0,98 | 1,11 | 1,04 | 1,27 | 3,02 | 1,19 | 1,18 à 1,20 |
| Go sans vérifications de bornes | C, portable | 1,91 | 1,09 | 1,19 | 1,29 | 1,12 | 1,56 | 1,30 | 1,13 | 1,19 | 1,22 | 1,32 | 8,88 | 1,51 | 1,50 à 1,53 |
| Go avec profil | C, portable | 1,89 | 1,12 | 1,09 | 1,17 | 1,07 | 1,32 | 1,24 | 1,01 | 1,17 | 1,21 | 1,25 | 8,53 | 1,43 | 1,40 à 1,46 |
| Haskell, jeux d'instructions donnés à llc seul | C, portable | 1,98 | 0,96 | 1,10 | 1,28 | 0,92 | 1,21 | 1,40 | 1,20 | 1,06 | 1,22 | 1,38 | 3,85 | 1,34 | 1,31 à 1,37 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| C | 81,1 | 27,2 | 295 | 395 | 377 | 66,1 | 69,9 | 264 | 108 | 500 | 7,5 | 152 |
| C, copie 1 | 87,1 | 27,0 | 304 | 399 | 381 | 63,4 | 75,2 | 257 | 113 | 474 | 7,3 | 148 |
| C, copie 2 | 90,2 | 27,1 | 280 | 387 | 378 | 63,5 | 72,6 | 282 | 111 | 479 | 7,6 | 151 |
| C sans vectoriseur | 140 | 28,7 | 324 | 395 | 388 | 64,8 | 73,5 | 259 | 113 | 507 | 7,4 | 900 |
| C par gcc 16 | 102 | 34,5 | 313 | 398 | 380 | 68,4 | 76,3 | 259 | 101 | 458 | 7,6 | 254 |
| Zig | 105 | 30,0 | 303 | 404 | 386 | 66,5 | 81,3 | 248 | 116 | 558 | 8,9 | 190 |
| Zig 0.17.0, stable | 111 | 28,1 | 308 | 419 | 380 | 71,0 | 81,2 | 251 | 119 | 519 | 9,3 | 458 |
| Go | 173 | 34,0 | 335 | 507 | 429 | 98,0 | 89,8 | 283 | 139 | 668 | 9,8 | 1 285 |
| Go sans vérifications de bornes | 153 | 32,0 | 356 | 510 | 412 | 103 | 90,4 | 287 | 128 | 620 | 9,5 | 1 263 |
| Go avec profil | 152 | 30,4 | 328 | 441 | 410 | 81,8 | 87,6 | 267 | 131 | 631 | 9,3 | 1 294 |
| Haskell | 140 | 30,1 | 323 | 455 | 346 | 74,0 | 97,8 | 313 | 112 | 567 | 9,2 | 563 |
| Haskell, jeux d'instructions donnés à llc seul | 162 | 27,2 | 336 | 479 | 351 | 77,6 | 97,6 | 305 | 117 | 616 | 9,9 | 567 |

## Échauffement des implémentations compilées à la volée

Par implémentation et par niveau, sur ses requêtes : exécutions d'échauffement et temps qu'elles ont pris à l'étalonnage ; répétitions mesurées ; dérive pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes) : sa valeur la plus éloignée de 1, et la requête.

| Implémentation | Échauffements, du moins au plus | Leur durée, s, du moins au plus | Répétitions, du moins au plus | Dérive la plus forte |
|---|---|---|---|---|
| Java, portable | 3 à 15 | 1,00 à 3,92 | 5 à 255 | C36 : 1,16 |
| Java, spécialisé | 3 à 16 | 1,01 à 3,06 | 5 à 176 | C36 : 1,33 |
| C#, portable | 3 à 79 | 1,00 à 4,60 | 5 à 335 | C4 : 0,90 |
| C#, spécialisé | 3 à 91 | 1,00 à 1,82 | 6 à 329 | C33 : 1,12 |
| Julia, portable | 3 à 7 | 1,05 à 4,58 | 6 à 232 | C16 : 1,13 |
| Julia, spécialisé | 3 à 8 | 1,02 à 3,38 | 7 à 308 | T9 : 1,11 |

## Mesure

792 processus retenus sur 264 cellules, 3 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 9,6 %, maximum 33,9 %. Machine(s) : 50 (6/207/2, démarrage 06731e0b).
