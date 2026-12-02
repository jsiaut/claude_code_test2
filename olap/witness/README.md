# Témoins

Un témoin est une implémentation du banc construite autrement : un autre nom, d'autres options, un autre compilateur.
Sa source est celle d'un portage (`olap/<langage>`), jamais une copie. Il dit ce qu'une chose pèse dans une mesure ;
il n'entre dans aucun classement, et `campaign.py` ne le mesure que sur demande (`--impls`). Plan et résultats :
[`docs/V7.md`](../../docs/V7.md), 31 et 32 ; mesures : [`results/witness`](../../results/witness).

| Témoin | Source | Ce qui change | Ce qu'il mesure |
|---|---|---|---|
| `c_copy1`, `c_copy2` | `olap/c` | rien : le même binaire sous un autre nom | le plancher de bruit de la mesure |
| `c_novec` | `olap/c` | `-fno-vectorize -fno-slp-vectorize` | ce que les vectoriseurs de clang apportent au niveau portable |
| `c_gcc` | `olap/c` | gcc 16 au lieu de clang 23 | ce que pèse le compilateur, à langage égal |
| `zig_stable` | `olap/zig` | Zig 0.17.0 au lieu de la 0.18 de développement | ce que coûte le vectoriseur de boucles coupé dans les versions stables |
| `go_nobounds` | `olap/go` | `-gcflags=all=-B` | ce que coûtent les vérifications de bornes qui restent |
| `go_pgo` | `olap/go` | compilation guidée par un profil des douze requêtes | ce qu'un profil rend, les sondes des tables n'étant pas intégrées sans lui |
| `haskell_native` | `olap/haskell` | `-mavx512f -mfma` en plus de `-mbmi2` | ce que le niveau portable gagne à viser le processeur de la machine |

Chaque `build.sh` écrit `olap_p` dans son répertoire. Seul le niveau portable est construit.
