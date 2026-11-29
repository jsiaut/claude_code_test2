# Ada : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : GNAT 16.2.0 (GCC), Ada 2022, `-O3 -march=native -gnatn`.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable. Le niveau spécialisé n'est pas écrit (voir les manques).
* **Échappatoires** : `pragma Suppress (All_Checks)` (aucune vérification à l'exécution) ; `Ada.Unchecked_Conversion`
  d'une adresse vers des pointeurs sur des tableaux à bornes fixes (colonnes chargées, arènes, tables, tampons) et
  entre entiers signés et non signés ; clauses d'adresse ; `posix_memalign`, `madvise` et `__builtin_ctzll` importés.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | comme la référence : 32 instances d'un générique paramétré par la largeur ; `pragma Loop_Optimize (Unroll)` |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; les primitives reçoivent leurs tableaux en paramètres : les types de tableaux diffèrent pour 32 et 64 bits, et le compilateur sait qu'ils ne se recouvrent pas ; la sélection est rendue sans branchement par l'arithmétique (bit de signe de deux différences) |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence (mot lu par un enregistrement d'alignement 1) |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence (pointeurs sur la mémoire chargée) |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence : `posix_memalign`, puis `madvise` ; les fichiers sont lus par `Ada.Streams.Stream_IO` |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence (enregistrements `Convention => C`) |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : procédure générique `Quick_Sort` (type des éléments, type du tableau, comparaison), instanciée pour le tuple ; les parts sont passées en tranches du tableau |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | tâches du langage, créées une fois, bloquées entre deux phases sur une famille d'entrées d'un objet protégé ; compteur par `System.Atomic_Operations.Integer_Arithmetic` (Ada 2022) |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Niveau spécialisé : le langage n'a ni types vectoriels ni intrinsèques ; GNAT donne accès à ceux de GCC
  (`pragma Import (Intrinsic, …)`, types vectoriels par `Machine_Attribute`), fonction par fonction et sans
  documentation de leurs signatures. Ce niveau n'est pas écrit.
* Pas d'équivalent de `restrict` : le non-recouvrement des tableaux d'une primitive ne se dit que par leurs types.
* Les comparaisons de chaînes sont celles des tableaux du langage : égalité de deux tranches (le compilateur appelle
  `memcmp`) et ordre lexicographique prédéfini.
