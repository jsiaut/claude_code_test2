# Odin : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Odin dev-2026-10 (LLVM 22), `-o:speed -microarch:native -no-bounds-check`.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable. Le niveau spécialisé n'est pas écrit.
* **Échappatoires** : multi-pointeurs (`[^]T`) et conversions de pointeurs partout (colonnes chargées, arènes,
  tables, tampons) ; `-no-bounds-check` ; fonctions du système déclarées (`foreign`) ; procédures `"contextless"`.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | comme la référence : une procédure à paramètre constant (`$W`), le groupe déroulé par `#unroll for`, et 32 enveloppes pour la table ; `#no_alias` sur ses pointeurs |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples d'une partition est écrit à chaque emploi (le langage n'a ni macro ni fermeture) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quick_sort($T, $less, …)`, le type et la comparaison sont des paramètres connus à la compilation ; la comparaison est `#force_inline` |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `core:thread`, `sync.Mutex` et `sync.Cond` ; `intrinsics.atomic_add_explicit` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.** Aucun qui ait changé l'architecture.
