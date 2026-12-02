# Campagnes réunies : temps rapporté à C

*Écrit par `olap/tools/pool.py` ; 20000 variantes, graine 7. Ne pas modifier à la main.*

Niveau portable, 4 fils, les dix requêtes que ces campagnes ont toutes (T1, T6, T9, T18, C4, C12, C16, C20, C33, C36). Par campagne : moyenne géométrique, sur ces requêtes, du temps rapporté à celui de C dans la même campagne. Réunies : moyenne géométrique des campagnes. Intervalle : du 5e au 95e centile de variantes qui tirent les campagnes, puis les passes de chaque requête, les mêmes pour tous les langages.

| Langage | `olap_c` | `olap_d` | `olap_e` | `olap_f` | Réunies | Intervalle | Étendue des campagnes |
|---|---:|---:|---:|---:|---:|---|---|
| C3 | 1,01 | 1,01 | 1,04 | 0,99 | 1,01 | 0,99 à 1,02 | 0,99 à 1,04 |
| Odin | 1,04 | 1,00 | 1,03 | 0,99 | 1,01 | 0,99 à 1,03 | 0,99 à 1,04 |
| D | 1,02 | 1,03 | 1,02 | 1,02 | 1,02 | 1,00 à 1,04 | 1,02 à 1,03 |
| C++ | 1,03 | 1,02 | 1,03 | 1,01 | 1,02 | 1,00 à 1,04 | 1,01 à 1,03 |
| Chapel | 1,03 | 1,03 | 1,04 | 1,03 | 1,03 | 1,01 à 1,05 | 1,03 à 1,04 |
| Mojo | 1,04 | 1,04 | 1,06 | 1,03 | 1,04 | 1,02 à 1,06 | 1,03 à 1,06 |
| Swift | 1,07 | 1,05 | 1,05 | 1,02 | 1,05 | 1,02 à 1,07 | 1,02 à 1,07 |
| Rust | 1,07 | 1,06 | 1,05 | 1,03 | 1,05 | 1,03 à 1,07 | 1,03 à 1,07 |
| Zig | 1,05 | 1,05 | 1,10 | 1,05 | 1,06 | 1,04 à 1,08 | 1,05 à 1,10 |
| Fortran | 1,07 | 1,08 | 1,05 | 1,05 | 1,06 | 1,04 à 1,09 | 1,05 à 1,08 |
| Nim | 1,08 | 1,06 | 1,06 | 1,06 | 1,06 | 1,04 à 1,08 | 1,06 à 1,08 |
| Ada | 1,08 | 1,09 | 1,10 | 1,06 | 1,08 | 1,06 à 1,10 | 1,06 à 1,10 |
| Julia | 1,12 | 1,10 | 1,13 | 1,10 | 1,11 | 1,09 à 1,13 | 1,10 à 1,13 |
| Haskell | 1,19 | 1,18 | 1,22 | 1,18 | 1,19 | 1,17 à 1,21 | 1,18 à 1,22 |
| C# | 1,18 | 1,21 | 1,25 | 1,22 | 1,22 | 1,19 à 1,24 | 1,18 à 1,25 |
| Go | 1,29 | 1,29 | 1,30 | 1,28 | 1,29 | 1,27 à 1,31 | 1,28 à 1,30 |
| Pascal | 1,37 | 1,36 | 1,40 | 1,34 | 1,37 | 1,34 à 1,39 | 1,34 à 1,40 |
| Java |  | 1,39 | 1,47 | 1,45 | 1,44 | 1,39 à 1,48 | 1,39 à 1,47 |
| OxCaml | 1,54 | 1,49 | 1,56 | 1,49 | 1,52 | 1,49 à 1,55 | 1,49 à 1,56 |

Intervalle qui contient 1,00 (langage que ces campagnes ne séparent pas de C) : C3, Odin.

Hors calcul : Java dans `olap_c`.
