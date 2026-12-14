# Campagne witness9 : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide. Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la correction gagne.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,03 | 0,96 | 1,02 | 1,00 | 1,00 | 0,99 | 0,99 | 1,00 | 1,06 | 1,01 | 0,94 | 0,98 | 1,00 | 0,97 à 1,03 |
| C, copie 2 | C | 1,01 | 0,98 | 0,97 | 1,02 | 0,99 | 0,97 | 1,00 | 1,07 | 1,02 | 1,00 | 0,97 | 0,99 | 1,00 | 1,00 à 1,02 |
| Go | Go du 7 décembre | 0,94 | 0,95 | 0,96 | 1,01 | 1,03 | 1,01 | 1,04 | 1,03 | 1,02 | 1,00 | 1,00 | 0,79 | 0,98 | 0,98 à 1,02 |
| Java | Java du 7 décembre | 1,00 | 1,03 | 1,00 | 0,98 | 0,99 | 1,02 | 1,03 | 1,07 | 0,97 | 1,01 | 0,97 | 0,73 | 0,98 | 0,97 à 1,02 |
| OxCaml | OxCaml du 7 décembre | 0,98 | 0,96 | 0,91 | 1,01 | 1,00 | 1,07 | 1,00 | 1,00 | 0,98 | 1,01 | 1,05 | 0,87 | 0,99 | 0,97 à 1,00 |

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Go, portable | C, portable | 1,45 | 1,24 | 1,15 | 1,13 | 1,09 | 1,17 | 1,17 | 1,05 | 0,87 | 1,25 | 1,29 | 6,28 | 1,34 | 1,31 à 1,41 |
| Java, portable | C, portable | 1,58 | 1,09 | 1,20 | 1,29 | 1,20 | 1,25 | 1,29 | 1,16 | 0,74 | 1,29 | 1,53 | 5,94 | 1,39 | 1,36 à 1,45 |
| OxCaml, portable | C, portable | 1,73 | 1,46 | 1,30 | 1,46 | 1,16 | 1,27 | 1,48 | 1,31 | 1,28 | 1,43 | 1,50 | 7,98 | 1,61 | 1,60 à 1,64 |
| Go, spécialisé | C, spécialisé | 1,76 | 1,33 | 1,26 | 1,34 | 1,16 | 1,33 | 1,40 | 1,17 | 1,26 | 1,32 | 1,19 | 1,29 | 1,31 | 1,30 à 1,34 |
| Java, spécialisé | C, spécialisé | 2,09 | 1,21 | 1,30 | 1,56 | 1,33 | 1,70 | 1,47 | 1,35 | 1,20 | 1,38 | 1,45 | 1,26 | 1,42 | 1,41 à 1,47 |
| OxCaml, spécialisé | C, spécialisé | 1,86 | 1,40 | 1,36 | 1,49 | 1,18 | 1,26 | 1,43 | 1,23 | 1,42 | 1,40 | 1,34 | 1,62 | 1,41 | 1,38 à 1,43 |
| Go du 7 décembre | C, portable | 1,55 | 1,25 | 1,15 | 1,19 | 1,08 | 1,15 | 1,10 | 1,02 | 0,84 | 1,19 | 1,20 | 8,00 | 1,35 | 1,33 à 1,38 |
| Java du 7 décembre | C, portable | 1,58 | 1,05 | 1,17 | 1,24 | 1,17 | 1,22 | 1,24 | 1,13 | 0,77 | 1,21 | 1,54 | 7,37 | 1,39 | 1,38 à 1,45 |
| OxCaml du 7 décembre | C, portable | 1,72 | 1,40 | 1,41 | 1,46 | 1,15 | 1,20 | 1,47 | 1,38 | 1,24 | 1,42 | 1,45 | 9,30 | 1,62 | 1,60 à 1,65 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| C | 60,0 | 23,6 | 256 | 306 | 257 | 56,5 | 62,9 | 221 | 191 | 450 | 6,5 | 122 |
| C, copie 1 | 63,0 | 23,0 | 261 | 299 | 262 | 55,9 | 63,7 | 229 | 198 | 423 | 6,1 | 120 |
| C, copie 2 | 60,9 | 23,3 | 252 | 299 | 262 | 54,3 | 65,6 | 238 | 204 | 420 | 6,3 | 120 |
| Go du 7 décembre | 93,8 | 29,5 | 309 | 335 | 280 | 68,5 | 73,5 | 233 | 160 | 512 | 7,4 | 972 |
| Go | 87,8 | 30,1 | 313 | 343 | 287 | 66,2 | 77,2 | 238 | 166 | 512 | 8,0 | 753 |
| OxCaml du 7 décembre | 103 | 33,8 | 366 | 434 | 301 | 67,9 | 93,5 | 292 | 238 | 602 | 9,3 | 1 111 |
| OxCaml | 103 | 34,5 | 348 | 416 | 300 | 71,9 | 95,2 | 296 | 244 | 647 | 9,8 | 969 |
| Java du 7 décembre | 94,9 | 25,1 | 310 | 371 | 313 | 69,7 | 81,4 | 249 | 150 | 549 | 9,7 | 902 |
| Java | 95,0 | 26,4 | 307 | 391 | 309 | 70,4 | 82,7 | 267 | 150 | 575 | 9,4 | 722 |

## Échauffement des implémentations compilées à la volée

Par implémentation et par niveau, sur ses requêtes : exécutions d'échauffement et temps qu'elles ont pris à l'étalonnage ; répétitions mesurées ; dérive pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes) : sa valeur la plus éloignée de 1, et la requête.

| Implémentation | Échauffements, du moins au plus | Leur durée, s, du moins au plus | Répétitions, du moins au plus | Dérive la plus forte |
|---|---|---|---|---|
| Java, portable | 3 à 42 | 1,01 à 2,57 | 5 à 270 | TS : 0,94 |
| Java, spécialisé | 3 à 18 | 1,01 à 2,27 | 5 à 228 | C20 : 1,05 |
| Java du 7 décembre, portable | 3 à 40 | 1,00 à 2,81 | 5 à 310 | T9 : 1,10 |

## Mesure

780 processus retenus sur 156 cellules, 5 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 13,7 %, maximum 69,4 %. Machine(s) : 58 (6/173/1, démarrage 430b5459).
