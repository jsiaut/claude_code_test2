# Mesure à part du niveau spécialisé de Chapel (v7.3)

30 novembre 2026, machine 47 : C et Chapel, aux deux niveaux, à un fil et à quatre, onze requêtes, trois passes
([`docs/V7.md`](../../docs/V7.md), 27 et 28). C est le témoin : ses binaires sont ceux de la campagne `olap_e`. Les
moteurs de référence ne sont pas mesurés ici, d'où la dernière colonne vide des deux premiers tableaux. Ce qui suit est
la sortie de `olap/tools/campaign.py summary results/chapel_s`.


1 fil(s) : temps en ms (médiane, sur les passes, du temps médian de chaque processus)

| Requête | c, portable | c, spécialisé | chapel, portable | chapel, spécialisé | meilleur écrit à la main / meilleur moteur |
|---|---:|---:|---:|---:|---:|
| T1 | 293.3 | 201.3 | 371.0 | 186.0 | |
| T6 | 106.8 | 52.7 | 118.6 | 52.5 | |
| T9 | 1101.8 | 971.5 | 1098.4 | 895.7 | |
| T18 | 1365.7 | 1217.2 | 1403.0 | 1232.9 | |
| TS | 1431.6 | 1304.7 | 1384.1 | 1265.6 | |
| C4 | 240.0 | 235.2 | 243.8 | 226.5 | |
| C12 | 273.5 | 217.4 | 292.2 | 226.0 | |
| C16 | 1010.2 | 837.7 | 945.6 | 827.5 | |
| C20 | 412.7 | 191.7 | 415.3 | 194.4 | |
| C33 | 1838.9 | 1486.7 | 1803.6 | 1536.2 | |
| C36 | 27.0 | 27.3 | 30.1 | 29.8 | |
| débit, moyenne géométrique (millions de lignes par seconde) | 77 | 99 | 74 | 100 | |

4 fil(s) : temps en ms (médiane, sur les passes, du temps médian de chaque processus)

| Requête | c, portable | c, spécialisé | chapel, portable | chapel, spécialisé | meilleur écrit à la main / meilleur moteur |
|---|---:|---:|---:|---:|---:|
| T1 | 74.9 | 51.1 | 92.8 | 46.2 | |
| T6 | 27.6 | 13.0 | 30.1 | 13.4 | |
| T9 | 285.7 | 250.4 | 269.7 | 236.7 | |
| T18 | 352.4 | 312.7 | 361.5 | 313.8 | |
| TS | 363.7 | 332.3 | 344.5 | 324.0 | |
| C4 | 61.5 | 59.6 | 59.1 | 56.8 | |
| C12 | 70.9 | 55.3 | 70.3 | 58.1 | |
| C16 | 255.1 | 204.7 | 245.5 | 206.5 | |
| C20 | 104.6 | 50.5 | 108.4 | 47.9 | |
| C33 | 455.4 | 380.2 | 458.0 | 393.8 | |
| C36 | 7.5 | 7.6 | 7.2 | 7.5 | |
| débit, moyenne géométrique (millions de lignes par seconde) | 298 | 387 | 295 | 393 | |

Débit en millions de lignes par seconde (moyenne géométrique des requêtes) ; ordre : portable, 4 fils

| Rang | Implémentation | portable, 4 fil(s) | spécialisé, 4 fil(s) | portable, 1 fil(s) | spécialisé, 1 fil(s) | portable, 4 fils, rapporté au premier |
|---:|---|---:|---:|---:|---:|---:|
| 1 | c | 298 (293 à 301) | 387 (382 à 392) | 77 (75 à 77) | 99 (97 à 99) | 1.00 |
| 2 | chapel | 295 (292 à 297) | 393 (387 à 393) | 74 (72 à 75) | 100 (99 à 100) | 0.99 |

Mémoire de travail en Mio : mémoire de pointe du processus moins sa mémoire de départ (colonnes chargées, fils créés), donnée entre parenthèses

| Requête | c, portable, 1 fil(s) | c, portable, 4 fil(s) | c, spécialisé, 1 fil(s) | c, spécialisé, 4 fil(s) | chapel, portable, 1 fil(s) | chapel, portable, 4 fil(s) | chapel, spécialisé, 1 fil(s) | chapel, spécialisé, 4 fil(s) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| T1 | 2 (438) | 8 (438) | 2 (438) | 8 (438) | 2 (442) | 8 (442) | 2 (442) | 8 (442) |
| T6 | 2 (384) | 8 (384) | 2 (384) | 8 (384) | 2 (388) | 9 (388) | 2 (388) | 9 (388) |
| T9 | 428 (874) | 470 (874) | 432 (874) | 497 (874) | 428 (879) | 475 (878) | 432 (878) | 505 (878) |
| T18 | 1248 (388) | 1395 (388) | 1250 (388) | 1363 (388) | 1248 (392) | 1367 (392) | 1251 (392) | 1365 (392) |
| TS | 472 (106) | 522 (106) | 474 (106) | 540 (106) | 472 (110) | 533 (111) | 474 (110) | 549 (110) |
| C4 | 298 (156) | 382 (156) | 300 (156) | 376 (156) | 298 (160) | 371 (160) | 300 (160) | 367 (160) |
| C12 | 314 (166) | 400 (166) | 316 (166) | 404 (166) | 314 (170) | 404 (170) | 316 (170) | 419 (170) |
| C16 | 1404 (320) | 1539 (320) | 1406 (320) | 1513 (320) | 1405 (324) | 1521 (324) | 1407 (324) | 1547 (324) |
| C20 | 2 (1622) | 8 (1622) | 2 (1622) | 8 (1622) | 2 (1626) | 9 (1626) | 2 (1626) | 8 (1626) |
| C33 | 1470 (1622) | 1575 (1622) | 1472 (1622) | 1583 (1622) | 1471 (1626) | 1565 (1626) | 1473 (1626) | 1605 (1626) |
| C36 | 54 (1646) | 120 (1646) | 56 (1646) | 128 (1646) | 54 (1650) | 125 (1650) | 56 (1650) | 129 (1650) |

264 processus retenus, 3 passes, 0 en échec ; écart entre passes (étendue / médiane) : médiane 3.3 %, maximum 17.1 % ; machine(s) : 47 (6/207/2).
