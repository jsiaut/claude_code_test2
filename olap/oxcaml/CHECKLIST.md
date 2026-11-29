# OxCaml : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : OxCaml 5.4.0-ox7 (optimiseur flambda2), `ocamlopt -O3 -unsafe`.
* **Bibliothèques tierces** : aucune (`unix` et `stdlib_upstream_compatible`, livrées avec le compilateur).
* **Niveaux** : portable. Le niveau spécialisé n'est pas écrit ; le langage a pourtant des vecteurs explicites.
* **Échappatoires** : colonnes, arènes, tables et tampons sont de la mémoire du système, désignée par son adresse
  et lue par les primitives d'adresse du compilateur (`caml_native_pointer_*`, `[@@builtin]` : une instruction
  chacune ; `build.sh` donne leurs symboles à l'éditeur de liens) ; fonctions de la bibliothèque C appelées
  directement, arguments en entiers de la machine (`aligned_alloc`, `madvise`, `memset`, `memcpy`, `memcmp`,
  `pread`) ; `-unsafe` ; `Obj.magic` pour le descripteur de fichier.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines écrites par un programme (`gen_unpack.ml`), en code scalaire : les mots du groupe sont lus, puis ses 64 valeurs écrites ; 8, 16 et 32 bits lus tels quels |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence, en entiers non boxés (`int64_u`) ; boucles scalaires |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | colonnes et arènes ; les vecteurs de travail sont des tableaux d'entiers non boxés du tas du langage (quelques dizaines de kilo-octets par fil) |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est écrit en boucles à chaque emploi |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence ; les tuples sont écrits champ par champ à une adresse |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | tri écrit pour le tuple de TS, sur la mémoire hors tas, par adresses ; les champs sont comparés en `int64_u` (5 % de mieux qu'en `int` étiquetés) ; la plus grande part est triée par l'appel terminal |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | un domaine par fil (`Domain`), `Mutex` et `Condition` ; `Atomic.fetch_and_add` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence ; les enregistrements modifiables d'un fil sont créés par sa tâche |

**Manques.**

* Pas de vectorisation automatique : le décodage, les boucles d'expressions et la sélection restent scalaires. C'est
  l'essentiel de l'écart : T1 à 2,4 fois le temps de C, T6 à 1,7, C36 à 1,9.
* Les entiers du langage ont 63 bits et une marque : les mots de 64 bits des données passent par un type non boxé,
  et chaque accès à un tableau ou à une adresse remet ou retire la marque. La boucle d'agrégation de T1 compte une
  trentaine d'instructions par ligne, contre dix-sept en C.
* Ni déroulage de boucle ni spécialisation sur une constante à la compilation : le texte des routines de décodage
  est engendré.
* Le ramasse-miettes est présent mais sans objet : rien n'est alloué sur son tas pendant une requête, hors quelques
  petits enregistrements par tâche.

**Ce que le portage a appris.**

* Alloués d'avance côte à côte, les enregistrements des fils (compte d'une table, longueur d'une liste)
  partageaient des lignes de cache : à 4 fils, C4 était à 2,27 fois le temps de C pour 1,23 à un fil. Créés par
  chaque tâche, ils vivent dans la mémoire de leur domaine : C4 revient à 1,23 à 4 fils.
* La comparaison des chaînes par mots de 8 octets convient aux chaînes courtes ; à partir de 32 octets, la fonction
  de la bibliothèque C, qui en compare 64 à la fois, fait passer C33 de 1,81 à 1,59.
* Les points d'arrêt que le compilateur pose dans chaque boucle (pour que le ramasse-miettes puisse arrêter les
  domaines) coûtent 1 à 3 % : ils sont gardés.
* Dans cette version, les types non boxés s'écrivent `int64_u`, `int32_u` et `nativeint_u`.
