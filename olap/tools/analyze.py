#!/usr/bin/env python3
"""Analyse d'une campagne du banc OLAP (docs/V7.md, 10, 20, 29, 31 et 33) : note, incertitude, colonnes « à côté ».

Usage : analyze.py <répertoire de la campagne> [--variants=20000] [--seed=7]

Lit raw.jsonl et calib.json (campaign.py) ; écrit dans le répertoire de la campagne report.md (tableaux en Markdown) et
analysis.json (les mêmes nombres). Rien n'est mesuré ici.

Temps d'une cellule : médiane, sur les passes, du temps médian de chaque processus. Débit : lignes de la table de
faits par seconde (pour VK : couples d'une requête et d'un vecteur). Note d'un langage : moyenne géométrique des
débits des requêtes, niveau portable, tous cœurs ; elle fixe l'ordre.
Incertitude : chaque variante tire, pour chaque requête, autant de passes qu'il y en a, avec remise, les mêmes pour
tous les langages (tirage apparié : les cellules d'une requête mesurées dans la même passe partagent l'état de la
machine, et ce qu'elles ont en commun n'est pas du bruit entre langages) ; le temps d'une cellule y est la médiane de
ses processus tirés. Puis un jeu de poids, à parts égales entre trois familles (poids de chaque requête tiré
uniformément entre 0,5 et 1,5 ; TPC-H et ClickBench à égalité, VK gardant son poids d'une requête ; une requête
retirée). Rang plausible : du 5e au 95e centile du rang ; il ne dit que ce que ces tirages déplacent, pas ce que
changeraient un portage mieux écrit ou une autre chaîne de compilation (docs/V7.md, 33). Devance le suivant : part
des variantes où un langage a une meilleure note que le suivant de l'ordre publié. Marche : entre deux voisins quand
chaque langage au-dessus devance chaque langage au-dessous dans 95 % des variantes au moins.
Classement au meilleur niveau disponible, à côté de la note : le niveau spécialisé quand le langage en a un, le
portable sinon ; mêmes variantes. Son rang est repris dans le tableau de la note, à côté du rang publié.
Le froid (docs/V7.md, 29, points 6 et 13), quand la campagne l'a relevé : première exécution du processus rapportée
à son temps à chaud, et démarrage, durée du processus moins la somme de ses exécutions."""
import json, math, os, statistics, sys
import numpy as np

ALL_QUERIES = ["t1", "t6", "t9", "t18", "ts", "c4", "c12", "c16", "c20", "c33", "c36", "vk"]
NUMBER = {10: "dix", 11: "onze", 12: "douze"}
ROWS = {"t": 59986052, "c": 20000000, "v": 100000000}  # VK : couples (requête, vecteur) évalués
ENGINES = ("duckdb", "clickhouse", "faiss")  # FAISS : repère de la seule requête VK
NAMES = {"c": "C", "cpp": "C++", "rust": "Rust", "zig": "Zig", "go": "Go", "java": "Java", "csharp": "C#", "fortran": "Fortran",
         "ada": "Ada", "pascal": "Pascal", "d": "D", "nim": "Nim", "odin": "Odin", "c3": "C3", "swift": "Swift", "julia": "Julia",
         "oxcaml": "OxCaml", "haskell": "Haskell", "chapel": "Chapel", "mojo": "Mojo", "duckdb": "DuckDB", "clickhouse": "ClickHouse", "faiss": "FAISS"}
STEP = 0.95
DRIFT = 1.25  # dérive signalée : une cellule dont l'échauffement n'a pas suffi
LEVEL_NAMES = {"p": "portable", "s": "spécialisé", "-": "moteur"}


def fr(x, nd=2):
    """Nombre à la française : virgule décimale, espace des milliers."""
    s = f"{x:,.{nd}f}".replace(",", " ").replace(".", ",")
    return s


def fils(nt):
    return "1 fil" if nt == 1 else f"{nt} fils"


def opt(name, default):
    for a in sys.argv[2:]:
        if a.startswith(f"--{name}="):
            return a.split("=", 1)[1]
    return default


def load(out):
    cells, rss, base, cold, drift, stamps, bad, retried = {}, {}, {}, {}, {}, set(), 0, 0
    for r in map(json.loads, open(os.path.join(out, "raw.jsonl"))):
        if r["impl"] not in NAMES:  # un témoin, mesuré à côté dans la même campagne : il se lit par witness.py
            continue
        if not r["ok"]:
            if r.get("error") == "vol de temps":
                retried += 1
            else:
                bad += 1
            continue
        k = (r["impl"], r["level"], r["threads"], r["query"])
        cells.setdefault(k, {})[r["pass"]] = r["median"]
        rss[k] = max(rss.get(k, 0), r["maxrss_kb"])
        base[k] = r.get("base_rss_kb") or 0
        if "first" in r:  # première exécution rapportée au temps à chaud ; démarrage, en secondes
            cold.setdefault(k, {})[r["pass"]] = (r["first"] / r["median"], r["wall"] - r["exec"])
        third = len(r["times"]) // 3
        if third >= 2:  # dérive pendant la mesure : médiane du premier tiers des répétitions sur celle du dernier
            drift.setdefault(k, []).append(statistics.median(r["times"][:third]) / statistics.median(r["times"][-third:]))
        stamps.add((str(r["machine"]), r["cpu"], r["boot_id"]))
    cells = {k: [v[p] for p in sorted(v)] for k, v in cells.items()}
    cold = {k: tuple(statistics.median(x[j] for x in v.values()) for j in (0, 1)) for k, v in cold.items()}
    drift = {k: statistics.median(v) for k, v in drift.items()}
    return cells, rss, base, cold, drift, stamps, bad, retried


def geo(v):
    return math.exp(sum(math.log(x) for x in v) / len(v))


def main():
    out = sys.argv[1]
    n_var, seed = int(opt("variants", "20000")), int(opt("seed", "7"))
    cells, rss, base, cold, drift, stamps, bad, retried = load(out)
    med = {k: statistics.median(v) for k, v in cells.items()}
    QUERIES = [q for q in ALL_QUERIES if any(k[3] == q for k in med)]  # les requêtes que la campagne a mesurées
    count = NUMBER.get(len(QUERIES), str(len(QUERIES)))
    threads = sorted({k[2] for k in med})
    top = max(threads)
    impls = sorted({k[0] for k in med})
    langs = [i for i in impls if i not in ENGINES and all((i, "p", nt, q) in med for nt in threads for q in QUERIES)]
    engines = [i for i in impls if i in ENGINES]

    def rate(impl, level, nt):
        """Débit en millions de lignes par seconde, moyenne géométrique des requêtes ; None si une cellule manque."""
        if not all((impl, level, nt, q) in med for q in QUERIES):
            return None
        return geo([ROWS[q[0]] / med[(impl, level, nt, q)] for q in QUERIES]) / 1e6

    score = {i: rate(i, "p", top) for i in langs}
    order = sorted(langs, key=lambda i: -score[i])
    engines.sort(key=lambda e: -(rate(e, "-", top) or 0))
    ranked = [e for e in engines if rate(e, "-", top) is not None]  # les moteurs qui savent toutes les requêtes

    # variantes : pour chaque requête, des passes tirées avec remise, les mêmes pour tous les langages ; puis les poids
    rng = np.random.default_rng(seed)
    npass = max(len(v) for v in cells.values())
    passes = rng.integers(0, npass, size=(n_var, len(QUERIES), npass))

    def draw(names, level_of):
        """Logarithme du débit de chaque langage sur chaque requête, dans chaque variante."""
        out = np.empty((n_var, len(names), len(QUERIES)))
        for a, i in enumerate(names):
            for b, q in enumerate(QUERIES):
                v = np.array(cells[(i, level_of[i], top, q)])
                # une cellule à qui il manque une passe ne peut pas être appariée : ses processus sont tirés à part
                d = v[passes[:, b, :]] if len(v) == npass else v[rng.integers(0, len(v), size=(n_var, len(v)))]
                out[:, a, b] = np.log(ROWS[q[0]] / np.median(d, axis=1))
        return out

    logr = draw(order, {i: "p" for i in order})
    family = rng.integers(0, 3, size=n_var)
    w = rng.uniform(0.5, 1.5, size=(n_var, len(QUERIES)))
    # TPC-H et ClickBench à égalité : la moitié du poids de chaque côté ; une autre requête (VK) garde le sien
    n_tpch, n_hits = (sum(q[0] == f for q in QUERIES) for f in "tc")
    both = (n_tpch + n_hits) / len(QUERIES)
    halves = np.array([both / (2 * n_tpch) if q[0] == "t" else both / (2 * n_hits) if q[0] == "c" else 1 / len(QUERIES)
                       for q in QUERIES])
    w[family == 1] = halves
    dropped = rng.integers(0, len(QUERIES), size=n_var)
    for n in np.nonzero(family == 2)[0]:
        w[n] = 1.0
        w[n, dropped[n]] = 0.0
    w /= w.sum(axis=1, keepdims=True)

    def spread(logrates):
        """Rang plausible de chaque langage, part des variantes où l'un devance l'autre, marches."""
        s = np.einsum("nlq,nq->nl", logrates, w)
        rank = (-s).argsort(axis=1).argsort(axis=1) + 1  # rang de chaque langage dans chaque variante
        lo = np.quantile(rank, 0.05, axis=0, method="inverted_cdf").astype(int)
        hi = np.quantile(rank, 0.95, axis=0, method="inverted_cdf").astype(int)
        beats = (s[:, :, None] > s[:, None, :]).mean(axis=0)  # beats[a][b] : part des variantes où a devance b
        return lo, hi, beats, [k for k in range(logrates.shape[1] - 1) if beats[: k + 1, k + 1:].min() >= STEP]

    lo, hi, beats, steps = spread(logr)
    floor, floors = 1, []
    for k in range(len(order)):
        floors.append(floor)
        if k in steps:
            floor += 1

    # à côté de la note : le meilleur niveau disponible de chaque langage, dans les mêmes variantes
    best_level = {i: "s" if rate(i, "s", top) is not None else "p" for i in order}
    best_score = {i: rate(i, best_level[i], top) for i in order}
    best_order = sorted(order, key=lambda i: -best_score[i])
    best_lo, best_hi, _, _ = spread(draw(best_order, best_level))

    # part de la variance entre passes commune au groupe (les cellules d'une requête mesurées dans la même passe)
    by_nt = {nt: max(len(v) for k, v in cells.items() if k[2] == nt) for nt in threads}  # passes par nombre de fils
    common = {}
    for nt in threads:
        t = np.array([[cells[(i, "p", nt, q)] for q in QUERIES] for i in order if all(len(cells[(i, "p", nt, q)]) == by_nt[nt]
                                                                                         for q in QUERIES)])
        if by_nt[nt] > 1 and len(t) > 1:
            res = np.log(t) - np.log(t).mean(axis=2, keepdims=True)
            common[nt] = float(len(t) * (res.mean(axis=0) ** 2).sum() / (res ** 2).sum())

    L = []
    p = L.append
    name = lambda i: NAMES.get(i, i)  # noqa: E731
    cell = lambda x, nd=0: "" if x is None else fr(x, nd)  # noqa: E731
    p(f"# Campagne {os.path.basename(os.path.normpath(out))} : analyse\n")
    p(f"*Écrit par `olap/tools/analyze.py` ; {n_var} variantes, graine {seed}. Ne pas modifier à la main.*\n")
    p(f"## Classement : niveau portable, {top} fils\n")
    p(f"Débit en millions de lignes par seconde : moyenne géométrique des {count} requêtes. Rang au meilleur niveau : celui "
      "du second classement, plus bas, où chaque langage est pris à son niveau spécialisé s'il en a un. Rang plausible : ce "
      "que déplacent le tirage des passes et celui des poids, pas la qualité d'un portage ni le choix d'une chaîne de "
      "compilation.\n")
    p(f"| Rang | Rang au meilleur niveau | Langage | Débit, portable, {top} fils | Temps rapporté au premier | Rang plausible | "
      f"Devance le suivant | Étage | Portable, 1 fil | Spécialisé, {top} fils | Spécialisé, 1 fil |")
    p("|---:|---:|---|---:|---:|---|---:|---:|---:|---:|---:|")
    for k, i in enumerate(order):
        nxt = f"{100 * beats[k, k + 1]:.0f} %" if k + 1 < len(order) else ""
        p(f"| {k + 1} | {best_order.index(i) + 1} | {name(i)} | {fr(score[i], 0)} | {fr(score[order[0]] / score[i])} | "
          f"{lo[k]} à {hi[k]} | {nxt} | {floors[k]} | {cell(rate(i, 'p', 1))} | {cell(rate(i, 's', top))} | {cell(rate(i, 's', 1))} |")
    for e in ranked:
        p(f"| | | *{name(e)}* | *{cell(rate(e, '-', top))}* | | | | | *{cell(rate(e, '-', 1))}* | | |")
    p("")
    if steps:
        p("Marches (chaque langage au-dessus devance chaque langage au-dessous dans 95 % des variantes au moins) : "
          + " ; ".join(f"entre {name(order[k])} et {name(order[k + 1])}" for k in steps) + ".\n")
    else:
        p("Aucune marche : aucun découpage du classement n'est tenu par 95 % des variantes.\n")
    weakest = sorted(((beats[a, b], order[a], order[b]) for a in range(len(order)) for b in range(a + 1, len(order))))[:5]
    p("Paires les moins départagées de l'ordre publié (le premier devance le second dans la part indiquée des variantes) : "
      + " ; ".join(f"{name(a)} et {name(b)}, {100 * x:.0f} %" for x, a, b in weakest) + ".\n")

    p(f"## Classement au meilleur niveau disponible : {top} fils\n")
    p("À côté de la note : le niveau spécialisé quand le langage en a un, le portable sinon ; mêmes variantes. Les niveaux "
      "spécialisés n'ont pas la même étendue partout : ce classement ne remplace pas celui de la note.\n")
    p(f"| Rang | Langage | Niveau | Débit, {top} fils | Temps rapporté au premier | Rang plausible | Rang de la note |")
    p("|---:|---|---|---:|---:|---|---:|")
    for k, i in enumerate(best_order):
        p(f"| {k + 1} | {name(i)} | {'spécialisé' if best_level[i] == 's' else 'portable'} | {fr(best_score[i], 0)} | "
          f"{fr(best_score[best_order[0]] / best_score[i])} | {best_lo[k]} à {best_hi[k]} | {order.index(i) + 1} |")
    p("")

    for nt in sorted(threads, reverse=True):
        p(f"## Temps par requête : niveau portable, {fils(nt)}\n")
        p("Millisecondes ; en gras, le meilleur temps écrit à la main.\n")
        p("| Langage | " + " | ".join(q.upper() for q in QUERIES) + " |")
        p("|---|" + "---:|" * len(QUERIES))
        best = {q: min(med[(i, "p", nt, q)] for i in order) for q in QUERIES}
        for i in order:
            row = [med[(i, "p", nt, q)] for q in QUERIES]
            p(f"| {name(i)} | " + " | ".join(("**%s**" if t == best[q] else "%s") % fr(1e3 * t, 1 if t < 0.1 else 0)
                                              for q, t in zip(QUERIES, row)) + " |")
        for e in engines:  # un repère qui ne sait qu'une requête laisse les autres cases vides
            t = [med.get((e, "-", nt, q)) for q in QUERIES]
            if any(x is not None for x in t):
                p(f"| *{name(e)}* | " + " | ".join("" if x is None else f"*{fr(1e3 * x, 1 if x < 0.1 else 0)}*" for x in t) + " |")
        p("")

    ref = "c" if "c" in order else order[0]
    for nt in sorted(threads, reverse=True):
        p(f"## Temps rapporté à {name(ref)} : niveau portable, {fils(nt)}\n")
        p("| Langage | " + " | ".join(q.upper() for q in QUERIES) + " | Moyenne géométrique | Plus grand écart |")
        p("|---|" + "---:|" * (len(QUERIES) + 1) + "---|")
        for i in order:
            r = [med[(i, "p", nt, q)] / med[(ref, "p", nt, q)] for q in QUERIES]
            worst = max(range(len(QUERIES)), key=lambda b: r[b])
            p(f"| {name(i)} | " + " | ".join(fr(x) for x in r) + f" | {fr(geo(r))} | "
              + ("" if i == ref else f"{QUERIES[worst].upper()} : {fr(r[worst])}") + " |")
        p("")

    spec = [i for i in order if rate(i, "s", top) is not None]
    p("## Niveau spécialisé et fils\n")
    p(f"Moyennes géométriques, sur les {count} requêtes, des rapports de temps.\n")
    p(f"| Langage | Portable / spécialisé, {top} fils | Portable / spécialisé, 1 fil | Un fil / {top} fils, portable | "
      f"Spécialisé, {top} fils, rapporté à {name(ref)} |")
    p("|---|---:|---:|---:|---:|")
    for i in order:
        gain = {nt: geo([med[(i, "p", nt, q)] / med[(i, "s", nt, q)] for q in QUERIES]) if i in spec else None for nt in (top, 1)}
        scale = geo([med[(i, "p", 1, q)] / med[(i, "p", top, q)] for q in QUERIES]) if 1 in threads else None
        to_ref = geo([med[(i, "s", top, q)] / med[(ref, "s", top, q)] for q in QUERIES]) if i in spec and ref in spec else None
        p(f"| {name(i)} | {cell(gain[top], 2)} | {cell(gain[1], 2)} | {cell(scale, 2)} | {cell(to_ref, 2)} |")
    p("")

    p("## Mémoire\n")
    p(f"Mio, niveau portable, {top} fils. Mémoire de travail : mémoire de pointe du processus moins sa mémoire de départ "
      f"(colonnes chargées, fils créés) ; son maximum sur les {count} requêtes, et la requête où il est atteint. Surcoût de "
      f"départ : médiane, sur les {count} requêtes, de la mémoire de départ moins celle de {name(ref)}.\n")
    p(f"| Langage | Mémoire de travail, maximum | Requête | Rapportée à {name(ref)} | Surcoût de départ |")
    p("|---|---:|---|---:|---:|")
    work = {i: {q: (rss[(i, "p", top, q)] - base[(i, "p", top, q)]) / 1024 for q in QUERIES} for i in order}
    for i in order:
        q = max(QUERIES, key=lambda x: work[i][x])
        over = statistics.median((base[(i, "p", top, x)] - base[(ref, "p", top, x)]) / 1024 for x in QUERIES)
        p(f"| {name(i)} | {fr(work[i][q], 0)} | {q.upper()} | {fr(work[i][q] / max(1.0, work[ref][q]))} | {fr(over, 0)} |")
    p("")

    without = None
    if "vk" in QUERIES and len(QUERIES) > 1:
        rest = [q for q in QUERIES if q != "vk"]
        without = {i: geo([ROWS[q[0]] / med[(i, "p", top, q)] for q in rest]) / 1e6 for i in order}
        rank_without = {i: k + 1 for k, i in enumerate(sorted(order, key=lambda i: -without[i]))}
        to_ref = lambda i, lv, nt: med[(i, lv, nt, "vk")] / med[(ref, lv, nt, "vk")] if (i, lv, nt, "vk") in med else None  # noqa: E731
        p("## Ce que VK change\n")
        p(f"Sans VK : la note et le rang sur les {NUMBER.get(len(rest), str(len(rest)))} autres requêtes, niveau portable, "
          f"{top} fils. Temps de VK rapporté à celui de {name(ref)}, au même niveau et au même nombre de fils.\n")
        p(f"| Langage | Rang | Rang sans VK | Débit sans VK | Temps rapporté au premier, sans VK | VK, portable, {top} fils | "
          f"VK, portable, 1 fil | VK, spécialisé, {top} fils | VK, spécialisé, 1 fil |")
        p("|---|---:|---:|---:|---:|---:|---:|---:|---:|")
        for k, i in enumerate(order):
            p(f"| {name(i)} | {k + 1} | {rank_without[i]} | {fr(without[i], 0)} | {fr(max(without.values()) / without[i])} | "
              + " | ".join(cell(to_ref(i, lv, nt), 2) for lv in "ps" for nt in (top, 1)) + " |")
        p("")

    cold_js = None
    if all((i, "p", top, q) in cold for i in order for q in QUERIES):
        p("## Première exécution et démarrage\n")
        p(f"Niveau portable, {top} fils. Première exécution : temps de la première exécution du processus rapporté à son "
          f"temps à chaud, médiane des passes ; moyenne géométrique des {count} requêtes, et la pire. Démarrage : durée du "
          "processus moins la somme de ses exécutions (lancement, chargement des colonnes, création des fils, arrêt), "
          f"médiane des passes ; moyenne géométrique des {count} requêtes.\n")
        p(f"| Langage | Première exécution / temps à chaud | Pire requête | Démarrage, ms | Rapporté à {name(ref)} |")
        p("|---|---:|---|---:|---:|")
        first = {i: {q: cold[(i, "p", top, q)][0] for q in QUERIES} for i in order}
        start = {i: 1e3 * geo([cold[(i, "p", top, q)][1] for q in QUERIES]) for i in order}
        cold_js = {}
        for i in order:
            q = max(QUERIES, key=lambda x: first[i][x])
            cold_js[i] = {"first_ratio": geo(list(first[i].values())), "first_worst": [q, first[i][q]], "startup_ms": start[i]}
            p(f"| {name(i)} | {fr(cold_js[i]['first_ratio'])} | {q.upper()} : {fr(first[i][q])} | {fr(start[i], 0)} | "
              f"{fr(start[i] / start[ref])} |")
        p("")

    worst = None
    if engines:
        faiss = "faiss" in engines
        p("## Repère : DuckDB, ClickHouse et, pour VK, FAISS\n" if faiss else "## Repère : DuckDB et ClickHouse\n")
        p("Rapport du meilleur temps écrit à la main (tous langages, tous niveaux) au meilleur des deux moteurs"
          + (" (des trois repères pour VK)" if faiss else "") + " ; critère "
          "de la section 11 : au plus 2.\n")
        p("| Requête | " + " | ".join(f"{fils(nt)} : meilleur écrit à la main | meilleur moteur | rapport" for nt in threads) + " |")
        p("|---|" + "---|---|---:|" * len(threads))
        worst = 0.0
        for q in QUERIES:
            row = []
            for nt in threads:
                hand = min(((med[k], k) for k in med if k[0] not in ENGINES and k[2] == nt and k[3] == q), key=lambda x: x[0])
                eng = min(((med[k], k) for k in med if k[0] in ENGINES and k[2] == nt and k[3] == q), key=lambda x: x[0])
                worst = max(worst, hand[0] / eng[0])
                level = {"p": "portable", "s": "spécialisé"}[hand[1][1]]
                row.append(f"{name(hand[1][0])}, {level} : {fr(1e3 * hand[0], 1)} ms | {name(eng[1][0])} : {fr(1e3 * eng[0], 1)} ms | "
                           f"{fr(hand[0] / eng[0])}")
            p(f"| {q.upper()} | " + " | ".join(row) + " |")
        p(f"\nPire rapport : {fr(worst)} ; critère " + ("satisfait." if worst <= 2 else "NON SATISFAIT.") + "\n")

    p("## Mesure\n")

    def spread(nts):
        """Écart entre passes des cellules à ces nombres de fils : médiane, neuvième décile, maximum, en pour cent."""
        s = [(max(v) - min(v)) / statistics.median(v) for k, v in cells.items() if len(v) > 1 and k[2] in nts]
        return (f"médiane {fr(100 * statistics.median(s), 1)} %, neuvième décile {fr(100 * float(np.quantile(s, 0.9)), 1)} %, "
                f"maximum {fr(100 * max(s), 1)} %") if s else ""

    uneven = len(set(by_nt.values())) > 1  # l'étendue de cinq passes ne se compare pas à celle de trois
    noise = "" if not spread(threads) else (
        " Écart entre passes d'une même cellule (étendue rapportée à la médiane) : "
        + (" ; ".join(f"à {fils(nt)}, {spread([nt])}" for nt in sorted(threads, reverse=True)) if uneven else spread(threads)) + ".")
    shared = (" Part de la variance entre passes commune au groupe (les cellules du niveau portable d'une requête, mesurées "
              "dans la même passe) : " + " ; ".join(f"{fr(100 * common[nt], 0)} % à {fils(nt)}" for nt in sorted(common, reverse=True))
              + ".") if common else ""
    n_pass = ("passes : " + ", ".join(f"{by_nt[nt]} à {fils(nt)}" for nt in sorted(by_nt, reverse=True)) if uneven else
              f"{npass} passe(s)")
    p(f"{fr(sum(len(v) for v in cells.values()), 0)} processus retenus sur {len(cells)} cellules, {n_pass} ; {bad} en échec, "
      f"{retried} refaits pour vol de temps.{noise}{shared} Machine(s) : "
      + ", ".join(sorted(f"{m} ({c}, démarrage {b[:8]})" for m, c, b in stamps)) + ".")
    drifting = sorted(((v, k) for k, v in drift.items() if v >= DRIFT), reverse=True)
    if drifting:
        p(f"\nCellules encore en train d'accélérer pendant la mesure (médiane du premier tiers des répétitions sur celle "
          f"du dernier tiers, médiane des passes ; au moins {fr(DRIFT)}) : "
          + " ; ".join(f"{name(k[0])}, {LEVEL_NAMES[k[1]]}, {fils(k[2])}, {k[3].upper()} : {fr(v)}" for v, k in drifting) + ".")
    incomplete = sorted(k for k, v in cells.items() if len(v) < by_nt[k[2]])
    if incomplete:
        p("\nCellules à qui il manque une passe : " + ", ".join("/".join(map(str, k)) for k in incomplete) + ".")
    open(os.path.join(out, "report.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")

    js = {"variants": n_var, "seed": seed, "paired": True, "threads": threads, "order": order, "steps": [order[k] for k in steps],
          "languages": {i: {"rank": k + 1, "score": score[i], "ratio_to_first": score[order[0]] / score[i],
                            "rank_low": int(lo[k]), "rank_high": int(hi[k]), "floor": floors[k],
                            "beats_next": float(beats[k, k + 1]) if k + 1 < len(order) else None,
                            "portable_1": rate(i, "p", 1), "special_top": rate(i, "s", top), "special_1": rate(i, "s", 1)}
                        for k, i in enumerate(order)},
          "beats": {order[a]: {order[b]: float(beats[a, b]) for b in range(len(order)) if b != a} for a in range(len(order))},
          "best_level": {i: {"rank": k + 1, "level": best_level[i], "score": best_score[i], "rank_low": int(best_lo[k]),
                             "rank_high": int(best_hi[k])} for k, i in enumerate(best_order)},
          "common_variance": {str(nt): common[nt] for nt in sorted(common)},
          "drifting": {"/".join(map(str, k)): v for v, k in drifting},
          "engines": {e: {str(nt): rate(e, "-", nt) for nt in threads} for e in ranked}, "criterion_worst": worst,
          "times": {"/".join(map(str, k)): v for k, v in sorted(med.items())}}
    if without:
        js["without_vk"] = {i: {"score": without[i], "rank": rank_without[i]} for i in order}
    if cold_js:
        js["cold"] = cold_js
    json.dump(js, open(os.path.join(out, "analysis.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1, sort_keys=True)
    print("\n".join(L[: 8 + len(order) + len(ranked)]))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    main()
