# Témoins

Un témoin est une implémentation du banc construite autrement : un autre nom, d'autres options, un autre compilateur.
Sa source est celle d'un portage (`olap/<langage>`), jamais une copie. Il dit ce qu'une chose pèse dans une mesure ;
il n'entre dans aucun classement, et `campaign.py` ne le mesure que sur demande (`--impls`). Plans et résultats :
[`docs/V7.md`](../../docs/V7.md), 31 à 37 ; mesures : [`results/witness`](../../results/witness) (2 décembre 2026),
[`results/witness2`](../../results/witness2), [`results/witness3`](../../results/witness3) et
[`results/witness4`](../../results/witness4) (5 décembre).

| Témoin | Source | Ce qui change | Ce qu'il mesure |
|---|---|---|---|
| `c_copy1`, `c_copy2` | `olap/c` | rien : le même binaire sous un autre nom | le plancher de bruit de la mesure |
| `c_novec` | `olap/c` | `-fno-vectorize -fno-slp-vectorize` | ce que les vectoriseurs de clang apportent au niveau portable |
| `c_gcc` | `olap/c` | gcc 16 au lieu de clang 23 | ce que pèse le compilateur, à langage égal |
| `zig_stable` | `olap/zig` | Zig 0.17.0 au lieu de la 0.18 de développement | ce que coûte le vectoriseur de boucles coupé dans les versions stables |
| `go_nobounds` | `olap/go` | `-gcflags=all=-B` | ce que coûtent les vérifications de bornes qui restent (319 dans le portage) : rien de mesurable |
| `go_pgo` | `olap/go` | compilation guidée par un profil des douze requêtes | ce qu'un profil rend : 0,94 fois le temps du portage d'avant le 2 décembre, 1,01 sur le portage récrit le 5 |
| `haskell_native` | `olap/haskell` | `-mavx512f -mfma` en plus de `-mbmi2` | rien de ce qu'il visait : GHC ne donne ces options qu'à `llc`, et `opt`, où sont les vectoriseurs, ne les reçoit pas ; gardé pour sa mesure du 2 décembre |
| `go_before` | `olap/go` au commit `abd1522` | la source d'avant l'écriture en deux temps des insertions et des écritures en partition | ce que rend l'intégration en ligne de ces chemins |
| `haskell_before` | `olap/haskell` | sans `-optlo=-mcpu=native` : `opt` et `llc` pour un x86-64 de base, comme avant le 5 décembre | ce que rend LLVM quand il vise le processeur de la machine |
| `oxcaml_vectorize` | `olap/oxcaml` | `-vectorize -vectorize-max-block-size 2000` | ce que rend le vectoriseur expérimental du compilateur |
| `pascal_before` | `olap/pascal` au commit `9a8f6ea` | la source d'avant le 5 décembre, compilée par Free Pascal 3.2.2 : le portage de la campagne publiée | ce que rendent ensemble la version de développement, son générateur de code LLVM et le produit scalaire en deux temps |
| `pascal_native` | `olap/pascal` au commit `9a8f6ea` | la même source d'avant, compilée par le générateur natif de Free Pascal 3.3.1 ; rapporté à `pascal_before` | ce que rend la version de développement à elle seule |
| `csharp_before` | `olap/csharp` au commit `9a8f6ea` | le niveau portable d'avant l'attribut d'intégration en ligne du produit scalaire | ce que rend cet attribut |

Chaque `build.sh` écrit `olap_p` dans son répertoire ; `go_before` et `haskell_before`, qui sont des portages tels
qu'ils étaient, écrivent aussi `olap_s`. Le rapport d'un témoin « d'avant » se lit dans l'autre sens : le portage
corrigé sur le témoin.

Un témoin s'appelle `<origine>_<variante>` : `campaign.py` l'étalonne et le mesure par le protocole de son origine
(pour `csharp_before`, l'échauffement d'un langage compilé à la volée), et `witness.py` écarte un témoin qui n'a pas
été mesuré ainsi. `csharp_before` l'a été à tort comme un langage compilé d'avance dans `results/witness3`
([`docs/V7.md`](../../docs/V7.md), 36) : sa ligne y est écartée, et sa mesure valable est dans `results/witness4`.
