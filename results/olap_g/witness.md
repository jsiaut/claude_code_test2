# Campagne olap_g : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 0,89 | 0,98 | 0,99 | 1,06 | 0,99 | 1,05 | 0,99 | 1,14 | 0,93 | 0,91 | 0,94 | 0,96 | 0,98 | 0,95 à 1,02 |
| C, copie 2 | C | 0,93 | 0,96 | 1,07 | 1,00 | 0,99 | 1,06 | 1,02 | 1,05 | 0,93 | 0,90 | 0,87 | 0,98 | 0,98 | 0,96 à 1,00 |
| C par gcc 16 | C | 0,98 | 1,10 | 1,00 | 1,12 | 1,05 | 1,12 | 1,04 | 1,08 | 0,95 | 0,93 | 0,91 | 1,88 | 1,08 | 1,05 à 1,11 |
| Java par OpenJDK 25 | Java | 1,19 | 1,00 | 1,02 | 1,06 | 0,96 | 0,97 | 1,02 | 0,98 | 0,97 | 1,02 | 1,02 | 0,94 | 1,01 | 0,95 à 1,06 |

## Témoins : niveau spécialisé, 4 fils

Même lecture, pour les témoins construits aux deux niveaux.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Java par OpenJDK 25, spécialisé | Java, spécialisé | 0,68 | 1,01 | 0,88 | 0,96 | 0,87 | 1,03 | 1,01 | 0,99 | 1,04 | 1,05 | 1,03 | 0,97 | 0,95 | 0,93 à 1,01 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après. Débit : millions de lignes par seconde, moyenne géométrique des requêtes, comme la note du classement.

| Implémentation | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Débit |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| C | 72,6 | 23,3 | 277 | 335 | 263 | 58,0 | 68,7 | 229 | 210 | 464 | 8,2 | 125 | 324 |
| C, copie 1 | 64,3 | 23,5 | 274 | 325 | 253 | 56,7 | 66,6 | 278 | 195 | 458 | 7,7 | 118 | 331 |
| C, copie 2 | 71,1 | 23,1 | 270 | 336 | 253 | 57,5 | 69,7 | 240 | 198 | 433 | 7,0 | 125 | 333 |
| C par gcc 16 | 71,3 | 26,3 | 278 | 329 | 274 | 61,8 | 71,3 | 252 | 191 | 474 | 6,9 | 226 | 306 |
| Java | 99,5 | 26,2 | 322 | 458 | 310 | 77,4 | 90,5 | 274 | 148 | 575 | 10,6 | 674 | 240 |
| Java par OpenJDK 25 | 123 | 25,3 | 328 | 423 | 316 | 69,5 | 88,4 | 271 | 153 | 606 | 11,0 | 618 | 239 |
| Java, spécialisé | 127 | 16,1 | 316 | 428 | 324 | 81,8 | 87,7 | 274 | 45,1 | 582 | 10,3 | 137 | 309 |
| Java par OpenJDK 25, spécialisé | 86,6 | 14,8 | 279 | 402 | 275 | 71,6 | 98,0 | 281 | 47,6 | 628 | 11,6 | 129 | 326 |

## Échauffement des implémentations compilées à la volée

Par implémentation et par niveau, sur ses requêtes : exécutions d'échauffement et temps qu'elles ont pris à l'étalonnage ; répétitions mesurées ; dérive pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes) : sa valeur la plus éloignée de 1, et la requête.

| Implémentation | Échauffements, du moins au plus | Leur durée, s, du moins au plus | Répétitions, du moins au plus | Dérive la plus forte |
|---|---|---|---|---|
| Java, portable | 3 à 48 | 1,01 à 2,42 | 5 à 265 | C20 : 0,90 |
| Java, spécialisé | 3 à 41 | 1,00 à 2,61 | 5 à 354 | C16 : 0,94 |
| C#, portable | 3 à 94 | 1,01 à 2,28 | 5 à 355 | T9 : 0,96 |
| C#, spécialisé | 3 à 124 | 1,00 à 1,59 | 7 à 447 | C20 : 1,13 |
| Julia, portable | 3 à 10 | 1,01 à 3,49 | 7 à 367 | C16 : 1,10 |
| Julia, spécialisé | 3 à 10 | 1,00 à 2,46 | 8 à 253 | T6 : 1,12 |
| Java par OpenJDK 25, portable | 3 à 46 | 1,00 à 2,43 | 5 à 322 | C16 : 1,06 |
| Java par OpenJDK 25, spécialisé | 3 à 19 | 1,01 à 2,43 | 5 à 288 | C36 : 1,15 |

## Mesure

2 705 processus retenus sur 541 cellules à 4 fils, 5 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 21,0 %, maximum 62,3 %. Machine(s) : 58 (6/173/1, démarrage 430b5459).
