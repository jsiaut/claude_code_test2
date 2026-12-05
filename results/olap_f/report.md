# Campagne olap_f : analyse

*Écrit par `olap/tools/analyze.py` ; 20000 variantes, graine 7. Ne pas modifier à la main.*

## Classement : niveau portable, 4 fils

Débit en millions de lignes par seconde : moyenne géométrique des douze requêtes. Rang au meilleur niveau : celui du second classement, plus bas, où chaque langage est pris à son niveau spécialisé s'il en a un. Rang plausible : ce que déplacent le tirage des passes et celui des poids, pas la qualité d'un portage ni le choix d'une chaîne de compilation.

| Rang | Rang au meilleur niveau | Langage | Débit, portable, 4 fils | Temps rapporté au premier | Rang plausible | Devance le suivant | Étage | Portable, 1 fil | Spécialisé, 4 fils | Spécialisé, 1 fil |
|---:|---:|---|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | 9 | Odin | 325 | 1,00 | 1 à 6 | 46 % | 1 | 81 | 426 | 111 |
| 2 | 13 | C3 | 323 | 1,01 | 1 à 5 | 48 % | 1 | 82 | 401 | 104 |
| 3 | 5 | C | 322 | 1,01 | 1 à 4 | 66 % | 1 | 81 | 433 | 113 |
| 4 | 3 | C++ | 321 | 1,01 | 1 à 5 | 90 % | 1 | 83 | 436 | 111 |
| 5 | 2 | D | 317 | 1,03 | 3 à 7 | 86 % | 1 | 81 | 439 | 111 |
| 6 | 4 | Swift | 315 | 1,03 | 5 à 10 | 64 % | 1 | 79 | 434 | 111 |
| 7 | 8 | Mojo | 314 | 1,04 | 5 à 11 | 59 % | 1 | 80 | 428 | 110 |
| 8 | 1 | Chapel | 311 | 1,04 | 5 à 11 | 56 % | 1 | 78 | 448 | 114 |
| 9 | 15 | Fortran | 311 | 1,04 | 6 à 11 | 65 % | 1 | 77 |  |  |
| 10 | 6 | Rust | 310 | 1,05 | 7 à 12 | 43 % | 1 | 77 | 433 | 111 |
| 11 | 7 | Nim | 309 | 1,05 | 7 à 12 | 97 % | 1 | 78 | 428 | 111 |
| 12 | 11 | Ada | 304 | 1,07 | 11 à 14 | 29 % | 1 | 76 | 414 | 108 |
| 13 | 10 | Zig | 304 | 1,07 | 11 à 13 | 93 % | 1 | 76 | 424 | 111 |
| 14 | 12 | Julia | 298 | 1,09 | 13 à 14 | 100 % | 1 | 78 | 411 | 110 |
| 15 | 19 | Haskell | 252 | 1,29 | 15 à 15 | 100 % | 2 | 64 | 292 | 73 |
| 16 | 14 | C# | 227 | 1,43 | 16 à 16 | 100 % | 3 | 58 | 365 | 96 |
| 17 | 16 | Go | 217 | 1,50 | 17 à 17 | 100 % | 4 | 55 | 303 | 78 |
| 18 | 20 | Pascal | 205 | 1,59 | 18 à 19 | 93 % | 5 | 52 |  |  |
| 19 | 18 | Java | 197 | 1,65 | 18 à 19 | 97 % | 5 | 53 | 293 | 78 |
| 20 | 17 | OxCaml | 188 | 1,72 | 20 à 20 |  | 6 | 47 | 294 | 76 |
| | | *DuckDB* | *119* | | | | | *34* | | |
| | | *ClickHouse* | *84* | | | | | *22* | | |

Marches (chaque langage au-dessus devance chaque langage au-dessous dans 95 % des variantes au moins) : entre Julia et Haskell ; entre Haskell et C# ; entre C# et Go ; entre Go et Pascal ; entre Java et OxCaml.

Paires les moins départagées de l'ordre publié (le premier devance le second dans la part indiquée des variantes) : Ada et Zig, 29 % ; Rust et Nim, 43 % ; Odin et C, 44 % ; Odin et C3, 46 % ; C3 et C, 48 %.

## Classement au meilleur niveau disponible : 4 fils

À côté de la note : le niveau spécialisé quand le langage en a un, le portable sinon ; mêmes variantes. Les niveaux spécialisés n'ont pas la même étendue partout : ce classement ne remplace pas celui de la note.

| Rang | Langage | Niveau | Débit, 4 fils | Temps rapporté au premier | Rang plausible | Rang de la note |
|---:|---|---|---:|---:|---|---:|
| 1 | Chapel | spécialisé | 448 | 1,00 | 1 à 1 | 8 |
| 2 | D | spécialisé | 439 | 1,02 | 2 à 7 | 5 |
| 3 | C++ | spécialisé | 436 | 1,03 | 2 à 7 | 4 |
| 4 | Swift | spécialisé | 434 | 1,03 | 2 à 8 | 6 |
| 5 | C | spécialisé | 433 | 1,04 | 3 à 9 | 3 |
| 6 | Rust | spécialisé | 433 | 1,04 | 2 à 8 | 10 |
| 7 | Nim | spécialisé | 428 | 1,05 | 3 à 10 | 11 |
| 8 | Mojo | spécialisé | 428 | 1,05 | 5 à 10 | 7 |
| 9 | Odin | spécialisé | 426 | 1,05 | 5 à 10 | 1 |
| 10 | Zig | spécialisé | 424 | 1,06 | 5 à 10 | 13 |
| 11 | Ada | spécialisé | 414 | 1,08 | 11 à 12 | 12 |
| 12 | Julia | spécialisé | 411 | 1,09 | 11 à 12 | 14 |
| 13 | C3 | spécialisé | 401 | 1,12 | 12 à 13 | 2 |
| 14 | C# | spécialisé | 365 | 1,23 | 14 à 14 | 16 |
| 15 | Fortran | portable | 311 | 1,44 | 15 à 16 | 9 |
| 16 | Go | spécialisé | 303 | 1,48 | 15 à 18 | 17 |
| 17 | OxCaml | spécialisé | 294 | 1,53 | 17 à 19 | 20 |
| 18 | Java | spécialisé | 293 | 1,53 | 16 à 19 | 19 |
| 19 | Haskell | spécialisé | 292 | 1,54 | 17 à 19 | 15 |
| 20 | Pascal | portable | 205 | 2,19 | 20 à 20 | 18 |

## Temps par requête : niveau portable, 4 fils

Millisecondes ; en gras, le meilleur temps écrit à la main.

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Odin | **70,5** | 27,3 | 282 | **319** | 285 | 60,2 | 66,8 | 237 | 164 | **437** | 7,0 | 151 |
| C3 | 73,9 | **25,0** | 284 | 328 | 287 | 63,3 | 65,6 | 235 | 180 | 437 | 6,9 | 149 |
| C | 71,1 | 26,6 | 284 | 332 | 289 | 58,6 | 65,0 | 241 | 186 | 446 | 7,0 | 146 |
| C++ | 76,4 | 25,9 | 291 | 331 | 286 | 58,7 | 64,2 | 247 | 176 | 457 | 7,4 | 138 |
| D | 74,0 | 29,4 | 282 | 332 | 292 | 59,5 | **62,1** | 249 | 182 | 482 | 7,2 | 142 |
| Swift | 80,3 | 27,7 | **275** | 334 | 282 | 61,5 | 63,2 | 255 | 200 | 449 | 6,7 | 150 |
| Mojo | 77,4 | 32,3 | 283 | 334 | 270 | 57,6 | 65,7 | 259 | 156 | 482 | 7,7 | 152 |
| Chapel | 91,0 | 28,4 | 286 | 340 | 300 | **56,7** | 65,4 | 240 | 190 | 449 | **6,7** | 158 |
| Fortran | 79,0 | 26,8 | 309 | 362 | **262** | 58,8 | 72,3 | 220 | 179 | 514 | 7,9 | 143 |
| Rust | 72,3 | 28,3 | 290 | 329 | 293 | 58,4 | 65,3 | 245 | 199 | 479 | 7,4 | 167 |
| Nim | 80,4 | 27,9 | 293 | 369 | 284 | 60,8 | 70,3 | 253 | 182 | 486 | 7,3 | **135** |
| Ada | 78,2 | 35,4 | 290 | 339 | 291 | 60,9 | 69,8 | **213** | 198 | 461 | 7,6 | 158 |
| Zig | 77,4 | 28,1 | 290 | 346 | 312 | 60,2 | 72,0 | 229 | 192 | 512 | 7,2 | 169 |
| Julia | 86,7 | 31,5 | 303 | 340 | 277 | 62,3 | 68,7 | 254 | 177 | 480 | 9,1 | 156 |
| Haskell | 130 | 25,9 | 299 | 371 | 286 | 67,0 | 91,9 | 295 | **148** | 549 | 8,8 | 534 |
| C# | 135 | 35,7 | 329 | 422 | 312 | 76,8 | 75,2 | 258 | 204 | 458 | 7,7 | 1 190 |
| Go | 128 | 33,3 | 334 | 467 | 328 | 86,4 | 85,5 | 260 | 163 | 596 | 9,3 | 1 213 |
| Pascal | 129 | 37,4 | 348 | 444 | 378 | 74,3 | 98,8 | 277 | 194 | 592 | 10,5 | 1 321 |
| Java | 210 | 43,1 | 374 | 464 | 360 | 74,9 | 86,3 | 273 | 155 | 609 | 14,9 | 1 029 |
| OxCaml | 158 | 46,0 | 395 | 472 | 367 | 74,9 | 102 | 312 | 221 | 671 | 10,6 | 1 347 |
| *DuckDB* | *257* | *70,6* | *802* | *642* | *829* | *110* | *123* | *359* | *240* | *617* | *18,0* | *6 031* |
| *ClickHouse* | *1 185* | *510* | *1 445* | *811* | *1 113* | *41,0* | *114* | *183* | *364* | *648* | *30,0* | *8 586* |
| *FAISS* |  |  |  |  |  |  |  |  |  |  |  | *1 227* |

## Temps par requête : niveau portable, 1 fil

Millisecondes ; en gras, le meilleur temps écrit à la main.

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Odin | **263** | 99,6 | 1 078 | 1 290 | 1 108 | 239 | 265 | 1 012 | 660 | 1 877 | 32,1 | 576 |
| C3 | 287 | 96,1 | 1 113 | 1 280 | 1 157 | 244 | 261 | 987 | 671 | **1 735** | 31,8 | 520 |
| C | 292 | 96,3 | 1 074 | 1 346 | 1 171 | 233 | 263 | 953 | 724 | 1 809 | 29,9 | 533 |
| C++ | 299 | 96,7 | 1 167 | 1 305 | 1 162 | 233 | 250 | 928 | 588 | 1 809 | 28,6 | 533 |
| D | 274 | 113 | **1 071** | 1 294 | 1 179 | 237 | 265 | 944 | 734 | 1 844 | **28,2** | 577 |
| Swift | 335 | 101 | 1 105 | 1 349 | 1 164 | 247 | **238** | 978 | 812 | 1 831 | 29,3 | 564 |
| Mojo | 300 | 118 | 1 130 | 1 312 | 1 116 | 232 | 263 | 963 | 654 | 1 791 | 31,3 | 592 |
| Chapel | 343 | 106 | 1 074 | 1 342 | 1 231 | **230** | 260 | 954 | 718 | 1 806 | 32,3 | 593 |
| Fortran | 313 | 107 | 1 241 | 1 395 | **1 060** | 243 | 294 | 931 | 714 | 2 099 | 32,8 | 591 |
| Rust | 304 | 111 | 1 097 | **1 279** | 1 168 | 237 | 263 | 985 | 703 | 1 894 | 35,7 | 656 |
| Nim | 301 | 110 | 1 133 | 1 438 | 1 145 | 258 | 271 | 1 002 | 709 | 1 913 | 31,8 | **508** |
| Ada | 299 | 131 | 1 129 | 1 383 | 1 154 | 237 | 283 | **866** | 805 | 2 013 | 33,2 | 596 |
| Zig | 323 | 105 | 1 204 | 1 362 | 1 201 | 246 | 275 | 876 | 828 | 2 039 | 33,8 | 617 |
| Julia | 337 | 119 | 1 160 | 1 297 | 1 144 | 239 | 262 | 1 045 | 605 | 1 897 | 32,7 | 594 |
| Haskell | 462 | **92,6** | 1 185 | 1 487 | 1 133 | 271 | 343 | 1 158 | **574** | 2 281 | 42,3 | 2 028 |
| C# | 504 | 140 | 1 279 | 1 600 | 1 173 | 294 | 293 | 1 037 | 811 | 1 944 | 31,3 | 4 707 |
| Go | 480 | 125 | 1 314 | 1 763 | 1 318 | 351 | 334 | 1 072 | 647 | 2 462 | 41,7 | 4 457 |
| Pascal | 501 | 146 | 1 364 | 1 808 | 1 501 | 283 | 375 | 1 143 | 712 | 2 313 | 49,0 | 5 192 |
| Java | 815 | 163 | 1 332 | 1 693 | 1 345 | 309 | 344 | 1 058 | 606 | 2 367 | 44,5 | 3 754 |
| OxCaml | 605 | 180 | 1 534 | 1 872 | 1 476 | 288 | 397 | 1 244 | 886 | 2 755 | 48,9 | 5 447 |
| *DuckDB* | *1 004* | *250* | *2 998* | *3 379* | *3 152* | *539* | *402* | *1 109* | *850* | *2 100* | *44,0* | *15 408* |
| *ClickHouse* | *4 345* | *1 857* | *5 524* | *3 223* | *3 395* | *138* | *494* | *978* | *1 384* | *2 680* | *90,0* | *30 508* |
| *FAISS* |  |  |  |  |  |  |  |  |  |  |  | *4 988* |

## Temps rapporté à C : niveau portable, 4 fils

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Plus grand écart |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Odin | 0,99 | 1,03 | 0,99 | 0,96 | 0,99 | 1,03 | 1,03 | 0,98 | 0,88 | 0,98 | 1,00 | 1,04 | 0,99 | VK : 1,04 |
| C3 | 1,04 | 0,94 | 1,00 | 0,99 | 0,99 | 1,08 | 1,01 | 0,97 | 0,97 | 0,98 | 0,98 | 1,02 | 1,00 | C4 : 1,08 |
| C | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 |  |
| C++ | 1,07 | 0,97 | 1,02 | 1,00 | 0,99 | 1,00 | 0,99 | 1,02 | 0,95 | 1,03 | 1,05 | 0,95 | 1,00 | T1 : 1,07 |
| D | 1,04 | 1,11 | 0,99 | 1,00 | 1,01 | 1,02 | 0,95 | 1,03 | 0,98 | 1,08 | 1,02 | 0,98 | 1,02 | T6 : 1,11 |
| Swift | 1,13 | 1,04 | 0,97 | 1,01 | 0,98 | 1,05 | 0,97 | 1,06 | 1,08 | 1,01 | 0,95 | 1,03 | 1,02 | T1 : 1,13 |
| Mojo | 1,09 | 1,21 | 1,00 | 1,01 | 0,94 | 0,98 | 1,01 | 1,07 | 0,84 | 1,08 | 1,09 | 1,04 | 1,03 | T6 : 1,21 |
| Chapel | 1,28 | 1,07 | 1,01 | 1,02 | 1,04 | 0,97 | 1,00 | 0,99 | 1,02 | 1,01 | 0,95 | 1,08 | 1,03 | T1 : 1,28 |
| Fortran | 1,11 | 1,01 | 1,09 | 1,09 | 0,91 | 1,00 | 1,11 | 0,91 | 0,96 | 1,15 | 1,12 | 0,98 | 1,03 | C33 : 1,15 |
| Rust | 1,02 | 1,06 | 1,02 | 0,99 | 1,01 | 1,00 | 1,00 | 1,02 | 1,07 | 1,07 | 1,05 | 1,14 | 1,04 | VK : 1,14 |
| Nim | 1,13 | 1,05 | 1,03 | 1,11 | 0,98 | 1,04 | 1,08 | 1,05 | 0,98 | 1,09 | 1,04 | 0,93 | 1,04 | T1 : 1,13 |
| Ada | 1,10 | 1,33 | 1,02 | 1,02 | 1,01 | 1,04 | 1,07 | 0,88 | 1,07 | 1,03 | 1,09 | 1,09 | 1,06 | T6 : 1,33 |
| Zig | 1,09 | 1,06 | 1,02 | 1,04 | 1,08 | 1,03 | 1,11 | 0,95 | 1,03 | 1,15 | 1,02 | 1,16 | 1,06 | VK : 1,16 |
| Julia | 1,22 | 1,19 | 1,07 | 1,03 | 0,96 | 1,06 | 1,06 | 1,05 | 0,95 | 1,08 | 1,30 | 1,07 | 1,08 | C36 : 1,30 |
| Haskell | 1,82 | 0,97 | 1,05 | 1,12 | 0,99 | 1,14 | 1,41 | 1,22 | 0,79 | 1,23 | 1,26 | 3,66 | 1,27 | VK : 3,66 |
| C# | 1,90 | 1,34 | 1,16 | 1,27 | 1,08 | 1,31 | 1,16 | 1,07 | 1,10 | 1,03 | 1,10 | 8,16 | 1,42 | VK : 8,16 |
| Go | 1,80 | 1,25 | 1,17 | 1,41 | 1,14 | 1,47 | 1,31 | 1,08 | 0,88 | 1,34 | 1,32 | 8,32 | 1,48 | VK : 8,32 |
| Pascal | 1,82 | 1,41 | 1,23 | 1,34 | 1,31 | 1,27 | 1,52 | 1,15 | 1,04 | 1,33 | 1,50 | 9,06 | 1,57 | VK : 9,06 |
| Java | 2,95 | 1,62 | 1,32 | 1,40 | 1,25 | 1,28 | 1,33 | 1,13 | 0,83 | 1,37 | 2,11 | 7,06 | 1,63 | VK : 7,06 |
| OxCaml | 2,22 | 1,73 | 1,39 | 1,42 | 1,27 | 1,28 | 1,56 | 1,29 | 1,19 | 1,51 | 1,50 | 9,24 | 1,71 | VK : 9,24 |

## Temps rapporté à C : niveau portable, 1 fil

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Plus grand écart |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Odin | 0,90 | 1,03 | 1,00 | 0,96 | 0,95 | 1,02 | 1,01 | 1,06 | 0,91 | 1,04 | 1,07 | 1,08 | 1,00 | VK : 1,08 |
| C3 | 0,98 | 1,00 | 1,04 | 0,95 | 0,99 | 1,05 | 0,99 | 1,04 | 0,93 | 0,96 | 1,07 | 0,98 | 1,00 | C36 : 1,07 |
| C | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 |  |
| C++ | 1,02 | 1,00 | 1,09 | 0,97 | 0,99 | 1,00 | 0,95 | 0,97 | 0,81 | 1,00 | 0,96 | 1,00 | 0,98 | T9 : 1,09 |
| D | 0,94 | 1,18 | 1,00 | 0,96 | 1,01 | 1,01 | 1,01 | 0,99 | 1,01 | 1,02 | 0,94 | 1,08 | 1,01 | T6 : 1,18 |
| Swift | 1,15 | 1,05 | 1,03 | 1,00 | 0,99 | 1,06 | 0,90 | 1,03 | 1,12 | 1,01 | 0,98 | 1,06 | 1,03 | T1 : 1,15 |
| Mojo | 1,03 | 1,23 | 1,05 | 0,97 | 0,95 | 0,99 | 1,00 | 1,01 | 0,90 | 0,99 | 1,05 | 1,11 | 1,02 | T6 : 1,23 |
| Chapel | 1,17 | 1,11 | 1,00 | 1,00 | 1,05 | 0,99 | 0,99 | 1,00 | 0,99 | 1,00 | 1,08 | 1,11 | 1,04 | T1 : 1,17 |
| Fortran | 1,07 | 1,11 | 1,16 | 1,04 | 0,91 | 1,04 | 1,12 | 0,98 | 0,99 | 1,16 | 1,10 | 1,11 | 1,06 | C33 : 1,16 |
| Rust | 1,04 | 1,15 | 1,02 | 0,95 | 1,00 | 1,02 | 1,00 | 1,03 | 0,97 | 1,05 | 1,19 | 1,23 | 1,05 | VK : 1,23 |
| Nim | 1,03 | 1,14 | 1,06 | 1,07 | 0,98 | 1,11 | 1,03 | 1,05 | 0,98 | 1,06 | 1,06 | 0,95 | 1,04 | T6 : 1,14 |
| Ada | 1,02 | 1,36 | 1,05 | 1,03 | 0,99 | 1,02 | 1,07 | 0,91 | 1,11 | 1,11 | 1,11 | 1,12 | 1,07 | T6 : 1,36 |
| Zig | 1,11 | 1,09 | 1,12 | 1,01 | 1,03 | 1,05 | 1,05 | 0,92 | 1,14 | 1,13 | 1,13 | 1,16 | 1,08 | VK : 1,16 |
| Julia | 1,15 | 1,24 | 1,08 | 0,96 | 0,98 | 1,02 | 0,99 | 1,10 | 0,83 | 1,05 | 1,09 | 1,12 | 1,05 | T6 : 1,24 |
| Haskell | 1,58 | 0,96 | 1,10 | 1,10 | 0,97 | 1,16 | 1,30 | 1,21 | 0,79 | 1,26 | 1,42 | 3,81 | 1,27 | VK : 3,81 |
| C# | 1,73 | 1,46 | 1,19 | 1,19 | 1,00 | 1,26 | 1,11 | 1,09 | 1,12 | 1,07 | 1,05 | 8,84 | 1,41 | VK : 8,84 |
| Go | 1,65 | 1,29 | 1,22 | 1,31 | 1,13 | 1,50 | 1,27 | 1,12 | 0,89 | 1,36 | 1,40 | 8,37 | 1,49 | VK : 8,37 |
| Pascal | 1,72 | 1,51 | 1,27 | 1,34 | 1,28 | 1,21 | 1,42 | 1,20 | 0,98 | 1,28 | 1,64 | 9,75 | 1,58 | VK : 9,75 |
| Java | 2,79 | 1,69 | 1,24 | 1,26 | 1,15 | 1,32 | 1,31 | 1,11 | 0,84 | 1,31 | 1,49 | 7,05 | 1,55 | VK : 7,05 |
| OxCaml | 2,07 | 1,87 | 1,43 | 1,39 | 1,26 | 1,23 | 1,51 | 1,30 | 1,22 | 1,52 | 1,64 | 10,22 | 1,73 | VK : 10,22 |

## Niveau spécialisé et fils

Moyennes géométriques, sur les douze requêtes, des rapports de temps.

| Langage | Portable / spécialisé, 4 fils | Portable / spécialisé, 1 fil | Un fil / 4 fils, portable | Spécialisé, 4 fils, rapporté à C |
|---|---:|---:|---:|---:|
| Odin | 1,31 | 1,37 | 3,99 | 1,02 |
| C3 | 1,24 | 1,27 | 3,94 | 1,08 |
| C | 1,35 | 1,38 | 3,95 | 1,00 |
| C++ | 1,36 | 1,34 | 3,86 | 0,99 |
| D | 1,39 | 1,38 | 3,93 | 0,99 |
| Swift | 1,38 | 1,40 | 3,98 | 1,00 |
| Mojo | 1,36 | 1,38 | 3,93 | 1,01 |
| Chapel | 1,44 | 1,45 | 3,97 | 0,97 |
| Fortran |  |  | 4,05 |  |
| Rust | 1,40 | 1,43 | 4,00 | 1,00 |
| Nim | 1,38 | 1,42 | 3,95 | 1,01 |
| Ada | 1,36 | 1,43 | 4,00 | 1,05 |
| Zig | 1,40 | 1,46 | 4,01 | 1,02 |
| Julia | 1,38 | 1,42 | 3,83 | 1,05 |
| Haskell | 1,16 | 1,15 | 3,94 | 1,48 |
| C# | 1,61 | 1,66 | 3,92 | 1,19 |
| Go | 1,40 | 1,41 | 3,96 | 1,43 |
| Pascal |  |  | 3,96 |  |
| Java | 1,49 | 1,48 | 3,74 | 1,48 |
| OxCaml | 1,56 | 1,61 | 4,01 | 1,47 |

## Mémoire

Mio, niveau portable, 4 fils. Mémoire de travail : mémoire de pointe du processus moins sa mémoire de départ (colonnes chargées, fils créés) ; son maximum sur les douze requêtes, et la requête où il est atteint. Surcoût de départ : médiane, sur les douze requêtes, de la mémoire de départ moins celle de C.

| Langage | Mémoire de travail, maximum | Requête | Rapportée à C | Surcoût de départ |
|---|---:|---|---:|---:|
| Odin | 1 675 | C33 | 1,02 | 0 |
| C3 | 1 635 | C33 | 0,99 | 0 |
| C | 1 645 | C33 | 1,00 | 0 |
| C++ | 1 663 | C33 | 1,01 | 2 |
| D | 1 641 | C16 | 1,02 | 1 |
| Swift | 1 718 | C33 | 1,04 | 15 |
| Mojo | 1 646 | C33 | 1,00 | 8 |
| Chapel | 1 629 | C33 | 0,99 | 5 |
| Fortran | 1 665 | C33 | 1,01 | 1 |
| Rust | 1 636 | C33 | 1,00 | 9 |
| Nim | 1 665 | C33 | 1,01 | 0 |
| Ada | 1 625 | C33 | 0,99 | 1 |
| Zig | 1 710 | C33 | 1,04 | 6 |
| Julia | 1 685 | C33 | 1,02 | 294 |
| Haskell | 1 639 | C33 | 1,00 | 3 |
| C# | 1 678 | C33 | 1,02 | 32 |
| Go | 1 604 | C33 | 0,98 | 0 |
| Pascal | 1 645 | C16 | 1,02 | 0 |
| Java | 1 840 | C33 | 1,12 | 80 |
| OxCaml | 1 639 | C33 | 1,00 | 10 |

## Ce que VK change

Sans VK : la note et le rang sur les onze autres requêtes, niveau portable, 4 fils. Temps de VK rapporté à celui de C, au même niveau et au même nombre de fils.

| Langage | Rang | Rang sans VK | Débit sans VK | Temps rapporté au premier, sans VK | VK, portable, 4 fils | VK, portable, 1 fil | VK, spécialisé, 4 fils | VK, spécialisé, 1 fil |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Odin | 1 | 1 | 305 | 1,00 | 1,04 | 1,08 | 1,03 | 1,02 |
| C3 | 2 | 2 | 302 | 1,01 | 1,02 | 0,98 | 1,00 | 1,04 |
| C | 3 | 3 | 300 | 1,01 | 1,00 | 1,00 | 1,00 | 1,00 |
| C++ | 4 | 4 | 298 | 1,02 | 0,95 | 1,00 | 0,97 | 1,03 |
| D | 5 | 6 | 294 | 1,03 | 0,98 | 1,08 | 0,98 | 1,00 |
| Swift | 6 | 5 | 295 | 1,03 | 1,03 | 1,06 | 1,07 | 1,11 |
| Mojo | 7 | 7 | 293 | 1,04 | 1,04 | 1,11 | 1,01 | 1,04 |
| Chapel | 8 | 9 | 292 | 1,04 | 1,08 | 1,11 | 0,97 | 1,04 |
| Fortran | 9 | 10 | 289 | 1,05 | 0,98 | 1,11 |  |  |
| Rust | 10 | 8 | 292 | 1,04 | 1,14 | 1,23 | 1,05 | 1,09 |
| Nim | 11 | 12 | 286 | 1,07 | 0,93 | 0,95 | 0,97 | 1,05 |
| Ada | 12 | 13 | 285 | 1,07 | 1,09 | 1,12 | 1,02 | 1,07 |
| Zig | 13 | 11 | 286 | 1,07 | 1,16 | 1,16 | 1,06 | 1,10 |
| Julia | 14 | 14 | 278 | 1,10 | 1,07 | 1,12 | 1,04 | 1,09 |
| Haskell | 15 | 15 | 259 | 1,17 | 3,66 | 3,81 | 1,60 | 1,70 |
| C# | 16 | 16 | 248 | 1,23 | 8,16 | 8,84 | 1,13 | 1,24 |
| Go | 17 | 17 | 237 | 1,29 | 8,32 | 8,37 | 1,44 | 1,33 |
| Pascal | 18 | 18 | 224 | 1,36 | 9,06 | 9,75 |  |  |
| Java | 19 | 19 | 210 | 1,45 | 7,06 | 7,05 | 1,44 | 1,26 |
| OxCaml | 20 | 20 | 205 | 1,49 | 9,24 | 10,22 | 1,61 | 1,76 |

## Première exécution et démarrage

Niveau portable, 4 fils. Première exécution : temps de la première exécution du processus rapporté à son temps à chaud, médiane des passes ; moyenne géométrique des douze requêtes, et la pire. Démarrage : durée du processus moins la somme de ses exécutions (lancement, chargement des colonnes, création des fils, arrêt), médiane des passes ; moyenne géométrique des douze requêtes.

| Langage | Première exécution / temps à chaud | Pire requête | Démarrage, ms | Rapporté à C |
|---|---:|---|---:|---:|
| Odin | 1,20 | C36 : 2,84 | 146 | 1,07 |
| C3 | 1,18 | C36 : 2,47 | 144 | 1,05 |
| C | 1,19 | C36 : 2,20 | 137 | 1,00 |
| C++ | 1,21 | C36 : 2,96 | 147 | 1,07 |
| D | 1,25 | C36 : 5,68 | 142 | 1,04 |
| Swift | 1,29 | C36 : 5,81 | 159 | 1,16 |
| Mojo | 1,27 | C36 : 3,77 | 156 | 1,14 |
| Chapel | 1,28 | C36 : 4,57 | 182 | 1,33 |
| Fortran | 1,23 | C36 : 2,35 | 148 | 1,08 |
| Rust | 1,26 | C36 : 3,01 | 153 | 1,12 |
| Nim | 1,16 | C36 : 2,12 | 143 | 1,04 |
| Ada | 1,23 | C36 : 3,87 | 151 | 1,10 |
| Zig | 1,22 | C36 : 2,09 | 138 | 1,01 |
| Julia | 15,43 | C36 : 243,07 | 2 628 | 19,17 |
| Haskell | 1,21 | C36 : 3,17 | 162 | 1,18 |
| C# | 1,64 | C36 : 7,87 | 190 | 1,39 |
| Go | 1,18 | C36 : 2,29 | 141 | 1,03 |
| Pascal | 1,22 | C12 : 2,08 | 164 | 1,20 |
| Java | 3,64 | C36 : 22,12 | 379 | 2,76 |
| OxCaml | 1,19 | C36 : 2,20 | 186 | 1,36 |

## Repère : DuckDB, ClickHouse et, pour VK, FAISS

Rapport du meilleur temps écrit à la main (tous langages, tous niveaux) au meilleur des deux moteurs (des trois repères pour VK) ; critère de la section 11 : au plus 2.

| Requête | 1 fil : meilleur écrit à la main | meilleur moteur | rapport | 4 fils : meilleur écrit à la main | meilleur moteur | rapport |
|---|---|---|---:|---|---|---:|
| T1 | Chapel, spécialisé : 169,8 ms | DuckDB : 1 004,3 ms | 0,17 | Chapel, spécialisé : 44,6 ms | DuckDB : 256,5 ms | 0,17 |
| T6 | Julia, spécialisé : 48,3 ms | DuckDB : 250,3 ms | 0,19 | Chapel, spécialisé : 12,4 ms | DuckDB : 70,6 ms | 0,18 |
| T9 | Odin, spécialisé : 848,1 ms | DuckDB : 2 998,0 ms | 0,28 | Rust, spécialisé : 230,2 ms | DuckDB : 802,4 ms | 0,29 |
| T18 | Julia, spécialisé : 1 057,7 ms | ClickHouse : 3 223,0 ms | 0,33 | Swift, spécialisé : 272,7 ms | DuckDB : 642,1 ms | 0,42 |
| TS | Mojo, spécialisé : 1 004,8 ms | DuckDB : 3 151,7 ms | 0,32 | Mojo, spécialisé : 255,5 ms | DuckDB : 829,5 ms | 0,31 |
| C4 | Chapel, spécialisé : 196,6 ms | ClickHouse : 138,0 ms | 1,42 | Swift, spécialisé : 50,7 ms | ClickHouse : 41,0 ms | 1,24 |
| C12 | Swift, spécialisé : 219,1 ms | DuckDB : 402,4 ms | 0,54 | Swift, spécialisé : 50,0 ms | ClickHouse : 114,5 ms | 0,44 |
| C16 | Ada, spécialisé : 774,5 ms | ClickHouse : 978,0 ms | 0,79 | Ada, spécialisé : 196,7 ms | ClickHouse : 183,0 ms | 1,07 |
| C20 | Ada, spécialisé : 138,6 ms | DuckDB : 850,3 ms | 0,16 | Zig, spécialisé : 37,8 ms | DuckDB : 239,9 ms | 0,16 |
| C33 | Swift, spécialisé : 1 465,8 ms | DuckDB : 2 100,0 ms | 0,70 | D, spécialisé : 391,2 ms | DuckDB : 617,5 ms | 0,63 |
| C36 | C, spécialisé : 24,7 ms | DuckDB : 44,0 ms | 0,56 | Chapel, portable : 6,7 ms | DuckDB : 18,0 ms | 0,37 |
| VK | C, spécialisé : 475,6 ms | FAISS : 4 987,5 ms | 0,10 | C++, spécialisé : 121,4 ms | FAISS : 1 227,4 ms | 0,10 |

Pire rapport : 1,42 ; critère satisfait.

## Mesure

2 886 processus retenus sur 962 cellules, 3 passe(s) ; 0 en échec, 0 refaits pour vol de temps. Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane 7,6 %, neuvième décile 18,2 %, maximum 59,6 %. Part de la variance entre passes commune au groupe (les cellules du niveau portable d'une requête, mesurées dans la même passe) : 58 % à 4 fils ; 34 % à 1 fil. Machine(s) : 49 (6/207/2, démarrage 615af597).

Cellules encore en train d'accélérer pendant la mesure (médiane du premier tiers des répétitions sur celle du dernier tiers, médiane des passes ; au moins 1,25) : Java, portable, 4 fils, C36 : 1,60 ; Java, spécialisé, 4 fils, C36 : 1,58.
