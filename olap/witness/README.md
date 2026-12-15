# Témoins

Un témoin est une implémentation du banc construite autrement : un autre nom, d'autres options, un autre compilateur. Sa
source est celle d'un portage (`olap/<langage>`), jamais une copie. Il dit ce qu'une chose pèse dans une mesure ; il
n'entre dans aucun classement, et `campaign.py` ne le mesure que sur demande (`--impls`), à tous les fils. Quatre sont
mesurés dans la campagne publiée elle-même, celle du 14 décembre ([`results/olap_g`](../../results/olap_g)) : les deux
copies de C, C par gcc et Java par l'OpenJDK 25. Les autres ont servi aux mesures à part. Plans et résultats :
[`docs/V7.md`](../../docs/V7.md), 31 à 53 ; mesures à part : [`results/witness`](../../results/witness) (2 décembre
2026), [`results/witness2`](../../results/witness2), [`results/witness3`](../../results/witness3) et
[`results/witness4`](../../results/witness4) (5 décembre), [`results/witness5`](../../results/witness5) (6 décembre),
[`results/witness6`](../../results/witness6), [`results/witness7`](../../results/witness7) et
[`results/witness8`](../../results/witness8) (7 décembre), [`results/witness9`](../../results/witness9) (14 décembre),
[`results/witness10`](../../results/witness10) et [`results/witness11`](../../results/witness11) (15 décembre,
après la campagne, sur VK seule).

| Témoin | Source | Ce qui change | Ce qu'il mesure |
|---|---|---|---|
| `c_copy1`, `c_copy2` | `olap/c` | rien : le même binaire sous un autre nom | le plancher de bruit de la mesure |
| `c_novec` | `olap/c` | `-fno-vectorize -fno-slp-vectorize` | ce que les vectoriseurs de clang apportent au niveau portable |
| `c_gcc` | `olap/c` | gcc 16 au lieu de clang 23 | ce que pèse le compilateur, à langage égal |
| `zig_stable` | `olap/zig` | Zig 0.17.0 au lieu de la 0.18 de développement | ce que coûte le vectoriseur de boucles coupé dans les versions stables |
| `go_nobounds` | `olap/go` | `-gcflags=all=-B` | ce que coûtent les vérifications de bornes qui restent (319 dans le portage d'alors) : rien de mesurable |
| `go_pgo` | `olap/go` | compilation guidée par un profil des douze requêtes | ce qu'un profil rend : 0,94 fois le temps du portage d'avant le 2 décembre, 1,01 sur le portage récrit le 5 |
| `haskell_native` | `olap/haskell` | `-mavx512f -mfma` en plus de `-mbmi2` | rien de ce qu'il visait : GHC ne donne ces options qu'à `llc`, et `opt`, où sont les vectoriseurs, ne les reçoit pas ; gardé pour sa mesure du 2 décembre |
| `go_before` | `olap/go` au commit `abd1522` | la source d'avant l'écriture en deux temps des insertions et des écritures en partition | ce que rend l'intégration en ligne de ces chemins |
| `haskell_before` | `olap/haskell` | sans `-optlo=-mcpu=native` : `opt` et `llc` pour un x86-64 de base, comme avant le 5 décembre | ce que rend LLVM quand il vise le processeur de la machine |
| `oxcaml_vectorize` | `olap/oxcaml` | `-vectorize -vectorize-max-block-size 2000` | ce que rend le vectoriseur expérimental du compilateur |
| `pascal_before` | `olap/pascal` au commit `9a8f6ea` | la source d'avant le 5 décembre, compilée par Free Pascal 3.2.2 : le portage de la campagne du 1er décembre | ce que rendent ensemble la version de développement, son générateur de code LLVM et le produit scalaire en deux temps |
| `pascal_native` | `olap/pascal` au commit `9a8f6ea` | la même source d'avant, compilée par le générateur natif de Free Pascal 3.3.1 ; rapporté à `pascal_before` | ce que rend la version de développement à elle seule |
| `csharp_before` | `olap/csharp` au commit `9a8f6ea` | le niveau portable d'avant l'attribut d'intégration en ligne du produit scalaire | ce que rend cet attribut |
| `pascal_v77` | `olap/pascal` au commit `8109203` | la source du 5 décembre, compilée comme alors par le générateur LLVM de Free Pascal 3.3.1 avec clang 18 : le binaire de `results/witness3`, à l'octet de la date de construction du compilateur près | ce que rendent ensemble le réglage du portage pour LLVM et le passage à clang 23 |
| `pascal_llvm18` | `olap/pascal` | la source d'aujourd'hui, compilée par le générateur LLVM avec clang 18 et lld 18 au lieu de clang 23 et lld 23 | ce que rend LLVM 23, celui du banc, à source égale |
| `java_jdk25` | `olap/java` | compilé et exécuté par l'OpenJDK 25.0.2 au lieu de la 27.0.1 ; deux niveaux | ce que change la version de la machine virtuelle, à compilateur égal (C2) |
| `java_graal` | `olap/java` | compilé et exécuté par Oracle GraalVM 25.6.5.1 (JDK 25.0.5.1), dont le compilateur de dernier niveau est Graal ; deux niveaux | ce que donne un autre compilateur à la volée |
| `java_v78` | `olap/java` au commit `d7552e7` | le portage du 6 décembre, d'avant le profil : agrégation de T1 et boucles de sélection à vérifications de bornes, décodage valeur par valeur ; deux niveaux | ce que rendent ensemble les accès sans vérification, le décodage par paires et par tables, et le décodage aux positions retenues en une lecture |
| `csharp_v78` | `olap/csharp` au commit `d7552e7` | le portage du 6 décembre, d'avant le profil : compteurs de 32 bits, trois boucles d'expressions, décodage valeur par valeur, produit scalaire à rangs entiers ; deux niveaux | ce que rend le réglage du portage pour son compilateur à la volée |
| `go_v78` | `olap/go` au commit `d7552e7` | le portage du 6 décembre : agrégation de T1 par tranches, trois boucles d'expressions ; deux niveaux | dans `results/witness7`, ce que rendaient les tables des largeurs 1, 2 et 4, le mot repris tel quel à la largeur 32 et le décodage aux positions retenues en une lecture : la ligne « Go » y est le portage qui les avait (commit `882bd0b`), retiré depuis ; dans `results/witness8`, ce que rendent l'agrégation de T1 lue par adresse et ses expressions en une boucle : 0,87 fois le temps sur T1, rien sur les douze requêtes ; au niveau spécialisé, il y est le même code que le portage |
| `oxcaml_v78` | `olap/oxcaml` au commit `d7552e7` | le niveau portable du portage du 6 décembre, d'avant le décodage par paires : une valeur par écriture, deux mots combinés aux positions retenues | ce que rendent le décodage par paires et par tables et le décodage aux positions retenues en une lecture |
| `oxcaml_v710` | `olap/oxcaml` au commit `883e9d0` | le portage d'avant le profil du 7 décembre, avec son décodage par paires : sélection par deux comparaisons, trois boucles d'expressions, tri, hachage et recherche de sous-chaîne par adresses étiquetées ; deux niveaux | ce que rendent la sélection par le signe, les expressions de T1 en une boucle, et le tri, le hachage et la recherche par adresses non boxées : dans `results/witness8`, 0,93 fois le temps sur T1, T6 et TS ensemble, 0,98 sur les douze requêtes |
| `go_v711` | `olap/go` au commit `b2d8ae5` | le niveau portable du portage du 7 décembre : décodage sans tables, un produit scalaire à la fois | ce que rendent, sur T1, les tables des largeurs 1, 2 et 4 (0,94 fois le temps) et, sur VK, les produits menés trois par trois (0,79) |
| `java_v711` | `olap/java` au commit `b2d8ae5` | le niveau portable du portage du 7 décembre : un produit scalaire à la fois, huit accumulateurs sans fusion | ce que rendent sur VK les produits menés trois par trois, à quatre voies fusionnées : 0,73 fois le temps |
| `oxcaml_v711` | `olap/oxcaml` au commit `b2d8ae5` | le niveau portable du portage du 7 décembre : un produit scalaire à la fois | ce que rendent sur VK les produits menés trois par trois : 0,87 fois le temps |

Chaque `build.sh` écrit `olap_p` dans son répertoire ; `go_before`, `haskell_before`, `java_v78`, `csharp_v78`,
`go_v78` et `oxcaml_v710`, qui sont des portages tels qu'ils étaient, et les deux autres témoins de Java écrivent
aussi `olap_s`. Le rapport d'un témoin « d'avant » se lit dans l'autre sens : le portage corrigé sur le témoin.

**Un portage tel qu'il était à un commit n'a pas besoin d'un répertoire ici.** Depuis le 15 décembre, `campaign.py`
prend pour témoin `<langage>@<commit>` : la source du portage à ce commit, reprise par git dans
`olap/witness/at/<langage>_<commit>` (que git ignore), y est construite par son propre `build.sh`, puis étalonnée et
mesurée par le protocole de son langage ; `witness.py` le lit comme un témoin « d'avant ». C'est ainsi que
`results/witness10` a mesuré les vingt implémentations contre ce qu'elles étaient au commit `5a47402`, celui des
binaires de la campagne publiée, sans ajouter vingt répertoires ([`docs/V7.md`](../../docs/V7.md), 50 et 51) ; et
que `results/witness11`, le soir même, a mesuré six portages réglés contre leur code du matin (`dabed56`), et trois
autres contre celui de la campagne (52 et 53). Quand un niveau n'a pas changé depuis ce commit, le témoin peut être
le même binaire que le portage, de même empreinte : c'est alors une copie de plus, qui dit le plancher de la mesure
comme les copies de C (deux cas dans `witness11`, lus à 0,99 et à 1,08 ; un troisième, en Swift, a les mêmes sources
et une autre empreinte). Les témoins `…_before` et `…_v7x` du tableau, d'avant cet outil, restent tels quels : les
tableaux des mesures qui les ont employés se recalculent à l'identique.

Un témoin s'appelle `<origine>_<variante>` : `campaign.py` l'étalonne et le mesure par le protocole de son origine
(pour `csharp_before`, l'échauffement d'un langage compilé à la volée), et `witness.py` écarte un témoin qui n'a pas
été mesuré ainsi. `csharp_before` l'a été à tort comme un langage compilé d'avance dans `results/witness3`
([`docs/V7.md`](../../docs/V7.md), 36) : sa ligne y est écartée, et sa mesure valable est dans `results/witness4`.

Les lanceurs des témoins de Java laissent l'environnement tel qu'il est. Celui du portage en retirait
`JAVA_TOOL_OPTIONS`, des propriétés de réseau propres à la machine des sessions ; depuis le 14 décembre il la laisse lui
aussi, et tous sont identiques ([`docs/V7.md`](../../docs/V7.md), 46). Mesuré le 6 décembre sur quatre requêtes, puis le
7 sur VK au niveau spécialisé, quinze tours : la différence ne changeait rien (1,00 fois le temps, quand le même lanceur
lancé deux fois s'écarte de 2 % ; [`docs/V7.md`](../../docs/V7.md), 38 et 41).
