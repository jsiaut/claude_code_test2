# Rust : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : rustc 1.99.1, édition 2024, `-C opt-level=3 -C target-cpu=native -C codegen-units=1`.
* **Bibliothèques tierces** : aucune (bibliothèque standard seule).
* **Niveaux** : portable et spécialisé (`--cfg special` : intrinsèques AVX-512 de `std::arch`, les mêmes que la
  référence).
* **Échappatoires** : `unsafe` pour les pointeurs bruts des arènes, des tables, des tampons de partition et des
  colonnes, et pour les accès sans vérification de bornes des primitives ; `unsafe impl Sync` et `Send` sur ces
  structures ; durée de vie de la tâche d'une phase effacée par `transmute` (les fils sont persistants) ; une fonction
  du système déclarée à la main (`madvise`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | comme la référence : fonctions à paramètre constant (`const W`), table de 33 pointeurs écrite à la main |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit voies, et `mul_add` pour la fusion : à seize voies, rustc prend des registres de 512 bits, plus lents ici (0,97 s à un fil contre 0,73) |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | une fonction à références : `&` pour la requête, la tranche et les normes, `&mut` pour les dix meilleurs, seuls modifiés. Derrière cette frontière le compilateur garde la requête dans des registres ; dans la fermeture d'origine, où tout venait de pointeurs bruts, il la relisait. VK passe de 0,73 à 0,69 s au niveau portable (1,23 × C) et de 0,55 à 0,50 s au niveau spécialisé (1,05 × C). Les voies écrites en mémoire puis réduites à part, comme en D, donnent 0,75 s : rustc vectorise alors en travers des vecteurs, par lectures dispersées |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence (tranches de même longueur, parcourues ensemble) |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence (tranches sur les octets chargés) |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence (`std::alloc` aligné sur 2 Mio, puis `madvise`) |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; tuples typés (`Parts::push<T>`, `parts_each::<T>`) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence (`#[repr(C)]`) |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `quick_sort<T: Copy>` sur des pointeurs bruts, la comparaison est une fermeture (`impl Fn`), intégrée en ligne |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | comme la référence : `std::thread`, `Mutex`, `Condvar`, `AtomicU64` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | les tâches rendent leur résultat au fil principal (`Pool::run` rend un `Vec`) au lieu d'écrire dans un tableau partagé ; arènes, vecteurs de travail et tampons restent par fil |

Ce qui change de forme : le niveau est choisi par `--cfg special` (module `level`) ; au niveau portable, les appels de
préchargement sont des fonctions vides sous une constante fausse, et disparaissent à la compilation ; les lignes du
résultat final (quelques centaines) sont dans un `Vec` de l'allocateur général.
