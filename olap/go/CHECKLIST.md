# Go : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : go 1.27.3, `GOAMD64=v4`. Niveau spécialisé : `GOEXPERIMENT=simd` (paquet `simd/archsimd`,
  expérimental). Ce paquet a aussi des types de 128 bits pour arm64 et pour wasm ; le portage emploie ceux de 256
  et de 512 bits, qu'il n'a que pour amd64. Un paquet `simd` portable, à largeur de vecteur indifférente, existe à
  côté, expérimental lui aussi : non essayé. Depuis le 6 décembre, `-buildvcs=false` : le binaire n'embarque plus
  l'identifiant du commit, et son empreinte ne dépend que de ses sources ; le code machine est le même
  ([`docs/V7.md`](../../docs/V7.md), 38).
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable et spécialisé, ce dernier incomplet (voir les manques).
* **Échappatoires** : `unsafe` (pointeurs et tranches sur la mémoire hors tas des colonnes, des arènes, des tables et
  des tampons) ; mémoire hors tas par `syscall.Mmap` et `syscall.Madvise`. Les vérifications de bornes restent là où le
  code passe par des tranches : le compilateur en garde 321 dans les trois fichiers du niveau portable (260 dans
  `olap.go`, 29 dans `portable.go`, 32 dans `unpack_gen.go` ; 51 de plus dans le tri de la bibliothèque), comptées par
  `-gcflags=-d=ssa/check_bce/debug=1`. Une option les retire toutes (`-gcflags=all=-B` : 0). Mesurée à part deux fois
  (témoin `go_nobounds`), elle ne rend rien : 0,99 fois le temps le 2 décembre, 1,00 le 5 sur le portage récrit, en
  moyenne géométrique des douze requêtes. Elle est écartée, et le portage garde ses vérifications
  ([`docs/V7.md`](../../docs/V7.md), 32 et 34).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines engendrées par un programme (`gen_unpack.go` écrit `unpack_gen.go`) : le langage n'a pas de généricité sur les constantes ; chaque routine est la suite des 64 affectations d'un groupe, à positions constantes. Depuis le 7 décembre, aux largeurs 1, 2 et 4, les 8, 4 ou 2 valeurs d'un octet d'entrée sont lues toutes faites dans une table et écrites par mots de 64 bits, et à la largeur 32 un mot d'entrée est repris tel quel : 0,12 ns par valeur au lieu de 0,23 à 0,27. Aux autres largeurs, écrire deux valeurs par mot ne gagne rien (0,99 fois le temps) : la forme d'avant reste |
| Calcul d'expressions | décodage aux seules positions retenues | une seule lecture de huit octets à l'octet où commence la valeur, au lieu des deux mots que combine la référence ([`SPEC.md`](../SPEC.md), 4.1) : 0,90 ns par position au lieu de 1,25 ; commun aux deux niveaux |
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
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; tuples typés par généricité (`take[T]`, `tuples[T]`) ; l'écriture d'un tuple et l'insertion dans une table sont en deux temps au site d'appel (voir les manques) |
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
* Pas de directive d'intégration en ligne. Le compilateur n'intègre une fonction que sous un coût de 80, et un
  appel qu'il n'intègre pas en vaut 57 (`-gcflags=-m=2`) : aucune fonction ne peut porter à la fois un chemin court
  et l'appel de son cas rare. Jusqu'au 5 décembre, l'insertion dans une table (`upsertFresh`, coût 141 ;
  `(*SMap).add`, 173) et l'écriture d'un tuple dans une partition (`push[T]`, 94) restaient des appels, une fois
  par ligne, dans huit requêtes sur douze, là où la référence les intègre (`static inline`) ; cette liste donnait
  le manque comme sans remède hors profil. Elles sont maintenant écrites en deux temps aux sites d'appel : `slot`,
  intégrée, rend la case de la clé ou la case vide où elle irait, puis `claim`, hors ligne, prend la case ; `full`
  et `take`, intégrées, puis `chunk`, hors ligne. Mesuré à part le 5 décembre (témoin `go_before`, quatre fils,
  [`results/witness2`](../../results/witness2)) : 0,93 fois le temps d'avant en moyenne géométrique des douze
  requêtes, aux deux niveaux. Niveau portable : T18 de 395 à 319 ms (0,83), C4 de 79,7 à 62,2 ms (0,78), C16 de
  237 à 205 ms (0,87), C12 de 76,9 à 71,1 ms, C33 de 531 à 484 ms et TS de 287 à 266 ms (0,92 à 0,93) ; T1, T6,
  T9, C20, C36 et VK de 0,98 à 1,03. La campagne publiée mesure le portage d'avant.
* Avec un profil des douze requêtes (`-pgo`, témoin `go_pgo`) : 0,94 fois le temps du portage d'avant, le
  2 décembre (C4 0,86, T1 0,87, T6 et T18 0,89) ; 1,01 le 5 décembre sur le portage récrit. Ce que le profil
  rendait sur C4 et T18, le portage l'a maintenant sans lui, et davantage. Ce qu'il rendait sur T1 et T6 ne se
  retrouve pas dans la seconde mesure (1,00 et 1,05 ; autre machine, autre profil) : la cause n'est pas cherchée.
  Le banc n'emploie de profil pour aucun portage : la mesure reste à côté.
