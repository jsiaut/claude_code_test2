#!/usr/bin/env python3
"""Témoins (docs/V7.md, 31, 33, 35, 36 et 38) : ce qu'une campagne à part dit d'un témoin, rapporté à l'implémentation
dont il vient.

Usage : witness.py <répertoire de la campagne> > <répertoire>/witness.md

Lit raw.jsonl et calib.json (campaign.py). Un rapport se lit passe par passe : le temps du témoin sur celui de son
origine, mesurés dans le même groupe de la même passe ; puis la médiane des passes. Pour un témoin « d'avant » (un
portage tel qu'il était avant une correction), le rapport est pris dans l'autre sens : le portage corrigé sur ce
qu'il était. Un portage mesuré tel qu'il était à un commit (« <langage>@<commit> », docs/V7.md, 50) est un témoin
« d'avant ». La moyenne géométrique des requêtes est donnée avec son étendue d'une passe à l'autre. Les temps
eux-mêmes suivent, en millisecondes : chaque implémentation d'origine avec ses témoins. Un témoin qui n'a pas été
mesuré par le protocole d'échauffement de son origine est écarté de tous les tableaux, et c'est dit. Rien n'est mesuré
ici."""
import json, math, os, statistics, sys

QUERIES = ["t1", "t6", "t9", "t18", "ts", "c4", "c12", "c16", "c20", "c33", "c36", "vk"]
ROWS = {"t": 59986052, "c": 20000000, "v": 100000000}  # lignes de la table de faits ; VK : couples évalués
JIT = ("java", "csharp", "julia")
# témoin, ce qu'il est, implémentation d'origine
WITNESSES = [("c_copy1", "C, copie 1", "c"), ("c_copy2", "C, copie 2", "c"), ("c_novec", "C sans vectoriseur", "c"),
             ("c_gcc", "C par gcc 16", "c"), ("zig_stable", "Zig 0.17.0, stable", "zig"),
             ("go_nobounds", "Go sans vérifications de bornes", "go"), ("go_pgo", "Go avec profil", "go"),
             ("haskell_native", "Haskell, jeux d'instructions donnés à llc seul", "haskell"),
             ("go_before", "Go d'avant", "go"), ("haskell_before", "Haskell d'avant", "haskell"),
             ("oxcaml_vectorize", "OxCaml avec son vectoriseur", "oxcaml"),
             ("pascal_before", "Pascal d'avant", "pascal"),
             ("pascal_native", "Pascal d'avant, par FPC 3.3.1 natif", "pascal_before"),  # rapporté à un autre témoin
             ("csharp_before", "C# d'avant", "csharp"),
             ("pascal_v77", "Pascal du 5 décembre", "pascal"), ("pascal_llvm18", "Pascal par LLVM 18", "pascal"),
             ("java_jdk25", "Java par OpenJDK 25", "java"), ("java_graal", "Java par GraalVM", "java"),
             ("java_v78", "Java du 6 décembre", "java"), ("csharp_v78", "C# du 6 décembre", "csharp"),
             ("go_v78", "Go du 6 décembre", "go"), ("oxcaml_v78", "OxCaml du 6 décembre", "oxcaml"),
             ("oxcaml_v710", "OxCaml d'avant le profil", "oxcaml"),
             ("go_v711", "Go du 7 décembre", "go"), ("java_v711", "Java du 7 décembre", "java"),
             ("oxcaml_v711", "OxCaml du 7 décembre", "oxcaml")]
# le portage d'avant une correction : rapport pris dans l'autre sens
BEFORE = ("go_before", "haskell_before", "pascal_before", "csharp_before", "pascal_v77", "java_v78", "csharp_v78",
          "go_v78", "oxcaml_v78", "oxcaml_v710", "go_v711", "java_v711", "oxcaml_v711")
NAMES = {"c": "C", "cpp": "C++", "rust": "Rust", "zig": "Zig", "go": "Go", "java": "Java", "csharp": "C#",
         "fortran": "Fortran", "ada": "Ada", "pascal": "Pascal", "d": "D", "nim": "Nim", "odin": "Odin", "c3": "C3",
         "swift": "Swift", "julia": "Julia", "oxcaml": "OxCaml", "haskell": "Haskell", "chapel": "Chapel", "mojo": "Mojo"}
LANGS = list(NAMES)
NAMES.update({w: label for w, label, _ in WITNESSES})
LEVELS = {"p": "portable", "s": "spécialisé"}


def fr(x, nd=2):
    return f"{x:,.{nd}f}".replace(",", " ").replace(".", ",")


def geo(v):
    return math.exp(statistics.fmean(math.log(x) for x in v))


def main():
    global BEFORE
    out = sys.argv[1]
    rows = [r for r in map(json.loads, open(os.path.join(out, "raw.jsonl"))) if r["ok"]]
    # un portage tel qu'il était à un commit : témoin « d'avant » de ce portage
    for w in sorted({r["impl"] for r in rows if "@" in r["impl"]}, key=lambda w: (LANGS.index(w.split("@")[0]), w)):
        src, at = w.split("@")
        WITNESSES.append((w, f"{NAMES[src]} au commit `{at}`", src))
        NAMES[w] = WITNESSES[-1][1]
        BEFORE += (w,)
    calib = json.load(open(os.path.join(out, "calib.json")))
    top = max(r["threads"] for r in rows)
    full = any(r["threads"] != top for r in rows)  # une campagne complète : ses témoins sont au seul nombre de fils de la note
    rows = [r for r in rows if r["threads"] == top]
    cells, procs = {}, {}
    for r in rows:
        cells.setdefault((r["impl"], r["level"], r["query"]), {})[r["pass"]] = r["median"]
        procs.setdefault((r["impl"], r["level"], r["query"]), []).append(r)
    queries = [q for q in QUERIES if any(k[2] == q for k in cells)]
    passes = sorted({p for v in cells.values() for p in v})

    def warmed(i):
        """Vrai si l'implémentation a été étalonnée par le protocole des compilations en cours d'exécution."""
        return any("warm_seconds" in v for k, v in calib.items() if k.split("/")[0] == i)

    measured = {k[0] for k in cells}
    odd = [w for w, _, src in WITNESSES if w in measured and src in measured and warmed(w) != warmed(src)]
    witnesses = [x for x in WITNESSES if x[0] not in odd]

    def line(a, la, b, lb):
        """Rapports du temps de (a, la) à celui de (b, lb) : par requête (médiane des passes), moyenne géométrique des
        requêtes, et étendue de cette moyenne d'une passe à l'autre ; None si une cellule manque."""
        if not all((a, la, q) in cells and (b, lb, q) in cells for q in queries):
            return None
        per = {q: [cells[(a, la, q)][p] / cells[(b, lb, q)][p] for p in passes if p in cells[(a, la, q)] and p in cells[(b, lb, q)]]
               for q in queries}
        by_pass = [geo([cells[(a, la, q)][p] / cells[(b, lb, q)][p] for q in queries]) for p in passes
                   if all(p in cells[(a, la, q)] and p in cells[(b, lb, q)] for q in queries)]
        med = [statistics.median(per[q]) for q in queries]
        return med, geo(med), min(by_pass), max(by_pass)

    def table(title, intro, entries):
        if all(r is None for _, _, r in entries):
            return
        print(f"## {title}\n")
        print(intro + "\n")
        print("| Implémentation | Rapportée à | " + " | ".join(q.upper() for q in queries)
              + " | Moyenne géométrique | Étendue des passes |")
        print("|---|---|" + "---:|" * (len(queries) + 1) + "---|")
        for label, ref, r in entries:
            if r is not None:
                print(f"| {label} | {ref} | " + " | ".join(fr(x) for x in r[0]) + f" | {fr(r[1])} | {fr(r[2])} à {fr(r[3])} |")
        print("")

    name = os.path.basename(os.path.normpath(out))
    print(f"# Campagne {name} : témoins\n")
    print("*Écrit par `olap/tools/witness.py`. Ne pas modifier à la main.*\n")
    def pair(w, src, lv):
        """Ligne d'un témoin à un niveau : le témoin sur son origine ; l'origine sur le témoin s'il est « d'avant »."""
        a, b = (src, w) if w in BEFORE else (w, src)
        tail = "" if lv == "p" else f", {LEVELS[lv]}"
        return NAMES[a] + tail, NAMES[b] + tail, line(a, lv, b, lv)

    before = " Pour un témoin « d'avant », le portage corrigé est rapporté à ce qu'il était : au-dessous de 1,00, la " \
             "correction gagne." if any((w, "p", q) in cells for w in BEFORE for q in queries) else ""
    table(f"Témoins : niveau portable, {top} fils",
          "Temps du témoin rapporté à celui de l'implémentation dont il vient, dans le même groupe de la même passe ; médiane "
          "des passes. Au-dessous de 1,00, le témoin est plus rapide." + before,
          [pair(w, src, "p") for w, _, src in witnesses])
    if odd:
        print("Écarté : " + ", ".join(NAMES[w] for w in odd) + ". Ce témoin n'a pas été mesuré par le protocole d'échauffement "
              "de son origine (une exécution d'échauffement, au lieu d'une seconde et de trois exécutions au moins) : son "
              "rapport ne dirait pas ce qu'il doit dire (docs/V7.md, 36).\n")
    table(f"Témoins : niveau spécialisé, {top} fils",
          "Même lecture, pour les témoins construits aux deux niveaux.",
          [pair(w, src, "s") for w, _, src in witnesses])
    # dans une campagne complète, le rapport de chaque langage à C est dans son rapport d'analyse (analyze.py)
    others = [] if full else sorted({k[0] for k in cells if k[0] != "c" and k[0] not in {w for w, _, _ in WITNESSES}})
    table(f"Rapport à C dans cette campagne : {top} fils",
          "Temps de chaque implémentation rapporté à celui de C au même niveau, dans le même groupe de la même passe ; "
          "médiane des passes.",
          [(f"{NAMES.get(i, i)}, {LEVELS[lv]}", f"C, {LEVELS[lv]}", line(i, lv, "c", lv)) for lv in "ps" for i in others]
          + [(NAMES[w], "C, portable", line(w, "p", "c", "p")) for w, _, src in witnesses if src != "c" and not full])

    # les temps eux-mêmes : chaque implémentation d'origine avec ses témoins ; un témoin « d'avant » et ceux qui lui
    # sont rapportés sont au-dessus d'elle
    names = {w for w, _, _ in WITNESSES}
    times = []
    for src in dict.fromkeys(s for _, _, s in witnesses if s not in names):
        mine = [w for w, _, s in witnesses if s == src]
        before = [w for w in mine if w in BEFORE]
        before += [w for w, _, s in witnesses if s in before]
        for lv in "ps":
            group = [i for i in before + [src] + [w for w in mine if w not in before]
                     if all((i, lv, q) in cells for q in queries)]
            if len(group) > 1:
                times += [(NAMES[i] + ("" if lv == "p" else f", {LEVELS[lv]}"),
                           [statistics.median(cells[(i, lv, q)].values()) for q in queries]) for i in group]
    if times:
        # dans une campagne complète, le débit de chaque ligne se compare à la note des langages (analyze.py)
        print(f"## Temps des témoins et de leurs origines : {top} fils\n")
        print("Millisecondes ; médiane des passes. Chaque implémentation d'origine est avec ses témoins ; un témoin "
              "« d'avant » est au-dessus d'elle : l'avant, puis l'après."
              + (" Débit : millions de lignes par seconde, moyenne géométrique des requêtes, comme la note du classement."
                 if full else "") + "\n")
        print("| Implémentation | " + " | ".join(q.upper() for q in queries) + (" | Débit |" if full else " |"))
        print("|---|" + "---:|" * (len(queries) + full))
        for label, t in times:
            rate = f" {fr(geo([ROWS[q[0]] / x for q, x in zip(queries, t)]) / 1e6, 0)} |" if full else ""
            print(f"| {label} | " + " | ".join(fr(1e3 * x, 1 if x < 0.1 else 0) for x in t) + " |" + rate)
        print("")

    origin = {w: src for w, _, src in WITNESSES}
    jit = [(i, lv) for i in list(JIT) + [w for w, _, src in witnesses if origin.get(src, src) in JIT] for lv in "ps"
           if any((i, lv, q) in cells for q in queries)]
    if jit:
        print("## Échauffement des implémentations compilées à la volée\n")
        print("Par implémentation et par niveau, sur ses requêtes : exécutions d'échauffement et temps qu'elles ont pris à "
              "l'étalonnage ; répétitions mesurées ; dérive pendant la mesure (médiane du premier tiers des répétitions sur "
              "celle du dernier tiers, médiane des passes) : sa valeur la plus éloignée de 1, et la requête.\n")
        print("| Implémentation | Échauffements, du moins au plus | Leur durée, s, du moins au plus | Répétitions, du moins au plus | "
              "Dérive la plus forte |")
        print("|---|---|---|---|---|")
        for i, lv in jit:
            keys = [f"{i}/{lv}/{top}/{q}" for q in queries if f"{i}/{lv}/{top}/{q}" in calib]
            warm = [calib[k]["warmups"] for k in keys]
            secs = [calib[k].get("warm_seconds", 0.0) for k in keys]
            reps = [calib[k]["reps"] for k in keys]
            drift = {}
            for q in queries:
                d = []
                for r in procs.get((i, lv, q), []):
                    t, n = r["times"], len(r["times"]) // 3
                    if n >= 2:
                        d.append(statistics.median(t[:n]) / statistics.median(t[-n:]))
                if d:
                    drift[q] = statistics.median(d)
            worst = max(drift, key=lambda q: abs(math.log(drift[q]))) if drift else None
            print(f"| {NAMES.get(i, i)}, {LEVELS[lv]} | {min(warm)} à {max(warm)} | {fr(min(secs))} à {fr(max(secs))} | "
                  f"{min(reps)} à {max(reps)} | "
                  + (f"{worst.upper()} : {fr(drift[worst])}" if drift else "trop peu de répétitions pour la lire") + " |")
        print("")

    spread = [(max(v.values()) - min(v.values())) / statistics.median(v.values()) for v in cells.values() if len(v) > 1]
    bad = sum(1 for r in map(json.loads, open(os.path.join(out, "raw.jsonl"))) if not r["ok"])
    stamps = sorted({(str(r["machine"]), r["cpu"], r["boot_id"][:8]) for r in rows})
    print("## Mesure\n")
    print(f"{fr(len(rows), 0)} processus retenus sur {len(cells)} cellules" + (f" à {top} fils" if full else "")
          + f", {len(passes)} passe(s) ; {bad} en échec ou refaits. "
          f"Écart entre passes d'une même cellule (étendue rapportée à la médiane) : médiane {fr(100 * statistics.median(spread), 1)} %, "
          f"maximum {fr(100 * max(spread), 1)} %. Machine(s) : "
          + ", ".join(f"{m} ({c}, démarrage {b})" for m, c, b in stamps) + ".")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    main()
