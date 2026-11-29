| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites |
|---|---:|---:|---:|---:|---|---:|
| ada | 2122 | 0 | 0 | 14239 | vérifications coupées : 1 ; conversions non vérifiées (instances) : 19 ; adresses : 14 ; fonctions importées : 5 | 0 |
| c | 1414 | 169 | 0 | 14113 | sans objet : le langage ne vérifie rien | 75 |
| c3 | 1785 | 0 | 0 | 11433 | conversions de pointeurs : 12 ; fonctions du système déclarées : 6 | 0 |
| chapel | 1444 | 0 | 0 | 10588 | pointeurs C : 130 ; déréférencements : 73 ; fonctions du système déclarées : 2 | 0 |
| cpp | 1347 | 171 | 0 | 12911 | reinterpret_cast : 22 | 66 |
| csharp | 1414 | 199 | 2213 | 13177 | unsafe : 14 ; stackalloc, fixed : 10 ; mémoire native, système : 2 | 125 |
| d | 1568 | 0 | 0 | 11207 | cast : 120 ; __gshared : 17 ; fonctions du système déclarées : 2 | 0 |
| fortran | 2221 | 0 | 0 | 12828 | c_f_pointer, transfer : 38 ; fonctions du système : 2 | 0 |
| go | 1726 | 180 | 2247 | 12232 | unsafe : 65 ; mémoire hors tas, système : 2 | 57 |
| haskell | 1555 | 0 | 3010 | 13189 | accès par adresse : 393 ; fonctions C importées : 5 ; primitives non boxées : 24 | 0 |
| java | 1457 | 141 | 2743 | 12486 | accès par adresse : 177 ; fonctions natives : 4 | 72 |
| julia | 1674 | 0 | 0 | 11126 | pointeurs bruts : 162 ; fonctions natives : 9 ; bornes non vérifiées : 65 | 0 |
| mojo | 1746 | 0 | 0 | 11329 | pointeurs non vérifiés : 249 ; adresses entières : 1 ; fonctions du système : 9 ; module privé de l'exécutif : 1 | 0 |
| nim | 1358 | 0 | 0 | 11430 | cast : 51 ; addr : 83 ; fonctions importées : 4 ; gcsafe forcé : 17 | 0 |
| odin | 1886 | 0 | 0 | 11893 | conversions de pointeurs : 34 ; fonctions du système déclarées : 7 | 0 |
| oxcaml | 1488 | 0 | 2791 | 12781 | accès par adresse : 174 ; primitives du compilateur : 7 ; fonctions C appelées directement : 6 ; Obj.magic : 1 | 0 |
| pascal | 2258 | 0 | 2440 | 11882 | pointeurs (^ et @) : 558 ; fonctions du système : 3 | 0 |
| rust | 1999 | 245 | 0 | 15033 | unsafe : 162 ; accès sans borne : 23 ; fonctions du système : 1 | 72 |
| swift | 1504 | 0 | 2488 | 12500 | pointeurs non vérifiés : 137 ; mémoire réinterprétée : 37 ; état partagé hors contrôle : 18 | 0 |
| zig | 1738 | 2 | 0 | 13294 | conversions de pointeurs : 42 ; appels du système : 9 ; assembleur : 3 | 35 |
