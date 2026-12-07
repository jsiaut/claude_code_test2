| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites | dont propres à x86 |
|---|---:|---:|---:|---:|---|---:|---:|
| ada | 3046 | 476 | 0 | 20527 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 28 ; adresses : 46 ; fonctions importées : 49 | 329 | 38 |
| c | 1684 | 187 | 0 | 16914 | sans objet : le langage ne vérifie rien | 94 | 94 |
| c3 | 2441 | 255 | 0 | 16147 | conversions de pointeurs : 20 ; fonctions du système déclarées : 6 | 131 | 0 |
| chapel | 2161 | 348 | 0 | 16442 | pointeurs C : 256 ; déréférencements : 92 ; fonctions du système déclarées : 2 ; types et fonctions de l'en-tête de clang déclarés : 41 | 247 | 130 |
| cpp | 1616 | 189 | 0 | 15559 | reinterpret_cast : 29 | 85 | 85 |
| csharp | 1761 | 247 | 1146 | 16715 | unsafe : 14 ; stackalloc, fixed : 11 ; mémoire native, système : 3 | 192 | 44 |
| d | 2175 | 275 | 0 | 16124 | cast : 190 ; __gshared : 20 ; fonctions du système déclarées : 2 ; IR de LLVM en ligne : 12 | 109 | 9 |
| fortran | 2651 | 0 | 0 | 15555 | c_f_pointer, transfer : 51 ; fonctions du système : 2 | 0 | 0 |
| go | 2181 | 240 | 2247 | 15449 | unsafe : 100 ; mémoire hors tas, système : 2 | 86 | 86 |
| haskell | 1994 | 67 | 3010 | 17312 | accès par adresse : 500 ; fonctions C importées : 5 ; primitives non boxées : 199 | 65 | 0 |
| java | 1856 | 192 | 1676 | 16322 | accès par adresse (Unsafe, segment FFM) : 230 ; fonctions natives : 4 | 95 | 0 |
| julia | 2428 | 336 | 0 | 16916 | pointeurs bruts : 276 ; fonctions natives : 11 ; bornes non vérifiées : 76 ; IR de LLVM en ligne : 16 | 242 | 4 |
| mojo | 2384 | 0 | 0 | 15760 | pointeurs non vérifiés : 354 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 ; intrinsèque de LLVM par son nom, assembleur en ligne : 3 | 71 | 3 |
| nim | 1860 | 220 | 0 | 15804 | cast : 88 ; addr : 112 ; fonctions importées : 44 ; gcsafe forcé : 20 | 95 | 36 |
| odin | 2553 | 273 | 0 | 16388 | conversions de pointeurs : 59 ; fonctions du système déclarées : 11 | 65 | 1 |
| oxcaml | 2212 | 303 | 2260 | 19829 | accès par adresse : 250 ; primitives du compilateur : 54 ; fonctions C appelées directement : 7 ; Obj.magic : 2 | 247 | 35 |
| pascal | 2833 | 0 | 3042 | 15210 | pointeurs (^ et @) : 661 ; fonctions du système : 3 | 0 | 0 |
| rust | 2369 | 272 | 0 | 17799 | unsafe : 191 ; accès sans borne : 23 ; fonctions du système : 1 | 91 | 91 |
| swift | 2176 | 300 | 2488 | 17805 | pointeurs non vérifiés : 243 ; mémoire réinterprétée : 57 ; état partagé hors contrôle : 21 ; intrinsèques de clang, module Builtin : 60 | 156 | 58 |
| zig | 2114 | 2 | 0 | 16127 | conversions de pointeurs : 55 ; appels du système : 9 ; assembleur : 3 | 45 | 3 |
