# OxCaml : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : OxCaml 5.4.0-ox7 (optimiseur flambda2), `ocamlopt -O3 -unsafe`. Trois modules : `Base` (ce que tout
  partage), `Level` (les primitives à deux niveaux) et `Olap` (le programme).
* **Bibliothèques tierces** : aucune (`unix` et `stdlib_upstream_compatible`, livrées avec le compilateur).
* **Niveaux** : portable (`portable.ml`) et spécialisé (`special.ml`), compilés l'un ou l'autre sous le nom
  `Level`. Le niveau spécialisé est en AVX2 : les primitives vectorielles du compilateur s'arrêtent à 256 bits, sans
  masque d'un bit par voie ni compression. Spécialisés : le décodage (huit valeurs à la fois), le décodage aux
  positions retenues (quatre à la fois, par rassemblement), la sélection (tassement par une table de permutations),
  les expressions de T1, la recherche de sous-chaîne (32 positions à la fois), la répartition (tampons et écriture
  non temporelle), le préchargement. **Non spécialisée : l'agrégation de T1**, dont les trente accumulateurs ne
  tiennent pas dans les seize registres d'AVX2.
* **Échappatoires** : colonnes, arènes, tables et tampons sont de la mémoire du système, désignée par son adresse et lue
  par les primitives d'adresse du compilateur (`caml_native_pointer_*`, `[@@builtin]` : une instruction chacune ;
  `build.sh` donne leurs symboles à l'éditeur de liens) ; fonctions de la bibliothèque C appelées directement, arguments
  en entiers de la machine (`aligned_alloc`, `madvise`, `memset`, `memcpy`, `memcmp`, `pread`) ; `-unsafe` ; `Obj.magic`
  pour le descripteur de fichier et, au niveau portable, pour donner aux routines de décodage le vecteur de sortie vu
  comme un tableau d'entiers de 64 bits. Au niveau spécialisé : les types vectoriels non boxés du langage (`int64x4#`,
  `int64x2#`), cinq primitives de lecture et d'écriture vectorielles dans les tableaux, et trente-neuf primitives du
  compilateur déclarées une à une (`[@@builtin]`), chacune une instruction.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines écrites par un programme (`gen_unpack.ml`), en code scalaire. Depuis le 7 décembre, chaque routine écrit deux valeurs par mot de 64 bits (la paire est prise d'un seul décalage, ses deux valeurs écartées à 32 bits l'une de l'autre), le vecteur de sortie lui étant donné vu comme un tableau d'entiers de 64 bits ; les largeurs 1, 2 et 4 lisent dans une table les 8, 4 ou 2 valeurs d'un octet : 0,30 ns par valeur en moyenne au lieu de 0,45. Jusque-là : les mots du groupe lus, puis ses 64 valeurs écrites une à une |
| Calcul d'expressions | décodage aux seules positions retenues | au niveau portable, une seule lecture de huit octets à l'octet où commence la valeur, au lieu des deux mots que combine la référence ([`SPEC.md`](../SPEC.md), 4.1) : 1,60 ns par position au lieu de 2,50 ; au niveau spécialisé, quatre valeurs à la fois, leurs mots lus par rassemblement |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, la somme préfixe reste scalaire (à 256 bits, décaler les voies demande une permutation et un masque par addition) |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit accumulateurs scalaires : le compilateur ne vectorise pas (VK portable à 9 × C). Du 14 au 15 décembre, au niveau portable, trois vecteurs à la fois devant la requête, deux voies chacun : chaque composante de la requête, lue une fois, servait trois produits, avec moins de calculs de rangs ; à part, 31,5 ns par produit au lieu de 39,5 ; hors campagne, VK à 0,89 fois son temps. Depuis le 15 décembre 2026, les produits de VK passent par la tranche transposée (ligne suivante), et ce produit ne sert plus qu'aux normes : huit accumulateurs ; au niveau spécialisé, AVX2 et FMA : deux registres de huit voies, les huit pas écrits, adresses de la machine (0,88 s à un fil ; C : 0,52 s) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | le niveau présente au module commun chaque distance utile (`vk_queries`, à qui `olap.ml` passe des fermetures intégrées en ligne) ; `vk_load` calcule les normes et transpose. Au niveau portable : la tranche parcourue quatre vecteurs à la fois, deux requêtes de front, huit accumulateurs dans des registres ; la norme de la requête n'est lue qu'après la boucle, sans quoi un accumulateur passe par la pile (1,11 fois le temps d'avant au lieu de 0,95, hors campagne). Au niveau spécialisé (AVX2, 256 bits) : transposition par registres, une requête à la fois (`vk_front = 1`) dans huit registres d'accumulateurs, la moitié de ce que le processeur offre à ce codage ; adresses de la machine ; masque des candidates par une comparaison d'entiers (`cmpgt32`). Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,94 fois son temps au niveau portable (1 103 → 1 052 ms ; 13,70 × C) et à 0,82 au niveau spécialisé (193 → 171 ms ; 3,05 × C). Gardée aux deux niveaux ; au niveau portable, le gain passe le seuil de la règle (4,4 %) par la médiane des passes, qui vont de 0,89 à 1,06 : il n'est pas établi au-delà. Remesuré le soir du même jour avec quinze passes ([`docs/V7.md`](../../docs/V7.md), 52 et 53) : 1,01 au niveau portable, sept passes sur quinze sous 1, de 0,77 à 1,29 (1 157 → 1 176 ms ; 14,69 × C) : ni gain ni perte établis, la mesure ne lisant rien sous 8 à 10 % ; la tranche y reste à égalité, pour que le portage n'ait qu'une écriture de VK. Au niveau spécialisé, le gain se retrouve : 0,80, douze passes sur quinze sous 1 (195 → 162 ms ; 2,77 × C) |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente). Au niveau portable, chaque composante de la requête, lue une fois, sert quatre vecteurs voisins, et les huit accumulateurs sont des variables locales, dans des registres. Au niveau spécialisé, une requête à la fois : chaque composante est diffusée dans un registre une fois par ligne |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence, en entiers non boxés (`int64_u`) ; boucles scalaires. Depuis le 7 décembre, au niveau portable : les trois expressions de T1 en une seule boucle (43 instructions par ligne, puis 23) ; la sélection par le signe d'une soustraction sur 64 bits, au lieu de deux comparaisons rendues en booléens (24 instructions par ligne, puis 17) |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence ; depuis le 7 décembre, la boucle serrée est une fonction à part, sur des adresses non boxées (`nativeint_u`) |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | colonnes et arènes ; les vecteurs de travail sont des tableaux d'entiers non boxés du tas du langage (quelques dizaines de kilo-octets par fil) |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | niveau portable : recopiés à l'ouverture dans un tableau de flottants non boxés, sur le tas, faute de primitive d'adresse pour les flottants de 32 bits (lus par leurs bits, ils passent par un registre entier : 10,9 s à un fil contre 5,9) ; niveau spécialisé : lus en place |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence ; le parcours des tuples est écrit en boucles à chaque emploi |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence ; les tuples sont écrits champ par champ à une adresse |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | tri écrit pour le tuple de TS, sur la mémoire hors tas, par adresses ; depuis le 7 décembre ces adresses sont des entiers non boxés (`nativeint_u`) : en entiers du langage, chaque accès retirait d'abord la marque de l'adresse ; les champs sont comparés en `int64_u` (5 % de mieux qu'en `int` étiquetés) ; la plus grande part est triée par l'appel terminal |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | un tableau d'entiers où les couples se suivent : la distance, entière, est convertie dès son calcul (les entiers se comparent par une instruction, les flottants de 32 bits par un appel) |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | un domaine par fil (`Domain`), `Mutex` et `Condition` ; `Atomic.fetch_and_add` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence ; les enregistrements modifiables d'un fil sont créés par sa tâche |

**Manques.**

* Pas de vectorisation automatique : le décodage, les boucles d'expressions et la sélection restent scalaires. C'est
  l'essentiel de l'écart : T1 à 2,4 fois le temps de C, T6 à 1,7, C36 à 1,9. Le compilateur a un vectoriseur
  expérimental (`-vectorize`), que le portage n'emploie pas. Regardé de près le 5 décembre (`-dvectorize`) : il
  part des écritures en mémoire d'un même bloc et assemble des registres de 128 bits. À sa taille de bloc par
  défaut (100 instructions), il écarte les 32 routines de décodage engendrées (839 à 1 302 instructions) ; à
  2 000, il les examine et n'y trouve aucun point de départ, les écritures `out.(o + k)` n'étant pas
  « indépendantes » pour lui : le binaire est le même, à l'octet près. Une sonde à part montre qu'il refuse aussi
  leurs opérations (extension de signe de 32 bits, `et` avec une constante). En tout, il remplace douze `mov` par
  six `vmovupd`, sur 249 000 instructions. Mesuré à part (témoin `oxcaml_vectorize`, quatre fils,
  [`results/witness2`](../../results/witness2)) : 1,00 fois le temps du portage en moyenne géométrique des douze
  requêtes, de 0,98 à 1,03 ; T1 de 131 à 128 ms, VK de 1 088 à 1 069 ms. L'option est écartée ; le niveau
  spécialisé ne se compile d'ailleurs plus avec elle. OxCaml 5.4.0+ox9, sorti depuis, n'est pas mesuré.
* Les entiers du langage ont 63 bits et une marque : les mots de 64 bits des données passent par un type non boxé, et
  chaque accès à un tableau ou à une adresse remet ou retire la marque. La boucle d'agrégation de T1 compte 42
  instructions par ligne, contre dix-sept en C (recompté le 7 décembre dans le binaire : cette liste disait « une
  trentaine »).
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
* Intégration en ligne, vérifiée le 5 décembre 2026 dans l'assembleur produit (`-S`) : aucun appel ne reste vers les
  fonctions marquées `[@inline always]` (insertions, sondes, écritures en partition, listes, produit scalaire,
  hachages) ; restent les chemins froids, les primitives par vecteur, le tri, et `top_add`, appelée une fois par groupe,
  que la référence ne marque pas non plus. Forcée en ligne, essai hors campagne : 0,98 fois le temps sur les quatre
  agrégations par chaîne, dans le bruit ; rien n'est changé ([`docs/V7.md`](../../docs/V7.md), 35 et 37).

**Ce que le niveau spécialisé a appris** (30 novembre 2026, v7.2).

* Le compilateur a les vecteurs et leurs instructions jusqu'à AVX2, mais aucune bibliothèque livrée avec lui ne les
  nomme : chaque opération se déclare par le nom interne de sa primitive, et l'ordre de ses arguments s'établit par
  essai (permutation : les rangs d'abord ; rassemblement : échelle, valeur de repli, adresse, rangs, masque). Une
  primitive mal déclarée ne se signale pas : l'appel reste un appel, vers un symbole que `build.sh` met à zéro.
* **Une écriture vectorielle à une adresse doit rendre `unit#`** (un type sans représentation), pas `unit` :
  déclarée avec `unit`, elle fait échouer l'émetteur du compilateur sur une assertion. Rien ne le dit.
* Pas de barrière d'écriture parmi les primitives : après les écritures non temporelles, une opération atomique
  (exécutée verrouillée par le processeur) vide comme elle les tampons d'écriture combinée.
* AVX2 change deux primitives. La permutation d'octets ne sort pas de sa moitié de registre : au décodage, chaque
  moitié reçoit les 16 octets où commencent ses valeurs. Et sans compression, les positions retenues sont tassées
  par une permutation lue dans une table, une entrée par masque de 8 bits.
* T1 passait 42 % de son temps dans ses trois boucles d'expressions (profil), que le compilateur ne vectorise pas :
  écrites en AVX2 (le produit de 64 bits y est fait de produits de 32), T1 passe de 2,57 à 1,95 fois le temps du
  niveau spécialisé de C. Le reste est l'agrégation, restée scalaire.
* Le saut des positions sans candidate rend la main à la boucle par mots de 8 octets, qui est la même aux deux
  niveaux : une ligne du code commun, sous `special`. Une première forme, qui partageait cette boucle entre un pas
  de 8 et un pas de 32, coûtait 10 % à C20 au niveau portable ; elle a été retirée.
* Mesuré hors campagne, moyenne géométrique des onze requêtes : 1,47 fois le temps du niveau spécialisé de C à un
  fil, 1,48 à quatre (de 1,25 pour C4 à 1,99 pour T1) ; ce niveau va 1,34 fois plus vite que le niveau portable,
  qui est à 1,97.

**Le décodage de Java et de C#, porté ici** (7 décembre 2026, v7.10 ; [`results/witness7`](../../results/witness7),
[`docs/V7.md`](../../docs/V7.md), 42 et 43). À la demande de l'auteur.

* **Trouvé et repris.** Les routines d'avant faisaient onze instructions par valeur, dont cinq accès à la pile ; par
  paires, onze pour deux valeurs, sans accès à la pile. À un fil, à part : 0,30 ns par valeur en moyenne au lieu de
  0,45, de 0,13 à 0,18 aux largeurs 1, 2 et 4, lues dans une table ; aux positions retenues, 1,60 ns par position au
  lieu de 2,50.
* **Mesuré à part**, contre le portage du 6 décembre (témoin `oxcaml_v78`) : T1 à 0,90 et T6 à 0,88, sur les trois
  passes ; 0,98 sur les douze requêtes. Rapporté à C : de 1,80 à 1,77. Le niveau spécialisé ne change pas. Aucune place
  n'en dépend.
* **Essayé, sans gain, et non gardé.** L'écriture par l'adresse du tableau plutôt que par sa vue de 64 bits : rien de
  plus, et l'adresse d'un tableau du tas ne vaut que tant que le ramasse-miettes ne le déplace pas. Une valeur par
  écriture avec les mots du groupe lus à la demande : 0,92 fois le temps, pour 0,66 par paires.
* **Non fait alors** : le reste de ce que le profil montrait, l'agrégation et les expressions de T1 (65 % de ses
  relevés) et la boucle de la tâche de T6. L'auteur avait demandé le décodage seul ; il a demandé le reste ensuite :
  paragraphe suivant.

**Le profil entier** (7 décembre 2026, v7.11 ; [`results/witness8`](../../results/witness8),
[`docs/V7.md`](../../docs/V7.md), 44 et 45). À la demande de l'auteur, les douze requêtes ont été profilées, à côté de
C.

* **La sélection.** Deux comparaisons rendues en booléens, en entiers étiquetés : 24 instructions par ligne. Par le
  signe d'une soustraction sur 64 bits, en entiers non boxés : 17. À part : de 1,0 ns par ligne à 0,7 ou 0,8.
* **Les expressions de T1.** Trois boucles, 43 instructions par ligne ; une seule, en arithmétique non boxée : 23. À
  part : de 1,9 ou 2,0 ns par ligne à 1,4 ou 1,5.
* **Les adresses.** Une adresse tenue dans un entier du langage perd sa marque à chaque accès : deux à trois
  instructions de plus qu'une lecture. Dans les boucles qui marchent sur des adresses — le tri de TS, le hachage des
  chaînes, la boucle serrée de la recherche de sous-chaîne — elles sont des entiers non boxés (`nativeint_u`). Hors
  campagne : TS à 0,89 ; C20 à 0,98 ; les quatre agrégations par chaîne à 0,97 ensemble, dans deux essais.
* **Mesuré à part**, en cinq passes, contre le portage d'avant (témoin `oxcaml_v710`) : T1 à 0,93, T6 à 0,93, TS à
  0,94 ; ensemble 0,93, avec un gain à chaque passe, pour un seuil de 2,3 % donné par deux copies de C ; 0,98 sur les
  douze requêtes ; rapporté à C, de 1,74 à 1,68. Niveau spécialisé : 0,99, TS à 0,93. Repris après la campagne, dix
  processus de chaque : T1 à 0,83, T6 à 0,82, TS à 0,92. Le réglage reste, et le portage reste dernier.
* **Essayé, sans gain, et non gardé.** L'agrégation de T1 par l'adresse du groupe : un tiers de temps en moins sur un
  banc à part, aux groupes tirés au hasard, et rien dans la requête, où un groupe se répète d'une ligne à l'autre. Des
  options du compilateur : sans points d'arrêt dans les boucles (`-disable-poll-insertion`), T1 à 0,93 et TS à 1,07,
  1,01 en moyenne sur quatre requêtes ; d'autres allocateurs de registres (`-regalloc`), 0,98, 1,07 et 1,10. Le produit
  scalaire : six instructions par composante quelle que soit l'écriture, et l'opération fusionnée de la bibliothèque est
  un appel, cinq fois plus lent.
* **Non essayé** : le générateur de code par LLVM que porte le compilateur (`-llvm-backend`). Ce serait changer de
  chaîne, comme pour Pascal : à l'auteur d'en décider.
* **Ce qui reste.** L'agrégation de T1 fait 42 instructions par ligne pour 17 en C ; le décodage et les expressions sont
  scalaires ; VK est à 10 fois le temps de C.

**VK sans vectoriseur, et le générateur LLVM** (14 décembre 2026, v7.12 ; [`results/witness9`](../../results/witness9),
[`docs/V7.md`](../../docs/V7.md), 46 et 47). À la demande de l'auteur.

* **Trois vecteurs à la fois.** Chaque composante de la requête, lue une fois, sert trois produits, avec moins de
  calculs de rangs ; deux voies par vecteur, sans fusion (celle de la bibliothèque est un appel). À part, un fil, par
  produit : 31,5 ns au lieu de 39,5 ; quatre voies, 37,5 ; quatre ou six vecteurs à deux voies, 31,6 et 31,8.
* **Mesuré à part**, cinq passes, contre le portage du 7 décembre (témoin `oxcaml_v711`) : VK à 0,87 fois son temps,
  avec un gain à chaque passe, pour un seuil de 1,6 % ; rapporté à C, de 9,3 à 8,0. Les onze autres requêtes : 1,00
  ensemble. Le niveau spécialisé fait trois produits l'un après l'autre : son code vectoriel ne change pas.
* **Le générateur de code par LLVM (`-llvm-backend`) n'est pas une chaîne** à cette version. Le compilateur du banc le
  refuse (vérifications de pile, que la recette de son paquet active). Un compilateur reconstruit sans elles traduit les
  quatre modules du niveau portable, pas le niveau spécialisé (vecteurs non traduits). Son code intermédiaire a ses
  propres conventions d'appel et sa stratégie de ramasse-miettes, que le clang du banc refuse : il lui faut le LLVM 16
  modifié de ses auteurs, que la session n'a pas laissé télécharger. Et il ne pose pas les points d'arrêt du
  ramasse-miettes, que le compilateur exige pour plusieurs domaines. Rien n'est mesuré.
