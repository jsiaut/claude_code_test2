# Pascal : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Free Pascal 3.3.1, la version de développement (commit `0cbc16b5` du 5 décembre 2026), par son générateur
  de code LLVM, mode ObjFPC : `-Clv17.0 -XlS-18 -XLL -O3 -CpCOREAVX2 -OpCOREAVX2`, puis `-ao-march=native`. C'est une
  exception à la règle des versions publiées, comme pour Zig, décidée par l'auteur ([`docs/V7.md`](../../docs/V7.md), 35
  à 37). **La campagne publiée a mesuré ce portage par Free Pascal 3.2.2 (2021) et son générateur natif** ; cette chaîne
  et le générateur natif de la 3.3.1 se mesurent encore par deux témoins (`pascal_before`, `pascal_native`). Mesuré à
  part le 5 décembre, quatre fils, douze requêtes ([`results/witness3`](../../results/witness3)) : le portage prend
  0,73 fois son temps d'avant (VK 0,19 ; T6 et C20 inchangées), soit 1,16 fois le temps de C au lieu de 1,58 ; par le
  générateur natif de la 3.3.1, la source d'avant prend 0,91 fois son temps. Ce qu'il a fallu trouver pour le générateur
  LLVM : il annonce LLVM 7 à 17 et s'emploie avec clang 18 en lui déclarant la version 17.0 ; l'éditeur de liens GNU
  refuse ses tables d'exceptions, il faut lld (`-XLL`) ; le compilateur ne dit pas le processeur à clang, ce que fait
  `-ao-march=native` ; ses utilitaires ne se lient pas ainsi, et seuls le compilateur et sa bibliothèque d'exécution
  sont installés (`env/install.sh`, étape `fpcdev`).
* **Bibliothèques tierces** : aucune.
* **Niveaux** : portable seulement (voir les manques).
* **Échappatoires** : pointeurs typés et arithmétique de pointeurs partout (`{$POINTERMATH ON}` : colonnes chargées,
  arènes, tables, tampons) ; `posix_memalign`, `madvise` et `memcmp` (`external 'c'`). Les vérifications de bornes et de
  débordement sont coupées (`{$R-}{$Q-}`), ce qui est le réglage par défaut du compilateur.

| Famille | Point | Ici |
|---|---|---|
| Calcul d'expressions | décodage par routines spécialisées par largeur | routines engendrées par un programme (`gen_unpack.pas` écrit `unpack_gen.inc`) : cette version du langage n'a pas de généricité sur les constantes, et son compilateur ne déroule pas ces boucles ; chaque routine est la suite des 64 affectations d'un groupe, à positions constantes |
| Calcul d'expressions | décodage aux seules positions retenues | comme la référence |
| Calcul d'expressions | blocs en dictionnaire, en plages, en deltas : lecture du dictionnaire, remplissage, somme préfixe | comme la référence |
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | seize voies, en deux temps : les seize voies de chaque produit d'une tranche sont écrites en mémoire, puis réduites par moitiés au moment de la comparaison, comme en D, Odin, Swift ou Chapel ; LLVM les assemble alors en registres de 256 bits, quand il n'assemblait les accumulateurs d'une somme que deux par deux. La section de VK est sous `{$OPTIMIZATION FASTMATH}` : sans cette directive, le compilateur garde les exceptions de la virgule flottante et émet des opérations que LLVM ne vectorise pas ; avec elle, elles sont celles d'un compilateur C, et rien n'est réordonné. Pas de fusion de la multiplication et de l'addition. Essais du 5 décembre, quatre fils, VK : 799 ms sans la directive, 413 avec elle et huit accumulateurs, 191 en deux temps (C : 112) ; mesuré à part le même jour : de 1 030 à 193 ms, 1,69 fois le temps de C. Jusqu'au 5 décembre, par FPC 3.2.2 : huit accumulateurs scalaires, VK à 9 fois le temps de C |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | non fait : le langage n'a pas d'attribut de non-recouvrement, et la requête est relue à chaque produit |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; par LLVM, une partie de ces boucles est vectorisée (T1 à 0,81 fois son temps d'avant, mesuré à part le 5 décembre) ; le générateur natif de Free Pascal les laissait scalaires |
| Calcul d'expressions | recherche de sous-chaîne par mots de 8 octets | comme la référence (`BsfQWord` pour le rang du premier bit) |
| Localité | cartes de zones : blocs sautés, filtres évités | comme la référence |
| Localité | colonnes sur 64 bits lues sans copie ; chaînes lues en place | comme la référence |
| Localité | colonnes chargées, arènes et vecteurs de travail en pages larges | comme la référence : `posix_memalign`, puis `madvise` ; les fichiers sont lus par `BlockRead` |
| Localité | vecteurs lus sans copie, par tranches qui tiennent dans le cache de premier niveau | comme la référence |
| Agrégation | tableau indexé par les codes de deux petites clés | comme la référence |
| Agrégation | répartition puis table par partition, qui tient dans le cache | comme la référence |
| Agrégation | cases de 16 et de 32 octets, clé et valeur ensemble | comme la référence |
| Jointure | filtre de Bloom devant la sonde | comme la référence |
| Jointure | jointure par partition des deux côtés, clés répétées chaînées | comme la référence |
| Ordre | répartition par plages de la clé de tri : partitions ordonnées entre elles | comme la référence |
| Ordre | tri par comparaison d'une partition qui tient dans le cache | tri écrit pour le tuple de TS (`TSSort`) ; la comparaison prend les quatre champs en scalaires et le partage avance par pointeurs : le compilateur garde des scalaires dans des registres, pas des enregistrements (mesuré avec la 3.2.2 : de 1,47 à 1,30 fois le temps de C ; par LLVM, TS est à 0,93, mesuré à part) |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | fils créés une fois par `BeginThread`, bloqués entre deux phases sur un événement (`RTLEvent`) ; compteur par `InterLockedExchangeAdd64` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas de SIMD explicite : ni types vectoriels ni intrinsèques (celles que la 3.3.1 prépare, de SSE à SSE4.2, ne sont pas
  activées). L'assembleur en ligne existe, mais écrire les primitives en assembleur sortirait du langage : pas de niveau
  spécialisé. Essai du 30 novembre 2026 avec FPC 3.2.2 ([`docs/V7.md`](../../docs/V7.md), 27) : l'assembleur en ligne
  accepte AVX2 et refuse AVX-512 (registres `zmm` et opérations inconnus de cette version ; la 3.3.1 les connaît), et
  une routine en assembleur n'est jamais mise en ligne. Le niveau serait fait de noyaux entiers en assembleur.
* Le générateur de code natif de Free Pascal ne vectorise pas, dans la 3.2.2 comme dans la 3.3.1 : par lui, décodage,
  expressions et hachages par vecteur sont scalaires. C'est son générateur LLVM qui apporte la vectorisation, depuis le
  5 décembre. Le portage n'est pas réglé pour lui au-delà de VK : T1 et T6 restent à 1,4 et 1,6 fois le temps de C,
  quand les portages du premier étage compilés par LLVM sont à 1,3 au plus.
* Pas de généricité sur les constantes dans cette version : routines de décodage engendrées.
* Vérifié le 5 décembre, après le défaut trouvé en Go : le compilateur intègre bien les vingt fonctions que le
  portage marque `inline` (insertion dans une table, écriture dans une partition, sondes). Construit avec ses notes
  (`-vnh`), il n'en signale aucune comme non intégrée, et le code flottant vise bien AVX (`vmulss`). Ce contrôle
  a été fait sur la 3.2.2 ; par LLVM, c'est son intégrateur qui décide.
* La comparaison d'octets de la bibliothèque (`CompareByte`) est lente sur les longues chaînes (C33 à un fil :
  3,3 s). L'égalité de deux chaînes passe par `memcmp` de la bibliothèque C à partir de 32 octets, comme la
  référence, et par mots de 8 octets en dessous (C33 : 2,5 s par mots seuls, 2,3 s ainsi).
* Le langage ne distingue pas les majuscules des minuscules : une variable locale `k2` masque une constante `K2`
  sans que le compilateur le signale. Les constantes de hachage s'appellent donc `HK1` et `HK2`.
