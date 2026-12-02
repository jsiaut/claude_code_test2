# Go : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : go 1.27.3, `GOAMD64=v4`. Niveau spécialisé : `GOEXPERIMENT=simd` (paquet `simd/archsimd`,
  expérimental). Ce paquet a aussi des types de 128 bits pour arm64 et pour wasm ; le portage emploie ceux de 256
  et de 512 bits, qu'il n'a que pour amd64. Un paquet `simd` portable, à largeur de vecteur indifférente, existe à
  côté, expérimental lui aussi : non essayé.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable et spécialisé, ce dernier incomplet (voir les manques).
* **Échappatoires** : `unsafe` (pointeurs et tranches sur la mémoire hors tas des colonnes, des arènes, des tables
  et des tampons) ; mémoire hors tas par `syscall.Mmap` et `syscall.Madvise`. Les vérifications de bornes restent
  là où le code passe par des tranches. Une option les coupe (`-gcflags=all=-B`), que le portage n'emploie pas :
  mesurée à part le 2 décembre (témoin `go_nobounds`), elle ne change rien, 0,99 fois le temps en moyenne
  géométrique des douze requêtes ([`docs/V7.md`](../../docs/V7.md), 32).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines engendrées par un programme (`gen_unpack.go` écrit `unpack_gen.go`) : le langage n'a pas de généricité sur les constantes ; chaque routine est la suite des 64 affectations d'un groupe, à positions constantes |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, somme préfixe par `archsimd` (`ConcatPermute`) |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit accumulateurs scalaires : le compilateur ne vectorise pas et ne fusionne pas la multiplication et l'addition en simple précision (VK portable à 7 × C) ; au niveau spécialisé, `archsimd`, par tranche : la réduction reste dans les registres, le code scalaire du compilateur (SSE) ne devant pas s'exécuter tant que les moitiés hautes des registres sont en usage |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | la primitive par tranche du niveau spécialisé (`dots`) charge déjà la requête une fois dans huit registres. Au niveau portable le code est scalaire, le compilateur ne vectorisant pas : pas de registres où garder 128 composantes |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; le compilateur ne vectorise pas : ces boucles restent scalaires au niveau portable |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence (tranches sur la mémoire chargée) |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence : `mmap` anonyme aligné sur 2 Mio, puis `madvise` ; rien de tout cela n'est dans le tas du ramasse-miettes |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence ; les produits d'une tranche sont calculés d'abord, puis comparés : une primitive par tranche |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; tuples typés par généricité (`push[T]`, `tuples[T]`) |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | tri écrit pour le type du tuple (`tsSort`) : une comparaison passée à une fonction générique ne serait pas intégrée en ligne ; il passe par une tranche, bornes vérifiées (par pointeurs `unsafe`, le gain n'est pas mesurable) |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | goroutines persistantes, bloquées sur un canal entre deux phases ; `sync.WaitGroup` ; `atomic.Uint64` ; `GOMAXPROCS` vaut le nombre de fils |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas de vectorisation automatique : au niveau portable, décodage, expressions et hachages par vecteur sont
  scalaires.
* Niveau spécialisé : `simd/archsimd` donne le décodage, la sélection, l'agrégation de T1, la recherche de
  sous-chaîne, et les expressions et hachages par vecteur, écrits ici à la main ; il n'a ni écriture non temporelle ni
  préchargement : la répartition et les sondes restent celles du niveau portable.
* Le code scalaire que le compilateur écrit en SSE (mises à zéro, copies) est lent tant que les registres AVX sont
  en usage : chaque primitive vectorielle finit par `ClearAVXUpperBits`, et réduit ses accumulateurs sans passer par
  la mémoire (mesuré : T1 spécialisé de 556 à 354 ms à un fil).
* Avec un profil des douze requêtes (`-pgo`, témoin `go_pgo`), mesuré à part le 2 décembre : 0,94 fois le temps du
  portage en moyenne géométrique ; C4 0,86, T1 0,87, T6 et T18 0,89. Le compilateur intègre alors en ligne les
  appels chauds. Le banc n'emploie de profil pour aucun portage : la mesure reste à côté.
