| Implémentation | Primitives vectorielles explicites | dont propres à x86 | Niveau portable pour aarch64 | Niveau spécialisé pour aarch64 |
|---|---:|---:|---|---|
| ada | 363 | 45 |  | non essayé : pas de compilateur croisé installé |
| c | 151 | 151 | non essayé : pas d'en-têtes de la bibliothèque C pour aarch64 | échoue : `/opt/llvm-23/lib/clang/23/include/immintrin.h:14:2: error: "This header is only meant to be used on x86 and x64 architecture"` |
| c3 | 191 | 0 | compile | compile |
| chapel | 302 | 180 |  | non essayé : l'exécutif n'est construit que pour x86-64 |
| cpp | 142 | 142 | non essayé : pas d'en-têtes de la bibliothèque C pour aarch64 | échoue : `/opt/llvm-23/lib/clang/23/include/immintrin.h:14:2: error: "This header is only meant to be used on x86 and x64 architecture"` |
| csharp | 262 | 76 |  | sans objet : le même code intermédiaire ; ses appels propres à x86 lèveraient une exception à l'exécution |
| d | 160 | 9 | compile | échoue : `LLVM ERROR: Do not know how to split the result of this operator!` |
| fortran | 0 | 0 |  | pas de niveau spécialisé |
| go | 106 | 106 | compile | échoue : `./special.go:65:19: undefined: archsimd.BroadcastInt32x16` |
| haskell | 138 | 0 |  | non essayé : pas de compilateur croisé installé |
| java | 146 | 0 |  | sans objet : le même code intermédiaire s'exécute sur ARM, et l'interface vectorielle du langage est portable |
| julia | 257 | 4 |  | non essayé : le code est compilé à l'exécution, il n'y a pas de compilation croisée |
| mojo | 87 | 3 | compile | échoue : `LLVM ERROR: Do not know how to split the result of this operator!` |
| nim | 129 | 49 | compile | échoue : `/opt/llvm-23/lib/clang/23/include/immintrin.h:14:2: error: "This header is only meant to be used on x86 and x64 architecture"` |
| odin | 91 | 1 | compile | échoue : `special.odin(446:3) Error: '_mm_sfence' is not declared by 'x86'` |
| oxcaml | 286 | 43 |  | non essayé : le compilateur installé ne vise que x86-64 |
| pascal | 0 | 0 |  | pas de niveau spécialisé |
| rust | 151 | 151 |  | non essayé : la bibliothèque standard de la cible n'est pas installée (`rustup target add`) |
| swift | 179 | 76 |  | non essayé : la bibliothèque standard de la cible n'est pas installée |
| zig | 60 | 3 | compile | échoue : `error: unknown asm constraint 'v'` |
