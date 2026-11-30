| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites |
|---|---:|---:|---:|---:|---|---:|
| ada | 2734 | 407 | 0 | 18062 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 23 ; adresses : 39 ; fonctions importées : 41 | 266 |
| c | 1683 | 187 | 0 | 16859 | sans objet : le langage ne vérifie rien | 94 |
| c3 | 2177 | 219 | 0 | 14240 | conversions de pointeurs : 13 ; fonctions du système déclarées : 6 | 104 |
| chapel | 1938 | 301 | 0 | 14521 | pointeurs C : 199 ; déréférencements : 92 ; fonctions du système déclarées : 2 ; types et fonctions de l'en-tête de clang déclarés : 35 | 207 |
| cpp | 1615 | 189 | 0 | 15496 | reinterpret_cast : 29 | 85 |
| csharp | 1531 | 199 | 2213 | 14254 | unsafe : 14 ; stackalloc, fixed : 10 ; mémoire native, système : 2 | 125 |
| d | 1951 | 242 | 0 | 14191 | cast : 158 ; __gshared : 19 ; fonctions du système déclarées : 2 ; IR de LLVM en ligne : 11 | 88 |
| fortran | 2431 | 0 | 0 | 13895 | c_f_pointer, transfer : 45 ; fonctions du système : 2 | 0 |
| go | 1870 | 180 | 2247 | 13177 | unsafe : 66 ; mémoire hors tas, système : 2 | 57 |
| haskell | 1803 | 44 | 3010 | 15382 | accès par adresse : 467 ; fonctions C importées : 5 ; primitives non boxées : 60 | 45 |
| java | 1613 | 141 | 2743 | 13623 | accès par adresse (Unsafe, segment FFM) : 214 ; fonctions natives : 4 | 72 |
| julia | 2193 | 295 | 0 | 14996 | pointeurs bruts : 232 ; fonctions natives : 11 ; bornes non vérifiées : 75 ; IR de LLVM en ligne : 13 | 198 |
| mojo | 2141 | 0 | 0 | 14038 | pointeurs non vérifiés : 294 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 ; intrinsèque de LLVM par son nom, assembleur en ligne : 3 | 63 |
| nim | 1687 | 196 | 0 | 14167 | cast : 70 ; addr : 105 ; fonctions importées : 37 ; gcsafe forcé : 19 | 79 |
| odin | 2303 | 243 | 0 | 14561 | conversions de pointeurs : 49 ; fonctions du système déclarées : 7 | 56 |
| oxcaml | 1955 | 266 | 2791 | 16864 | accès par adresse : 233 ; primitives du compilateur : 46 ; fonctions C appelées directement : 6 ; Obj.magic : 1 | 184 |
| pascal | 2502 | 0 | 2440 | 13048 | pointeurs (^ et @) : 609 ; fonctions du système : 3 | 0 |
| rust | 2365 | 272 | 0 | 17752 | unsafe : 191 ; accès sans borne : 23 ; fonctions du système : 1 | 91 |
| swift | 1949 | 260 | 2488 | 15809 | pointeurs non vérifiés : 200 ; mémoire réinterprétée : 47 ; état partagé hors contrôle : 20 ; intrinsèques de clang, module Builtin : 16 | 109 |
| zig | 1905 | 2 | 0 | 14323 | conversions de pointeurs : 42 ; appels du système : 9 ; assembleur : 3 | 35 |
