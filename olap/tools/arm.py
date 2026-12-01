#!/usr/bin/env python3
"""Portabilité du niveau spécialisé vers ARM (docs/V7.md, 29, point 6) : essais de compilation pour aarch64.

Usage : arm.py > results/<campagne>/arm.md

Pour chaque implémentation dont la chaîne installée sait viser aarch64 sans rien installer de plus, les fichiers
suivis par git sont copiés dans un répertoire temporaire et les deux niveaux y sont compilés pour aarch64-linux ; le
niveau portable sert de témoin. Rien n'est exécuté : il n'y a pas de machine ARM ici. Un essai réussit quand le
compilateur rend zéro, écrit sa sortie et ne signale aucune erreur ; sinon la première est citée. Pour les autres, la
raison pour laquelle rien n'a été essayé est dite. Les comptes (primitives vectorielles explicites, dont propres à
x86) viennent de count.py."""
import os, re, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
OLAP = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import count  # noqa: E402

ZIG, GO, LDC, ODIN, C3C, MOJO, NIM = ("/opt/zig-dev/zig", "/opt/go127/bin/go", "/opt/ldc/bin/ldc2", "/opt/src/odin/odin",
                                      "/opt/src/c3c/build/c3c", "/opt/mojo-venv/bin/mojo", "/opt/nim/bin/nim")
D_FLAGS = "-O3 -release -boundscheck=off -mtriple=aarch64-linux-gnu -c -singleobj"
ODIN_FLAGS = "-target:linux_arm64 -o:speed -no-bounds-check -build-mode:obj"
MOJO_FLAGS = "-D ASSERT=none --target-triple aarch64-unknown-linux-gnu --target-cpu generic --target-features +neon --emit object"
NIM_FLAGS = "--cpu:arm64 --os:linux --compileOnly -d:danger --mm:arc --threads:on --hints:off --warnings:off"
CLANG_ARM = "clang-23 --target=aarch64-linux-gnu -fsyntax-only -x c -"
# Par implémentation : commande du niveau portable, commande du niveau spécialisé, fichier attendu (%s : p ou s).
TRIALS = {
    "zig": (f"{ZIG} build-exe olap_p.zig -O ReleaseFast -target aarch64-linux -femit-bin=out_p",
            f"{ZIG} build-exe olap_s.zig -O ReleaseFast -target aarch64-linux -femit-bin=out_s", None),
    "go": (f"GOARCH=arm64 {GO} build -o out_p .", f"GOARCH=arm64 GOEXPERIMENT=simd {GO} build -o out_s .", "out_%s"),
    "d": (f"{LDC} {D_FLAGS} -of=out_p olap.d portable.d", f"{LDC} {D_FLAGS} -of=out_s olap.d special.d", "out_%s"),
    "odin": (f"{ODIN} build . {ODIN_FLAGS} -out:out_p", f"{ODIN} build . {ODIN_FLAGS} -define:SPECIAL=true -out:out_s", "out_%s.o"),
    "c3": (f"{C3C} compile-only olap.c3 portable.c3 -O3 --target linux-aarch64 --obj-out out_p",
           f"{C3C} compile-only olap.c3 special.c3 -O3 --target linux-aarch64 --obj-out out_s", "out_%s/olap.o"),
    "mojo": (f"{MOJO} build {MOJO_FLAGS} olap.mojo -o out_p", f"{MOJO} build {MOJO_FLAGS} -D SPECIAL=true olap.mojo -o out_s", "out_%s"),
    # Nim passe par C : le langage rend son C pour arm64, puis le compilateur C lit l'en-tête que ce C inclut
    "nim": (f"{NIM} c {NIM_FLAGS} --nimcache:out_p olap.nim && touch out_p/ok",
            f"{NIM} c {NIM_FLAGS} -d:special --nimcache:out_s olap.nim && grep -h '#include <immintrin.h>' out_s/*.c | head -1 | "
            f"{CLANG_ARM} && touch out_s/ok", "out_%s/ok"),
    # C et C++ : sans en-têtes de la bibliothèque C pour aarch64, seule la ligne qui inclut les intrinsèques est essayée
    "c": (None, f"grep -h '#include <immintrin.h>' olap_special.h | head -1 | {CLANG_ARM} && touch out_s", "out_%s"),
    "cpp": (None, f"grep -h '#include <immintrin.h>' olap_special.hpp | head -1 | {CLANG_ARM} && touch out_s", "out_%s"),
}
NOT_TRIED = {
    "rust": "non essayé : la bibliothèque standard de la cible n'est pas installée (`rustup target add`)",
    "swift": "non essayé : la bibliothèque standard de la cible n'est pas installée",
    "java": "sans objet : le même code intermédiaire s'exécute sur ARM, et l'interface vectorielle du langage est portable",
    "csharp": "sans objet : le même code intermédiaire ; ses appels propres à x86 lèveraient une exception à l'exécution",
    "julia": "non essayé : le code est compilé à l'exécution, il n'y a pas de compilation croisée",
    "ada": "non essayé : pas de compilateur croisé installé",
    "oxcaml": "non essayé : le compilateur installé ne vise que x86-64",
    "haskell": "non essayé : pas de compilateur croisé installé",
    "chapel": "non essayé : l'exécutif n'est construit que pour x86-64",
    "fortran": "pas de niveau spécialisé",
    "pascal": "pas de niveau spécialisé",
}
PORTABLE_NOTE = {"c": "non essayé : pas d'en-têtes de la bibliothèque C pour aarch64",
                 "cpp": "non essayé : pas d'en-têtes de la bibliothèque C pour aarch64"}
ANSI = re.compile(r"\x1b\[[0-9;]*m")


def first_error(text):
    lines = [ANSI.sub("", x).strip() for x in text.splitlines()]
    hits = [x for x in lines if re.search(r"\berror\b|Error:|undefined:", x, re.I) and "Crashpad" not in x]
    line = (hits or [x for x in lines if x] or ["(sans message)"])[0]
    line = re.sub(r"/tmp/\S+/", "", line)  # le répertoire temporaire n'est pas un fait
    return line[:150]


def trial(impl, cmd, expect, work):
    if cmd is None:
        return PORTABLE_NOTE[impl]
    r = subprocess.run(cmd, shell=True, cwd=work, capture_output=True, text=True)
    made = expect is None or os.path.exists(os.path.join(work, expect))
    # un compilateur peut rendre zéro après une erreur de son générateur de code (assembleur en ligne refusé)
    if r.returncode == 0 and made and not re.search(r"^error\b", ANSI.sub("", r.stderr), re.M):
        return "compile"
    return "échoue : `" + first_error(r.stderr + "\n" + r.stdout).replace("`", "'").replace("|", "/") + "`"


def main():
    impls = sorted(d for d in os.listdir(OLAP) if os.path.exists(os.path.join(OLAP, d, "build.sh")))
    print("| Implémentation | Primitives vectorielles explicites | dont propres à x86 | Niveau portable pour aarch64 | "
          "Niveau spécialisé pour aarch64 |")
    print("|---|---:|---:|---|---|")
    for impl in impls:
        c = count.count(impl)
        if impl in TRIALS:
            with tempfile.TemporaryDirectory() as work:
                files = subprocess.run(["git", "-C", os.path.join(OLAP, impl), "ls-files"], capture_output=True, text=True,
                                       check=True).stdout.split()
                for f in files:
                    os.makedirs(os.path.dirname(os.path.join(work, f)) or work, exist_ok=True)
                    shutil.copy(os.path.join(OLAP, impl, f), os.path.join(work, f))
                p_cmd, s_cmd, expect = TRIALS[impl]
                p = trial(impl, p_cmd, expect and expect % "p", work)
                s = trial(impl, s_cmd, expect and expect % "s", work)
        else:
            p, s = "", NOT_TRIED[impl]
        print(f"| {impl} | {c['simd']} | {c['x86']} | {p} | {s} |")


if __name__ == "__main__":
    main()
