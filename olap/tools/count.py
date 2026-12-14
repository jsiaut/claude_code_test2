#!/usr/bin/env python3
"""Taille du code et échappatoires de chaque implémentation du banc OLAP (docs/V7.md, 10).

Usage : count.py [implémentation...]

Pour chaque répertoire de olap/ qui a un build.sh, sur ses fichiers suivis par git (hors CHECKLIST.md, build.sh et
fichiers de projet) :
  * lignes de code : lignes non vides une fois les commentaires retirés ; à part, celles des fichiers du niveau
    spécialisé et celles des fichiers engendrés (première ligne « Code engendré par ») ;
  * octets compressés : le même texte, espaces de début et de fin de ligne retirés, compressé par zlib (niveau 9) ;
    hors fichiers engendrés ;
  * échappatoires : occurrences, dans le code écrit à la main, des constructions par lesquelles l'implémentation sort
    de ce que le langage vérifie ou gère (code non vérifié, mémoire hors tas, appels du système ou natifs, assembleur),
    et des primitives vectorielles explicites ;
  * parmi ces primitives, celles qui sont propres à x86 (docs/V7.md, 29) : intrinsèques et fonctions intégrées de
    x86, types et interfaces qui n'existent que pour cette architecture, intrinsèques de LLVM nommées pour elle,
    assembleur.
    Le reste (types vectoriels du langage, opérations génériques) se recompilerait pour une autre architecture.
La mesure est grossière : elle compare des ordres de grandeur, pas des lignes."""
import os, re, subprocess, sys, zlib

OLAP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIP = re.compile(r"(CHECKLIST\.md|build\.sh|go\.mod|\.csproj)$")
SPECIAL = re.compile(r"(olap_special\.h(pp)?|special\.(rs|go|d|nim|odin|c3|swift|jl|ml|chpl)|Special\.(java|cs|hs)|olap_s\.zig|engine-level_s\.adb)$")
# Commentaires. Par défaut (C, C++, Rust, Go, Java, C#, Zig, D, Odin, C3, Swift, Chapel) : « // » jusqu'à la fin de la
# ligne et « /* ... */ ».
# Sinon, par langage : une liste d'expressions dont le texte reconnu est retiré ; quand l'expression a un groupe, il
# est gardé (une chaîne littérale, que l'expression reconnaît pour ne pas y voir un commentaire).
LINE_COMMENT = re.compile(r"//.*")
BLOCK_COMMENT = re.compile(r"/\*.*?\*/", re.S)
COMMENTS = {
    # « ! » jusqu'à la fin de la ligne, sauf les directives (!$omp, !GCC$), qui sont du code
    "fortran": [re.compile(r"('[^'\n]*')|!(?!\$omp|GCC\$).*", re.I)],
    "ada": [re.compile(r'("[^"\n]*")|--.*')],
    # « { ... } » et « // » ; « {$...} » est une directive, donc du code
    "pascal": [re.compile(r"('[^'\n]*')|\{(?!\$)[^}]*\}|//.*", re.S)],
    "nim": [re.compile(r'("[^"\n]*")|#.*')],
    "julia": [re.compile(r'("[^"\n]*")|#.*')],
    "mojo": [re.compile(r'("[^"\n]*")|#.*')],
    "oxcaml": [re.compile(r'("[^"\n]*")|\(\*.*?\*\)', re.S)],
    # « -- » et « {- ... -} » ; « {-# ... #-} » est une directive, donc du code
    "haskell": [re.compile(r'("[^"\n]*")|\{-(?!#).*?-\}|--[^\n]*', re.S)],
}
ESCAPES = {
    "c": [],  # le langage entier est sans vérification : rien à compter
    "cpp": [("reinterpret_cast", r"\breinterpret_cast\b")],
    "rust": [("unsafe", r"\bunsafe\b"), ("accès sans borne", r"get_unchecked"), ("fonctions du système", r'extern "C"')],
    "go": [("unsafe", r"\bunsafe\.\w+"), ("mémoire hors tas, système", r"\bsyscall\.\w+\(")],
    "java": [("accès par adresse (Unsafe, segment FFM)", r"\b(getLong|getInt|getByte|getFloat|putLong|putInt)\(|\bMEM\b"),
             ("fonctions natives", r"downcallHandle|\.reinterpret\(")],
    "csharp": [("unsafe", r"\bunsafe\b"), ("stackalloc, fixed", r"\bstackalloc\b|\bfixed\b"),
               ("mémoire native, système", r"NativeMemory\.|DllImport")],
    "zig": [("conversions de pointeurs", r"@ptrCast|@ptrFromInt|@intFromPtr|@alignCast"), ("appels du système", r"\blinux\.\w+\("),
            ("assembleur", r"\basm\b")],
    "fortran": [("c_f_pointer, transfer", r"\bc_f_pointer\b|\btransfer\("), ("fonctions du système", r"bind\(C, name=")],
    "ada": [("vérifications coupées", r"pragma Suppress"), ("conversions non vérifiées (instances)", r"is new Ada\.Unchecked_Conversion"),
            ("adresses", r"'Address|Address =>"), ("fonctions importées", r"\bImport\b")],
    "pascal": [("pointeurs (^ et @)", r"\^|@"), ("fonctions du système", r"external 'c'")],
    "d": [("cast", r"\bcast\("), ("__gshared", r"\b__gshared\b"), ("fonctions du système déclarées", r"extern \(C\)"),
          ("IR de LLVM en ligne", r"\b__ir(Ex)?(_pure)?!")],
    "nim": [("cast", r"\bcast\["), ("addr", r"\b(addr|unsafeAddr)\b"), ("fonctions importées", r"importc"),
            ("gcsafe forcé", r"cast\(gcsafe\)")],
    "odin": [("conversions de pointeurs", r"\(\[?\^\]?\w+\)\(|\brawptr\(|\buintptr\("),
             ("fonctions du système déclarées", r" ---")],
    "c3": [("conversions de pointeurs", r"\(\w+\*+\)"), ("fonctions du système déclarées", r"\bextern fn\b")],
    "swift": [("pointeurs non vérifiés", r"\bUnsafe\w*Pointer\b"), ("mémoire réinterprétée", r"assumingMemoryBound|loadUnaligned"),
              ("état partagé hors contrôle", r"nonisolated\(unsafe\)"),
              ("intrinsèques de clang, module Builtin", r"\b_mm\d*_\w+|\bBuiltin\.\w+")],
    "julia": [("pointeurs bruts", r"\bPtr\{|\bunsafe_(load|store!)"), ("fonctions natives", r"\bccall\("),
              ("bornes non vérifiées", r"@inbounds"), ("IR de LLVM en ligne", r"\bllvmcall\(")],
    # les accès par une adresse étiquetée (get64...) et les primitives appelées par une adresse non boxée (ld64...)
    "oxcaml": [("accès par adresse", r"\b(get|set)(64|32|8|i|i32)\b|\b(ld|st)(64|32|8)\b"),
               ("primitives du compilateur", r"\[@@builtin\]"),
               ("fonctions C appelées directement", r"\bexternal c_\w+"), ("Obj.magic", r"\bObj\.magic\b")],
    "haskell": [("accès par adresse", r"\b(peek|poke)(ByteOff|ElemOff)?\b|\b[rw](i|64|32|8|p)\b"),
                ("fonctions C importées", r"\bforeign import\b"), ("primitives non boxées", r"\b\w+#")],
    "chapel": [("pointeurs C", r"\bc_ptr(To)?\b"), ("déréférencements", r"\.deref\(\)"),
               ("fonctions du système déclarées", r"\bextern proc (?!_mm)"),
               ("types et fonctions de l'en-tête de clang déclarés", r"\bextern (proc _mm\d*_\w+|type __m\d+i)")],
    "mojo": [("pointeurs non vérifiés", r"\bunsafe_(offset|bitcast|load|alloc|memcpy|memset_zero)\b"),
             ("adresses entières", r"\bunsafe_from_address\b"), ("fonctions du système", r"\bexternal_call\["),
             ("module privé de l'exécutif", r"\b_asyncrt\b"),
             ("intrinsèque de LLVM par son nom, assembleur en ligne", r"\b(llvm_intrinsic|inlined_assembly)\[")],
}
SIMD = {
    "c": r"_mm\d*_\w+", "cpp": r"_mm\d*_\w+", "rust": r"_mm\d*_\w+", "go": r"\barchsimd\.\w+",
    "java": r"\b(IntVector|LongVector|ByteVector|FloatVector|VectorMask|VectorShuffle)\b",
    "csharp": r"\b(Avx512\w*|Avx2|Sse)\.\w+|\bVector(128|256|512)\b",
    "zig": r"@Vector|@shuffle|@select|@reduce|@prefetch",
    "d": r"\b(int16|int8|long8|byte64|ubyte64|float16)\b|__builtin_ia32_\w+|\b__ir(Ex)?(_pure)?!|llvm_prefetch|\bllvm_fma\b"
         r"|\bshufflevector!",
    "nim": r"\b(M512F|M512|M256)\b|importc: \"_mm\w+\"|__builtin_prefetch",
    "odin": r"\bsimd\.\w+|#simd\[|\bintrinsics\.(unaligned_load|unaligned_store|non_temporal_store|prefetch_read_data|count_ones)|_mm_sfence",
    "c3": r"\[<\d+>\]|\bswizzle2?\(|\bmem::(load|store)\(|\.comp_(eq|ge|le|lt)\(|\.mask_to_int\(|\bmath::(select|fma)\(|@prefetch\(",
    "mojo": r"\b(I16|U16|I8|L8|W8|B64|F16)\b|\bSIMD\[|\b(compressed_store|pack_bits|permute_bytes|stream_store|fetch)\(|\bprefetch\[",
    "haskell": r"\b\w+X(16|64)#|\bprefetch(Addr3#|Cell)?\b|\bsearchSkip\b|\bcandidates\b",
    "ada": r"\b(V16|L8|Y8|B64|F16|F8|F4)\b|\b(Store32|Compress_Store|Stream_Store|Permute8|Widen|Narrow|Cmp8|Cmp32|Gather64|"
           r"Fill(8|32|64)?|Add32|Add64|Sub64|Mul64|And32|And64|Or64|Srlv32|Srlv64|Sllv64|Sfence|Builtin_Prefetch|Prefetch|"
           r"Search_Candidates|Fmadd|Half|Addf|Align32|Permute32)\b",
    "oxcaml": r"\b(get|set|ld|load)(128|256)q?\b|\bstore_nt\b|\b(splat|broadcast|low|const)(8|32|64)\b|\b(narrow|shuffle8|permute32|"
              r"and256|or256|add32h?|add64|sub64|mul_even(_u)?|s[rl]lv(32|64)|s[rl]li64|cmpgt(32|64)|cmpeq8|movemask(8|32)|"
              r"cvtsx|gather|candidates|prefetch(_addr)?|fmadd8|mulf8|addf8|addf4|haddf4|high128|high_to_low|low_float)\b",
    "chapel": r"\b_mm\d*_\w+|\b__m(512|256)i\b|\b(load512|load256|prefetch|atomicFence|searchCandidates|searchWide)\(",
    "swift": r"\bSIMD\d+<|\b_mm\d*_\w+|\bBuiltin\.int_\w+|\b(bits|wide|narrow|maskedAdd|prefetch|searchCandidates)\(",
    "julia": r"\bVec\{|\bv(add|sub|mul|and|or|shl|shr|eq|ge|le|cast|widen|narrow|sum|fill|load|store)\("
             r"|\b(masked_add|permute_bytes|gather|compress_store|stream_store|sfence|prefetch|fmadd|fsum|lanes_up)\(",
}
# Parmi les primitives vectorielles : celles qui n'existent que sur x86. Sans entrée : aucune (types vectoriels du
# langage et opérations génériques).
X86 = {
    "c": r"_mm\d*_\w+", "cpp": r"_mm\d*_\w+", "rust": r"_mm\d*_\w+",
    # simd/archsimd a aussi des types de 128 bits pour arm64 et wasm ; ceux que le portage emploie (256 et 512 bits,
    # ClearAVXUpperBits) n'existent que pour amd64 (vérifié sur les sources de Go 1.27.3)
    "go": r"\barchsimd\.\w+",
    "csharp": r"\b(Avx512\w*|Avx2|Sse\w*)\.\w+",
    "zig": r"\basm\b",
    "d": r"__builtin_ia32_\w+",
    "nim": r"importc: \"_mm\w+\"",
    "odin": r"_mm_\w+",
    "mojo": r"llvm\.x86\.[\w.]+|\binlined_assembly\[",
    "ada": r"__builtin_ia32_\w+",
    "oxcaml": r"\bcaml_\w*(avx|sse|bmi|simd)\w*",
    "chapel": r"\b_mm\d*_\w+",
    "swift": r"\b_mm\d*_\w+",
    "julia": r"llvm\.x86\.[\w.]+",
}


def code_of(text, impl):
    if impl in COMMENTS:
        for rx in COMMENTS[impl]:
            text = rx.sub(lambda m: m.group(1) or "", text)
        lines = [line.strip() for line in text.split("\n")]
    else:
        text = BLOCK_COMMENT.sub("", text)
        lines = [LINE_COMMENT.sub("", line).strip() for line in text.split("\n")]
    return [line for line in lines if line]


def count(impl):
    d = os.path.join(OLAP, impl)
    files = subprocess.run(["git", "-C", d, "ls-files"], capture_output=True, text=True, check=True).stdout.split()
    r = {"impl": impl, "common": 0, "special": 0, "generated": 0, "hand": [], "escapes": {}, "simd": 0}
    for f in sorted(files):
        if SKIP.search(f):
            continue
        text = open(os.path.join(d, f), encoding="utf-8").read()
        lines = code_of(text, impl)
        if "Code engendré par" in text[:200]:
            r["generated"] += len(lines)
            continue
        r["special" if SPECIAL.search(f) else "common"] += len(lines)
        r["hand"] += lines
    hand = "\n".join(r["hand"])
    r["zlib"] = len(zlib.compress(hand.encode(), 9))
    for name, pattern in ESCAPES.get(impl, []):
        r["escapes"][name] = len(re.findall(pattern, hand))
    r["simd"] = len(re.findall(SIMD[impl], hand)) if impl in SIMD else 0
    r["x86"] = len(re.findall(X86[impl], hand)) if impl in X86 else 0
    return r


def main():
    impls = sys.argv[1:] or sorted(d for d in os.listdir(OLAP) if os.path.exists(os.path.join(OLAP, d, "build.sh")))
    print("| Implémentation | Lignes de code, écrites à la main | dont niveau spécialisé (fichiers à part) | Lignes engendrées | "
          "Octets compressés | Échappatoires (occurrences) | Primitives vectorielles explicites | dont propres à x86 |")
    print("|---|---:|---:|---:|---:|---|---:|---:|")
    for impl in impls:
        r = count(impl)
        esc = " ; ".join(f"{k} : {v}" for k, v in r["escapes"].items()) or "sans objet : le langage ne vérifie rien"
        print(f"| {impl} | {r['common'] + r['special']} | {r['special']} | {r['generated']} | {r['zlib']} | {esc} | {r['simd']} | "
              f"{r['x86']} |")


if __name__ == "__main__":
    main()
