# Campagne olap_g : analyse

*Écrit par `olap/tools/analyze.py` ; 20000 variantes, graine 7. Ne pas modifier à la main.*

## Classement : niveau portable, 4 fils

Débit en millions de lignes par seconde : moyenne géométrique des douze requêtes. Rang au meilleur niveau : celui du second classement, plus bas, où chaque langage est pris à son niveau spécialisé s'il en a un. Rang plausible : ce que déplacent le tirage des passes et celui des poids, pas la qualité d'un portage ni le choix d'une chaîne de compilation.

| Rang | Rang au meilleur niveau | Langage | Débit, portable, 4 fils | Temps rapporté au premier | Rang plausible | Devance le suivant | Étage | Portable, 1 fil | Spécialisé, 4 fils | Spécialisé, 1 fil |
|---:|---:|---|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | 16 | Pascal | 336 | 1,00 | 1 à 4 | 77 % | 1 | 88 |  |  |
| 2 | 14 | C3 | 332 | 1,01 | 1 à 5 | 54 % | 1 | 82 | 400 | 106 |
| 3 | 3 | Odin | 330 | 1,02 | 1 à 6 | 77 % | 1 | 84 | 454 | 112 |
| 4 | 11 | C | 324 | 1,04 | 2 à 9 | 54 % | 1 | 82 | 447 | 118 |
| 5 | 2 | C++ | 323 | 1,04 | 3 à 8 | 85 % | 1 | 79 | 459 | 115 |
| 6 | 4 | Swift | 323 | 1,04 | 4 à 12 | 34 % | 1 | 82 | 453 | 118 |
| 7 | 5 | D | 322 | 1,04 | 4 à 10 | 54 % | 1 | 80 | 453 | 119 |
| 8 | 18 | Fortran | 321 | 1,05 | 4 à 11 | 66 % | 1 | 82 |  |  |
| 9 | 1 | Chapel | 318 | 1,06 | 5 à 12 | 46 % | 1 | 81 | 469 | 120 |
| 10 | 10 | Mojo | 318 | 1,06 | 5 à 12 | 87 % | 1 | 79 | 448 | 113 |
| 11 | 7 | Nim | 313 | 1,07 | 8 à 14 | 67 % | 1 | 80 | 452 | 117 |
| 12 | 6 | Rust | 309 | 1,09 | 10 à 15 | 27 % | 1 | 80 | 452 | 113 |
| 13 | 9 | Zig | 309 | 1,09 | 8 à 14 | 76 % | 1 | 79 | 450 | 114 |
| 14 | 8 | Ada | 307 | 1,09 | 10 à 15 | 88 % | 1 | 79 | 450 | 115 |
| 15 | 12 | Julia | 302 | 1,11 | 13 à 15 | 100 % | 1 | 79 | 433 | 114 |
| 16 | 17 | Haskell | 257 | 1,31 | 16 à 17 | 89 % | 2 | 66 | 323 | 79 |
| 17 | 15 | Go | 251 | 1,34 | 16 à 18 | 59 % | 2 | 62 | 349 | 89 |
| 18 | 13 | C# | 250 | 1,35 | 16 à 19 | 92 % | 2 | 61 | 404 | 104 |
| 19 | 20 | Java | 240 | 1,40 | 18 à 19 | 100 % | 2 | 62 | 309 | 80 |
| 20 | 19 | OxCaml | 205 | 1,64 | 20 à 20 |  | 3 | 52 | 318 | 81 |
| | | *DuckDB* | *138* | | | | | *37* | | |
| | | *ClickHouse* | *90* | | | | | *24* | | |

Marches (chaque langage au-dessus devance chaque langage au-dessous dans 95 % des variantes au moins) : entre Julia et Haskell ; entre Java et OxCaml.

Paires les moins départagées de l'ordre publié (le premier devance le second dans la part indiquée des variantes) : Rust et Zig, 27 % ; Swift et D, 34 % ; Swift et Fortran, 40 % ; Chapel et Mojo, 46 % ; Nim et Zig, 47 %.

## Classement au meilleur niveau disponible : 4 fils

À côté de la note : le niveau spécialisé quand le langage en a un, le portable sinon ; mêmes variantes. Les niveaux spécialisés n'ont pas la même étendue partout : ce classement ne remplace pas celui de la note.

| Rang | Langage | Niveau | Débit, 4 fils | Temps rapporté au premier | Rang plausible | Rang de la note |
|---:|---|---|---:|---:|---|---:|
| 1 | Chapel | spécialisé | 469 | 1,00 | 1 à 4 | 9 |
| 2 | C++ | spécialisé | 459 | 1,02 | 1 à 8 | 5 |
| 3 | Odin | spécialisé | 454 | 1,03 | 2 à 10 | 3 |
| 4 | Swift | spécialisé | 453 | 1,04 | 2 à 10 | 6 |
| 5 | D | spécialisé | 453 | 1,04 | 2 à 11 | 7 |
| 6 | Rust | spécialisé | 452 | 1,04 | 2 à 11 | 12 |
| 7 | Nim | spécialisé | 452 | 1,04 | 3 à 10 | 11 |
| 8 | Ada | spécialisé | 450 | 1,04 | 4 à 11 | 14 |
| 9 | Zig | spécialisé | 450 | 1,04 | 3 à 11 | 13 |
| 10 | Mojo | spécialisé | 448 | 1,05 | 2 à 11 | 10 |
| 11 | C | spécialisé | 447 | 1,05 | 2 à 11 | 4 |
| 12 | Julia | spécialisé | 433 | 1,08 | 11 à 12 | 15 |
| 13 | C# | spécialisé | 404 | 1,16 | 13 à 14 | 18 |
| 14 | C3 | spécialisé | 400 | 1,17 | 13 à 14 | 2 |
| 15 | Go | spécialisé | 349 | 1,34 | 15 à 16 | 17 |
| 16 | Pascal | portable | 336 | 1,40 | 15 à 17 | 1 |
| 17 | Haskell | spécialisé | 323 | 1,45 | 17 à 19 | 16 |
| 18 | Fortran | portable | 321 | 1,46 | 17 à 20 | 8 |
| 19 | OxCaml | spécialisé | 318 | 1,47 | 17 à 20 | 20 |
| 20 | Java | spécialisé | 309 | 1,52 | 18 à 20 | 19 |

## Temps par requête : niveau portable, 4 fils

Millisecondes ; en gras, le meilleur temps écrit à la main.

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Pascal | 65,2 | 23,6 | 270 | 325 | 239 | 57,0 | 69,6 | **205** | 212 | 444 | 7,4 | 132 |
| C3 | 71,7 | 22,8 | 272 | 341 | 263 | 57,9 | 69,8 | 240 | 196 | 443 | **6,7** | 124 |
| Odin | **60,5** | 24,1 | 263 | 358 | 252 | **55,2** | 75,9 | 244 | 180 | 461 | 7,9 | 129 |
| C | 72,6 | 23,3 | 277 | 335 | 263 | 58,0 | 68,7 | 229 | 210 | 464 | 8,2 | 125 |
| C++ | 73,0 | 23,4 | 262 | 326 | 257 | 57,9 | 68,6 | 249 | 218 | 487 | 7,8 | 126 |
| Swift | 76,3 | 24,8 | 265 | 323 | 257 | 58,5 | 72,9 | 240 | 227 | **440** | 7,1 | 129 |
| D | 69,4 | 26,3 | 268 | 320 | 271 | 58,2 | 73,1 | 251 | 197 | 501 | 7,3 | **123** |
| Fortran | 73,7 | 24,3 | 305 | 318 | **235** | 57,8 | 74,5 | 210 | 201 | 520 | 8,5 | 127 |
| Chapel | 81,2 | 25,2 | **253** | **316** | 275 | 68,1 | 67,8 | 244 | 203 | 483 | 7,2 | 130 |
| Mojo | 73,2 | 29,3 | 261 | 349 | 248 | 57,6 | 73,9 | 233 | 181 | 468 | 8,9 | 129 |
| Nim | 74,0 | 25,3 | 275 | 346 | 257 | 66,5 | 70,1 | 269 | 205 | 494 | 7,3 | 134 |
| Rust | 69,1 | 26,8 | 280 | 342 | 262 | 59,1 | **67,4** | 266 | 202 | 495 | 8,1 | 163 |
| Zig | 72,2 | 23,4 | 288 | 335 | 283 | 61,1 | 70,1 | 242 | 188 | 564 | 8,0 | 163 |
| Ada | 80,8 | 30,3 | 284 | 333 | 266 | 63,0 | 75,1 | 211 | 216 | 453 | 8,9 | 131 |
| Julia | 82,2 | 28,0 | 290 | 331 | 255 | 57,7 | 73,5 | 261 | 207 | 469 | 10,5 | 134 |
| Haskell | 121 | **21,6** | 288 | 365 | 252 | 66,2 | 93,6 | 299 | 158 | 555 | 8,9 | 606 |
| Go | 98,8 | 29,7 | 317 | 358 | 277 | 65,9 | 79,7 | 249 | 166 | 563 | 9,2 | 769 |
| C# | 99,6 | 23,6 | 323 | 412 | 278 | 73,0 | 76,2 | 265 | 204 | 466 | 7,9 | 877 |
| Java | 99,5 | 26,2 | 322 | 458 | 310 | 77,4 | 90,5 | 274 | **148** | 575 | 10,6 | 674 |
| OxCaml | 121 | 34,6 | 372 | 441 | 304 | 73,1 | 113 | 307 | 220 | 678 | 11,6 | 985 |
| *DuckDB* | *236* | *62,1* | *722* | *572* | *842* | *91,7* | *120* | *295* | *201* | *526* | *18,0* | *3 409* |
| *ClickHouse* | *1 095* | *425* | *1 422* | *822* | *995* | *36,5* | *116* | *182* | *298* | *569* | *30,0* | *8 372* |
| *FAISS* |  |  |  |  |  |  |  |  |  |  |  | *1 397* |

## Temps par requête : niveau portable, 1 fil

Millisecondes ; en gras, le meilleur temps écrit à la main.

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Pascal | **246** | 100 | **945** | 1 238 | 965 | 232 | 264 | **742** | 673 | **1 612** | **31,5** | 515 |
| C3 | 257 | 99,6 | 1 130 | **1 132** | 1 051 | 218 | 294 | 992 | 719 | 1 859 | 36,3 | 496 |
| Odin | 247 | 108 | 1 132 | 1 188 | 1 029 | 215 | 286 | 875 | **537** | 1 846 | 40,0 | 505 |
| C | 247 | 98,7 | 1 207 | 1 160 | 1 114 | 213 | 268 | 879 | 761 | 1 976 | 34,5 | 511 |
| C++ | 314 | 107 | 1 092 | 1 249 | 1 046 | 223 | 299 | 994 | 804 | 1 781 | 35,2 | 489 |
| Swift | 284 | 97,4 | 1 080 | 1 223 | 1 011 | 224 | 284 | 986 | 810 | 1 831 | 31,7 | 505 |
| D | 283 | 98,6 | 1 095 | 1 271 | 1 083 | 213 | 272 | 921 | 799 | 2 039 | 37,6 | 488 |
| Fortran | 270 | 94,5 | 1 305 | 1 282 | **953** | 228 | 291 | 864 | 777 | 1 963 | 31,9 | 491 |
| Chapel | 326 | 102 | 1 025 | 1 237 | 1 055 | 228 | 270 | 945 | 818 | 1 667 | 34,3 | 537 |
| Mojo | 274 | 124 | 1 230 | 1 216 | 1 035 | 214 | **251** | 997 | 907 | 1 734 | 39,3 | 500 |
| Nim | 276 | 96,2 | 1 138 | 1 267 | 1 071 | 229 | 275 | 948 | 737 | 1 933 | 42,9 | **474** |
| Rust | 288 | 111 | 1 070 | 1 231 | 1 099 | 229 | 252 | 1 007 | 689 | 1 796 | 33,9 | 612 |
| Zig | 268 | 97,8 | 1 009 | 1 294 | 1 155 | 216 | 318 | 955 | 840 | 1 834 | 36,3 | 590 |
| Ada | 268 | 120 | 1 288 | 1 249 | 1 044 | **209** | 286 | 838 | 842 | 1 830 | 41,3 | 520 |
| Julia | 295 | 108 | 1 252 | 1 212 | 1 063 | 220 | 270 | 947 | 602 | 1 838 | 41,0 | 638 |
| Haskell | 399 | 96,1 | 1 222 | 1 310 | 997 | 250 | 342 | 1 071 | 666 | 1 983 | 46,5 | 1 949 |
| Go | 345 | 118 | 1 270 | 1 385 | 1 246 | 270 | 310 | 962 | 647 | 2 180 | 42,1 | 3 478 |
| C# | 411 | 113 | 1 418 | 1 563 | 1 115 | 278 | 288 | 1 005 | 898 | 1 910 | 39,3 | 3 085 |
| Java | 394 | **93,7** | 1 180 | 1 551 | 1 270 | 288 | 364 | 1 077 | 666 | 2 171 | 47,9 | 2 394 |
| OxCaml | 435 | 135 | 1 487 | 1 683 | 1 218 | 292 | 399 | 1 203 | 905 | 2 651 | 48,7 | 4 065 |
| *DuckDB* | *973* | *236* | *2 533* | *2 849* | *2 895* | *514* | *367* | *1 028* | *801* | *1 780* | *41,0* | *14 806* |
| *ClickHouse* | *4 393* | *1 625* | *5 535* | *2 874* | *3 027* | *123* | *487* | *814* | *1 097* | *2 416* | *89,0* | *28 592* |
| *FAISS* |  |  |  |  |  |  |  |  |  |  |  | *5 039* |

## Temps rapporté à C : niveau portable, 4 fils

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Plus grand écart |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Pascal | 0,90 | 1,01 | 0,97 | 0,97 | 0,91 | 0,98 | 1,01 | 0,89 | 1,01 | 0,95 | 0,90 | 1,06 | 0,96 | VK : 1,06 |
| C3 | 0,99 | 0,98 | 0,98 | 1,02 | 1,00 | 1,00 | 1,02 | 1,05 | 0,93 | 0,95 | 0,81 | 1,00 | 0,98 | C16 : 1,05 |
| Odin | 0,83 | 1,03 | 0,95 | 1,07 | 0,96 | 0,95 | 1,10 | 1,07 | 0,86 | 0,99 | 0,97 | 1,04 | 0,98 | C12 : 1,10 |
| C | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 |  |
| C++ | 1,01 | 1,01 | 0,95 | 0,97 | 0,98 | 1,00 | 1,00 | 1,09 | 1,04 | 1,05 | 0,95 | 1,01 | 1,00 | C16 : 1,09 |
| Swift | 1,05 | 1,07 | 0,96 | 0,96 | 0,98 | 1,01 | 1,06 | 1,05 | 1,08 | 0,95 | 0,86 | 1,04 | 1,00 | C20 : 1,08 |
| D | 0,96 | 1,13 | 0,97 | 0,96 | 1,03 | 1,00 | 1,06 | 1,10 | 0,94 | 1,08 | 0,89 | 0,99 | 1,01 | T6 : 1,13 |
| Fortran | 1,01 | 1,04 | 1,10 | 0,95 | 0,89 | 1,00 | 1,09 | 0,92 | 0,95 | 1,12 | 1,03 | 1,02 | 1,01 | C33 : 1,12 |
| Chapel | 1,12 | 1,08 | 0,91 | 0,94 | 1,05 | 1,17 | 0,99 | 1,06 | 0,96 | 1,04 | 0,88 | 1,05 | 1,02 | C4 : 1,17 |
| Mojo | 1,01 | 1,26 | 0,94 | 1,04 | 0,94 | 0,99 | 1,08 | 1,02 | 0,86 | 1,01 | 1,08 | 1,04 | 1,02 | T6 : 1,26 |
| Nim | 1,02 | 1,09 | 0,99 | 1,03 | 0,98 | 1,15 | 1,02 | 1,17 | 0,98 | 1,06 | 0,89 | 1,07 | 1,04 | C16 : 1,17 |
| Rust | 0,95 | 1,15 | 1,01 | 1,02 | 1,00 | 1,02 | 0,98 | 1,16 | 0,96 | 1,07 | 0,99 | 1,31 | 1,05 | VK : 1,31 |
| Zig | 0,99 | 1,01 | 1,04 | 1,00 | 1,08 | 1,05 | 1,02 | 1,06 | 0,90 | 1,21 | 0,98 | 1,30 | 1,05 | VK : 1,30 |
| Ada | 1,11 | 1,30 | 1,03 | 0,99 | 1,01 | 1,09 | 1,09 | 0,92 | 1,03 | 0,98 | 1,08 | 1,05 | 1,05 | T6 : 1,30 |
| Julia | 1,13 | 1,20 | 1,05 | 0,99 | 0,97 | 1,00 | 1,07 | 1,14 | 0,99 | 1,01 | 1,28 | 1,07 | 1,07 | C36 : 1,28 |
| Haskell | 1,66 | 0,93 | 1,04 | 1,09 | 0,96 | 1,14 | 1,36 | 1,30 | 0,75 | 1,19 | 1,08 | 4,86 | 1,26 | VK : 4,86 |
| Go | 1,36 | 1,28 | 1,14 | 1,07 | 1,06 | 1,14 | 1,16 | 1,09 | 0,79 | 1,21 | 1,12 | 6,17 | 1,29 | VK : 6,17 |
| C# | 1,37 | 1,01 | 1,17 | 1,23 | 1,06 | 1,26 | 1,11 | 1,16 | 0,97 | 1,00 | 0,97 | 7,03 | 1,30 | VK : 7,03 |
| Java | 1,37 | 1,12 | 1,16 | 1,37 | 1,18 | 1,34 | 1,32 | 1,20 | 0,70 | 1,24 | 1,29 | 5,41 | 1,35 | VK : 5,41 |
| OxCaml | 1,67 | 1,49 | 1,34 | 1,32 | 1,16 | 1,26 | 1,64 | 1,34 | 1,05 | 1,46 | 1,41 | 7,90 | 1,58 | VK : 7,90 |

## Temps rapporté à C : niveau portable, 1 fil

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Plus grand écart |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Pascal | 1,00 | 1,02 | 0,78 | 1,07 | 0,87 | 1,09 | 0,98 | 0,84 | 0,88 | 0,82 | 0,91 | 1,01 | 0,93 | C4 : 1,09 |
| C3 | 1,04 | 1,01 | 0,94 | 0,98 | 0,94 | 1,02 | 1,09 | 1,13 | 0,94 | 0,94 | 1,05 | 0,97 | 1,00 | C16 : 1,13 |
| Odin | 1,00 | 1,10 | 0,94 | 1,02 | 0,92 | 1,01 | 1,07 | 1,00 | 0,71 | 0,93 | 1,16 | 0,99 | 0,98 | C36 : 1,16 |
| C | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 |  |
| C++ | 1,27 | 1,08 | 0,91 | 1,08 | 0,94 | 1,05 | 1,11 | 1,13 | 1,06 | 0,90 | 1,02 | 0,96 | 1,04 | T1 : 1,27 |
| Swift | 1,15 | 0,99 | 0,90 | 1,05 | 0,91 | 1,05 | 1,06 | 1,12 | 1,06 | 0,93 | 0,92 | 0,99 | 1,01 | T1 : 1,15 |
| D | 1,15 | 1,00 | 0,91 | 1,10 | 0,97 | 1,00 | 1,01 | 1,05 | 1,05 | 1,03 | 1,09 | 0,95 | 1,02 | T1 : 1,15 |
| Fortran | 1,10 | 0,96 | 1,08 | 1,11 | 0,86 | 1,07 | 1,09 | 0,98 | 1,02 | 0,99 | 0,92 | 0,96 | 1,01 | T18 : 1,11 |
| Chapel | 1,32 | 1,03 | 0,85 | 1,07 | 0,95 | 1,07 | 1,01 | 1,07 | 1,08 | 0,84 | 0,99 | 1,05 | 1,02 | T1 : 1,32 |
| Mojo | 1,11 | 1,25 | 1,02 | 1,05 | 0,93 | 1,00 | 0,94 | 1,13 | 1,19 | 0,88 | 1,14 | 0,98 | 1,05 | T6 : 1,25 |
| Nim | 1,12 | 0,97 | 0,94 | 1,09 | 0,96 | 1,08 | 1,03 | 1,08 | 0,97 | 0,98 | 1,24 | 0,93 | 1,03 | C36 : 1,24 |
| Rust | 1,17 | 1,13 | 0,89 | 1,06 | 0,99 | 1,07 | 0,94 | 1,15 | 0,91 | 0,91 | 0,98 | 1,20 | 1,03 | VK : 1,20 |
| Zig | 1,09 | 0,99 | 0,84 | 1,12 | 1,04 | 1,01 | 1,19 | 1,09 | 1,10 | 0,93 | 1,05 | 1,15 | 1,04 | C12 : 1,19 |
| Ada | 1,09 | 1,21 | 1,07 | 1,08 | 0,94 | 0,98 | 1,06 | 0,95 | 1,11 | 0,93 | 1,20 | 1,02 | 1,05 | T6 : 1,21 |
| Julia | 1,20 | 1,10 | 1,04 | 1,04 | 0,95 | 1,03 | 1,01 | 1,08 | 0,79 | 0,93 | 1,19 | 1,25 | 1,04 | VK : 1,25 |
| Haskell | 1,62 | 0,97 | 1,01 | 1,13 | 0,89 | 1,17 | 1,27 | 1,22 | 0,88 | 1,00 | 1,35 | 3,81 | 1,24 | VK : 3,81 |
| Go | 1,40 | 1,20 | 1,05 | 1,19 | 1,12 | 1,27 | 1,16 | 1,09 | 0,85 | 1,10 | 1,22 | 6,81 | 1,33 | VK : 6,81 |
| C# | 1,67 | 1,15 | 1,17 | 1,35 | 1,00 | 1,30 | 1,07 | 1,14 | 1,18 | 0,97 | 1,14 | 6,04 | 1,35 | VK : 6,04 |
| Java | 1,60 | 0,95 | 0,98 | 1,34 | 1,14 | 1,35 | 1,35 | 1,22 | 0,88 | 1,10 | 1,39 | 4,69 | 1,33 | VK : 4,69 |
| OxCaml | 1,77 | 1,36 | 1,23 | 1,45 | 1,09 | 1,37 | 1,49 | 1,37 | 1,19 | 1,34 | 1,41 | 7,96 | 1,58 | VK : 7,96 |

## Niveau spécialisé et fils

Moyennes géométriques, sur les douze requêtes, des rapports de temps.

| Langage | Portable / spécialisé, 4 fils | Portable / spécialisé, 1 fil | Un fil / 4 fils, portable | Spécialisé, 4 fils, rapporté à C |
|---|---:|---:|---:|---:|
| Pascal |  |  | 3,81 |  |
| C3 | 1,21 | 1,30 | 4,04 | 1,12 |
| Odin | 1,38 | 1,33 | 3,92 | 0,98 |
| C | 1,38 | 1,43 | 3,93 | 1,00 |
| C++ | 1,42 | 1,44 | 4,06 | 0,97 |
| Swift | 1,40 | 1,44 | 3,94 | 0,99 |
| D | 1,41 | 1,48 | 4,00 | 0,99 |
| Fortran |  |  | 3,93 |  |
| Chapel | 1,48 | 1,48 | 3,94 | 0,95 |
| Mojo | 1,41 | 1,43 | 4,03 | 1,00 |
| Nim | 1,45 | 1,46 | 3,90 | 0,99 |
| Rust | 1,46 | 1,41 | 3,85 | 0,99 |
| Zig | 1,46 | 1,44 | 3,91 | 0,99 |
| Ada | 1,46 | 1,46 | 3,91 | 0,99 |
| Julia | 1,43 | 1,45 | 3,83 | 1,03 |
| Haskell | 1,26 | 1,19 | 3,87 | 1,38 |
| Go | 1,39 | 1,43 | 4,03 | 1,28 |
| C# | 1,62 | 1,70 | 4,10 | 1,11 |
| Java | 1,29 | 1,30 | 3,88 | 1,45 |
| OxCaml | 1,55 | 1,55 | 3,92 | 1,40 |

## Mémoire

Mio, niveau portable, 4 fils. Mémoire de travail : mémoire de pointe du processus moins sa mémoire de départ (colonnes chargées, fils créés) ; son maximum sur les douze requêtes, et la requête où il est atteint. Surcoût de départ : médiane, sur les douze requêtes, de la mémoire de départ moins celle de C.

| Langage | Mémoire de travail, maximum | Requête | Rapportée à C | Surcoût de départ |
|---|---:|---|---:|---:|
| Pascal | 1 682 | C33 | 0,98 | 1 |
| C3 | 1 699 | C33 | 0,99 | 0 |
| Odin | 1 745 | C33 | 1,01 | 0 |
| C | 1 721 | C33 | 1,00 | 0 |
| C++ | 1 753 | C16 | 1,06 | 2 |
| Swift | 1 746 | C16 | 1,06 | 15 |
| D | 1 709 | C33 | 0,99 | 1 |
| Fortran | 1 647 | C33 | 0,96 | 1 |
| Chapel | 1 681 | C33 | 0,98 | 5 |
| Mojo | 1 738 | C33 | 1,01 | 8 |
| Nim | 1 689 | C16 | 1,02 | 0 |
| Rust | 1 715 | C16 | 1,04 | 9 |
| Zig | 1 850 | C33 | 1,08 | 6 |
| Ada | 1 681 | C16 | 1,02 | 1 |
| Julia | 1 820 | C33 | 1,06 | 293 |
| Haskell | 1 731 | C33 | 1,01 | 3 |
| Go | 1 696 | C16 | 1,03 | 0 |
| C# | 1 842 | C16 | 1,11 | 32 |
| Java | 1 755 | C33 | 1,02 | 74 |
| OxCaml | 1 693 | C33 | 0,98 | 10 |

## Ce que VK change

Sans VK : la note et le rang sur les onze autres requêtes, niveau portable, 4 fils. Temps de VK rapporté à celui de C, au même niveau et au même nombre de fils.

| Langage | Rang | Rang sans VK | Débit sans VK | Temps rapporté au premier, sans VK | VK, portable, 4 fils | VK, portable, 1 fil | VK, spécialisé, 4 fils | VK, spécialisé, 1 fil |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Pascal | 1 | 1 | 312 | 1,00 | 1,06 | 1,01 |  |  |
| C3 | 2 | 2 | 306 | 1,02 | 1,00 | 0,97 | 0,98 | 1,06 |
| Odin | 3 | 3 | 305 | 1,02 | 1,04 | 0,99 | 1,01 | 1,08 |
| C | 4 | 4 | 298 | 1,05 | 1,00 | 1,00 | 1,00 | 1,00 |
| C++ | 5 | 6 | 297 | 1,05 | 1,01 | 0,96 | 0,98 | 1,05 |
| Swift | 6 | 5 | 298 | 1,05 | 1,04 | 0,99 | 1,07 | 1,13 |
| D | 7 | 8 | 296 | 1,05 | 0,99 | 0,95 | 1,06 | 1,06 |
| Fortran | 8 | 7 | 296 | 1,05 | 1,02 | 0,96 |  |  |
| Chapel | 9 | 9 | 294 | 1,06 | 1,05 | 1,05 | 0,97 | 1,06 |
| Mojo | 10 | 10 | 293 | 1,06 | 1,04 | 0,98 | 0,99 | 1,15 |
| Nim | 11 | 13 | 289 | 1,08 | 1,07 | 0,93 | 0,99 | 1,02 |
| Rust | 12 | 11 | 291 | 1,07 | 1,31 | 1,20 | 1,04 | 1,16 |
| Zig | 13 | 12 | 290 | 1,08 | 1,30 | 1,15 | 1,03 | 1,15 |
| Ada | 14 | 14 | 283 | 1,10 | 1,05 | 1,02 | 1,04 | 1,12 |
| Julia | 15 | 15 | 278 | 1,12 | 1,07 | 1,25 | 1,07 | 1,12 |
| Haskell | 16 | 17 | 268 | 1,17 | 4,86 | 3,81 | 1,06 | 1,15 |
| Go | 17 | 18 | 266 | 1,17 | 6,17 | 6,81 | 1,40 | 1,35 |
| C# | 18 | 16 | 268 | 1,16 | 7,03 | 6,04 | 1,20 | 1,26 |
| Java | 19 | 19 | 250 | 1,25 | 5,41 | 4,69 | 1,24 | 1,61 |
| OxCaml | 20 | 20 | 219 | 1,43 | 7,90 | 7,96 | 1,78 | 1,67 |

## Première exécution et démarrage

Niveau portable, 4 fils. Première exécution : temps de la première exécution du processus rapporté à son temps à chaud, médiane des passes ; moyenne géométrique des douze requêtes, et la pire. Démarrage : durée du processus moins la somme de ses exécutions (lancement, chargement des colonnes, création des fils, arrêt), médiane des passes ; moyenne géométrique des douze requêtes.

| Langage | Première exécution / temps à chaud | Pire requête | Démarrage, ms | Rapporté à C |
|---|---:|---|---:|---:|
| Pascal | 1,17 | C36 : 1,99 | 142 | 1,01 |
| C3 | 1,16 | C36 : 2,33 | 135 | 0,96 |
| Odin | 1,17 | C36 : 2,21 | 141 | 1,00 |
| C | 1,14 | C36 : 1,96 | 140 | 1,00 |
| C++ | 1,16 | C36 : 2,05 | 146 | 1,04 |
| Swift | 1,17 | C36 : 2,06 | 159 | 1,13 |
| D | 1,17 | C36 : 2,28 | 146 | 1,04 |
| Fortran | 1,16 | C36 : 2,14 | 146 | 1,04 |
| Chapel | 1,16 | C36 : 2,19 | 161 | 1,14 |
| Mojo | 1,18 | C36 : 2,33 | 158 | 1,13 |
| Nim | 1,17 | C36 : 2,22 | 148 | 1,06 |
| Rust | 1,14 | C36 : 2,09 | 144 | 1,03 |
| Zig | 1,15 | C36 : 1,93 | 139 | 0,99 |
| Ada | 1,16 | C36 : 2,01 | 159 | 1,14 |
| Julia | 13,32 | C36 : 182,29 | 2 337 | 16,66 |
| Haskell | 1,18 | C36 : 2,33 | 160 | 1,14 |
| Go | 1,19 | C36 : 2,29 | 141 | 1,01 |
| C# | 1,64 | C36 : 5,26 | 194 | 1,38 |
| Java | 3,57 | C36 : 27,98 | 350 | 2,49 |
| OxCaml | 1,15 | C36 : 1,89 | 172 | 1,22 |

## Repère : DuckDB, ClickHouse et, pour VK, FAISS

Rapport du meilleur temps écrit à la main (tous langages, tous niveaux) au meilleur des deux moteurs (des trois repères pour VK) ; critère de la section 11 : au plus 2.

| Requête | 1 fil : meilleur écrit à la main | meilleur moteur | rapport | 4 fils : meilleur écrit à la main | meilleur moteur | rapport |
|---|---|---|---:|---|---|---:|
| T1 | C3, spécialisé : 158,5 ms | DuckDB : 973,4 ms | 0,16 | Chapel, spécialisé : 42,5 ms | DuckDB : 235,9 ms | 0,18 |
| T6 | C++, spécialisé : 44,1 ms | DuckDB : 236,0 ms | 0,19 | C, spécialisé : 12,3 ms | DuckDB : 62,1 ms | 0,20 |
| T9 | D, spécialisé : 777,5 ms | DuckDB : 2 532,7 ms | 0,31 | Chapel, spécialisé : 199,1 ms | DuckDB : 721,9 ms | 0,28 |
| T18 | D, spécialisé : 924,9 ms | DuckDB : 2 849,0 ms | 0,32 | Odin, spécialisé : 244,5 ms | DuckDB : 571,5 ms | 0,43 |
| TS | Mojo, spécialisé : 908,4 ms | DuckDB : 2 895,4 ms | 0,31 | Mojo, spécialisé : 221,2 ms | DuckDB : 842,1 ms | 0,26 |
| C4 | Ada, spécialisé : 172,5 ms | ClickHouse : 123,0 ms | 1,40 | Zig, spécialisé : 46,8 ms | ClickHouse : 36,5 ms | 1,28 |
| C12 | Chapel, spécialisé : 198,7 ms | DuckDB : 366,9 ms | 0,54 | Swift, spécialisé : 53,6 ms | ClickHouse : 116,0 ms | 0,46 |
| C16 | Ada, spécialisé : 683,4 ms | ClickHouse : 814,0 ms | 0,84 | Ada, spécialisé : 189,5 ms | ClickHouse : 182,0 ms | 1,04 |
| C20 | C3, spécialisé : 129,0 ms | DuckDB : 801,2 ms | 0,16 | Ada, spécialisé : 37,4 ms | DuckDB : 200,8 ms | 0,19 |
| C33 | D, spécialisé : 1 334,4 ms | DuckDB : 1 779,9 ms | 0,75 | Odin, spécialisé : 396,6 ms | DuckDB : 526,4 ms | 0,75 |
| C36 | Chapel, spécialisé : 26,2 ms | DuckDB : 41,0 ms | 0,64 | C++, spécialisé : 6,6 ms | DuckDB : 18,0 ms | 0,37 |
| VK | C, spécialisé : 410,3 ms | FAISS : 5 038,7 ms | 0,08 | Chapel, spécialisé : 106,5 ms | FAISS : 1 397,4 ms | 0,08 |

Pire rapport : 1,40 ; critère satisfait.

## Mesure

3 848 processus retenus sur 962 cellules, passes : 5 à 4 fils, 3 à 1 fil ; 0 en échec, 0 refaits pour vol de temps. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : à 4 fils, médiane 20,7 %, neuvième décile 36,0 %, maximum 62,3 % ; à 1 fil, médiane 15,3 %, neuvième décile 33,2 %, maximum 77,6 %. Part de la variance entre passes commune au groupe (les cellules du niveau portable d'une requête, mesurées dans la même passe) : 50 % à 4 fils ; 40 % à 1 fil. Machine(s) : 58 (6/173/1, démarrage 430b5459).

Cellules encore en train d'accélérer pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes ; au moins 1,25) : Julia, spécialisé, 1 fil, C20 : 1,36 ; Chapel, portable, 1 fil, T1 : 1,36 ; OxCaml, spécialisé, 1 fil, C20 : 1,27.
