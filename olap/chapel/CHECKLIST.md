# Chapel : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Chapel 2.10 compilé depuis les sources, backend LLVM 22, `chpl --fast`, `CHPL_TARGET_CPU=native`,
  un seul nœud (`CHPL_COMM=none`), tâches de l'exécutif sur qthreads.
* **Bibliothèques tierces** : aucune (modules standard `CTypes`, `IO`, `Time`, `Sort`, `BitOps`, `OS.POSIX`).
* **Niveaux** : portable. Le niveau spécialisé n'est pas écrit.
* **Échappatoires** : toutes les données passent par les pointeurs C du langage (`c_ptr`, `deref()`, `c_ptrTo`,
  conversions de pointeurs) et non par ses tableaux ; fonctions du système déclarées (`extern proc` :
  `posix_memalign`, `madvise`) ; `--fast` (ni bornes, ni pointeurs nuls, ni débordements vérifiés).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | une procédure à paramètre de compilation (`param W`), les deux formes de la référence ; le groupe est déroulé par `for param` |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est un itérateur (`iter partsEach`), intégré par le compilateur |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence (`record` de même disposition) |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quickSort(first: c_ptr(?T), …)` générique, la comparaison `less` du type est résolue à l'instanciation et intégrée en ligne |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | les fils de l'exécutif, créés au démarrage ; une boucle `coforall` par phase, une tâche par fil ; `atomic int` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Rien qui ait coûté ici : enregistrements à disposition fixe, pointeurs, spécialisation et déroulage à la
  compilation, tâches et atomiques sont dans le langage. Les tableaux du langage, ses domaines et ses
  distributions ne servent pas : le moteur est écrit dans son sous-ensemble d'interopérabilité avec C.
* Pas d'équivalent de `restrict` pour les pointeurs C. La forme de la référence se vectorise tout de même ; T1
  reste à 1,2 fois le temps de C, écart réparti entre le décodage et les boucles d'expressions et d'agrégation
  (même partage du temps qu'en C, relevé par échantillonnage).

**Ce que le portage a appris.**

* Lire les mots d'un groupe avant d'écrire ses valeurs, forme qui sert ailleurs quand `restrict` manque (C3, Swift,
  Haskell), est ici plus lente que la boucle de la référence : T1 à 1,6 au lieu de 1,2. La forme de décodage se
  choisit par compilateur, pas par backend : C3, Swift et Chapel passent tous par LLVM.
* `bytes` est un type du langage : un paramètre, un champ ou une variable de ce nom donne des erreurs de syntaxe en
  cascade, loin de leur cause.
* Les pointeurs C ne se comparent pas par `<` : les parcours s'arrêtent sur une égalité.
