# Fortran : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : gfortran 16.2.0 (GCC), `-O3 -march=native -fwrapv -fwhole-program -fopenmp`, préprocesseur (`-cpp`).
* **Bibliothèques tierces** : aucune. Les fils sont ceux d'OpenMP (libgomp, livrée avec le compilateur).
* **Niveaux** : portable seulement (voir les manques).
* **Échappatoires** : `c_f_pointer` et `transfer` (pointeurs Fortran posés sur des adresses : colonnes chargées,
  arènes, tables, tampons de partition) ; `posix_memalign` et `madvise` par `bind(C)`. Aucune vérification de bornes :
  gfortran n'en fait que sur demande (`-fcheck=bounds`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | une routine par largeur, engendrée par le préprocesseur (`unpack.inc`, inclus 32 fois) : la norme n'a ni macro ni généricité sur une constante ; le préprocesseur est hors norme, mais admis par tous les compilateurs |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; la zone des valeurs est vue aussi par demi-mots (`c_f_pointer`) pour les dictionnaires, les jalons et les plages |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | comme la référence, par opérations sur des sections de tableaux (`s = s + a(k:k + 15) * b(k:k + 15)`, puis les moitiés) ; écrite par une boucle, la réduction n'est pas vectorisée (1,25 s à un fil contre 0,69). Depuis le 15 décembre 2026, ce produit ne sert plus qu'aux normes : les produits de VK passent par la tranche transposée (ligne suivante) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | comme la référence, par opérations sur des sections de tableaux : `t(j, k)` est la composante `k` du vecteur `j` ; une colonne du tableau porte donc une composante des 64 vecteurs, et `a = a + q(k) * t(:, k)` se vectorise, par des registres de 256 bits. Deux requêtes de front (`vk_many` : le langage ne distinguant pas la casse, `vk_front` serait `VK_FRONT`) ; le compte des candidates par `count`. Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,71 fois son temps au niveau portable (145 → 103 ms ; 1,35 × C). Gardée. Réglée le soir du 15 décembre ([`docs/V7.md`](../../docs/V7.md), 52 et 53) : écrite par une boucle à pas constant, la transposition (`vk_transpose`) restait scalaire, huit instructions par valeur, et prenait 22 % du temps de VK. Une tranche complète est maintenant lue par une table constante des rangs de ses vecteurs (`at`), dont gfortran fait des lectures groupées ; une tranche incomplète garde la boucle d'avant. Essayées hors campagne et moins bonnes : une boucle scalaire serrée (1,10 × C) et une section à indice vectoriel (de 1,05 à 1,11). Mesuré à part contre le code d'avant (quinze passes, quatre fils) : VK à 0,82 fois son temps, un gain à chacune des quinze passes (98,7 → 81,3 ms ; de 1,19 à 0,98 × C). Gain établi, réglage gardé |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Les arguments muets d'un sous-programme ne se recouvrent pas, par la règle du langage, tant qu'il n'est pas intégré à son appelant : `vk_transpose`, `vk_one` et `vk_many` sont gardés hors ligne (`!GCC$ ATTRIBUTES noinline`), comme elle l'était |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; les primitives reçoivent des tableaux de taille implicite, que la norme déclare sans recouvrement (l'équivalent de `restrict`) ; la sélection est rendue sans branchement par l'arithmétique (bit de signe de deux différences) |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence (`transfer` de 8 caractères vers un entier : une lecture de 8 octets) |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence (pointeurs sur la mémoire chargée) |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence : `posix_memalign`, puis `madvise` ; les fichiers sont lus par une lecture `stream` du langage |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence : tableau à deux dimensions posé sur la zone des valeurs, un vecteur par colonne |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; les tuples sont des types `bind(C)` vus par `c_f_pointer` ; l'ajout d'un tuple est une macro du préprocesseur |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence (types `bind(C)`) |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence ; le tuple est un type dérivé `bind(C)` posé sur l'adresse du tampon |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | tri écrit pour le tuple de TS (`ts_sort`, récursif, sur un tableau de taille présumée) : le langage n'a pas de généricité ; la comparaison est une fonction `pure`, intégrée en ligne |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence ; un pré-test (`d <= ` la distance du dixième) précède la comparaison complète, que le compilateur évalue sans branchement à chaque produit : VK passe de 0,66 à 0,61 s |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | une région parallèle d'OpenMP par phase : les fils sont créés à la première et gardés par la bibliothèque, qui les fait attendre activement un court moment avant de les bloquer (son réglage par défaut) ; compteur par `!$omp atomic capture` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas de SIMD explicite, de préchargement ni d'écriture non temporelle dans le langage : pas de niveau spécialisé. Essai
  du 30 novembre 2026 avec gfortran 16.2 ([`docs/V7.md`](../../docs/V7.md), 27) : pas de type vectoriel ; une primitive
  de GCC déclarée par `bind(C, name="__builtin_prefetch")` reste un symbole indéfini à l'édition de liens (GNAT les
  reconnaît, gfortran non) ; sous `!$omp simd`, la boucle de sélection n'est pas vectorisée (« complicated access
  pattern ») et `pack` est un appel de bibliothèque. Il faudrait écrire les noyaux en C.
* Pas de fils ni d'opération atomique dans le langage hors des co-tableaux : OpenMP, par directives.
* Pas d'entiers non signés : les hachages se calculent sur des entiers signés de 64 bits, avec `-fwrapv` pour que
  les multiplications débordent, `shiftr` pour les décalages logiques et `ishftc` pour les rotations.
* Pas de macro ni de généricité sur une constante : préprocesseur.
* Pas de tri dans la bibliothèque : les lignes de résultat (quelques centaines) sont triées par insertion.
* Pas de directive d'intégration en ligne : `-fwhole-program` rend les procédures du module locales, ce qui laisse le
  compilateur les intégrer ; l'ajout d'un tuple à une partition, qu'il n'intègre pas, est une macro.

**Ce que le réglage a appris** (mesuré à un fil, face à la référence C compilée par le même GCC).

* Sous `-fwrapv`, une somme de deux indices de 32 bits (`out(g + j)`) empêche la vectorisation : le décodage était
  deux fois plus lent que celui de C ; ses indices sont sur 64 bits.
* Une sélection écrite avec des comparaisons (`merge`, `.and.`) est compilée en saut dès que les bornes sont des
  constantes : elle est écrite par l'arithmétique seule.
* L'affectation d'un constructeur de structure à un tableau de cases est une boucle lente : les tables sont remplies
  par une affectation de mots (un `memset`). C16 est passé de 1,20 à 0,99 fois le temps de C.
* L'égalité de deux chaînes est écrite par mots de 8 octets jusqu'à 32 octets, et laissée à la comparaison de
  chaînes du langage (`memcmp`) au-delà.
