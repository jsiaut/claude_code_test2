# Campagne witness4 : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide. Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la correction gagne.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,00 | 0,99 | 1,01 | 1,00 | 1,01 | 1,01 | 1,06 | 0,98 | 1,03 | 0,99 | 0,99 | 1,03 | 1,01 | 0,99 à 1,01 |
| C, copie 2 | C | 0,98 | 1,02 | 1,02 | 1,00 | 0,96 | 1,04 | 1,04 | 1,00 | 0,94 | 1,03 | 0,96 | 1,00 | 1,00 | 0,99 à 1,00 |
| C# | C# d'avant | 1,01 | 0,97 | 0,97 | 1,01 | 0,99 | 0,96 | 0,94 | 1,02 | 1,13 | 1,00 | 1,07 | 0,95 | 1,00 | 0,99 à 1,01 |

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C#, portable | C, portable | 1,81 | 1,39 | 1,20 | 1,30 | 1,05 | 1,28 | 1,10 | 1,08 | 1,01 | 1,04 | 1,11 | 8,31 | 1,41 | 1,40 à 1,43 |
| C#, spécialisé | C, spécialisé | 1,74 | 1,39 | 1,12 | 1,14 | 1,05 | 1,11 | 1,06 | 1,02 | 1,11 | 1,07 | 1,09 | 1,13 | 1,16 | 1,15 à 1,16 |
| C# d'avant | C, portable | 1,81 | 1,45 | 1,22 | 1,28 | 1,06 | 1,32 | 1,17 | 1,05 | 0,91 | 1,09 | 1,05 | 8,52 | 1,41 | 1,38 à 1,45 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| C | 57,6 | 20,6 | 236 | 283 | 251 | 50,7 | 54,8 | 215 | 198 | 404 | 5,8 | 113 |
| C, copie 1 | 59,0 | 20,2 | 232 | 283 | 247 | 50,5 | 58,1 | 210 | 201 | 400 | 5,7 | 116 |
| C, copie 2 | 57,3 | 20,7 | 224 | 283 | 242 | 51,3 | 57,5 | 208 | 190 | 409 | 5,5 | 114 |
| C# d'avant | 104 | 29,6 | 288 | 361 | 264 | 65,2 | 64,2 | 227 | 180 | 422 | 6,0 | 968 |
| C# | 104 | 28,6 | 279 | 367 | 262 | 64,7 | 60,6 | 232 | 200 | 422 | 6,9 | 928 |

## Échauffement des implémentations compilées à la volée

Par implémentation et par niveau, sur ses requêtes : exécutions d'échauffement et temps qu'elles ont pris à l'étalonnage ; répétitions mesurées ; dérive pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes) : sa valeur la plus éloignée de 1, et la requête.

| Implémentation | Échauffements, du moins au plus | Leur durée, s, du moins au plus | Répétitions, du moins au plus | Dérive la plus forte |
|---|---|---|---|---|
| C#, portable | 3 à 127 | 1,00 à 2,82 | 5 à 501 | C20 : 0,94 |
| C#, spécialisé | 3 à 130 | 1,00 à 1,29 | 8 à 459 | C36 : 1,05 |
| C# d'avant, portable | 3 à 137 | 1,00 à 3,02 | 5 à 498 | C20 : 0,91 |

## Mesure

252 processus retenus sur 84 cellules, 3 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 4,3 %, maximum 22,8 %. Machine(s) : 52 (6/173/1, démarrage a6c5f667).
