# D : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : LDC 1.43.0 (D 2.113, LLVM 21), `-O3 -release -boundscheck=off -mcpu=native -singleobj`.
* **Bibliothèques tierces** : aucune (bibliothèque d'exécution et bibliothèque standard du langage).
* **Niveaux** : portable. Le niveau spécialisé n'est pas écrit.
* **Échappatoires** : pointeurs bruts et `cast` partout (colonnes chargées, arènes, tables, tampons) ; variables
  globales partagées par `__gshared` ; `-boundscheck=off` ; `@restrict` (attribut de LDC) ; fonctions de la
  bibliothèque C par les liaisons du langage, et `madvise` déclaré (`extern (C)`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | comme la référence : instances d'un gabarit paramétré par la largeur ; le groupe est déroulé par `static foreach` |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est un gabarit qui reçoit une fonction littérale |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : gabarit `quickSort(T, alias less)`, la comparaison est un paramètre du gabarit, intégrée en ligne |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `core.thread.Thread`, `Mutex` et `Condition` de `core.sync` ; `core.atomic.atomicFetchAdd` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.** Aucun qui ait changé l'architecture. Le ramasse-miettes du langage est présent mais sans objet : rien
n'est alloué sur son tas après le démarrage (les fils et leurs verrous).

**Ce que le portage a appris.**

* Une variable globale est locale à chaque fil par défaut : tout l'état partagé est déclaré `__gshared`.
* Une fermeture écrite dans une boucle partage ses variables entre les tours : les fils recevaient tous le même
  numéro, et le programme tournait sans fin sur des structures corrompues. Chaque fil est créé par un appel de
  fonction, qui a sa propre fermeture.
* `init` est une propriété prédéfinie de tout type : les initialisations s'appellent `setup`.
