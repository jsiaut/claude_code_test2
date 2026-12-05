# Campagne witness2 : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide. Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la correction gagne.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,01 | 1,03 | 1,05 | 0,99 | 1,02 | 1,01 | 0,98 | 0,99 | 1,07 | 1,00 | 1,06 | 1,01 | 1,02 | 1,01 à 1,02 |
| C, copie 2 | C | 0,99 | 1,04 | 1,02 | 0,99 | 1,00 | 1,01 | 0,99 | 1,01 | 1,01 | 0,99 | 1,01 | 1,00 | 1,00 | 1,00 à 1,01 |
| Go sans vérifications de bornes | Go | 0,99 | 0,95 | 1,00 | 1,00 | 0,99 | 0,99 | 0,97 | 1,01 | 1,09 | 0,97 | 1,01 | 0,99 | 1,00 | 0,98 à 1,00 |
| Go avec profil | Go | 1,00 | 1,05 | 1,02 | 1,04 | 1,03 | 0,97 | 0,99 | 1,03 | 1,05 | 0,99 | 1,00 | 0,95 | 1,01 | 1,00 à 1,02 |
| Go | Go d'avant | 1,00 | 1,03 | 0,98 | 0,83 | 0,93 | 0,78 | 0,92 | 0,87 | 0,98 | 0,92 | 0,98 | 0,99 | 0,93 | 0,92 à 0,94 |
| Haskell | Haskell d'avant | 0,87 | 0,98 | 1,03 | 1,01 | 0,98 | 1,04 | 0,99 | 1,00 | 1,00 | 1,04 | 1,01 | 1,03 | 1,00 | 0,99 à 1,01 |
| OxCaml avec son vectoriseur | OxCaml | 0,98 | 0,99 | 1,01 | 1,01 | 1,00 | 1,01 | 1,02 | 0,99 | 1,03 | 0,98 | 1,01 | 0,98 | 1,00 | 0,99 à 1,01 |

## Témoins : niveau spécialisé, 4 fils

Même lecture, pour les témoins construits aux deux niveaux.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Go, spécialisé | Go d'avant, spécialisé | 1,00 | 1,02 | 1,00 | 0,82 | 0,94 | 0,78 | 0,86 | 0,91 | 0,97 | 0,92 | 0,94 | 1,03 | 0,93 | 0,92 à 0,94 |
| Haskell, spécialisé | Haskell d'avant, spécialisé | 0,88 | 0,96 | 1,03 | 1,05 | 1,00 | 1,03 | 1,04 | 1,03 | 1,02 | 0,99 | 1,00 | 0,97 | 1,00 | 0,99 à 1,00 |

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Go, portable | C, portable | 1,78 | 1,34 | 1,21 | 1,12 | 1,07 | 1,16 | 1,18 | 0,95 | 0,85 | 1,21 | 1,24 | 8,08 | 1,38 | 1,38 à 1,39 |
| Haskell, portable | C, portable | 1,54 | 1,00 | 1,13 | 1,14 | 0,95 | 1,16 | 1,40 | 1,21 | 0,81 | 1,27 | 1,32 | 3,96 | 1,28 | 1,28 à 1,30 |
| OxCaml, portable | C, portable | 2,22 | 1,92 | 1,42 | 1,45 | 1,30 | 1,23 | 1,51 | 1,30 | 1,15 | 1,50 | 1,67 | 9,55 | 1,74 | 1,72 à 1,74 |
| Go, spécialisé | C, spécialisé | 1,79 | 1,25 | 1,23 | 1,30 | 1,15 | 1,28 | 1,31 | 1,20 | 1,21 | 1,34 | 1,20 | 1,30 | 1,29 | 1,28 à 1,30 |
| Haskell, spécialisé | C, spécialisé | 2,26 | 1,80 | 1,21 | 1,45 | 1,02 | 1,34 | 1,67 | 1,47 | 2,06 | 1,24 | 1,25 | 1,07 | 1,44 | 1,44 à 1,45 |
| OxCaml, spécialisé | C, spécialisé | 1,96 | 1,47 | 1,31 | 1,49 | 1,33 | 1,24 | 1,46 | 1,25 | 1,34 | 1,31 | 1,43 | 1,60 | 1,42 | 1,42 à 1,43 |
| Go sans vérifications de bornes | C, portable | 1,74 | 1,27 | 1,21 | 1,12 | 1,07 | 1,16 | 1,13 | 0,99 | 0,92 | 1,18 | 1,27 | 8,03 | 1,38 | 1,36 à 1,38 |
| Go avec profil | C, portable | 1,76 | 1,42 | 1,24 | 1,16 | 1,10 | 1,14 | 1,17 | 1,00 | 0,95 | 1,20 | 1,24 | 7,80 | 1,40 | 1,39 à 1,40 |
| Go d'avant | C, portable | 1,78 | 1,30 | 1,26 | 1,40 | 1,16 | 1,51 | 1,27 | 1,10 | 0,86 | 1,32 | 1,31 | 8,14 | 1,49 | 1,47 à 1,50 |
| Haskell d'avant | C, portable | 1,81 | 1,05 | 1,11 | 1,15 | 0,96 | 1,12 | 1,40 | 1,22 | 0,78 | 1,22 | 1,32 | 3,79 | 1,29 | 1,28 à 1,30 |
| OxCaml avec son vectoriseur | C, portable | 2,18 | 1,84 | 1,42 | 1,43 | 1,28 | 1,22 | 1,53 | 1,28 | 1,18 | 1,46 | 1,59 | 9,39 | 1,72 | 1,69 à 1,75 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| C | 58,0 | 22,1 | 241 | 285 | 248 | 52,9 | 60,4 | 215 | 177 | 400 | 6,1 | 114 |
| C, copie 1 | 58,4 | 21,9 | 252 | 283 | 252 | 53,3 | 60,3 | 212 | 190 | 401 | 6,3 | 116 |
| C, copie 2 | 58,2 | 21,9 | 243 | 280 | 248 | 53,0 | 60,1 | 216 | 181 | 395 | 6,2 | 114 |
| Go d'avant | 103 | 28,6 | 293 | 395 | 287 | 79,7 | 76,9 | 237 | 152 | 531 | 7,7 | 929 |
| Go | 103 | 29,3 | 292 | 319 | 266 | 62,2 | 71,1 | 205 | 155 | 484 | 7,4 | 947 |
| Go sans vérifications de bornes | 102 | 26,2 | 290 | 318 | 264 | 61,6 | 69,4 | 213 | 165 | 469 | 7,5 | 924 |
| Go avec profil | 103 | 30,0 | 298 | 331 | 273 | 60,1 | 69,3 | 214 | 163 | 477 | 7,5 | 898 |
| Go d'avant, spécialisé | 74,0 | 14,9 | 266 | 371 | 281 | 74,4 | 74,7 | 236 | 43,7 | 521 | 7,8 | 130 |
| Go, spécialisé | 73,4 | 15,3 | 264 | 303 | 261 | 59,0 | 62,6 | 217 | 44,8 | 488 | 7,4 | 134 |
| Haskell d'avant | 106 | 21,6 | 259 | 328 | 239 | 58,9 | 86,4 | 261 | 144 | 483 | 8,1 | 437 |
| Haskell | 91,6 | 21,5 | 270 | 326 | 236 | 61,3 | 84,5 | 260 | 143 | 505 | 8,2 | 450 |
| Haskell d'avant, spécialisé | 105 | 22,4 | 252 | 324 | 238 | 60,2 | 78,5 | 254 | 74,0 | 446 | 7,7 | 113 |
| Haskell, spécialisé | 92,2 | 21,6 | 256 | 336 | 237 | 61,9 | 80,7 | 268 | 74,7 | 459 | 7,8 | 110 |
| OxCaml | 131 | 39,9 | 331 | 420 | 321 | 64,8 | 91,2 | 280 | 204 | 600 | 10,1 | 1 088 |
| OxCaml avec son vectoriseur | 128 | 39,8 | 341 | 409 | 317 | 64,9 | 92,2 | 275 | 207 | 587 | 10,0 | 1 069 |

## Mesure

612 processus retenus sur 204 cellules, 3 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 4,1 %, maximum 31,7 %. Machine(s) : 51 (6/173/1, démarrage 4d007ed7).
