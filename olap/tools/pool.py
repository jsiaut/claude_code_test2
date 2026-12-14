#!/usr/bin/env python3
"""Campagnes réunies (docs/V7.md, 31, point 6) : ce que plusieurs campagnes complètes disent ensemble du temps de
chaque langage rapporté à celui de C.

Usage : pool.py <campagne> <campagne> ... [--variants=20000] [--seed=7] > results/pool.md

Niveau portable, tous cœurs, sur les requêtes que toutes ces campagnes ont mesurées. Pour chaque langage et chaque
campagne : la moyenne géométrique, sur ces requêtes, du temps de la cellule rapporté à celui de C dans la même
campagne (temps d'une cellule : médiane de ses passes). Valeur réunie : la moyenne géométrique des campagnes.
Intervalle : du 5e au 95e centile de variantes qui tirent les campagnes avec remise, puis, dans chacune, les passes de
chaque requête, les mêmes pour tous les langages et pour C (tirage apparié). Un rapport ne se transporte pas d'une
campagne à l'autre : les binaires, le format des colonnes et le régime de la machine y changent, et l'intervalle les
contient. Rien n'est mesuré ici."""
import json, math, os, statistics, sys, warnings
import numpy as np

ALL_QUERIES = ["t1", "t6", "t9", "t18", "ts", "c4", "c12", "c16", "c20", "c33", "c36", "vk"]
NAMES = {"c": "C", "cpp": "C++", "rust": "Rust", "zig": "Zig", "go": "Go", "java": "Java", "csharp": "C#", "fortran": "Fortran",
         "ada": "Ada", "pascal": "Pascal", "d": "D", "nim": "Nim", "odin": "Odin", "c3": "C3", "swift": "Swift", "julia": "Julia",
         "oxcaml": "OxCaml", "haskell": "Haskell", "chapel": "Chapel", "mojo": "Mojo"}
REF = "c"
# un langage n'entre que par les campagnes où son portage et sa chaîne de compilation étaient ceux d'aujourd'hui : entre
# olap_f et olap_g, Pascal a changé de compilateur, et Go, Haskell, Java, C# et OxCaml ont été corrigés ou réglés
# (docs/V7.md, 33 à 47) ; ils n'entrent donc que par la campagne nommée ici et les suivantes
SINCE = {"pascal": "olap_g", "go": "olap_g", "haskell": "olap_g", "java": "olap_g", "csharp": "olap_g", "oxcaml": "olap_g"}


def fr(x, nd=2):
    return f"{x:,.{nd}f}".replace(",", " ").replace(".", ",")


def opt(name, default):
    for a in sys.argv[1:]:
        if a.startswith(f"--{name}="):
            return a.split("=", 1)[1]
    return default


def load(out):
    """Cellules du niveau portable à tous cœurs : (langage, requête) -> temps de chaque passe."""
    rows = [r for r in map(json.loads, open(os.path.join(out, "raw.jsonl"))) if r["ok"] and r["level"] == "p"]
    top = max(r["threads"] for r in rows)
    cells = {}
    for r in rows:
        if r["threads"] == top and r["impl"] in NAMES:  # ni les moteurs, ni les témoins mesurés dans la campagne
            cells.setdefault((r["impl"], r["query"]), {})[r["pass"]] = r["median"]
    return {k: [v[p] for p in sorted(v)] for k, v in cells.items()}, top


def main():
    dirs = [a for a in sys.argv[1:] if not a.startswith("--")]
    n_var, seed = int(opt("variants", "20000")), int(opt("seed", "7"))
    names = [os.path.basename(os.path.normpath(d)) for d in dirs]
    data = []
    for d in dirs:
        cells, top = load(d)
        data.append(cells)
    queries = [q for q in ALL_QUERIES if all((REF, q) in c for c in data)]
    first = {i: names.index(SINCE[i]) if SINCE.get(i) in names else len(names) if i in SINCE else 0
             for i in {i for c in data for i, _ in c if i in NAMES and i != REF}}
    # un langage entre par une campagne s'il y a toutes les requêtes communes, avec son portage d'aujourd'hui
    present = {(k, i): k >= first[i] and all((i, q) in data[k] for q in queries) for k in range(len(dirs)) for i in first}
    langs = sorted(i for i in first if any(present[(k, i)] for k in range(len(dirs))))

    def ratio(k, i):
        """Moyenne géométrique, sur les requêtes, du temps rapporté à celui de C dans la campagne k."""
        c = data[k]
        return math.exp(statistics.fmean(math.log(statistics.median(c[(i, q)]) / statistics.median(c[(REF, q)])) for q in queries))

    per = {i: [ratio(k, i) if present[(k, i)] else None for k in range(len(dirs))] for i in langs}
    pooled = {i: math.exp(statistics.fmean(math.log(x) for x in per[i] if x is not None)) for i in langs}

    # variantes : dans chaque campagne, les passes de chaque requête (les mêmes pour tous) ; puis les campagnes
    rng = np.random.default_rng(seed)
    logs = np.full((len(dirs), n_var, len(langs)), np.nan)
    for k, c in enumerate(data):
        npass = max(len(v) for v in c.values())
        passes = rng.integers(0, npass, size=(n_var, len(queries), npass))

        def drawn(i):
            """Logarithme du temps de chaque requête dans chaque variante ; None si une cellule n'a pas toutes ses passes."""
            if any(len(c[(i, q)]) != npass for q in queries):
                return None
            return np.stack([np.log(np.median(np.array(c[(i, q)])[passes[:, b, :]], axis=1)) for b, q in enumerate(queries)], axis=1)

        ref = drawn(REF)
        for a, i in enumerate(langs):
            mine = drawn(i) if present[(k, i)] else None
            if mine is not None and ref is not None:
                logs[k, :, a] = (mine - ref).mean(axis=1)
    pick = rng.integers(0, len(dirs), size=(n_var, len(dirs)))
    drawn_logs = logs[pick, np.arange(n_var)[:, None], :]  # variante, tirage de campagne, langage
    with warnings.catch_warnings():  # une variante qui ne tire que des campagnes où le langage manque reste vide
        warnings.simplefilter("ignore", RuntimeWarning)
        boot = np.nanmean(drawn_logs, axis=1)
    lo = np.exp(np.nanquantile(boot, 0.05, axis=0))
    hi = np.exp(np.nanquantile(boot, 0.95, axis=0))

    order = sorted(langs, key=lambda i: pooled[i])
    count = {10: "dix", 11: "onze", 12: "douze"}.get(len(queries), str(len(queries)))
    print(f"# Campagnes réunies : temps rapporté à {NAMES[REF]}\n")
    print(f"*Écrit par `olap/tools/pool.py` ; {n_var} variantes, graine {seed}. Ne pas modifier à la main.*\n")
    print(f"Niveau portable, {top} fils, les {count} requêtes que ces campagnes ont toutes ({', '.join(q.upper() for q in queries)}). "
          f"Par campagne : moyenne géométrique, sur ces requêtes, du temps rapporté à celui de {NAMES[REF]} dans la même "
          "campagne. Réunies : moyenne géométrique des campagnes. Intervalle : du 5e au 95e centile de variantes qui tirent "
          "les campagnes, puis les passes de chaque requête, les mêmes pour tous les langages.\n")
    print("| Langage | " + " | ".join(f"`{n}`" for n in names) + " | Réunies | Intervalle | Étendue des campagnes |")
    print("|---|" + "---:|" * len(names) + "---:|---|---|")
    for a_sorted, i in enumerate(order):
        a = langs.index(i)
        seen = [x for x in per[i] if x is not None]
        print(f"| {NAMES.get(i, i)} | " + " | ".join("" if x is None else fr(x) for x in per[i])
              + f" | {fr(pooled[i])} | {fr(lo[a])} à {fr(hi[a])} | {fr(min(seen))} à {fr(max(seen))} |")
    same = [NAMES.get(i, i) for i in order if lo[langs.index(i)] <= 1.0 <= hi[langs.index(i)]]
    print(f"\nIntervalle qui contient 1,00 (langage que ces campagnes ne séparent pas de {NAMES[REF]}) : "
          + (", ".join(same) if same else "aucun") + ".")
    late = [f"{NAMES[i]} (depuis `{names[first[i]]}`)" for i in order if first[i] > 0]
    if late:
        print("\nLangages qui n'entrent que par les campagnes où leur portage et leur chaîne de compilation étaient ceux "
              "d'aujourd'hui : " + ", ".join(late) + ".")
    missing = sorted(f"{NAMES[i]} dans `{names[k]}`" for (k, i), ok in present.items() if not ok and k >= first[i])
    if missing:
        print("\nHors calcul, une requête commune y manquant : " + ", ".join(missing) + ".")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    main()
