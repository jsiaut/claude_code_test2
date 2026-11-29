# Java : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : OpenJDK 27.0.1 ; options `-XX:+UseTransparentHugePages --enable-native-access=ALL-UNNAMED`. Niveau
  spécialisé : `--add-modules jdk.incubator.vector` (API vectorielle, en incubation).
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable et spécialisé, ce dernier incomplet (voir les manques).
* **Échappatoires** : mémoire hors tas par l'API FFM (`java.lang.foreign`) ; un segment qui couvre tout l'espace
  d'adressage (`MemorySegment.NULL.reinterpret`) donne l'accès par adresse brute ; trois fonctions de la bibliothèque
  C appelées par `Linker` (`aligned_alloc`, `madvise`, `memcmp`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines engendrées par un programme (`GenUnpack.java` écrit `UnpackGen.java`), comme dans les moteurs écrits en Java : le langage n'a ni généricité sur les constantes ni macros, et son compilateur à la volée ne déroule pas la boucle générale (mesuré : T1 portable de 1 055 à 783 ms à un fil) |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence, sur des tableaux du tas |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence, par adresses |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | colonnes et arènes : `aligned_alloc` sur 2 Mio puis `madvise` ; les vecteurs de travail sont des tableaux du tas, mis en pages larges par l'option de la machine virtuelle |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence (un tableau de `long` par fil) |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; les tuples sont écrits champ par champ à une adresse |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | même disposition en mémoire, lue champ par champ : le langage n'a pas de types valeur pour la décrire ; les chaînes de 32 octets et plus sont comparées par `memcmp`, comme la référence, les autres par `MemorySegment.mismatch` |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `Thread`, moniteur (`wait`, `notifyAll`), `AtomicLong` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence ; les listes des fils sont des tableaux du tas, gardés d'une exécution à l'autre |

**Manques.**

* Pas de types valeur ni de pointeurs : tables, tuples et tampons sont des octets hors tas lus par décalages.
* Le compilateur à la volée ne vectorise pas le décodage : il est scalaire au niveau portable.
* Niveau spécialisé : l'API vectorielle donne le décodage, la sélection, l'agrégation de T1, la recherche de
  sous-chaîne, et les expressions et hachages par vecteur ; elle n'a ni écriture non temporelle ni préchargement : la répartition et les sondes restent celles
  du niveau portable.

**Ce que la reprise a appris** (29 novembre 2026).

* Comparer toutes les chaînes par `MemorySegment.mismatch` coûtait cher sur les longues : C33 à 1,7 fois le temps de
  C. Avec `memcmp` de la bibliothèque C à partir de 32 octets (appel déclaré `critical`, sans changement d'état du
  fil), C33 est à 1,5. En dessous de 32 octets, l'appel coûte plus que la comparaison : C16 passe de 1,2 à 1,3 si
  toutes les chaînes y vont.
