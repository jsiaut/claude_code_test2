# Pascal : liste de contrôle ([`SPEC.md`](../SPEC.md), 8)

* **Chaîne** : Free Pascal 3.2.2, mode ObjFPC, `-O3 -CpCOREAVX2 -OpCOREAVX2` (le processeur le plus récent que
  connaisse cette version).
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
| Calcul d'expressions | produit scalaire à seize voies, en simple précision | huit accumulateurs scalaires : le compilateur ne vectorise pas et ne fusionne pas la multiplication et l'addition (VK à 8 × C ; quatre accumulateurs ne font pas mieux) |
| Calcul d'expressions | requête gardée dans les registres le temps d'une tranche : pointeurs sans recouvrement | sans objet : le compilateur ne vectorise pas, le code est scalaire et il n'y a pas de registres où garder 128 composantes |
| Calcul d'expressions | arithmétique entière exacte sur 64 bits, primitives par vecteur | comme la référence ; le compilateur ne vectorise pas : ces boucles restent scalaires |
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
| Ordre | tri par comparaison d'une partition qui tient dans le cache | tri écrit pour le tuple de TS (`TSSort`) ; la comparaison prend les quatre champs en scalaires et le partage avance par pointeurs : le compilateur garde des scalaires dans des registres, pas des enregistrements (mesuré : de 1,47 à 1,30 fois le temps de C) |
| Ordre | dix meilleurs par fil et par requête, dans un tableau trié | comme la référence |
| Exécution parallèle | fils persistants, morceaux pris par un compteur atomique | fils créés une fois par `BeginThread`, bloqués entre deux phases sur un événement (`RTLEvent`) ; compteur par `InterLockedExchangeAdd64` |
| Exécution parallèle | état par fil, fusion par le fil principal ; arène par fil | comme la référence |

**Manques.**

* Pas de SIMD explicite : ni types vectoriels ni intrinsèques. L'assembleur en ligne existe, mais écrire les primitives
  en assembleur sortirait du langage : pas de niveau spécialisé. Essai du 30 novembre 2026 avec FPC 3.2.2
  ([`docs/V7.md`](../../docs/V7.md), 27) : l'assembleur en ligne accepte AVX2 et refuse AVX-512 (registres `zmm` et
  opérations inconnus de cette version), et une routine en assembleur n'est jamais mise en ligne. Le niveau serait fait
  de noyaux entiers en assembleur AVX2.
* Pas de vectorisation automatique : décodage, expressions et hachages par vecteur sont scalaires.
* Pas de généricité sur les constantes dans cette version : routines de décodage engendrées.
* La comparaison d'octets de la bibliothèque (`CompareByte`) est lente sur les longues chaînes (C33 à un fil :
  3,3 s). L'égalité de deux chaînes passe par `memcmp` de la bibliothèque C à partir de 32 octets, comme la
  référence, et par mots de 8 octets en dessous (C33 : 2,5 s par mots seuls, 2,3 s ainsi).
* Le langage ne distingue pas les majuscules des minuscules : une variable locale `k2` masque une constante `K2`
  sans que le compilateur le signale. Les constantes de hachage s'appellent donc `HK1` et `HK2`.
