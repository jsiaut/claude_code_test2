| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites | dont propres à x86 |
|---|---:|---:|---:|---:|---|---:|---:|
| ada | 3298 | 617 | 0 | 22241 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 37 ; adresses : 66 ; fonctions importées : 70 | 363 | 45 |
| c | 1803 | 260 | 0 | 18155 | sans objet : le langage ne vérifie rien | 151 | 151 |
| c3 | 2622 | 377 | 0 | 17304 | conversions de pointeurs : 20 ; fonctions du système déclarées : 6 | 191 | 0 |
| chapel | 2286 | 443 | 0 | 17470 | pointeurs C : 277 ; déréférencements : 92 ; fonctions du système déclarées : 2 ; types et fonctions de l'en-tête de clang déclarés : 55 | 302 | 180 |
| cpp | 1738 | 262 | 0 | 16839 | reinterpret_cast : 29 | 142 | 142 |
| csharp | 1905 | 331 | 1146 | 18050 | unsafe : 14 ; stackalloc, fixed : 12 ; mémoire native, système : 3 | 262 | 76 |
| d | 2326 | 370 | 0 | 17344 | cast : 197 ; __gshared : 20 ; fonctions du système déclarées : 2 ; IR de LLVM en ligne : 13 | 160 | 9 |
| fortran | 2688 | 0 | 0 | 15842 | c_f_pointer, transfer : 53 ; fonctions du système : 2 | 0 | 0 |
| go | 2368 | 321 | 2191 | 17017 | unsafe : 103 ; mémoire hors tas, système : 2 | 106 | 106 |
| haskell | 2169 | 191 | 3010 | 19196 | accès par adresse : 506 ; fonctions C importées : 5 ; primitives non boxées : 516 | 138 | 0 |
| java | 2031 | 305 | 1676 | 17982 | accès par adresse (Unsafe, segment FFM) : 252 ; fonctions natives : 4 | 146 | 0 |
| julia | 2558 | 415 | 0 | 18144 | pointeurs bruts : 302 ; fonctions natives : 11 ; bornes non vérifiées : 75 ; IR de LLVM en ligne : 19 | 257 | 4 |
| mojo | 2487 | 0 | 0 | 16666 | pointeurs non vérifiés : 381 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 ; intrinsèque de LLVM par son nom, assembleur en ligne : 3 | 87 | 3 |
| nim | 1984 | 299 | 0 | 16934 | cast : 88 ; addr : 125 ; fonctions importées : 58 ; gcsafe forcé : 20 | 129 | 49 |
| odin | 2703 | 362 | 0 | 17463 | conversions de pointeurs : 62 ; fonctions du système déclarées : 15 | 91 | 1 |
| oxcaml | 2350 | 385 | 2260 | 21372 | accès par adresse : 252 ; primitives du compilateur : 63 ; fonctions C appelées directement : 7 ; Obj.magic : 2 | 286 | 43 |
| pascal | 2913 | 0 | 3042 | 15561 | pointeurs (^ et @) : 659 ; fonctions du système : 3 | 0 | 0 |
| rust | 2547 | 390 | 0 | 19124 | unsafe : 199 ; accès sans borne : 23 ; fonctions du système : 1 | 151 | 151 |
| swift | 2293 | 366 | 2488 | 19036 | pointeurs non vérifiés : 264 ; mémoire réinterprétée : 57 ; état partagé hors contrôle : 21 ; intrinsèques de clang, module Builtin : 78 | 179 | 76 |
| zig | 2284 | 2 | 0 | 17389 | conversions de pointeurs : 58 ; appels du système : 9 ; assembleur : 3 | 60 | 3 |
