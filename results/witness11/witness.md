# Campagne witness11 : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide. Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la correction gagne.

| Implémentation | Rapportée à | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---|
| C, copie 1 | C | 1,04 | 1,04 | 0,83 à 1,52 |
| C, copie 2 | C | 1,07 | 1,07 | 0,85 à 1,37 |
| Java | Java au commit `5a47402` | 0,93 | 0,93 | 0,72 à 1,10 |
| C# | C# au commit `5a47402` | 0,93 | 0,93 | 0,82 à 1,20 |
| Fortran | Fortran au commit `dabed56` | 0,82 | 0,82 | 0,71 à 0,96 |
| Ada | Ada au commit `dabed56` | 0,91 | 0,91 | 0,70 à 1,01 |
| Pascal | Pascal au commit `dabed56` | 0,88 | 0,88 | 0,76 à 1,04 |
| Odin | Odin au commit `dabed56` | 0,89 | 0,89 | 0,53 à 1,30 |
| Swift | Swift au commit `dabed56` | 0,93 | 0,93 | 0,72 à 1,31 |
| OxCaml | OxCaml au commit `5a47402` | 1,01 | 1,01 | 0,77 à 1,29 |
| Mojo | Mojo au commit `dabed56` | 0,91 | 0,91 | 0,78 à 1,09 |

## Témoins : niveau spécialisé, 4 fils

Même lecture, pour les témoins construits aux deux niveaux.

| Implémentation | Rapportée à | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---|
| Java, spécialisé | Java au commit `5a47402`, spécialisé | 0,58 | 0,58 | 0,46 à 0,74 |
| C#, spécialisé | C# au commit `5a47402`, spécialisé | 0,43 | 0,43 | 0,36 à 0,47 |
| Ada, spécialisé | Ada au commit `dabed56`, spécialisé | 0,99 | 0,99 | 0,77 à 1,27 |
| Odin, spécialisé | Odin au commit `dabed56`, spécialisé | 0,84 | 0,84 | 0,65 à 1,01 |
| Swift, spécialisé | Swift au commit `dabed56`, spécialisé | 1,00 | 1,00 | 0,78 à 1,19 |
| OxCaml, spécialisé | OxCaml au commit `5a47402`, spécialisé | 0,80 | 0,80 | 0,66 à 1,33 |
| Mojo, spécialisé | Mojo au commit `dabed56`, spécialisé | 1,08 | 1,08 | 0,81 à 1,20 |

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---|
| Ada, portable | C, portable | 1,04 | 1,04 | 0,88 à 1,30 |
| C#, portable | C, portable | 10,34 | 10,34 | 8,57 à 12,69 |
| Fortran, portable | C, portable | 0,98 | 0,98 | 0,88 à 1,12 |
| Java, portable | C, portable | 8,10 | 8,10 | 6,70 à 9,09 |
| Mojo, portable | C, portable | 1,05 | 1,05 | 0,95 à 1,23 |
| Odin, portable | C, portable | 1,00 | 1,00 | 0,91 à 1,26 |
| OxCaml, portable | C, portable | 14,69 | 14,69 | 12,08 à 16,94 |
| Pascal, portable | C, portable | 1,07 | 1,07 | 0,88 à 1,24 |
| Swift, portable | C, portable | 1,09 | 1,09 | 0,94 à 1,39 |
| Ada, spécialisé | C, spécialisé | 1,03 | 1,03 | 0,88 à 1,24 |
| C#, spécialisé | C, spécialisé | 1,05 | 1,05 | 0,91 à 1,26 |
| Java, spécialisé | C, spécialisé | 1,46 | 1,46 | 1,27 à 2,06 |
| Mojo, spécialisé | C, spécialisé | 1,03 | 1,03 | 0,92 à 1,14 |
| Odin, spécialisé | C, spécialisé | 0,93 | 0,93 | 0,86 à 1,05 |
| OxCaml, spécialisé | C, spécialisé | 2,77 | 2,77 | 1,96 à 4,38 |
| Swift, spécialisé | C, spécialisé | 0,99 | 0,99 | 0,87 à 1,09 |
| Java au commit `5a47402` | C, portable | 8,48 | 8,48 | 7,44 à 10,66 |
| C# au commit `5a47402` | C, portable | 10,76 | 10,76 | 7,55 à 13,77 |
| Fortran au commit `dabed56` | C, portable | 1,19 | 1,19 | 1,05 à 1,47 |
| Ada au commit `dabed56` | C, portable | 1,23 | 1,23 | 1,03 à 1,34 |
| Pascal au commit `dabed56` | C, portable | 1,23 | 1,23 | 0,97 à 1,45 |
| Odin au commit `dabed56` | C, portable | 1,13 | 1,13 | 0,96 à 1,80 |
| Swift au commit `dabed56` | C, portable | 1,16 | 1,16 | 0,93 à 1,40 |
| OxCaml au commit `5a47402` | C, portable | 14,35 | 14,35 | 11,05 à 17,34 |
| Mojo au commit `dabed56` | C, portable | 1,18 | 1,18 | 0,95 à 1,33 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | VK |
|---|---:|
| C | 82,7 |
| C, copie 1 | 87,3 |
| C, copie 2 | 87,8 |
| OxCaml au commit `5a47402` | 1 157 |
| OxCaml | 1 176 |
| OxCaml au commit `5a47402`, spécialisé | 195 |
| OxCaml, spécialisé | 162 |
| Pascal au commit `dabed56` | 99,8 |
| Pascal | 88,5 |
| C# au commit `5a47402` | 878 |
| C# | 814 |
| C# au commit `5a47402`, spécialisé | 147 |
| C#, spécialisé | 63,7 |
| Java au commit `5a47402` | 698 |
| Java | 668 |
| Java au commit `5a47402`, spécialisé | 154 |
| Java, spécialisé | 89,4 |
| Fortran au commit `dabed56` | 98,7 |
| Fortran | 81,3 |
| Ada au commit `dabed56` | 98,5 |
| Ada | 86,5 |
| Ada au commit `dabed56`, spécialisé | 60,4 |
| Ada, spécialisé | 61,6 |
| Odin au commit `dabed56` | 90,5 |
| Odin | 80,3 |
| Odin au commit `dabed56`, spécialisé | 66,9 |
| Odin, spécialisé | 56,5 |
| Swift au commit `dabed56` | 94,3 |
| Swift | 89,4 |
| Swift au commit `dabed56`, spécialisé | 57,3 |
| Swift, spécialisé | 57,6 |
| Mojo au commit `dabed56` | 97,0 |
| Mojo | 88,4 |
| Mojo au commit `dabed56`, spécialisé | 58,7 |
| Mojo, spécialisé | 60,4 |

## Échauffement des implémentations compilées à la volée

Par implémentation et par niveau, sur ses requêtes : exécutions d'échauffement et temps qu'elles ont pris à l'étalonnage ; répétitions mesurées ; dérive pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes) : sa valeur la plus éloignée de 1, et la requête.

| Implémentation | Échauffements, du moins au plus | Leur durée, s, du moins au plus | Répétitions, du moins au plus | Dérive la plus forte |
|---|---|---|---|---|
| Java, portable | 3 à 3 | 2,10 à 2,10 | 5 à 5 | trop peu de répétitions pour la lire |
| Java, spécialisé | 3 à 3 | 1,08 à 1,08 | 35 à 35 | VK : 1,09 |
| C#, portable | 3 à 3 | 2,45 à 2,45 | 5 à 5 | trop peu de répétitions pour la lire |
| C#, spécialisé | 16 à 16 | 1,05 à 1,05 | 54 à 54 | VK : 0,90 |
| Java au commit `5a47402`, portable | 3 à 3 | 2,68 à 2,68 | 5 à 5 | trop peu de répétitions pour la lire |
| Java au commit `5a47402`, spécialisé | 5 à 5 | 1,08 à 1,08 | 21 à 21 | VK : 1,02 |
| C# au commit `5a47402`, portable | 3 à 3 | 2,68 à 2,68 | 5 à 5 | trop peu de répétitions pour la lire |
| C# au commit `5a47402`, spécialisé | 7 à 7 | 1,02 à 1,02 | 22 à 22 | VK : 1,03 |

## Mesure

540 processus retenus sur 36 cellules, 15 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 31,6 %, maximum 82,6 %. Machine(s) : 61 (6/173/1, démarrage 259fae9f).
