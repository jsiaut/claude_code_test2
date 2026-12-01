| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites |
|---|---:|---:|---:|---:|---|---:|
| ada | 3020 | 462 | 0 | 20344 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 27 ; adresses : 44 ; fonctions importées : 48 | 276 |
| c | 1684 | 187 | 0 | 16914 | sans objet : le langage ne vérifie rien | 94 |
| c3 | 2177 | 219 | 0 | 14240 | conversions de pointeurs : 13 ; fonctions du système déclarées : 6 | 104 |
| chapel | 2132 | 335 | 0 | 16220 | pointeurs C : 243 ; déréférencements : 92 ; fonctions du système déclarées : 2 ; types et fonctions de l'en-tête de clang déclarés : 41 | 242 |
| cpp | 1616 | 189 | 0 | 15559 | reinterpret_cast : 29 | 85 |
| csharp | 1710 | 227 | 2213 | 16068 | unsafe : 14 ; stackalloc, fixed : 11 ; mémoire native, système : 2 | 161 |
| d | 2175 | 275 | 0 | 16124 | cast : 190 ; __gshared : 20 ; fonctions du système déclarées : 2 ; IR de LLVM en ligne : 12 | 98 |
| fortran | 2630 | 0 | 0 | 15410 | c_f_pointer, transfer : 51 ; fonctions du système : 2 | 0 |
| go | 2128 | 240 | 2247 | 15195 | unsafe : 85 ; mémoire hors tas, système : 2 | 86 |
| haskell | 2005 | 78 | 3010 | 17392 | accès par adresse : 500 ; fonctions C importées : 5 ; primitives non boxées : 173 | 45 |
| java | 1822 | 192 | 2743 | 15729 | accès par adresse (Unsafe, segment FFM) : 224 ; fonctions natives : 4 | 86 |
| julia | 2408 | 329 | 0 | 16741 | pointeurs bruts : 266 ; fonctions natives : 11 ; bornes non vérifiées : 75 ; IR de LLVM en ligne : 16 | 225 |
| mojo | 2348 | 0 | 0 | 15556 | pointeurs non vérifiés : 342 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 ; intrinsèque de LLVM par son nom, assembleur en ligne : 3 | 66 |
| nim | 1860 | 220 | 0 | 15804 | cast : 88 ; addr : 112 ; fonctions importées : 44 ; gcsafe forcé : 20 | 89 |
| odin | 2553 | 273 | 0 | 16388 | conversions de pointeurs : 59 ; fonctions du système déclarées : 11 | 65 |
| oxcaml | 2162 | 303 | 2791 | 18893 | accès par adresse : 243 ; primitives du compilateur : 54 ; fonctions C appelées directement : 6 ; Obj.magic : 1 | 216 |
| pascal | 2769 | 0 | 2440 | 14638 | pointeurs (^ et @) : 656 ; fonctions du système : 3 | 0 |
| rust | 2365 | 272 | 0 | 17752 | unsafe : 191 ; accès sans borne : 23 ; fonctions du système : 1 | 91 |
| swift | 2130 | 280 | 2488 | 17501 | pointeurs non vérifiés : 233 ; mémoire réinterprétée : 57 ; état partagé hors contrôle : 21 ; intrinsèques de clang, module Builtin : 34 | 130 |
| zig | 2108 | 2 | 0 | 16065 | conversions de pointeurs : 55 ; appels du système : 9 ; assembleur : 3 | 45 |
