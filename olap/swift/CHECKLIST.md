# Swift : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Swift 6.4.2 (LLVM 21 de la chaîne), `-swift-version 6 -Ounchecked -wmo -target-cpu native`.
* **Bibliothèques tierces** : aucune (bibliothèque standard, `Synchronization`, et `Foundation`, livrée avec la
  chaîne).
* **Niveaux** : portable. Le niveau spécialisé n'est pas écrit.
* **Échappatoires** : pointeurs non vérifiés partout (`UnsafePointer`, `UnsafeMutablePointer`, mémoire réinterprétée
  par `assumingMemoryBound` et `loadUnaligned`) ; opérateurs à enveloppe (`&+`, `&*`) ; état partagé déclaré
  `nonisolated(unsafe)` ; `-Ounchecked` (ni bornes ni débordements vérifiés) ; fonctions de la bibliothèque C par
  l'import que fait `Foundation`.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines écrites par un programme (`gen_unpack.swift`), en quatre formes selon la largeur (voir les manques) |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est un itérateur (`PartsIter`) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quickSort<T: Comparable>` sur des pointeurs non vérifiés, la comparaison est l'opérateur `<` du type ; le compilateur spécialise la fonction et l'intègre en ligne |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `Thread` et `NSCondition` de `Foundation` ; `Atomic<UInt64>` de `Synchronization` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas d'équivalent de `restrict`, et pas de déroulage de boucle à la compilation. Le texte des routines de décodage
  est engendré, et sa forme suit ce que le compilateur vectorise sans cette garantie : tableau d'entiers pour 8, 16
  et 32 bits ; boucle par octet pour 2 et 4 bits ; demi-mots de 32 bits pour 1 bit ; ailleurs, les mots du groupe
  lus avant que ses 64 valeurs soient écrites. D, compilé par le même LLVM 21 mais avec `@restrict`, garde la boucle
  de la référence.
* `Synchronization` n'a pas de variable de condition : les fils attendent sur des `NSCondition` de `Foundation`.

**Ce que le portage a appris.**

* Une structure passée par `inout` à une fonction non intégrée reste en mémoire dans toute la boucle qui l'emploie :
  ses champs sont relus et réécrits à chaque tour. Les doublements de table et l'avance de l'itérateur rendent donc
  une nouvelle valeur au lieu de modifier la leur (C4 : de 1,10 à 1,00 fois le temps de C).
* Écrites en ligne droite comme les autres, les routines des largeurs qui divisent 64 étaient mal vectorisées (le
  compilateur ramène certaines valeurs à 32 bits et pas les autres) : T1 à 1,22. Avec les formes ci-dessus, le
  décodage prend le même temps qu'en C, et T1 est à 1,14 : le reste est dans les boucles de sélection et
  d'agrégation, dont le code machine est un peu moins bon.
* Garder les vérifications (`-O`) coûte 1 à 2 % sur la moyenne des dix requêtes : presque tout passe déjà par des
  pointeurs non vérifiés et des opérateurs à enveloppe.
* Le mode Swift 6 refuse tout état global modifiable partagé : il est déclaré `nonisolated(unsafe)`, et les tâches
  sont des fonctions globales qui en prennent une copie à leur entrée.
