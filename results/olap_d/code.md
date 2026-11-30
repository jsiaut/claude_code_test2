| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites |
|---|---:|---:|---:|---:|---|---:|
| ada | 2326 | 0 | 0 | 15407 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 20 ; adresses : 15 ; fonctions importées : 6 | 0 |
| c | 1527 | 169 | 0 | 15186 | sans objet : le langage ne vérifie rien | 75 |
| c3 | 2177 | 219 | 0 | 14240 | conversions de pointeurs : 13 ; fonctions du système déclarées : 6 | 104 |
| chapel | 1592 | 0 | 0 | 11534 | pointeurs C : 138 ; déréférencements : 75 ; fonctions du système déclarées : 2 | 0 |
| cpp | 1453 | 171 | 0 | 13812 | reinterpret_cast : 22 | 66 |
| csharp | 1531 | 199 | 2213 | 14254 | unsafe : 14 ; stackalloc, fixed : 10 ; mémoire native, système : 2 | 125 |
| d | 1951 | 242 | 0 | 14191 | cast : 158 ; __gshared : 19 ; fonctions du système déclarées : 2 ; IR de LLVM en ligne : 11 | 88 |
| fortran | 2431 | 0 | 0 | 13895 | c_f_pointer, transfer : 45 ; fonctions du système : 2 | 0 |
| go | 1870 | 180 | 2247 | 13177 | unsafe : 66 ; mémoire hors tas, système : 2 | 57 |
| haskell | 1706 | 0 | 3010 | 14400 | accès par adresse : 451 ; fonctions C importées : 5 ; primitives non boxées : 24 | 0 |
| java | 1613 | 141 | 2743 | 13623 | accès par adresse (Unsafe, segment FFM) : 214 ; fonctions natives : 4 | 72 |
| julia | 1855 | 0 | 0 | 12134 | pointeurs bruts : 172 ; fonctions natives : 9 ; bornes non vérifiées : 72 | 0 |
| mojo | 2141 | 0 | 0 | 14038 | pointeurs non vérifiés : 294 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 ; intrinsèque de LLVM par son nom, assembleur en ligne : 3 | 63 |
| nim | 1687 | 196 | 0 | 14167 | cast : 70 ; addr : 105 ; fonctions importées : 37 ; gcsafe forcé : 19 | 79 |
| odin | 2303 | 243 | 0 | 14561 | conversions de pointeurs : 49 ; fonctions du système déclarées : 7 | 56 |
| oxcaml | 1659 | 0 | 2791 | 14016 | accès par adresse : 218 ; primitives du compilateur : 7 ; fonctions C appelées directement : 6 ; Obj.magic : 1 | 0 |
| pascal | 2502 | 0 | 2440 | 13048 | pointeurs (^ et @) : 609 ; fonctions du système : 3 | 0 |
| rust | 2153 | 245 | 0 | 16025 | unsafe : 172 ; accès sans borne : 23 ; fonctions du système : 1 | 72 |
| swift | 1648 | 0 | 2488 | 13470 | pointeurs non vérifiés : 141 ; mémoire réinterprétée : 38 ; état partagé hors contrôle : 19 | 0 |
| zig | 1905 | 2 | 0 | 14323 | conversions de pointeurs : 42 ; appels du système : 9 ; assembleur : 3 | 35 |
