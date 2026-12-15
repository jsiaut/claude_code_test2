# Campagne witness10 : témoins

*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*

## Témoins : niveau portable, 4 fils

Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane des passes. Au-dessous de 1,00, le témoin est plus rapide. Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la correction gagne.

| Implémentation | Rapportée à | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---|
| C, copie 1 | C | 1,00 | 1,00 | 0,93 à 1,42 |
| C, copie 2 | C | 1,04 | 1,04 | 0,93 à 1,17 |
| C | C au commit `5a47402` | 0,58 | 0,58 | 0,55 à 0,69 |
| C++ | C++ au commit `5a47402` | 0,58 | 0,58 | 0,42 à 0,63 |
| Rust | Rust au commit `5a47402` | 0,48 | 0,48 | 0,44 à 0,57 |
| Zig | Zig au commit `5a47402` | 0,47 | 0,47 | 0,43 à 0,63 |
| Go | Go au commit `5a47402` | 0,75 | 0,75 | 0,71 à 0,84 |
| Java | Java au commit `5a47402` | 0,93 | 0,93 | 0,88 à 1,08 |
| C# | C# au commit `5a47402` | 0,87 | 0,87 | 0,78 à 1,13 |
| Fortran | Fortran au commit `5a47402` | 0,71 | 0,71 | 0,52 à 0,90 |
| Ada | Ada au commit `5a47402` | 0,73 | 0,73 | 0,52 à 0,82 |
| Pascal | Pascal au commit `5a47402` | 0,63 | 0,63 | 0,61 à 0,72 |
| D | D au commit `5a47402` | 0,55 | 0,55 | 0,47 à 0,61 |
| Nim | Nim au commit `5a47402` | 0,67 | 0,67 | 0,65 à 0,80 |
| Odin | Odin au commit `5a47402` | 0,75 | 0,75 | 0,53 à 0,77 |
| C3 | C3 au commit `5a47402` | 0,64 | 0,64 | 0,55 à 0,70 |
| Swift | Swift au commit `5a47402` | 0,61 | 0,61 | 0,55 à 0,83 |
| Julia | Julia au commit `5a47402` | 0,57 | 0,57 | 0,41 à 0,65 |
| OxCaml | OxCaml au commit `5a47402` | 0,94 | 0,94 | 0,89 à 1,06 |
| Haskell | Haskell au commit `5a47402` | 1,37 | 1,37 | 1,08 à 1,47 |
| Chapel | Chapel au commit `5a47402` | 0,57 | 0,57 | 0,49 à 0,73 |
| Mojo | Mojo au commit `5a47402` | 0,71 | 0,71 | 0,63 à 0,81 |

## Témoins : niveau spécialisé, 4 fils

Même lecture, pour les témoins construits aux deux niveaux.

| Implémentation | Rapportée à | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---|
| C, spécialisé | C au commit `5a47402`, spécialisé | 0,50 | 0,50 | 0,47 à 0,64 |
| C++, spécialisé | C++ au commit `5a47402`, spécialisé | 0,45 | 0,45 | 0,37 à 0,49 |
| Rust, spécialisé | Rust au commit `5a47402`, spécialisé | 0,45 | 0,45 | 0,38 à 0,47 |
| Zig, spécialisé | Zig au commit `5a47402`, spécialisé | 0,47 | 0,47 | 0,46 à 0,53 |
| Go, spécialisé | Go au commit `5a47402`, spécialisé | 0,66 | 0,66 | 0,62 à 0,74 |
| Java, spécialisé | Java au commit `5a47402`, spécialisé | 0,55 | 0,55 | 0,46 à 0,59 |
| C#, spécialisé | C# au commit `5a47402`, spécialisé | 0,45 | 0,45 | 0,41 à 0,54 |
| Ada, spécialisé | Ada au commit `5a47402`, spécialisé | 0,48 | 0,48 | 0,43 à 0,60 |
| D, spécialisé | D au commit `5a47402`, spécialisé | 0,49 | 0,49 | 0,48 à 0,54 |
| Nim, spécialisé | Nim au commit `5a47402`, spécialisé | 0,49 | 0,49 | 0,46 à 0,57 |
| Odin, spécialisé | Odin au commit `5a47402`, spécialisé | 0,54 | 0,54 | 0,46 à 0,59 |
| C3, spécialisé | C3 au commit `5a47402`, spécialisé | 0,48 | 0,48 | 0,44 à 0,55 |
| Swift, spécialisé | Swift au commit `5a47402`, spécialisé | 0,42 | 0,42 | 0,41 à 0,54 |
| Julia, spécialisé | Julia au commit `5a47402`, spécialisé | 0,42 | 0,42 | 0,35 à 0,48 |
| OxCaml, spécialisé | OxCaml au commit `5a47402`, spécialisé | 0,82 | 0,82 | 0,76 à 0,95 |
| Haskell, spécialisé | Haskell au commit `5a47402`, spécialisé | 0,46 | 0,46 | 0,37 à 0,62 |
| Chapel, spécialisé | Chapel au commit `5a47402`, spécialisé | 0,48 | 0,48 | 0,47 à 0,51 |
| Mojo, spécialisé | Mojo au commit `5a47402`, spécialisé | 0,50 | 0,50 | 0,39 à 0,63 |

## Rapport à C dans cette campagne : 4 fils

Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; médiane des passes.

| Implémentation | Rapportée à | VK | Moyenne géométrique | Étendue des passes |
|---|---|---:|---:|---|
| Ada, portable | C, portable | 1,21 | 1,21 | 1,03 à 1,30 |
| C3, portable | C, portable | 1,07 | 1,07 | 0,90 à 1,14 |
| Chapel, portable | C, portable | 1,07 | 1,07 | 0,94 à 1,09 |
| C++, portable | C, portable | 1,01 | 1,01 | 0,88 à 1,08 |
| C#, portable | C, portable | 11,83 | 11,83 | 8,09 à 12,54 |
| D, portable | C, portable | 0,97 | 0,97 | 0,92 à 1,13 |
| Fortran, portable | C, portable | 1,35 | 1,35 | 1,18 à 1,41 |
| Go, portable | C, portable | 8,64 | 8,64 | 7,78 à 9,54 |
| Haskell, portable | C, portable | 9,56 | 9,56 | 7,98 à 9,69 |
| Java, portable | C, portable | 7,67 | 7,67 | 6,77 à 8,69 |
| Julia, portable | C, portable | 1,04 | 1,04 | 0,90 à 1,24 |
| Mojo, portable | C, portable | 1,20 | 1,20 | 1,06 à 1,45 |
| Nim, portable | C, portable | 1,02 | 1,02 | 0,94 à 1,45 |
| Odin, portable | C, portable | 1,25 | 1,25 | 1,13 à 1,31 |
| OxCaml, portable | C, portable | 13,70 | 13,70 | 12,61 à 14,22 |
| Pascal, portable | C, portable | 1,20 | 1,20 | 1,12 à 1,42 |
| Rust, portable | C, portable | 1,09 | 1,09 | 0,97 à 1,20 |
| Swift, portable | C, portable | 1,15 | 1,15 | 1,07 à 1,69 |
| Zig, portable | C, portable | 1,02 | 1,02 | 0,89 à 1,11 |
| Ada, spécialisé | C, spécialisé | 1,00 | 1,00 | 0,93 à 1,18 |
| C3, spécialisé | C, spécialisé | 0,99 | 0,99 | 0,79 à 1,12 |
| Chapel, spécialisé | C, spécialisé | 0,92 | 0,92 | 0,76 à 1,01 |
| C++, spécialisé | C, spécialisé | 0,92 | 0,92 | 0,83 à 1,06 |
| C#, spécialisé | C, spécialisé | 1,01 | 1,01 | 0,90 à 1,13 |
| D, spécialisé | C, spécialisé | 0,94 | 0,94 | 0,85 à 1,00 |
| Go, spécialisé | C, spécialisé | 1,73 | 1,73 | 1,63 à 2,19 |
| Haskell, spécialisé | C, spécialisé | 1,04 | 1,04 | 0,92 à 1,35 |
| Java, spécialisé | C, spécialisé | 1,42 | 1,42 | 1,19 à 1,55 |
| Julia, spécialisé | C, spécialisé | 0,96 | 0,96 | 0,79 à 1,02 |
| Mojo, spécialisé | C, spécialisé | 1,02 | 1,02 | 0,90 à 1,03 |
| Nim, spécialisé | C, spécialisé | 0,96 | 0,96 | 0,80 à 1,07 |
| Odin, spécialisé | C, spécialisé | 1,09 | 1,09 | 0,96 à 1,17 |
| OxCaml, spécialisé | C, spécialisé | 3,05 | 3,05 | 2,05 à 3,11 |
| Rust, spécialisé | C, spécialisé | 0,91 | 0,91 | 0,77 à 1,02 |
| Swift, spécialisé | C, spécialisé | 0,89 | 0,89 | 0,77 à 1,08 |
| Zig, spécialisé | C, spécialisé | 1,02 | 1,02 | 0,84 à 1,11 |
| C++ au commit `5a47402` | C, portable | 1,84 | 1,84 | 1,39 à 2,40 |
| Rust au commit `5a47402` | C, portable | 2,26 | 2,26 | 2,09 à 2,42 |
| Zig au commit `5a47402` | C, portable | 2,00 | 2,00 | 1,77 à 2,19 |
| Go au commit `5a47402` | C, portable | 10,59 | 10,59 | 10,52 à 12,18 |
| Java au commit `5a47402` | C, portable | 8,25 | 8,25 | 7,35 à 9,22 |
| C# au commit `5a47402` | C, portable | 11,35 | 11,35 | 10,36 à 14,94 |
| Fortran au commit `5a47402` | C, portable | 1,93 | 1,93 | 1,53 à 2,25 |
| Ada au commit `5a47402` | C, portable | 1,68 | 1,68 | 1,57 à 1,99 |
| Pascal au commit `5a47402` | C, portable | 1,90 | 1,90 | 1,69 à 2,30 |
| D au commit `5a47402` | C, portable | 2,05 | 2,05 | 1,54 à 2,14 |
| Nim au commit `5a47402` | C, portable | 1,56 | 1,56 | 1,39 à 1,81 |
| Odin au commit `5a47402` | C, portable | 1,75 | 1,75 | 1,50 à 2,47 |
| C3 au commit `5a47402` | C, portable | 1,67 | 1,67 | 1,53 à 1,76 |
| Swift au commit `5a47402` | C, portable | 1,95 | 1,95 | 1,78 à 2,04 |
| Julia au commit `5a47402` | C, portable | 1,82 | 1,82 | 1,67 à 2,32 |
| OxCaml au commit `5a47402` | C, portable | 14,48 | 14,48 | 12,02 à 15,88 |
| Haskell au commit `5a47402` | C, portable | 7,09 | 7,09 | 6,44 à 7,91 |
| Chapel au commit `5a47402` | C, portable | 1,91 | 1,91 | 1,49 à 2,04 |
| Mojo au commit `5a47402` | C, portable | 1,71 | 1,71 | 1,66 à 1,79 |

## Temps des témoins et de leurs origines : 4 fils

Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin « d'avant » est au-dessus d'elle : l'avant, puis l'après.

| Implémentation | VK |
|---|---:|
| C au commit `5a47402` | 132 |
| C | 81,7 |
| C, copie 1 | 80,3 |
| C, copie 2 | 83,3 |
| C au commit `5a47402`, spécialisé | 116 |
| C, spécialisé | 58,2 |
| Zig au commit `5a47402` | 159 |
| Zig | 76,6 |
| Zig au commit `5a47402`, spécialisé | 123 |
| Zig, spécialisé | 59,1 |
| Go au commit `5a47402` | 865 |
| Go | 663 |
| Go au commit `5a47402`, spécialisé | 150 |
| Go, spécialisé | 100 |
| Haskell au commit `5a47402` | 577 |
| Haskell | 734 |
| Haskell au commit `5a47402`, spécialisé | 130 |
| Haskell, spécialisé | 61,2 |
| OxCaml au commit `5a47402` | 1 103 |
| OxCaml | 1 052 |
| OxCaml au commit `5a47402`, spécialisé | 193 |
| OxCaml, spécialisé | 171 |
| Pascal au commit `5a47402` | 155 |
| Pascal | 98,1 |
| C# au commit `5a47402` | 880 |
| C# | 963 |
| C# au commit `5a47402`, spécialisé | 133 |
| C#, spécialisé | 60,7 |
| Java au commit `5a47402` | 652 |
| Java | 613 |
| Java au commit `5a47402`, spécialisé | 153 |
| Java, spécialisé | 81,2 |
| C++ au commit `5a47402` | 149 |
| C++ | 77,4 |
| C++ au commit `5a47402`, spécialisé | 125 |
| C++, spécialisé | 54,0 |
| Rust au commit `5a47402` | 175 |
| Rust | 87,6 |
| Rust au commit `5a47402`, spécialisé | 124 |
| Rust, spécialisé | 52,6 |
| Fortran au commit `5a47402` | 145 |
| Fortran | 103 |
| Ada au commit `5a47402` | 129 |
| Ada | 92,7 |
| Ada au commit `5a47402`, spécialisé | 117 |
| Ada, spécialisé | 59,1 |
| D au commit `5a47402` | 156 |
| D | 79,1 |
| D au commit `5a47402`, spécialisé | 107 |
| D, spécialisé | 55,0 |
| Nim au commit `5a47402` | 125 |
| Nim | 82,3 |
| Nim au commit `5a47402`, spécialisé | 111 |
| Nim, spécialisé | 56,2 |
| Odin au commit `5a47402` | 137 |
| Odin | 95,9 |
| Odin au commit `5a47402`, spécialisé | 116 |
| Odin, spécialisé | 62,7 |
| C3 au commit `5a47402` | 135 |
| C3 | 86,1 |
| C3 au commit `5a47402`, spécialisé | 114 |
| C3, spécialisé | 57,8 |
| Swift au commit `5a47402` | 146 |
| Swift | 88,1 |
| Swift au commit `5a47402`, spécialisé | 124 |
| Swift, spécialisé | 51,7 |
| Julia au commit `5a47402` | 148 |
| Julia | 81,8 |
| Julia au commit `5a47402`, spécialisé | 125 |
| Julia, spécialisé | 56,0 |
| Chapel au commit `5a47402` | 149 |
| Chapel | 82,5 |
| Chapel au commit `5a47402`, spécialisé | 110 |
| Chapel, spécialisé | 53,1 |
| Mojo au commit `5a47402` | 137 |
| Mojo | 92,1 |
| Mojo au commit `5a47402`, spécialisé | 115 |
| Mojo, spécialisé | 57,4 |

## Échauffement des implémentations compilées à la volée

Par implémentation et par niveau, sur ses requêtes : exécutions d'échauffement et temps qu'elles ont pris à l'étalonnage ; répétitions mesurées ; dérive pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes) : sa valeur la plus éloignée de 1, et la requête.

| Implémentation | Échauffements, du moins au plus | Leur durée, s, du moins au plus | Répétitions, du moins au plus | Dérive la plus forte |
|---|---|---|---|---|
| Java, portable | 3 à 3 | 2,04 à 2,04 | 5 à 5 | trop peu de répétitions pour la lire |
| Java, spécialisé | 4 à 4 | 1,04 à 1,04 | 32 à 32 | VK : 1,01 |
| C#, portable | 3 à 3 | 2,50 à 2,50 | 5 à 5 | trop peu de répétitions pour la lire |
| C#, spécialisé | 16 à 16 | 1,05 à 1,05 | 44 à 44 | VK : 0,97 |
| Julia, portable | 5 à 5 | 1,08 à 1,08 | 25 à 25 | VK : 0,98 |
| Julia, spécialisé | 5 à 5 | 1,02 à 1,02 | 43 à 43 | VK : 0,97 |
| Java au commit `5a47402`, portable | 3 à 3 | 2,71 à 2,71 | 5 à 5 | trop peu de répétitions pour la lire |
| Java au commit `5a47402`, spécialisé | 5 à 5 | 1,12 à 1,12 | 22 à 22 | VK : 1,03 |
| C# au commit `5a47402`, portable | 3 à 3 | 2,69 à 2,69 | 5 à 5 | trop peu de répétitions pour la lire |
| C# au commit `5a47402`, spécialisé | 7 à 7 | 1,02 à 1,02 | 22 à 22 | VK : 1,06 |
| Julia au commit `5a47402`, portable | 5 à 5 | 1,01 à 1,01 | 21 à 21 | VK : 0,95 |
| Julia au commit `5a47402`, spécialisé | 6 à 6 | 1,05 à 1,05 | 26 à 26 | VK : 1,00 |

## Mesure

390 processus retenus sur 78 cellules, 5 passe(s) ; 0 en échec ou refaits. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 19,9 %, maximum 64,3 %. Machine(s) : ? (6/173/1, démarrage 2c602380).
