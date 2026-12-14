# Campagne olap_g : rapprochée de olap_f

*Écrit par `olap/tools/compare.py`. Ne pas modifier à la main.*

## D'une campagne à l'autre : niveau portable, 4 fils

Rang et débit de chaque campagne (millions de lignes par seconde, moyenne géométrique de ses requêtes). Temps rapporté à C : moyenne géométrique, sur les douze requêtes communes, du temps du langage rapporté à celui de C dans la même campagne ; puis le rapport de la seconde valeur à la première : au-dessous de 1,00, le langage a gagné sur C. Binaire portable : « le même » si son empreinte est celle de la première campagne, comme celle du binaire de C.

| Langage | Rang, `olap_f` | Rang, `olap_g` | Débit, `olap_f` | Débit, `olap_g` | Temps rapporté à C, `olap_f` | Temps rapporté à C, `olap_g` | Le second sur le premier | Binaire portable |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| Pascal | 18 | 1 | 205 | 336 | 1,57 | 0,96 | 0,61 | un autre |
| C3 | 2 | 2 | 323 | 332 | 1,00 | 0,98 | 0,98 | le même |
| Odin | 1 | 3 | 325 | 330 | 0,99 | 0,98 | 0,99 | le même |
| C | 3 | 4 | 322 | 324 | 1,00 | 1,00 |  | le même |
| C++ | 4 | 5 | 321 | 323 | 1,00 | 1,00 | 1,00 | le même |
| Swift | 6 | 6 | 315 | 323 | 1,02 | 1,00 | 0,98 | un autre |
| D | 5 | 7 | 317 | 322 | 1,02 | 1,01 | 0,99 | le même |
| Fortran | 9 | 8 | 311 | 321 | 1,03 | 1,01 | 0,98 | un autre |
| Chapel | 8 | 9 | 311 | 318 | 1,03 | 1,02 | 0,98 | le même |
| Mojo | 7 | 10 | 314 | 318 | 1,03 | 1,02 | 0,99 | le même |
| Nim | 11 | 11 | 309 | 313 | 1,04 | 1,04 | 0,99 | le même |
| Rust | 10 | 12 | 310 | 309 | 1,04 | 1,05 | 1,01 | le même |
| Zig | 13 | 13 | 304 | 309 | 1,06 | 1,05 | 0,99 | un autre |
| Ada | 12 | 14 | 304 | 307 | 1,06 | 1,05 | 1,00 | un autre |
| Julia | 14 | 15 | 298 | 302 | 1,08 | 1,07 | 0,99 | un autre |
| Haskell | 15 | 16 | 252 | 257 | 1,27 | 1,26 | 0,99 | un autre |
| Go | 17 | 17 | 217 | 251 | 1,48 | 1,29 | 0,87 | un autre |
| C# | 16 | 18 | 227 | 250 | 1,42 | 1,30 | 0,91 | un autre |
| Java | 19 | 19 | 197 | 240 | 1,63 | 1,35 | 0,83 | un autre |
| OxCaml | 20 | 20 | 188 | 205 | 1,71 | 1,58 | 0,92 | un autre |

Les 8 langages dont le binaire n'a pas changé (C3, Odin, C++, D, Chapel, Mojo, Nim, Rust) : leur temps rapporté à C bouge de 0,98 à 1,01 fois en moyenne géométrique, et de 0,83 à 1,21 fois sur une requête. C'est ce que la machine et le bruit déplacent sans que rien ait changé.

## Par requête : temps rapporté à C, `olap_g` sur `olap_f`

Le temps du langage rapporté à celui de C dans la seconde campagne, divisé par le même rapport dans la première. Au-dessous de 1,00, le langage a gagné sur C à cette requête.

| Langage | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK | Moyenne géométrique | Binaire portable |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Pascal | 0,50 | 0,72 | 0,79 | 0,73 | 0,69 | 0,78 | 0,67 | 0,78 | 0,97 | 0,72 | 0,60 | 0,12 | 0,61 | un autre |
| C3 | 0,95 | 1,04 | 0,98 | 1,03 | 1,01 | 0,93 | 1,01 | 1,08 | 0,96 | 0,97 | 0,83 | 0,98 | 0,98 | le même |
| Odin | 0,84 | 1,01 | 0,96 | 1,11 | 0,97 | 0,93 | 1,08 | 1,08 | 0,97 | 1,01 | 0,97 | 1,00 | 0,99 | le même |
| C++ | 0,94 | 1,03 | 0,93 | 0,98 | 0,99 | 1,00 | 1,01 | 1,06 | 1,10 | 1,02 | 0,90 | 1,07 | 1,00 | le même |
| Swift | 0,93 | 1,02 | 0,99 | 0,96 | 1,00 | 0,96 | 1,09 | 0,99 | 1,00 | 0,94 | 0,91 | 1,00 | 0,98 | un autre |
| D | 0,92 | 1,02 | 0,97 | 0,96 | 1,02 | 0,99 | 1,12 | 1,06 | 0,96 | 1,00 | 0,87 | 1,01 | 0,99 | le même |
| Fortran | 0,91 | 1,03 | 1,01 | 0,87 | 0,99 | 0,99 | 0,98 | 1,01 | 0,99 | 0,97 | 0,92 | 1,04 | 0,98 | un autre |
| Chapel | 0,87 | 1,01 | 0,91 | 0,92 | 1,01 | 1,21 | 0,98 | 1,07 | 0,94 | 1,03 | 0,93 | 0,97 | 0,98 | le même |
| Mojo | 0,93 | 1,03 | 0,95 | 1,04 | 1,01 | 1,01 | 1,07 | 0,95 | 1,03 | 0,93 | 0,99 | 0,99 | 0,99 | le même |
| Nim | 0,90 | 1,04 | 0,96 | 0,93 | 1,00 | 1,11 | 0,95 | 1,12 | 1,00 | 0,98 | 0,85 | 1,16 | 0,99 | le même |
| Rust | 0,94 | 1,08 | 0,99 | 1,03 | 0,98 | 1,02 | 0,98 | 1,14 | 0,90 | 0,99 | 0,94 | 1,15 | 1,01 | le même |
| Zig | 0,91 | 0,95 | 1,02 | 0,96 | 1,00 | 1,03 | 0,92 | 1,11 | 0,87 | 1,06 | 0,96 | 1,13 | 0,99 | un autre |
| Ada | 1,01 | 0,98 | 1,01 | 0,97 | 1,01 | 1,05 | 1,02 | 1,04 | 0,96 | 0,94 | 1,00 | 0,97 | 1,00 | un autre |
| Julia | 0,93 | 1,01 | 0,98 | 0,96 | 1,01 | 0,94 | 1,01 | 1,08 | 1,03 | 0,94 | 0,99 | 1,00 | 0,99 | un autre |
| Haskell | 0,91 | 0,95 | 0,99 | 0,97 | 0,97 | 1,00 | 0,97 | 1,07 | 0,94 | 0,97 | 0,86 | 1,33 | 0,99 | un autre |
| Go | 0,76 | 1,02 | 0,97 | 0,76 | 0,93 | 0,77 | 0,88 | 1,01 | 0,90 | 0,91 | 0,85 | 0,74 | 0,87 | un autre |
| C# | 0,72 | 0,76 | 1,01 | 0,97 | 0,98 | 0,96 | 0,96 | 1,08 | 0,89 | 0,98 | 0,88 | 0,86 | 0,91 | un autre |
| Java | 0,47 | 0,69 | 0,88 | 0,98 | 0,95 | 1,05 | 0,99 | 1,06 | 0,84 | 0,91 | 0,61 | 0,77 | 0,83 | un autre |
| OxCaml | 0,75 | 0,86 | 0,97 | 0,93 | 0,91 | 0,99 | 1,05 | 1,04 | 0,88 | 0,97 | 0,94 | 0,86 | 0,92 | un autre |

## Temps de C : niveau portable, 4 fils

Millisecondes ; les temps ne se comparent d'une campagne à l'autre que pour dire ce que la machine a changé.

| Campagne | T1 | T6 | T9 | T18 | TS | C4 | C12 | C16 | C20 | C33 | C36 | VK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `olap_f` | 71,1 | 26,6 | 284 | 332 | 289 | 58,6 | 65,0 | 241 | 186 | 446 | 7,0 | 146 |
| `olap_g` | 72,6 | 23,3 | 277 | 335 | 263 | 58,0 | 68,7 | 229 | 210 | 464 | 8,2 | 125 |
| `olap_g` sur `olap_f` | 1,02 | 0,88 | 0,97 | 1,01 | 0,91 | 0,99 | 1,06 | 0,95 | 1,13 | 1,04 | 1,17 | 0,86 |
