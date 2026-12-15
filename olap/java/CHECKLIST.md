# Java : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : OpenJDK 27.0.1 ; options `-XX:+UseTransparentHugePages --enable-native-access=ALL-UNNAMED
  --sun-misc-unsafe-memory-access=allow`. Niveau spécialisé : `--add-modules jdk.incubator.vector` (API vectorielle,
  en incubation).
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable et spécialisé, ce dernier incomplet (voir les manques).
* **Échappatoires** : mémoire hors tas, lue et écrite champ par champ par `sun.misc.Unsafe`, par adresse brute (accès en
  voie de retrait du JDK, gardé par l'option ci-dessus) ; le même `Unsafe` sur les tableaux du tas, sans vérification de
  bornes, là où le rang vient des données (agrégation de T1, positions retenues, décodage) ; opérations par blocs et
  vecteurs par l'API FFM (`java.lang.foreign`), sur un segment qui couvre tout l'espace d'adressage
  (`MemorySegment.NULL.reinterpret`) ; trois fonctions de la bibliothèque C appelées par `Linker` (`aligned_alloc`,
  `madvise`, `memcmp`).

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines engendrées par un programme (`GenUnpack.java` écrit `UnpackGen.java`), comme dans les moteurs écrits en Java : le langage n'a ni généricité sur les constantes ni macros, et son compilateur à la volée ne déroule pas la boucle générale (mesuré : T1 portable de 1 055 à 783 ms à un fil). Le code étant scalaire, chaque routine sort deux valeurs par écriture de 64 bits (la paire est prise d'un seul décalage, ses deux valeurs écartées à 32 bits l'une de l'autre), et les largeurs 1, 2 et 4 lisent dans une table les 8, 4 ou 2 valeurs d'un octet ; la base est ajoutée ensuite, par un parcours que le compilateur vectorise. Jusqu'au 6 décembre : les 64 affectations d'un groupe, une valeur à la fois |
| Calcul d'expressions | décodage aux seules positions retenues | une seule lecture de huit octets à l'octet où commence la valeur, au lieu des deux mots que combine la référence ([`SPEC.md`](../SPEC.md), 4.1) |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; les routines engendrées écrivent à partir d'un rang du tableau de sortie ; au niveau spécialisé, somme préfixe par l'API vectorielle (`rearrange` sous masque) |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit accumulateurs scalaires, lus par `Unsafe` : le compilateur à la volée ne vectorise pas une somme flottante, et des accumulateurs en tableau sont plus lents (essayé : 100 ns par produit contre 41) ; VK portable à 6,4 × C. Du 14 au 15 décembre, les produits d'une tranche étaient menés trois par trois, quatre voies par vecteur, multiplication et addition fusionnées (`Math.fma`) : chaque composante de la requête, lue une fois, servait trois produits ; à part, 18,8 ns par produit au lieu de 29,2 ; hors campagne, VK à 0,70 fois son temps (5,2 × C au lieu de 7,4). Depuis le 15 décembre 2026, les produits de VK passent par la tranche transposée (ligne suivante), et ce produit ne sert plus qu'aux normes : huit accumulateurs ; au niveau spécialisé, API vectorielle (`fma`, `reduceLanes`) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | au niveau portable, le compilateur à la volée ne vectorise pas la rangée, et des accumulateurs en tableau y coûtaient de 2,5 à 3 fois le temps d'avant : la tranche est parcourue quatre vecteurs à la fois, voisins dans chaque rangée, deux requêtes de front (`Level.front`), huit accumulateurs dans des registres, multiplication et addition fusionnées (`Math.fma`). Aux deux niveaux, les requêtes sont copiées dans le tas à l'ouverture (100 vecteurs, 51 Ko) ; la tranche, les normes et les distances sont des tableaux du tas. Au niveau spécialisé (API vectorielle) : le compilateur à la volée n'intègre les opérations vectorielles que dans des méthodes courtes, faute de quoi les registres deviennent des objets (1,7 s) ; `front` mène quatre requêtes avec seize registres d'accumulateurs, `finish` écrit les distances à part, et la transposition va en deux méthodes (`weave`, `quarters`) qui se passent seize registres par un tableau de travail d'entiers (`selectFrom`). Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,93 fois son temps au niveau portable (652 → 613 ms ; 7,67 × C) et à 0,55 au niveau spécialisé (153 → 81,2 ms ; 1,42 × C). Gardée aux deux niveaux ; au niveau portable, le gain passe le seuil de la règle (4,4 %) par la médiane des passes, qui vont de 0,88 à 1,08 : il n'est pas établi au-delà. Remesuré le soir du même jour avec quinze passes ([`docs/V7.md`](../../docs/V7.md), 52 et 53) : 0,93 au niveau portable, dix passes sur quinze sous 1, de 0,72 à 1,10 (698 → 668 ms ; 8,10 × C) : ni gain ni perte établis, la mesure ne lisant rien sous 8 à 10 % ; la tranche y reste à égalité, pour que le portage n'ait qu'une écriture de VK. Au niveau spécialisé, le gain se retrouve : 0,58, à chacune des quinze passes (154 → 89,4 ms ; 1,46 × C) |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente). Au niveau portable, chaque composante de la requête, lue une fois, sert quatre vecteurs voisins, et les huit accumulateurs sont des variables locales, dans des registres ; au niveau spécialisé, chaque composante de la requête est diffusée dans un registre une fois par ligne |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence, sur des tableaux du tas. Là où le rang vient des données (positions écrites par la sélection, lignes prises par le vecteur de sélection dans l'agrégation de T1), les tableaux sont lus et écrits sans vérification de bornes, par `Unsafe` : le compilateur à la volée ne retire la vérification que des parcours réguliers. Les boucles de sélection ont un compteur de 64 bits et un test d'intervalle par le signe d'une soustraction |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence, par adresses |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | colonnes et arènes : `aligned_alloc` sur 2 Mio puis `madvise` ; les vecteurs de travail sont des tableaux du tas, mis en pages larges par l'option de la machine virtuelle |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence ; les produits d'une tranche sont calculés d'abord, puis comparés : une primitive par tranche (un appel par vecteur coûte le double) |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence (un tableau de `long` par fil) |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; les tuples sont écrits champ par champ à une adresse |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | même disposition en mémoire, lue champ par champ : le langage n'a pas de types valeur pour la décrire ; les chaînes de 32 octets et plus sont comparées par `memcmp`, comme la référence, les autres par `MemorySegment.mismatch` |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence ; les tuples sont écrits champ par champ à une adresse |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence, sur la mémoire hors tas, par adresses ; les tableaux par fil (sommes, dernières lignes) sont dans le tas |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | deux tableaux parallèles, distances et identifiants : le langage n'a pas de tableau de structures |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | `Thread`, moniteur (`wait`, `notifyAll`), `AtomicLong` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence ; les listes des fils sont des tableaux du tas, gardés d'une exécution à l'autre |

**Manques.**

* Pas de types valeur ni de pointeurs : tables, tuples et tampons sont des octets hors tas lus par décalages.
* Le compilateur à la volée ne vectorise pas le décodage : il est scalaire au niveau portable. Il a pourtant un
  vectoriseur de boucles : coupé (`-XX:-UseSuperWord`), T1 perd 14 % au niveau portable, VK et les dix autres
  requêtes ne bougent pas (essai du 2 décembre, à quatre fils).
* Niveau spécialisé : l'API vectorielle donne le décodage, la sélection, l'agrégation de T1, la recherche de
  sous-chaîne, et les expressions et hachages par vecteur ; elle n'a ni écriture non temporelle ni préchargement : la
  répartition et les sondes restent celles du niveau portable.

**Ce que la reprise a appris** (29 novembre 2026, avant la campagne de la v7).

* Comparer toutes les chaînes par `MemorySegment.mismatch` coûtait cher sur les longues : C33 à 1,7 fois le temps de
  C. Avec `memcmp` de la bibliothèque C à partir de 32 octets (appel déclaré `critical`, sans changement d'état du
  fil), C33 est à 1,5. En dessous de 32 octets, l'appel coûte plus que la comparaison : C16 passe de 1,2 à 1,3 si
  toutes les chaînes y vont.

**Ce que la requête de tri a appris** (29 novembre 2026, v7.1).

* Jusqu'à la v7, chaque champ était lu par l'API FFM (`MemorySegment.get` sur le segment qui couvre tout). Un tel
  accès déroule une trentaine de méthodes avant d'atteindre la lecture ; le compilateur à la volée les intègre, mais
  il cesse d'intégrer quoi que ce soit dès que la méthode compilée dépasse une taille qu'aucune option ne règle
  (`NodeCountInliningCutoff`), et les accès suivants deviennent des appels. Le tri de TS, écrit ainsi, prenait
  2,5 fois le temps de C ; T9 était touchée aussi (`joinTask`, `lineTask`).
* Avec `sun.misc.Unsafe` pour ces cinq accès (`getLong`, `getInt`, `getByte`, `putLong`, `putInt`), mesuré à quatre
  fils, hors campagne, temps rapportés à C : TS de 2,48 à 1,27 ; T9 de 1,48 à 1,32 ; C4 de 1,37 à 1,25 ; C12 de 1,32
  à 1,23 ; C16 de 1,18 à 1,10 ; C33 de 1,43 à 1,27 ; T1, T6, T18, C20 et C36 inchangées ; moyenne géométrique des
  onze requêtes de 1,54 à 1,40. C'est l'outil des moteurs écrits en Java ; le JDK annonce son retrait.
* Les deux autres formes essayées pour le tri, à un fil (2,7 s avec l'API FFM, 1,5 s avec `Unsafe`, 1,2 s en C) :
  tuples recopiés dans un tableau du tas (`long[]`), 1,5 s ; tri découpé en petites méthodes avec l'API FFM, 2,2 s.

**Ce que la vérification de l'intégration en ligne a montré** (5 décembre 2026, v7.7). Le journal de compilation de
HotSpot (`-XX:+LogCompilation`), dépouillé pour la dernière compilation C2 de chaque méthode sur les douze requêtes :
les fonctions appelées une fois par ligne sont intégrées (`Map.upsert`, `Map.find`, `Map.add`, `Parts.push`,
`LongList.push`, `Bloom.test`, `hash64`, `partOf`) ; restent des appels les chemins froids et les primitives par
vecteur. Une exception : `SMap.add` (216 octets de code intermédiaire) reste un appel par ligne dans les agrégations par
chaîne quand C2 l'a déjà compilée à part (« already compiled into a big method ») : six exécutions sur six pour C16 et
C36, cinq sur six pour C12, aucune sur six pour C33. Forcée en ligne par `-XX:CompileCommand=inline,Olap$SMap::add`,
essai hors campagne à quatre fils : C12 1,02, C16 1,04, C33 1,03, C36 0,96 fois le temps, 1,01 en moyenne géométrique.
Rien à gagner : l'option n'est pas ajoutée ([`docs/V7.md`](../../docs/V7.md), 35 et 37).

**Deux autres machines virtuelles, mesurées à part** (6 décembre 2026, v7.8 ;
[`results/witness5`](../../results/witness5), [`docs/V7.md`](../../docs/V7.md), 38 et 39). Le portage, sans retouche,
par l'OpenJDK 25.0.2 : 0,98 fois le temps de la 27.0.1 du banc au niveau portable (T1 0,79, TS 0,88, T6 0,89), 1,01 au
niveau spécialisé ; les versions 26 et 27 sont plus lentes sur ces trois requêtes avec les mêmes classes et le même
compilateur C2, sans que la cause soit cherchée. Par Oracle GraalVM 25.6.5.1, dont le compilateur de dernier niveau est
Graal : 1,01 au niveau portable (il gagne sur huit requêtes, jusqu'à 28 % sur T1 ; VK 1,31 ; C36 3,27, où il compile
encore pendant la mesure) ; 1,95 au niveau spécialisé, T1 et T6 y étant plus de trente fois plus lentes : l'optimisation
que Graal fait de l'API vectorielle n'y prend pas (un essai de contrôle les trouve aussi lentes cette optimisation
coupée, quand VK en dépend ; par le C2 du même JDK, elles reviennent à leur temps). La chaîne du portage n'est pas
changée : le choix revient à l'auteur. Les lanceurs de ces deux témoins laissent l'environnement tel qu'il est ; celui
du portage en retire `JAVA_TOOL_OPTIONS` (des propriétés de réseau de la machine des sessions), sans effet mesuré ; les
options de diagnostic que la machine impose par `_JAVA_OPTIONS` ne sont pas écartées : elles coupent deux intrinsèques
de base64, que le banc n'emploie pas.

**Ce que le profil a montré** (7 décembre 2026, v7.9 ; [`results/witness6`](../../results/witness6),
[`docs/V7.md`](../../docs/V7.md), 40 et 41). Le portage n'avait jamais eu de profil. Le débogueur relève le compteur
ordinal de chaque fil, et la carte que la machine virtuelle écrit (`jcmd Compiler.perfmap`) rapporte les adresses aux
méthodes ; les phases sont chronométrées à part.

* **Trouvé et repris.** L'agrégation de T1 prenait la moitié du temps de la requête : 52 instructions par ligne, dont
  huit vérifications de bornes, le rang venant du vecteur de sélection ; sept tableaux et leurs longueurs débordaient
  des registres ; par `Unsafe`, 24. La boucle de sélection en faisait une vingtaine, pour 11 en C : écriture sans
  vérification, compteur de 64 bits, test par le signe. Le décodage scalaire coûtait de 0,45 à 0,70 ns par valeur : par
  paires, de 0,33 à 0,45 ; par tables pour les largeurs 1, 2 et 4, de 0,15 à 0,28. Le décodage aux positions retenues,
  en une lecture : T6 à 0,90 de plus.
* **Mesuré à part**, contre le portage du 6 décembre (témoin `java_v78`) : 0,91 fois son temps au niveau portable, T1 à
  0,66 et T6 à 0,62 sur les trois passes ; 1,00 au niveau spécialisé, où seul le décodage aux positions retenues change.
  Rapporté à C : de 1,59 à 1,46 ; sans VK, 1,26. Aucune place n'en dépend.
* **Essayé, sans gain, et non gardé.** La répartition par partition avec ses adresses dans des variables locales, puis
  sans aucun appel dans la boucle : un appel, même rare, fait sauver et recharger des registres à chaque tour ; le code
  est plus court d'un quart, et la phase prend le même temps (31,6 puis 31,8 ms sur C4), parce qu'elle attend la
  mémoire. Le produit scalaire à seize voies fusionnées (32,5 ns par produit pour 34,9). Ses écritures que le
  vectoriseur prend, par tranches ou par replis (64 et 41 ns) : les boucles d'entrée et de sortie restent scalaires, et
  sur 128 composantes elles coûtent ce que les registres rendent. La base ajoutée par paires dans le décodage : T1 y
  perd 7 %, et elle reste ajoutée par un parcours à part, que le compilateur vectorise. La conversion en 32 bits avant
  le masque.
* **Décisions de l'auteur**, le 7 décembre : la machine virtuelle reste l'OpenJDK 27, le 25 est mesuré à côté dans la
  campagne du 14 décembre, où il prend 1,01 fois le temps du 27 au niveau portable et 0,95 au niveau spécialisé (48) ;
  les options de `_JAVA_OPTIONS` ne sont pas écartées. Le lanceur du témoin laisse `JAVA_TOOL_OPTIONS` en place ; celui
  du portage la retirait, ce qui ne changeait rien sur quinze tours de VK, et il la laisse lui aussi depuis le
  14 décembre ([`docs/V7.md`](../../docs/V7.md), 46).

**VK sans vectoriseur, et le lanceur** (14 décembre 2026, v7.12 ; [`results/witness9`](../../results/witness9),
[`docs/V7.md`](../../docs/V7.md), 46 et 47). À la demande de l'auteur.

* **Trois vecteurs à la fois.** Chaque composante de la requête, lue une fois, sert trois produits ; quatre voies par
  vecteur, multiplication et addition fusionnées (`Math.fma`) : douze chaînes, ce que le processeur mène de front. À
  part, un fil, par produit : 18,8 ns au lieu de 29,2 ; huit voies fusionnées, 32,1 ; seize, 26,7 ; deux vecteurs à
  quatre voies fusionnées, 23,9 ; trois vecteurs sans fusion, 23,7 à deux voies et 25,1 à quatre.
* **Mesuré à part**, cinq passes, contre le portage du 7 décembre (témoin `java_v711`) : VK à 0,73 fois son temps, avec
  un gain à chaque passe, pour un seuil de 1,6 % ; rapporté à C, de 7,4 à 5,9. Les onze autres requêtes, dont le code
  n'a pas changé : 1,006 ensemble ; C16 à 1,07 dans la campagne, à 0,99 reprise hors campagne.
* **Le lanceur** ne retire plus `JAVA_TOOL_OPTIONS` : il est celui des témoins. La garde de la session refusait d'écrire
  un témoin qui la retire ; mesuré deux fois, la différence ne changeait rien.
