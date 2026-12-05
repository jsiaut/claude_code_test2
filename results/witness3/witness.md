# Campagne witness3 : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide. Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la correction gagne.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C, copie 1 | C | 1,00 | 0,98 | 1,00 | 0,97 | 0,99 | 1,00 | 1,03 | 0,97 | 0,96 | 1,02 | 0,86 | 1,01 | 0,98 | 0,98 à 1,01 |
| C, copie 2 | C | 0,99 | 0,99 | 1,00 | 1,03 | 1,00 | 1,02 | 1,02 | 0,95 | 1,08 | 0,99 | 0,98 | 1,00 | 1,00 | 0,97 à 1,01 |
| Pascal | Pascal d'avant | 0,81 | 1,03 | 0,87 | 0,78 | 0,70 | 0,81 | 0,78 | 0,83 | 1,04 | 0,84 | 0,72 | 0,19 | 0,73 | 0,73 à 0,74 |
| Pascal d'avant, par FPC 3.3.1 natif | Pascal d'avant | 1,05 | 0,98 | 0,92 | 0,91 | 0,83 | 0,96 | 0,94 | 0,92 | 0,85 | 0,87 | 0,83 | 0,93 | 0,91 | 0,91 à 0,93 |

Écarté : C# d'avant. Ce témoin n'a pas été mesuré par le protocole d'échauffement de son origine (une exécution d'échauffement, au lieu d'une seconde et de trois exécutions au moins) : son rapport ne dirait pas ce qu'il doit dire (docs/V7.md, 36).

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| C#, portable | C, portable | 1,80 | 1,41 | 1,18 | 1,30 | 1,08 | 1,32 | 1,12 | 1,06 | 1,04 | 1,04 | 1,01 | 8,21 | 1,40 | 1,39 à 1,41 |
| Pascal, portable | C, portable | 1,40 | 1,57 | 1,05 | 1,10 | 0,93 | 1,00 | 1,12 | 1,02 | 1,13 | 1,10 | 0,99 | 1,69 | 1,16 | 1,14 à 1,17 |
| C#, spécialisé | C, spécialisé | 1,79 | 1,34 | 1,28 | 1,14 | 1,03 | 1,09 | 1,06 | 1,03 | 1,09 | 1,06 | 1,10 | 1,15 | 1,16 | 1,15 à 1,17 |
| Pascal d'avant | C, portable | 1,72 | 1,52 | 1,25 | 1,42 | 1,33 | 1,25 | 1,46 | 1,23 | 1,09 | 1,28 | 1,39 | 9,14 | 1,58 | 1,55 à 1,60 |
| Pascal d'avant, par FPC 3.3.1 natif | C, portable | 1,81 | 1,50 | 1,16 | 1,25 | 1,11 | 1,20 | 1,35 | 1,13 | 0,94 | 1,11 | 1,22 | 8,40 | 1,45 | 1,44 à 1,46 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| C | 57,6 | 20,8 | 237 | 278 | 241 | 48,4 | 54,8 | 209 | 174 | 400 | 6,1 | 114 |
| C, copie 1 | 57,2 | 20,4 | 235 | 272 | 241 | 48,4 | 55,6 | 206 | 178 | 406 | 5,2 | 115 |
| C, copie 2 | 56,8 | 20,4 | 242 | 287 | 242 | 49,3 | 56,1 | 200 | 189 | 396 | 5,6 | 112 |
| Pascal d'avant | 99,5 | 31,5 | 301 | 396 | 320 | 60,6 | 76,8 | 258 | 199 | 513 | 8,5 | 1 030 |
| Pascal d'avant, par FPC 3.3.1 natif | 104 | 30,9 | 273 | 356 | 264 | 57,9 | 71,8 | 238 | 168 | 442 | 7,1 | 959 |
| Pascal | 80,4 | 32,0 | 248 | 307 | 225 | 48,4 | 61,3 | 213 | 197 | 441 | 5,9 | 193 |

## Échauffement des implémentations compilées à la volée

Par implémentation et par niveau, sur ses requêtes : exécutions d'échauffement et temps qu'elles ont pris à l'étalonnage ; répétitions mesurées ; dérive pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes) : sa valeur la plus éloignée de 1, et la requête.

| Implémentation | Échauffements, du moins au plus | Leur durée, s, du moins au plus | Répétitions, du moins au plus | Dérive la plus forte |
|---|---|---|---|---|
| C#, portable | 3 à 120 | 1,00 à 2,80 | 5 à 415 | C36 : 1,08 |
| C#, spécialisé | 3 à 118 | 1,00 à 1,24 | 8 à 412 | C16 : 1,07 |

## Mesure

360 processus retenus sur 120 cellules, 3 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 4,8 %, maximum 19,9 %. Machine(s) : 52 (6/173/1, démarrage a6c5f667).
