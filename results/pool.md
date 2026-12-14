# Campagnes réunies : temps rapporté à C

*Écrit par `olap/tools/pool.py` ; 20000 variantes, graine 7. Ne pas modifier à la main.*

Niveau portable, 4 fils, les dix requêtes que ces campagnes ont toutes (T1, T6, T9, T18, C4, C12, C16, C20, C33, C36). Par campagne : moyenne géométrique, sur ces requêtes, du temps rapporté à celui de C dans la même campagne. Réunies : moyenne géométrique des campagnes. Intervalle : du 5e au 95e centile de variantes qui tirent les campagnes, puis les passes de chaque requête, les mêmes pour tous les langages.

| Langage | `olap_c` | `olap_d` | `olap_e` | `olap_f` | `olap_g` | Réunies | Intervalle | Étendue des campagnes |
|---|---:|---:|---:|---:|---:|---:|---|---|
| Pascal |  |  |  |  | 0,96 | 0,96 | 0,94 à 1,00 | 0,96 à 0,96 |
| C3 | 1,01 | 1,01 | 1,04 | 0,99 | 0,97 | 1,00 | 0,98 à 1,02 | 0,97 à 1,04 |
| Odin | 1,04 | 1,00 | 1,03 | 0,99 | 0,98 | 1,01 | 0,99 à 1,03 | 0,98 à 1,04 |
| D | 1,02 | 1,03 | 1,02 | 1,02 | 1,01 | 1,02 | 1,00 à 1,04 | 1,01 à 1,03 |
| C++ | 1,03 | 1,02 | 1,03 | 1,01 | 1,00 | 1,02 | 1,00 à 1,03 | 1,00 à 1,03 |
| Chapel | 1,03 | 1,03 | 1,04 | 1,03 | 1,01 | 1,03 | 1,01 à 1,04 | 1,01 à 1,04 |
| Swift | 1,07 | 1,05 | 1,05 | 1,02 | 1,00 | 1,04 | 1,02 à 1,06 | 1,00 à 1,07 |
| Mojo | 1,04 | 1,04 | 1,06 | 1,03 | 1,02 | 1,04 | 1,02 à 1,06 | 1,02 à 1,06 |
| Rust | 1,07 | 1,06 | 1,05 | 1,03 | 1,03 | 1,05 | 1,03 à 1,07 | 1,03 à 1,07 |
| Zig | 1,05 | 1,05 | 1,10 | 1,05 | 1,02 | 1,05 | 1,03 à 1,08 | 1,02 à 1,10 |
| Fortran | 1,07 | 1,08 | 1,05 | 1,05 | 1,02 | 1,06 | 1,03 à 1,08 | 1,02 à 1,08 |
| Nim | 1,08 | 1,06 | 1,06 | 1,06 | 1,04 | 1,06 | 1,04 à 1,08 | 1,04 à 1,08 |
| Ada | 1,08 | 1,09 | 1,10 | 1,06 | 1,06 | 1,08 | 1,06 à 1,10 | 1,06 à 1,10 |
| Julia | 1,12 | 1,10 | 1,13 | 1,10 | 1,08 | 1,10 | 1,09 à 1,12 | 1,08 à 1,13 |
| C# |  |  |  |  | 1,12 | 1,12 | 1,09 à 1,17 | 1,12 à 1,12 |
| Go |  |  |  |  | 1,13 | 1,13 | 1,10 à 1,17 | 1,13 à 1,13 |
| Haskell |  |  |  |  | 1,13 | 1,13 | 1,10 à 1,19 | 1,13 à 1,13 |
| Java |  |  |  |  | 1,19 | 1,19 | 1,15 à 1,23 | 1,19 à 1,19 |
| OxCaml |  |  |  |  | 1,39 | 1,39 | 1,35 à 1,44 | 1,39 à 1,39 |

Intervalle qui contient 1,00 (langage que ces campagnes ne séparent pas de C) : Pascal, C3, Odin, C++.

Langages qui n'entrent que par les campagnes où leur portage et leur chaîne de compilation étaient ceux d'aujourd'hui : Pascal (depuis `olap_g`), C# (depuis `olap_g`), Go (depuis `olap_g`), Haskell (depuis `olap_g`), Java (depuis `olap_g`), OxCaml (depuis `olap_g`).
