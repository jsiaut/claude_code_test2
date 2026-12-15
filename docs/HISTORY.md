# Historique de l'étude et archive

*État au 15 décembre 2026. Le dépôt ne garde que ce qui sert au classement publié : la v7, le banc OLAP
([`V7.md`](V7.md)). Ce document dit d'où vient l'étude, ce que ses étapes précédentes ont établi, et où retrouver
tout ce qui a quitté la branche. Les étapes v1 à v6.1 répondaient à une question plus large, par une autre méthode
(sept noyaux, un code naturel, une grille jugée) : leurs classements ne se comparent pas à celui de la v7.*

## L'archive

**La v6.1 entière a quitté la branche le 29 novembre, à la publication de la v7** ([`V7.md`](V7.md), 3) : les noyaux
et leurs vingt implémentations (`bench/`), les sondes et la grille de contrôle (`probes/`, `docs/CAPABILITIES.md`),
l'analyse (`analysis/`), ses outils (`tools/`), ses campagnes (`results/final` et les mesures à part) et ses
documents (la méthode, la spécification des noyaux, les plans datés de la v4 à la v6.1). Son état complet est le
commit `64df3704e25bda76336b06d4273dcf388cfccd87`, ancêtre de cette branche. Tous les documents que cite la suite
sous la forme `docs/….md` s'y lisent, sauf mention d'un commit plus ancien.

```bash
git show 64df370:README.md
```

```bash
git checkout 64df370 -- bench probes analysis tools results docs env README.md
```

La première commande lit le classement de la v6.1. La seconde remet la v6.1 dans l'arbre de travail, à côté du banc
OLAP : le README, le garde-fou, le script d'installation et ce document y reprennent leur état de la v6.1.

L'état complet du dépôt avant le nettoyage du 24 novembre est le commit
`5fbe6a6864db5fd1ce28fcf37fc45fc09379a350`, ancêtre de cette branche et tête de la branche
`claude/great-goodall-49iwdz` : 3 711 fichiers, dont les données brutes de toutes les campagnes, les 246 répertoires
du banc, tous les plans, audits, journaux et rapports. Rien n'en a été effacé.

```bash
git show 5fbe6a6:docs/METHODOLOGY.md
```

```bash
git checkout 5fbe6a6 -- docs/V4_EQUAL.md
```

La première commande lit un fichier de l'archive, la seconde le remet dans l'arbre de travail.

Deux jeux de mesures plus récents ont quitté la branche le 26 novembre, quand la campagne de la v5 a pris la place
de la précédente : les mesures de la campagne des 22 et 23 novembre (machine 35) et la campagne inachevée des 24 et
25 novembre. Ils sont dans le commit `76d07af` ; les commandes pour les relire ou les recalculer sont dans
`docs/V5.md`, 9.8.

Cinq langages ont quitté la branche le 27 novembre (v6 : Python, JavaScript, PHP, BQN et Lua), avec leurs
implémentations, leurs sondes, leurs mesures et leurs cases de la grille. L'état à 25 langages, celui de la v5.4, est
le commit `de697499dcd4e6286cbc8a4ef04ed84cb40e4641` ; son calcul redonne les classements à 25 langages cités plus
bas, et un fichier retiré s'y relit par `git show de69749:<chemin>` (`docs/V6.md`).

OCaml a quitté la branche le 28 novembre (v6.1), remplacé par OxCaml : son implémentation (`bench/ocaml`, dont
`bench/oxcaml/ms.ml` garde la source à l'octet près), ses sondes et sa ligne de la grille. Ses mesures de la campagne
restent dans `results/final` : elles servent de base au transport d'OxCaml. L'état avec OCaml, celui de la v6, est le
commit `be0936fad9225a4cf97bd5622fe8c145aef83060` ; son calcul redonne le classement de la v6 cité plus bas, et un
fichier retiré s'y relit par `git show be0936f:<chemin>` (`docs/V6_1.md`).

## Les étapes

| Date (2026) | Étape | Ce qu'elle a fixé dans la méthode de la v6.1 | Documents, dans l'archive |
|---|---|---|---|
| 28 octobre | v1 : spécification et plan écrits avant les mesures, campagne de 21 langages sur un Cascade Lake | noyaux, trois piliers, poids 35 / 40 / 25, grille (règle v1) | `docs/METHODOLOGY.md` (plan, puis journal daté de tous les écarts jusqu'au 23 novembre) |
| 29 octobre | Premier audit, v2 | règle v2 de la grille, K10 hors score, 20 000 variantes de l'analyse | `docs/AUDIT_2026-10-29.md`, `docs/AUDIT_RESPONSE.md`, `docs/ANALYSIS_V2.md` |
| 29 octobre | Second audit, v3 | estimateur, références fixes, rééchantillonnage à résidus regroupés, étages | `docs/AUDIT2_2026-10-29.md`, `docs/AUDIT2_RESPONSE.md`, `docs/ANALYSIS_V3.md`, `docs/INSTRUMENTS_V3.md` |
| 30 octobre | Confrontation avec une étude voisine, second juge à l'aveugle | errata de la grille | `docs/CONFRONTATION.md` |
| 30 octobre au 7 novembre | Relecture de chaque langage ; harnais commun de K9 ; ajout de Swift, FreePascal, BQN et PHP | corrections des implémentations et de la grille, reprises dans `bench/` | `docs/<LANGAGE>.md` (25 documents), `docs/K9.md`, `docs/NOSIMD.md`, `docs/FINDINGS.md` |
| 18 et 19 novembre | Troisième remarque générale, plan de la v4 | les six points ci-dessous | `docs/AUDIT3_2026-11-18.md`, `docs/AUDIT3_RESPONSE.md`, `docs/V4_PLAN.md` |
| 19 novembre | Point 1 : une sonde par case de la grille | classes de preuve, sondes de `probes/` | `docs/GRID_AUDIT.md` |
| 19 et 20 novembre | Point 2 : trois tailles par noyau | tailles, règle des cellules manquantes | `docs/V4_SIZES.md` |
| 21 novembre | Point 3 : des conditions égales | R1 à R5 | `docs/V4_EQUAL.md` |
| 21 et 22 novembre | Point 4 : un code optimisé convergent | C1 à C6, catalogue des formes | `docs/V4_CONVERGE.md` |
| 22 novembre | Point 5 : le coût d'accès au plafond | rien : publié à côté du classement | `docs/V4_COST.md` |
| 22 novembre | Point 6 : une piste ouverte aux bibliothèques tierces | rien : publiée à côté du classement | `docs/V4_OPEN.md` |
| 22 et 23 novembre | Campagne finale : le classement de la v4 | — | `docs/V4_FINAL.md` |
| 24 novembre | Nettoyage du dépôt, sans changement de chiffre | `docs/METHOD.md`, `tools/check.sh` | ce document |
| 24 novembre | v4.1 : quatre corrections de l'analyse, sans mesure nouvelle | A1 à A4 ; ordre publié : le score moyen des variantes, qui est aussi le score affiché | `docs/V4_1.md` |
| 24 au 26 novembre | v5 : script d'installation des chaînes, une source par langage, C aussi par gcc ; campagne rejouée sur un autre processeur (machine 38), dont viennent les mesures du classement publié | A5 et A6 ; une campagne par modèle de processeur | `docs/V5.md` |
| 26 novembre | v5.1 : le mode du code naturel tiré au sort, entre deux modes puis entre trois, sans mesure nouvelle | A7 et A8 | `docs/V5_1.md` |
| 26 novembre | v5.2 : Zig classé, par exception, avec sa version de développement, remesurée à côté d'un témoin | l'exception et son astérisque ; le transport par témoin | `docs/V5_2.md` |
| 27 novembre | v5.3 : deux lectures ajoutées au rapport après une veille sur les bancs comparables, sans mesure nouvelle ; le classement reste celui de la v5.2 | la part de la variance du score que porte chaque composante ; le tri des écarts du code naturel, son registre des causes et son garde-fou | `docs/V5_3.md` |
| 27 novembre | v5.4 : l'erreur de mesure que le tri a retrouvée sur K1 de Go est corrigée ; Go est remesuré à part hors de l'expérience `simd` de sa chaîne, à côté de son binaire de la campagne et de C | la construction de Go en deux binaires ; le pont par une cellule de C ; les calculs « Go de la campagne » et « Campagne telle que mesurée » | `docs/V5_4.md` |
| 27 novembre | v6 : Python, JavaScript, PHP, BQN et Lua retirés du banc, sans mesure nouvelle ; le classement porte sur 20 langages | le périmètre ; les références prises parmi 20 langages ; deux classes de bruit au lieu de trois | `docs/V6.md` |
| 28 novembre | v6.1 : OxCaml à la place d'OCaml ; il est mesuré à part, à côté d'OCaml 5.5.2 pris pour témoin et de C pris pour pont : le classement publié | le transport d'un langage entier, par témoin pour la source commune et par pont pour ses formes propres ; la règle de la grille pour les extensions d'OxCaml ; la réplication sur les langages communs aux deux campagnes | `docs/V6_1.md` |
| 28 et 29 novembre | v7 : l'étude recentrée sur l'OLAP à un nœud ; dix requêtes de TPC-H et de ClickBench écrites dans les vingt langages selon une même architecture, DuckDB et ClickHouse pour repère, une note faite de mesures seules | tout : voir [`V7.md`](V7.md) et [`../olap/SPEC.md`](../olap/SPEC.md) | dans le dépôt |
| 29 et 30 novembre | v7.1 : une onzième requête, un grand tri ; le niveau spécialisé écrit dans cinq langages de plus (douze) ; Java lit sa mémoire hors tas par `sun.misc.Unsafe` ; le décodage aux positions retenues reçoit l'indication de non-recouvrement en D, Zig, Odin et Nim ; nouvelle campagne complète | [`V7.md`](V7.md), 23 et 24 | dans le dépôt |
| 30 novembre | v7.2 : le niveau spécialisé écrit dans cinq langages de plus (dix-sept) : Julia, Swift, Ada, OxCaml (AVX2) et Haskell (réduit à ce que GHC sait écrire) ; Java reste mesuré avec `sun.misc.Unsafe` ; nouvelle campagne complète, sur un autre démarrage de la machine : les cinq étages s'y retrouvent, le temps d'une requête (C20) et l'ordre du premier étage non | [`V7.md`](V7.md), 25 et 26 | dans le dépôt |
| 30 novembre | v7.3 : le niveau spécialisé de Chapel, que la raison d'abord donnée (« ni types vectoriels ni intrinsèques ») excluait à tort : essai fait, il atteint les intrinsèques de clang par des déclarations `extern` ; Fortran et Pascal, essayés aussi, ne peuvent pas l'écrire ; dix-huit langages ont ce niveau ; sans campagne nouvelle : mesure à part avec C pour témoin, le classement publié reste celui de la v7.2 | [`V7.md`](V7.md), 27 et 28 | dans le dépôt |
| 30 novembre et 1er décembre | v7.4 : une douzième requête, VK, la première en virgule flottante (dix plus proches voisins de SIFT1M par parcours exhaustif) ; un format de colonnes à quatre encodages (MSC2) ; deux relevés à côté de la note, la première exécution à froid et ce qui se recompilerait pour ARM ; le niveau spécialisé de Chapel entre dans la campagne ; nouvelle campagne complète, revenue dans le premier régime de la machine : quatorze langages dans 9 %, VK creuse le retard des six autres sans changer leur ordre, les rapports entre langages bougent avec le régime : le classement publié | [`V7.md`](V7.md), 29 et 30 | dans le dépôt |
| 2 décembre | v7.5 : une relecture, vérifiée point par point ; cinq affirmations corrigées (Zig mesuré par sa version de développement, Go deux fois, Haskell, Java) ; le protocole corrigé pour la suite (échauffement, plafond de répétitions) ; huit témoins mesurés à part (C en double, C sans vectoriseur, C par gcc, Zig stable, Go sans bornes et avec profil, Haskell) ; l'incertitude recalculée par un tirage apparié, les quatre campagnes réunies, un classement au meilleur niveau à côté de la note ; le classement publié reste celui de la v7.4 | [`V7.md`](V7.md), 31 et 32 | dans le dépôt |
| 5 décembre | v7.6 : une seconde relecture ; deux portages corrigés pour la prochaine campagne — en Go, l'insertion dans une table et l'écriture en partition, que le compilateur n'intégrait pas en ligne, écrites en deux temps (0,93 fois le temps d'avant, mesuré à part) ; en Haskell, une construction où LLVM vise enfin le processeur de la machine (T1 0,87, rien sur la note), avec la rétractation de l'essai et du témoin qui disaient l'avoir vérifié ; trois options mesurées et écartées (le vectoriseur d'OxCaml, `-B` et le profil de Go) ; le rang au meilleur niveau dans le tableau principal, ce que le « rang plausible » ne couvre pas, les limites de Pascal données pour celles de FPC 3.2.2 ; la campagne à part a tourné sur un autre processeur que la campagne publiée, contrairement à ce qu'écrivait le plan ; l'essai de Free Pascal de développement n'a pas pu avoir lieu ; le classement publié reste celui de la v7.4 | [`V7.md`](V7.md), 33 et 34 | dans le dépôt |
| 5 décembre | v7.7 : deux vérifications demandées par l'auteur — l'intégration en ligne des appels chauds en Java, C# et OxCaml (rien ne manquait, sauf un attribut en C# : VK à 0,95 fois son temps, rien sur la note) ; la version de développement de Free Pascal, qui devient la chaîne de Pascal par exception comme Zig (par son générateur LLVM : 0,73 fois le temps d'avant, 1,16 fois le temps de C au lieu de 1,58, mesuré à part) ; deux défauts de l'outil de mesure trouvés et corrigés en chemin (un témoin d'un langage compilé à la volée n'avait pas le protocole de son origine, et la mesure de C# a été refaite ; l'empreinte relevée pour C#, Java et Julia était celle d'un lanceur) ; le classement publié reste celui de la v7.4 | [`V7.md`](V7.md), 35 à 37 | dans le dépôt |
| 6 décembre | v7.8 : trois suites de la v7.7, demandées par l'auteur — le portage Pascal profilé (par le débogueur, faute d'outil du noyau) puis réglé pour LLVM : décodage par variables locales, compteurs de 32 bits, produit scalaire fusionné, et clang 23 à la place de clang 18 ; mesuré à part, 0,87 fois le temps du 5 décembre, soit 0,99 fois le temps de C (la 5e place si le gain vaut pour la campagne publiée) ; les binaires de Go et de C# n'embarquent plus l'identifiant du commit ; Java par GraalVM (1,01 au niveau portable, 1,95 au niveau spécialisé) et par l'OpenJDK 25 (0,98 : les versions 26 et 27 sont plus lentes sur T1, TS et T6) ; la machine virtuelle de Java n'est pas changée ; le classement publié reste celui de la v7.4 | [`V7.md`](V7.md), 38 et 39 | dans le dépôt |
| 7 décembre | v7.9 : les portages Java et C#, les deux des cinq derniers qui n'avaient jamais eu de profil, profilés à la demande de l'auteur (par le débogueur et la carte du code que chaque machine virtuelle écrit) puis réglés — en Java, des accès sans vérification de bornes dans l'agrégation de T1 et la sélection ; en C#, des écritures que son compilateur à la volée compile mieux (pointeurs qui avancent, compteurs de la taille d'un pointeur, une boucle au lieu de trois) ; dans les deux, un décodage scalaire par paires et par tables ; mesurés à part, 0,91 et 0,93 fois leur temps de la veille (T1 à 0,66 et T6 à 0,62 en Java, T6 à 0,69 et VK à 0,73 en C#), 1,46 et 1,35 fois le temps de C au lieu de 1,59 et 1,46, sans changer de place : sans le produit scalaire, qu'ils ne vectorisent pas, ils sont à 1,26 et 1,17 ; Go et OxCaml n'ont pas reçu ce décodage ; la machine virtuelle de Java reste l'OpenJDK 27 et la correction de `_JAVA_OPTIONS` est retirée du plan, décisions de l'auteur ; le classement publié reste celui de la v7.4 | [`V7.md`](V7.md), 40 et 41 | dans le dépôt |
| 7 décembre | v7.10 : le décodage que Java et C# avaient reçu le matin, porté en OxCaml et en Go à la demande de l'auteur, et le décodage seul — en OxCaml, deux valeurs par mot de 64 bits et des tables aux largeurs 1, 2 et 4 : T1 à 0,90 fois son temps et T6 à 0,88, mesurés à part, 0,98 sur les douze requêtes ; il reste dernier ; en Go, les paires ne gagnent rien et les tables rendent 8 % sur T1, soit 2,5 % sur T1 et T6 ensemble pour 3,0 % d'écart entre deux copies de C : la règle fixée avant la mesure retire ce réglage, et le portage de Go est revenu à son code du 6 décembre ; une mesure à trois passes n'établit pas un gain de quelques pour cent ; le classement publié reste celui de la v7.4 | [`V7.md`](V7.md), 42 et 43 | dans le dépôt |
| 7 décembre | v7.11 : Go et OxCaml profilés en entier, sur les douze requêtes et à côté de C, à la demande de l'auteur — en Go, une boucle : l'agrégation de T1, lue par adresse, passe de 30 à 19 instructions par ligne, et T1 à 0,87 fois son temps ; en OxCaml, la sélection par le signe d'une soustraction, les expressions de T1 en une boucle, et des adresses non boxées dans le tri, le hachage et la recherche : T1 et T6 à 0,93, TS à 0,94, 0,98 sur les douze requêtes ; mesurés à part en cinq passes, les deux réglages passent la règle fixée avant la mesure et restent ; aucune place n'en bouge, et OxCaml reste dernier ; les cinq derniers portages du classement publié ont maintenant tous eu leur profil ; trois écarts d'une requête, dont 17 % entre deux constructions du même code, ne se retrouvent pas hors campagne : une requête isolée d'une mesure à part se lit à 20 % près ; le classement publié reste celui de la v7.4 | [`V7.md`](V7.md), 44 et 45 | dans le dépôt |
| 14 décembre | v7.12 : les trois points que la v7.11 laissait à l'auteur, puis la campagne complète — le générateur de code par LLVM d'OxCaml n'est pas une chaîne à cette version, et rien n'en est mesuré ; VK reprise au niveau portable pour les compilateurs qui ne vectorisent pas : trois vecteurs à la fois devant la requête, VK à 0,79 fois son temps en Go, 0,73 en Java, 0,87 en OxCaml, mesurés à part, rien en C# ; les tables de Go, remesurées en cinq passes, reviennent (T1 à 0,94) ; le lanceur de Java ne retire plus de variable d'environnement ; puis la campagne `olap_g`, cinq passes à quatre fils et trois à un fil, quatre témoins dans la campagne même, sur un autre processeur que celle du 1er décembre : quinze langages dans 11 %, Pascal parmi eux et en tête sans que sa place soit établie, puis Haskell, Go, C# et Java, que rien ne départage, puis OxCaml ; trois étages au lieu de six ; deux copies de C y sont à 2 % de lui, et jusqu'à 14 % sur une requête ; rapportés à C, Pascal a gagné 39 % depuis le 1er décembre, Java 17 %, Go 13 %, C# 9 % et OxCaml 8 %, quand les portages inchangés bougent de 2 % au plus ; **le classement publié devient celui de cette campagne**, et celui de la v7.4 reste comme étape | [`V7.md`](V7.md), 46 à 48 | dans le dépôt |
| 15 décembre | v7.13 : la référence devrait-elle être en assembleur, a demandé l'auteur — une sonde hors campagne sur VK, T1 et T6, sur la seule référence : à forme égale, NASM et C font le même temps sur VK et sur T6 (de 1 à 4 %) ; c'est la forme qui compte, et le niveau spécialisé n'est pas le plafond de la machine (des noyaux écrits pour elle prennent de 0,42 à 0,59 fois son temps) ; sur T1 et T6 la forme rapide sort du plan commun, et rien n'y change ; sur VK elle y tient : la tranche transposée (64 vecteurs transposés une fois, leurs produits avec plusieurs requêtes calculés ensemble) entre dans la spécification, dans la référence et dans les dix-neuf portages, avec, pour les compilateurs qui ne vectorisent pas, une forme à huit accumulateurs trouvée en écrivant ; `campaign.py` mesure un portage contre ce qu'il était à un commit ; mesurées à part sur VK, les vingt implémentations contre leur code de la campagne : 0,58 fois le temps dans la référence au niveau portable et 0,50 au niveau spécialisé, de 0,47 à 0,94 au niveau portable de dix-huit portages (sans gain établi au-delà de la règle en C#, Java et OxCaml), de 0,42 à 0,82 au niveau spécialisé ; Haskell, qui y perdait au niveau portable (1,37), y garde son code ; 6 % de code en plus ; **le classement publié ne change pas** : il a mesuré les formes d'avant, et une campagne complète est laissée à l'auteur | [`V7.md`](V7.md), 49 à 51 | dans le dépôt |
| 15 décembre | v7.14 : une passe de réglage de VK avant toute campagne, recommandée à la fin de la v7.13 et retenue par l'auteur — six portages étaient derrière C au niveau portable (de 1,11 à 1,24 fois son temps), et non quatre ; une cause par portage, lue dans le code produit : la transposition restée scalaire en Fortran et en Ada, le compte des candidates en Pascal et en Swift, des normes calculées dans des registres de 512 bits en Pascal et en Mojo, une tranche non alignée en Odin ; trois faits mesurés sur la référence, qui ne change pas (une tranche décalée de 8 octets coûte 7 % ; des normes en registres de 512 bits ralentissent tout VK de 7 à 11 % à un fil) ; mesurés à part en quinze passes, sur une machine très agitée : les réglages de Fortran (0,82), de Pascal (0,88), d'Ada et de Mojo (0,91) restent au niveau portable, celui d'Odin au niveau spécialisé (0,84) ; ceux de Swift et du niveau portable d'Odin, non établis, sont retirés ; le niveau portable de C#, de Java et d'OxCaml reste sans gain ni perte établis ; la mesure touche son plancher, des binaires identiques s'y écartant de 7 à 9,5 %, et la règle de décision y est prise en défaut par une paire identique ; **le classement publié ne change pas**, et la campagne complète reste à la décision de l'auteur | [`V7.md`](V7.md), 52 et 53 | dans le dépôt |

Le classement de la v3 a été publié du 30 octobre au 23 novembre, avec ses notes et ses errata
(`docs/RANKING_V3.md`, `results/report_v3.md`).

## Ce que ces étapes ont établi

Tout ce qui suit décrit l'étude d'avant la v7 ; « la campagne publiée » y désigne celle de la v6.1 (25 et 26
novembre, machine 38). Hors les classements des 23, 24, 26 et 27 novembre, les chiffres ci-dessous viennent de
campagnes séparées, chacune sur son hôte ; ils ne sont pas remesurés dans cette campagne. Leur détail est dans le
document cité. Les classements
ci-dessous comptent 25 langages, sauf le dernier ; depuis la v6, le calcul du dépôt n'en classe plus que 20, et ceux
qu'il redonnait à l'identique se recalculent depuis le commit `de69749`.

* **Classement de la v3** (une taille par noyau, hôtes reliés par un témoin C, répliqué sur deux
  micro-architectures) : C, Odin, C++, C3, Zig, Rust, Nim, D, Ada, Chapel, Fortran, Swift, Julia, Mojo, C#,
  FreePascal, Java, Go, Haskell, OCaml, BQN, PHP, JavaScript, Python, Lua ; trois étages de 14, 5 et 6 langages.
* **Classement du 23 novembre** (v4, avant les quatre corrections de l'analyse) : C++, C, Odin, Rust, C3, Nim, D, Zig,
  Ada, Chapel, Fortran, Julia, Swift, Mojo, C#, Go, FreePascal, Java, Haskell, OCaml, BQN, JavaScript, PHP, Python,
  Lua ; deux étages de 19 et 6 langages ; C++ devant C dans 51 % des variantes. Son procès-verbal est
  `docs/V4_FINAL.md`, 12. Sur les mesures de la campagne publiée, la même méthode (« Méthode du 23
  novembre » de `results/report_final.md`) place C devant C++.
* **Classement du 24 novembre** (v4.1 : la même campagne, celle de la machine 35, après les corrections A1 à A4 ;
  publié jusqu'au 26 novembre) : C, C++, Odin, Rust, D, Nim, C3, Zig, Ada, Julia, Fortran, Chapel, Swift, Mojo, C#,
  Java, Go, FreePascal, Haskell, OCaml, BQN, JavaScript, PHP, Python, Lua ; deux étages de 19 et 6 langages ; C
  premier dans 69 % des variantes. La campagne publiée le redonne à deux échanges de voisins près
  (`docs/V5.md`, 9.6).
* **Classement du 26 novembre au matin** (v5 : la campagne publiée, avant que le mode du code naturel soit tiré au
  sort) : C, C++, Odin, Rust, Nim, D, C3, Zig, Ada, Julia, Fortran, Chapel, Mojo, Swift, C#, Java, Go, FreePascal,
  Haskell, OCaml, BQN, JavaScript, PHP, Python, Lua ; trois étages de 15, 4 et 6 langages ; C premier dans 69 % des
  variantes. Sans l'exception de Zig ni la correction de Go (`FINAL_ZIG17=1 FINAL_GOSIMD=1`), le calcul de la v5.4 le
  redonne à l'identique (« Sans A7 ») ; son procès-verbal est `docs/V5.md`, 9.
* **Classement du 26 novembre, 15 h** (v5.1, première forme : le mode du code naturel tiré entre R1 et le mode publié
  de chaque chaîne) : C, C++, Odin, Rust, Zig, Nim, C3, D, Ada, Julia, Fortran, Chapel, Mojo, Swift, C#, Java, Go,
  FreePascal, Haskell, OCaml, BQN, JavaScript, PHP, Python, Lua ; deux étages de 19 et 6 langages ; C premier dans
  63 % des variantes. Publié quelques heures : le tirage entre trois modes, qui l'a remplacé, garde les 25 places.
  Sans l'exception de Zig ni la correction de Go (`FINAL_ZIG17=1 FINAL_GOSIMD=1`), le calcul de la v5.4 le redonne à
  l'identique (« Sans A8 ») ; son procès-verbal est `docs/V5_1.md`, 8.
* **Classement du 26 novembre, 17 h** (v5.1 : le mode du code naturel tiré entre trois politiques, Zig mesuré par sa
  version stable comme les 24 autres) : C, C++, Odin, Rust, Zig, Nim, C3, D, Ada, Julia, Fortran, Chapel, Mojo, Swift,
  C#, Java, Go, FreePascal, Haskell, OCaml, BQN, JavaScript, PHP, Python, Lua ; deux étages de 19 et 6 langages ; C
  premier dans 59 % des variantes. Le calcul de la v5.4 le redonne à l'identique (« Campagne telle que mesurée ») ;
  son procès-verbal est `docs/V5_1.md`, 10.
* **Classement du 26 novembre au soir et du 27 novembre** (v5.2 et v5.3 : Zig par sa version de développement, Go
  encore mesuré dans le binaire de la campagne, dont K1 était faussé) : C, C++, Zig, Odin, Rust, Nim, C3, D, Ada,
  Julia, Fortran, Chapel, Mojo, Swift, C#, Java, Go, FreePascal, Haskell, OCaml, BQN, JavaScript, PHP, Python, Lua ;
  deux étages de 19 et 6 langages ; C premier dans 56 % des variantes. Le calcul de la v5.4 le redonne à l'identique
  (« Go de la campagne ») ; ses procès-verbaux sont `docs/V5_2.md`, 9, et `docs/V5_3.md`, 9.
* **Classement du 27 novembre, 17 h** (v5.4 : K1 de Go corrigé ; le dernier à 25 langages) : C, C++, Zig, Odin,
  Rust, Nim, C3, D, Ada, Julia, Fortran, Chapel, Mojo, Swift, C#, Go, Java, FreePascal, Haskell, OCaml, BQN,
  JavaScript, PHP, Python, Lua ; deux étages de 19 et 6 langages ; C premier dans 57 % des variantes. C'est l'état
  du commit `de69749` ; son procès-verbal est `docs/V5_4.md`, 9. Le classement de la v6 en garde les 20
  premiers, dans le même ordre, avec des scores plus hauts de 0,3 point au plus (`docs/V6.md`, 9).
* **Classement du 27 novembre au soir** (v6 : 20 langages, OCaml encore classé ; publié jusqu'au 28 novembre) : C,
  C++, Zig, Odin, Rust, Nim, C3, D, Ada, Julia, Fortran, Chapel, Mojo, Swift, C#, Go, Java, FreePascal, Haskell,
  OCaml ; deux étages, les 19 premiers puis OCaml seul (27,9) ; C premier dans 57 % des variantes. C'est l'état du
  commit `be0936f` ; son procès-verbal est `docs/V6.md`, 9.
* **Classement du 28 novembre** (v6.1 : OxCaml à la place d'OCaml ; le dernier avant la v7) : C, C++, Zig, Odin,
  Rust, Nim, C3, D, Ada, Julia, Fortran, Chapel, Mojo, Swift, C#, Go, Java, FreePascal, OxCaml, Haskell ; un seul
  étage. Il garde les 19 premiers de la v6, dans le même ordre, avec des scores plus bas de 0,1 point au plus
  (`docs/V6_1.md`, 11). C'est l'état du commit `64df370`.
* **Point 2, tailles** (`docs/V4_SIZES.md`). Entre la taille publiée seule et la moyenne des trois tailles, aucun
  langage ne bouge de plus de deux places ; l'effet de l'hôte est plus grand que celui des tailles.
* **Point 3, conditions égales** (`docs/V4_EQUAL.md`). Les vérifications et le stencil contigu ne déplacent aucun
  langage de plus de deux places ; le SIMD explicite dans K4 fait monter Zig de quatre places ; K3 rapporté à une
  boucle de référence fait reculer Nim et D de trois.
* **Point 4, convergence** (`docs/V4_CONVERGE.md`). 20 formes au catalogue, portées dans les 25 langages (230 formes
  écrites, 87 déjà présentes, 61 non écrivibles) ; aucun langage ne bouge de plus de deux places ; le gain vient des
  formes portées d'un langage à l'autre, surtout dans K4 et K8.
* **Point 5, coût d'accès au plafond** (`docs/V4_COST.md`, `results/report_cost.md`). La forme la plus rapide a
  3,5 fois les lignes du code naturel (médiane des 25 langages) ; un indice d'accès combine lignes ajoutées, code sans
  vérification et constructions propres à x86 : Mojo (0,50) et Odin (0,40) atteignent le plafond au meilleur prix. Mis
  à la place des catégories C et E de la grille, il ne déplace que Mojo de plus de deux places. Décision de l'auteur de
  l'étude (22 novembre) : la grille est gardée, l'indice est publié à côté.
* **Point 6, piste ouverte** (`docs/V4_OPEN.md`, `results/report_open.md`). 47 bibliothèques tierces dans 17 langages
  comblent 47 cases de la grille ; mesurées, elles ne battent la forme standard la plus rapide que dans 13 cellules
  sur 35, de beaucoup seulement en Python (NumPy) et en Lua ; par la grille seule, Rust passerait 1er (huit cases
  comblées), 4e avec les seules bibliothèques nommées d'avance. Décision de l'auteur de l'étude (22 novembre) : la
  piste ouverte reste à côté du classement.
* **Confrontation** (`docs/CONFRONTATION.md`). Une étude voisine classe C 11e sur 18 langages communs ; appliquer sa
  règle du « standard » à la grille et au code mesuré explique l'essentiel de l'écart : la règle de notation, et non
  les faits, fait le renversement.
* **Autres chaînes, versions et modes** (C par GCC, flang, Zig 0.18-dev, .NET 11, LuaJIT, Bun, CPython sans GIL…) :
  mesurés pendant la v3 (`docs/RANKING_V3.md`), pas dans la campagne publiée, sauf C par gcc
  (`docs/V5.md`, 9.5).
* **Faits de mécanisme** (`docs/FINDINGS.md` et les documents par langage) : la source des constats résumés dans le
  README, « Ce qui sépare vraiment les langages ».

## Ce que la v7 a gardé de ces étapes

* **Les plans datés**, poussés avant les mesures, et le procès-verbal de leurs écarts.
* **Le harnais** : constructions depuis les fichiers suivis par git, étalonnage, passes à ordre tiré au hasard, un
  seul modèle de processeur par campagne, résultat vérifié à chaque exécution, empreinte des binaires.
* **L'analyse d'incertitude** : rééchantillonnage des processus, variantes de poids, rang plausible, « devance le
  suivant », étages.
* **Le garde-fou** (`tools/check.sh`) : ce qui est publié se recalcule à l'octet près depuis les mesures brutes.
* **Vingt langages**, leurs chaînes (`env/install.sh`) et, pour chacun, ce que les relectures avaient appris de son
  compilateur.

Elle n'a pas gardé les noyaux hors OLAP, le code naturel, la grille jugée ni les poids des piliers
([`V7.md`](V7.md), 3).
