# Ada : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : GNAT 16.2.0 (GCC), Ada 2022, `-O3 -march=native -gnatn`.
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable (`engine-level_p.adb`) et spécialisé (`engine-level_s.adb`) : une sous-unité, dont le
  fichier est choisi à la compilation. Tout ce que spécialise la référence l'est : décodage, sélection, agrégation
  de T1, recherche de sous-chaîne, répartition par tampons et écriture non temporelle, préchargement ; s'y ajoute le
  décodage aux positions retenues, que le compilateur de la référence vectorise seul et pas GNAT.
* **Échappatoires** : `pragma Suppress (All_Checks)` (aucune vérification à l'exécution) ; `Ada.Unchecked_Conversion`
  d'une adresse vers des pointeurs sur des tableaux à bornes fixes (colonnes chargées, arènes, tables, tampons) et
  entre entiers signés et non signés ; clauses d'adresse ; `posix_memalign`, `madvise` et `__builtin_ctzll` importés.
  Au niveau spécialisé : quatre types vectoriels (un tableau portant l'attribut `vector_type` de GNAT), trente-trois
  fonctions intégrées de GCC importées une à une (`Convention => Intrinsic`), et la conversion non vérifiée d'un
  type vectoriel en un autre.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | comme la référence : 32 instances d'un générique paramétré par la largeur ; `pragma Loop_Optimize (Unroll)` |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence ; au niveau spécialisé, somme préfixe par les fonctions intégrées de GCC (`alignd512`, `permvarsi512`) |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | comme la référence, sur des paramètres tableaux : lus par un recouvrement d'adresse, GNAT ne vectorise pas (3,7 s à un fil contre 0,65) ; `pragma Loop_Optimize (No_Unroll, Vector)` sur les boucles de réduction, sans quoi elles restent scalaires ; au niveau spécialisé, `vfmaddps512` sur des vecteurs lus par un pointeur typé, réduction par `extractf32x8` et `vextractf128`. Depuis le 15 décembre 2026, ce produit ne sert plus qu'aux normes : les produits de VK passent par la tranche transposée (ligne suivante) |
| Calcul d'expressions | tranche transposée : les produits d'une requête et des 64 vecteurs d'une tranche, plusieurs requêtes de front | le paquetage `Level` porte la transposition (`Vk_Transpose`), les distances d'une requête (`Vk_One`) et de plusieurs menées de front (`Vk_Many` ; `Vk_Front` en dit le nombre, deux au niveau portable et quatre au niveau spécialisé) et le filtre des candidates (`Vk_Reach` : un compte au niveau portable, un masque au niveau spécialisé). Au niveau portable, comme la référence : GNAT vectorise la rangée. Au niveau spécialisé, un flottant est diffusé dans un registre par la diffusion des entiers (`__builtin_ia32_pbroadcastd512_gpr_mask`, sur sa vue entière lue en mémoire) : l'agrégat du langage (`[others => X]`) est bâti voie par voie, et VK prenait 2,5 fois le temps. Mesuré à part le 15 décembre contre le portage d'avant (cinq passes, quatre fils ; [`docs/V7.md`](../../docs/V7.md), 51) : VK à 0,73 fois son temps au niveau portable (129 → 92,7 ms ; 1,21 × C) et à 0,48 au niveau spécialisé (117 → 59,1 ms ; 1,00 × C). Gardée aux deux niveaux. Réglée le soir du 15 décembre ([`docs/V7.md`](../../docs/V7.md), 52 et 53) : au niveau portable, `Vk_Transpose` restait une boucle scalaire, 20 % du temps de VK. Une tranche complète y est maintenant lue par une table constante des rangs de ses vecteurs (`Start`), dans une rangée locale (`R`) recopiée ensuite dans la tranche : sans cette rangée qu'aucun pointeur ne désigne, GNAT ne sait pas que la source et la tranche ne se recouvrent pas, et ne groupe pas les lectures ; une tranche incomplète garde la boucle d'avant. Mesuré à part contre le code d'avant (quinze passes, quatre fils) : VK à 0,91 fois son temps au niveau portable, quatorze passes sur quinze sous 1 (98,5 → 86,5 ms ; de 1,23 à 1,04 × C). Gain établi par la règle et gardé ; il est de la taille de ce que cette mesure laisse voir (des binaires identiques s'y écartent de 7 à 9,5 %), et tient aussi au code produit et aux essais faits par temps calme (de 1,11 à 1,02 × C). Le niveau spécialisé ne change pas : son binaire est identique à celui d'avant |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet depuis le 15 décembre 2026 : la boucle « une requête devant une tranche » a laissé la place à la tranche transposée (ligne précédente), où chaque composante de la requête n'est lue qu'une fois par ligne. Le langage n'a toujours pas de quoi dire que deux adresses ne se recouvrent pas : les accumulateurs sont des objets locaux, qu'aucun pointeur ne peut désigner |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; les primitives reçoivent leurs tableaux en paramètres : les types de tableaux diffèrent pour 32 et 64 bits, et le compilateur sait qu'ils ne se recouvrent pas ; la sélection est rendue sans branchement par l'arithmétique (bit de signe de deux différences) |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence (mot lu par un enregistrement d'alignement 1) |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence (pointeurs sur la mémoire chargée) |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence : `posix_memalign`, puis `madvise` ; les fichiers sont lus par `Ada.Streams.Stream_IO` |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence ; les globales lues dans la boucle sont copiées dans des constantes locales |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence (enregistrements `Convention => C`) |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | comme la référence : procédure générique `Quick_Sort` (type des éléments, type du tableau, comparaison), instanciée pour le tuple ; les parts sont passées en tranches du tableau |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence ; un pré-test (`D <= ` la distance du dixième) précède la comparaison complète, que le compilateur évalue sans branchement, en sept instructions à chaque produit : VK passe de 0,62 à 0,565 s au niveau portable et de 0,585 à 0,49 s au niveau spécialisé |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | tâches du langage, créées une fois, bloquées entre deux phases sur une famille d'entrées d'un objet protégé ; compteur par `System.Atomic_Operations.Integer_Arithmetic` (Ada 2022) |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Le langage n'a ni types vectoriels ni intrinsèques ; GNAT donne accès à ceux de GCC (`Import` avec la convention
  `Intrinsic`, types vectoriels par `Machine_Attribute`), fonction par fonction et sans documentation de leurs
  signatures : elles se lisent dans les en-têtes C de GCC, dont ce sont les formes masquées.
* Pas d'équivalent de `restrict` : le non-recouvrement des tableaux d'une primitive ne se dit que par leurs types.
* Les comparaisons de chaînes sont celles des tableaux du langage : égalité de deux tranches (le compilateur appelle
  `memcmp`) et ordre lexicographique prédéfini.

**Ce que le niveau spécialisé a appris** (30 novembre 2026, v7.2).

* Tout s'écrit, par les fonctions intégrées de GCC : chacune s'importe avec le profil que lui donne le compilateur
  (opérandes, valeur des voies hors masque, masque), et GNAT refuse un profil qui ne s'accorde pas (les octets d'un
  vecteur sont signés ; le masque du rassemblement aussi, seul de son espèce). Des opérateurs (`+`, `and`, `Shr`)
  les habillent : le niveau se lit comme celui de la référence. Mesuré hors campagne, moyenne géométrique des onze
  requêtes : 1,03 fois le temps du niveau spécialisé de C à un fil, 1,02 à quatre ; ce niveau va 1,36 fois plus
  vite que le niveau portable.
* **Un vecteur de 512 bits ne s'écrit pas en agrégat.** `[others => X]` est bâti en deux moitiés de 256 bits sur la
  pile, puis relu d'un trait : la lecture attend les deux écritures. Dans la boucle de recherche, C20 était à 1,58
  fois le temps de C ; avec la fonction intégrée qui diffuse une valeur dans les voies, à 0,90.
* Convertir une tranche de tableau en type vectoriel fait planter le compilateur (GNAT 16.2.0) : lectures et
  écritures passent par les fonctions intégrées, avec une adresse.
* Les trente accumulateurs de T1, écrits en tableau déroulé, étaient gardés en registres et aussi en mémoire,
  récrits à chaque tour : T1 à 1,22. En six enregistrements locaux passés à une procédure intégrée, ils restent en
  registres : 0,95.
* Le décodage aux positions retenues, écrit avec des lectures par rassemblement, met T6 à égalité avec C (le niveau
  portable y est à 1,2 fois le niveau portable de C).
* Restent les agrégations par chaîne (C12 : 1,15 à 1,21 ; C33 : 1,07 à 1,14) et C36 (1,2) : l'écart y est celui du
  niveau portable, dans le hachage et la comparaison des chaînes.
