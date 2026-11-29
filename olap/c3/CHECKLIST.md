# C3 : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : C3 0.8.5 (LLVM 23), `-O3 --x86cpu=native`.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable. Le niveau spécialisé n'est pas écrit.
* **Échappatoires** : pointeurs bruts et conversions de pointeurs partout (colonnes chargées, arènes, tables,
  tampons) ; fonctions du système déclarées (`extern fn`) et fonctions de la bibliothèque C ; `-O3` compile sans
  les vérifications du mode sûr.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | une macro à paramètre de compilation (`$w`), le groupe déroulé par `$for`, et 32 enveloppes pour la table ; les mots d'un groupe sont lus avant que ses valeurs soient écrites (voir les manques) |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est une macro à corps (`@parts_each`) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : module générique `olap::qs <Type>`, la comparaison est une méthode `less` du type, intégrée en ligne |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `Thread`, `Mutex` et `ConditionVariable` de `std::thread` ; `Atomic{ulong}.add` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas d'équivalent de `restrict` : écrit comme dans la référence, le décodage n'était pas vectorisé (T1 à 1,28 fois
  le temps de C). Les routines lisent d'abord les mots d'un groupe dans des variables locales, puis écrivent ses 64
  valeurs : T1 revient à 1,03.
* Le tri de la bibliothèque standard n'est pas employé : les lignes de résultat (quelques centaines) sont triées
  par insertion.
