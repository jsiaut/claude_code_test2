# C# : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : .NET 10 (SDK 10.0.403), configuration Release ; compilation à niveaux et PGO dynamique (réglages par
  défaut), ramasse-miettes de station. Depuis le 6 décembre, le SDK n'interroge plus git
  (`EnableSourceControlManagerQueries` à faux) : l'assemblage n'embarque ni l'identifiant du commit ni, dans ses
  symboles, l'adresse du dépôt ; son empreinte ne dépend que de ses sources, et les corps de méthodes sont les mêmes
  à l'octet près ([`docs/V7.md`](../../docs/V7.md), 38 et 39).
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable et spécialisé (constante `SPECIAL` : intrinsèques AVX-512 de `System.Runtime.Intrinsics`,
  les mêmes que la référence, écritures non temporelles et préchargement compris ; les expressions et les hachages
  par vecteur y sont écrits à la main, faute de vectorisation automatique).
* **Échappatoires** : code `unsafe` (pointeurs, tampons `fixed`, `stackalloc`) ; mémoire native
  (`NativeMemory.AlignedAlloc`) ; une fonction du système par `DllImport` (`madvise`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines engendrées par un programme (`GenUnpack.cs` écrit `UnpackGen.cs`) ; table de pointeurs de fonctions. Le code étant scalaire, chaque routine sort deux valeurs par écriture de 64 bits (la paire est prise d'un seul décalage, ses deux valeurs écartées à 32 bits l'une de l'autre), et les largeurs 1, 2 et 4 lisent dans une table les 8, 4 ou 2 valeurs d'un octet ; la base est ajoutée par paires quand aucune retenue ne peut passer d'une valeur à sa voisine, sinon ensuite, valeur par valeur. Jusqu'au 6 décembre : les 64 affectations d'un groupe, une valeur à la fois. Une première forme, générique sur un type valeur qui porte la largeur, était spécialisée mais non déroulée par le compilateur à la volée (mesuré : T1 portable de 835 à 481 ms à un fil) |
| Calcul d'expressions | décodage aux seules positions retenues | une seule lecture de huit octets à l'octet où commence la valeur, au lieu des deux mots que combine la référence ([`SPEC.md`](../SPEC.md), 4.1) ; rangs de la taille d'un pointeur |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, somme préfixe par `Avx512F.AlignRight32` |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit accumulateurs scalaires et `MathF.FusedMultiplyAdd` : le compilateur à la volée ne vectorise pas (VK portable à 8 × C) ; les deux pointeurs avancent de huit en huit, sans rang : un rang entier de 32 bits était étendu à chaque accès (six instructions par composante, quatre depuis le 7 décembre) ; intégré en ligne par l'attribut `AggressiveInlining` depuis le 5 décembre (il restait un appel par couple de vecteurs : VK à 0,95 fois son temps avec l'attribut, de 968 à 928 ms, mesuré à part le 5 décembre ; rien sur la note) ; au niveau spécialisé, `Vector512<float>` et `Avx512F.FusedMultiplyAdd`, avec une réduction par moitiés écrite (`Vector512.Sum` coûte la moitié du temps de VK). Depuis le 15 décembre 2026, ce produit ne sert plus qu'aux normes : les produits de VK passent par la tranche transposée (ligne suivante) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | au niveau portable, le compilateur à la volée ne vectorise pas la rangée : la tranche est parcourue quatre vecteurs à la fois, voisins dans chaque rangée, deux requêtes de front (`VkFront`), huit accumulateurs dans des registres, `MathF.FusedMultiplyAdd`. Hors campagne, cette forme faisait jeu égal avec le produit d'avant (de 0,96 à 1,00) : chaque multiplication-addition y garde deux mouvements de registres, comme avant. Au niveau spécialisé (`Vector512<float>`) : transposition en deux temps (`Weave`, `Quarters`) qui se passent seize registres par la pile (`stackalloc`), quatre requêtes de front, masque de la comparaison. Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,87 fois son temps au niveau portable (880 → 963 ms ; 11,83 × C) et à 0,45 au niveau spécialisé (133 → 60,7 ms ; 1,01 × C). Gardée aux deux niveaux. Au niveau portable, le rapport est la médiane des rapports pris passe par passe, qui vont de 0,78 à 1,13 ; les temps eux-mêmes bougent de 688 à 994 ms d'une passe à l'autre, si bien que la médiane des temps du portage (963 ms) dépasse celle de son témoin (880) : ce gain passe le seuil de la règle (4,4 %) et n'est pas établi au-delà. Remesuré le soir du même jour avec quinze passes ([`docs/V7.md`](../../docs/V7.md), 52 et 53) : 0,93 au niveau portable, dix passes sur quinze sous 1, de 0,82 à 1,20 (878 → 814 ms ; 10,34 × C) : ni gain ni perte établis, la mesure ne lisant rien sous 8 à 10 % ; la tranche y reste à égalité, pour que le portage n'ait qu'une écriture de VK. Au niveau spécialisé, le gain se retrouve : 0,43, à chacune des quinze passes (147 → 63,7 ms ; 1,05 × C) |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente). Au niveau portable, chaque composante de la requête, lue une fois, sert quatre vecteurs voisins, et les huit accumulateurs sont des variables locales, dans des registres ; au niveau spécialisé, chaque composante de la requête est diffusée dans un registre une fois par ligne |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; le compilateur à la volée ne vectorise pas, et ces boucles restent scalaires au niveau portable. Elles sont écrites pour lui : les trois expressions de T1 dans une seule boucle, les boucles de sélection avec des compteurs de la taille d'un pointeur et un test d'intervalle par le signe d'une soustraction, les sommes de l'agrégation de T1 sous la forme `g[k] = g[k] + v` |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence (`ReadOnlySpan<byte>` sur les octets chargés) |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence : mémoire native alignée sur 2 Mio, puis `madvise` |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence (structures, pointeurs) |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : `QuickSort<T, C>` sur des pointeurs, la comparaison est un membre statique abstrait d'interface, porté par un type valeur ; le compilateur à la volée spécialise la méthode et l'intègre en ligne |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `Thread`, `Monitor` (`Wait`, `PulseAll`), `Interlocked` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manque.** Pas de vectorisation automatique : au niveau portable, décodage, expressions et hachages par vecteur
sont scalaires.

**Intégration en ligne, vérifiée** (5 décembre 2026, v7.7). Le désassemblage du JIT (`DOTNET_JitDisasm`) des tâches de
chaque requête, dans leur dernière version optimisée : aucun appel ne reste vers `Parts.Push`, `Map.Upsert`, `Map.Find`,
`SMap.Add`, `List.Push`, `Bloom.Test`, `Hash64` ni `PartOf` ; restent les chemins froids (`Grow`, `Chunk`, marqué
`NoInlining`), les primitives par vecteur et le tri récursif. Seul le produit scalaire du niveau portable n'avait pas
l'attribut que porte celui du niveau spécialisé ; il l'a maintenant. Mesuré à part
([`results/witness4`](../../results/witness4)) : VK à 0,95 fois son temps, 1,00 sur les douze requêtes
([`docs/V7.md`](../../docs/V7.md), 35 à 37).

**Ce que le profil a montré** (7 décembre 2026, v7.9 ; [`results/witness6`](../../results/witness6),
[`docs/V7.md`](../../docs/V7.md), 40 et 41). Le portage n'avait jamais eu de profil. Le débogueur relève le compteur
ordinal de chaque fil, et la carte que l'environnement d'exécution écrit (`DOTNET_PerfMapEnabled`) rapporte les adresses
aux méthodes.

* **Trouvé et repris** : des écritures que le compilateur à la volée compile mal. Le produit scalaire : six instructions
  par composante, le rang de 32 bits étant étendu à chaque accès ; quatre avec deux pointeurs qui avancent. La
  sélection : 16 instructions par ligne, 8 avec des compteurs de la taille d'un pointeur et le test par le signe.
  L'agrégation de T1 : 29, l'adresse de chaque champ écrit par `+=` étant calculée à part ; 18 en écrivant
  `g[k] = g[k] + v`. Les trois boucles d'expressions de T1 : 28 par ligne, 16 en une seule. Le décodage scalaire, par
  paires et par tables, la base ajoutée dans la paire quand aucune retenue ne peut passer d'une valeur à sa voisine. Le
  décodage aux positions retenues, en une lecture.
* **Mesuré à part**, contre le portage du 6 décembre (témoin `csharp_v78`) : 0,93 fois son temps au niveau portable, T6
  à 0,69 et VK à 0,73 sur les trois passes ; T1 ne s'y lit pas (0,79, 0,96 et 0,99 selon la passe ; 0,85 dans un essai
  de contrôle) ; 0,97 au niveau spécialisé (T6 0,86). Rapporté à C : de 1,46 à 1,35 ; sans VK, 1,17. Aucune place n'en
  dépend.
* **Essayé, sans gain, et non gardé.** L'état de la table de hachage dans des variables locales et l'agrandissement
  sorti de la boucle (C4 0,96 puis 1,02 d'un essai à l'autre) ; la répartition sans appel dans la boucle (C4 0,95, dans
  le bruit).
* La tâche de VK tourne d'un bout à l'autre dans du code de remplacement à la volée (OSR) : sans effet, son temps ne
  change pas quand la méthode est recompilée.

**VK : trois vecteurs à la fois, essayé sans gain** (14 décembre 2026, v7.12 ; [`docs/V7.md`](../../docs/V7.md), 46).

* La forme qui rend 21 % à Go et 27 % à Java sur VK ne rend rien ici : le produit est déjà fusionné, à huit voies. Essai
  alterné, neuf tours : trois vecteurs à quatre voies, 1,05 fois le temps ; deux à quatre voies, 1,08 ; quatre à deux,
  1,11 ; deux à huit, 0,97, quand le même binaire lancé deux fois est à 0,99. Le portage ne change pas.
