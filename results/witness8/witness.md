# Campagne witness8 : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide. Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la correction gagne.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 0,95 | 0,93 | 1,02 | 1,02 | 1,05 | 0,94 | 0,98 | 1,04 | 1,03 | 0,94 | 0,94 | 1,08 | 0,99 | 0,94 à 1,05 |
| C, copie 2 | C | 0,97 | 1,04 | 1,00 | 1,01 | 1,00 | 0,97 | 0,95 | 1,09 | 1,08 | 1,03 | 0,97 | 1,05 | 1,01 | 0,97 à 1,04 |
| Go | Go du 6 décembre | 0,87 | 1,00 | 1,00 | 0,97 | 1,00 | 0,98 | 0,95 | 1,04 | 1,04 | 1,11 | 1,04 | 1,00 | 1,00 | 0,96 à 1,04 |
| OxCaml | OxCaml d'avant le profil | 0,93 | 0,93 | 1,00 | 1,00 | 0,94 | 0,98 | 0,96 | 0,96 | 0,96 | 1,02 | 1,04 | 1,09 | 0,98 | 0,92 à 1,00 |

## Témoins : niveau spécialisé, 4 fils

Même lecture, pour les témoins construits aux deux niveaux.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Go, spécialisé | Go du 6 décembre, spécialisé | 1,04 | 0,94 | 1,02 | 0,83 | 0,97 | 0,97 | 0,92 | 0,93 | 1,01 | 0,94 | 1,03 | 1,07 | 0,97 | 0,94 à 1,01 |
| OxCaml, spécialisé | OxCaml d'avant le profil, spécialisé | 0,95 | 0,93 | 0,92 | 1,07 | 0,93 | 0,99 | 1,04 | 0,93 | 1,04 | 0,99 | 0,97 | 1,07 | 0,99 | 0,96 à 1,02 |

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Go, portable | C, portable | 1,45 | 1,26 | 1,19 | 1,23 | 1,13 | 1,14 | 1,08 | 1,05 | 0,99 | 1,28 | 1,24 | 8,17 | 1,39 | 1,34 à 1,44 |
| OxCaml, portable | C, portable | 1,61 | 1,73 | 1,33 | 1,53 | 1,24 | 1,17 | 1,49 | 1,36 | 1,25 | 1,51 | 1,55 | 10,36 | 1,68 | 1,61 à 1,74 |
| Go, spécialisé | C, spécialisé | 1,89 | 1,39 | 1,25 | 1,23 | 1,12 | 1,30 | 1,29 | 1,17 | 1,45 | 1,38 | 1,24 | 1,32 | 1,32 | 1,28 à 1,41 |
| OxCaml, spécialisé | C, spécialisé | 1,85 | 1,70 | 1,32 | 1,47 | 1,20 | 1,32 | 1,44 | 1,25 | 1,66 | 1,37 | 1,44 | 1,74 | 1,47 | 1,42 à 1,49 |
| Go du 6 décembre | C, portable | 1,66 | 1,26 | 1,18 | 1,23 | 1,13 | 1,17 | 1,15 | 1,00 | 0,96 | 1,13 | 1,21 | 8,18 | 1,38 | 1,37 à 1,45 |
| OxCaml d'avant le profil | C, portable | 1,83 | 1,84 | 1,34 | 1,54 | 1,40 | 1,27 | 1,56 | 1,37 | 1,34 | 1,50 | 1,60 | 9,08 | 1,74 | 1,68 à 1,77 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| C | 73,7 | 27,5 | 312 | 350 | 294 | 63,0 | 71,6 | 251 | 190 | 575 | 7,5 | 147 |
| C, copie 1 | 74,4 | 26,6 | 307 | 346 | 303 | 62,4 | 68,5 | 265 | 192 | 503 | 7,0 | 144 |
| C, copie 2 | 76,4 | 26,7 | 306 | 340 | 304 | 64,9 | 65,6 | 266 | 194 | 520 | 7,2 | 142 |
| Go du 6 décembre | 131 | 34,7 | 371 | 431 | 337 | 73,8 | 82,6 | 251 | 182 | 620 | 9,0 | 1 204 |
| Go | 113 | 36,9 | 383 | 446 | 341 | 74,5 | 79,0 | 265 | 190 | 657 | 9,2 | 1 184 |
| Go du 6 décembre, spécialisé | 91,8 | 17,9 | 345 | 434 | 320 | 72,4 | 80,9 | 258 | 64,1 | 689 | 9,0 | 170 |
| Go, spécialisé | 95,2 | 18,0 | 355 | 360 | 315 | 72,8 | 77,3 | 263 | 60,4 | 643 | 9,1 | 170 |
| OxCaml d'avant le profil | 139 | 47,4 | 426 | 525 | 404 | 85,1 | 111 | 350 | 245 | 788 | 11,9 | 1 314 |
| OxCaml | 126 | 44,7 | 421 | 528 | 368 | 74,2 | 106 | 345 | 236 | 796 | 11,7 | 1 519 |
| OxCaml d'avant le profil, spécialisé | 96,4 | 22,3 | 374 | 405 | 369 | 72,1 | 82,1 | 306 | 70,0 | 626 | 11,4 | 209 |
| OxCaml, spécialisé | 91,8 | 20,9 | 356 | 430 | 328 | 72,1 | 84,6 | 289 | 71,2 | 569 | 10,9 | 223 |

## Mesure

720 processus retenus sur 144 cellules, 5 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 16,0 %, maximum 56,1 %. Machine(s) : 57 (6/207/2, démarrage 9951a7a5).
