#!/usr/bin/env python3
"""Deux campagnes complètes rapprochées (docs/V7.md, 46, point 6) : ce qui a bougé de l'une à l'autre, langage par
langage, et ce qui n'a pas pu bouger.

Usage : compare.py <campagne d'avant> <campagne> > <campagne>/compare.md

Lit analysis.json (analyze.py) et builds.jsonl (campaign.py) des deux campagnes. Niveau portable, tous cœurs, sur les
requêtes que les deux ont mesurées. Un temps ne se transporte pas d'une campagne à l'autre, un rapport à C un peu
mieux : pour chaque langage, la moyenne géométrique de ses temps rapportés à ceux de C dans chaque campagne, puis le
rapport des deux ; au-dessous de 1,00, le langage s'est rapproché de C ou s'en est éloigné par devant. Les langages
dont le binaire portable a la même empreinte dans les deux campagnes, comme celui de C, n'ont pas changé : ce que leur
rapport à C bouge est ce que la machine et le bruit déplacent, et c'est à cette aune que se lisent les autres. Rien
n'est mesuré ici."""
import json, math, os, sys

ALL_QUERIES = ["t1", "t6", "t9", "t18", "ts", "c4", "c12", "c16", "c20", "c33", "c36", "vk"]
NAMES = {"c": "C", "cpp": "C++", "rust": "Rust", "zig": "Zig", "go": "Go", "java": "Java", "csharp": "C#", "fortran": "Fortran",
         "ada": "Ada", "pascal": "Pascal", "d": "D", "nim": "Nim", "odin": "Odin", "c3": "C3", "swift": "Swift", "julia": "Julia",
         "oxcaml": "OxCaml", "haskell": "Haskell", "chapel": "Chapel", "mojo": "Mojo"}
REF = "c"


def fr(x, nd=2):
    return f"{x:,.{nd}f}".replace(",", " ").replace(".", ",")


def geo(v):
    return math.exp(sum(math.log(x) for x in v) / len(v))


def load(out):
    js = json.load(open(os.path.join(out, "analysis.json"), encoding="utf-8"))
    sha = {}
    for r in map(json.loads, open(os.path.join(out, "builds.jsonl"))):
        sha[r["impl"]] = r["sha256"].get("p")
    return js, sha


def main():
    old, new = sys.argv[1], sys.argv[2]
    a, sha_a = load(old)
    b, sha_b = load(new)
    na, nb = (os.path.basename(os.path.normpath(d)) for d in (old, new))
    top = max(b["threads"])
    assert top == max(a["threads"]), "les deux campagnes n'ont pas le même nombre de fils"
    time = lambda js, i, q: js["times"].get(f"{i}/p/{top}/{q}")  # noqa: E731
    queries = [q for q in ALL_QUERIES if time(a, REF, q) and time(b, REF, q)]
    order = [i for i in b["order"] if i in a["languages"]]
    ratio = {i: [[time(js, i, q) / time(js, REF, q) for q in queries] for js in (a, b)] for i in order}
    moved = {i: [y / x for x, y in zip(*ratio[i])] for i in order}  # par requête : rapport à C, après sur avant
    same = [i for i in order if i != REF and sha_a.get(i) and sha_a.get(i) == sha_b.get(i) and sha_a.get(REF) == sha_b.get(REF)]
    count = {10: "dix", 11: "onze", 12: "douze"}.get(len(queries), str(len(queries)))

    print(f"# Campagne {nb} : rapprochée de {na}\n")
    print("*Écrit par `olap/tools/compare.py`. Ne pas modifier à la main.*\n")
    print(f"## D'une campagne à l'autre : niveau portable, {top} fils\n")
    print(f"Rang et débit de chaque campagne (millions de lignes par seconde, moyenne géométrique de ses requêtes). Temps "
          f"rapporté à C : moyenne géométrique, sur les {count} requêtes communes, du temps du langage rapporté à celui de C "
          "dans la même campagne ; puis le rapport de la seconde valeur à la première : au-dessous de 1,00, le langage a "
          "gagné sur C. Binaire portable : « le même » si son empreinte est celle de la première campagne, comme celle du "
          "binaire de C.\n")
    print(f"| Langage | Rang, `{na}` | Rang, `{nb}` | Débit, `{na}` | Débit, `{nb}` | Temps rapporté à C, `{na}` | "
          f"Temps rapporté à C, `{nb}` | Le second sur le premier | Binaire portable |")
    print("|---|---:|---:|---:|---:|---:|---:|---:|---|")
    for i in order:
        ra, rb = geo(ratio[i][0]), geo(ratio[i][1])
        print(f"| {NAMES[i]} | {a['languages'][i]['rank']} | {b['languages'][i]['rank']} | {fr(a['languages'][i]['score'], 0)} | "
              f"{fr(b['languages'][i]['score'], 0)} | {fr(ra)} | {fr(rb)} | {'' if i == REF else fr(rb / ra)} | "
              f"{'le même' if i in same or i == REF and sha_a.get(REF) == sha_b.get(REF) else 'un autre'} |")
    print("")
    if same:
        g = [geo(moved[i]) for i in same]
        each = [x for i in same for x in moved[i]]
        print(f"Les {len(same)} langages dont le binaire n'a pas changé ({', '.join(NAMES[i] for i in same)}) : leur temps "
              f"rapporté à C bouge de {fr(min(g))} à {fr(max(g))} fois en moyenne géométrique, et de {fr(min(each))} à "
              f"{fr(max(each))} fois sur une requête. C'est ce que la machine et le bruit déplacent sans que rien ait changé.\n")

    print(f"## Par requête : temps rapporté à C, `{nb}` sur `{na}`\n")
    print("Le temps du langage rapporté à celui de C dans la seconde campagne, divisé par le même rapport dans la première. "
          "Au-dessous de 1,00, le langage a gagné sur C à cette requête.\n")
    print("| Langage | " + " | ".join(q.upper() for q in queries) + " | Moyenne géométrique | Binaire portable |")
    print("|---|" + "---:|" * (len(queries) + 1) + "---|")
    for i in order:
        if i != REF:
            print(f"| {NAMES[i]} | " + " | ".join(fr(x) for x in moved[i]) + f" | {fr(geo(moved[i]))} | "
                  f"{'le même' if i in same else 'un autre'} |")
    print("")
    print(f"## Temps de C : niveau portable, {top} fils\n")
    print("Millisecondes ; les temps ne se comparent d'une campagne à l'autre que pour dire ce que la machine a changé.\n")
    print("| Campagne | " + " | ".join(q.upper() for q in queries) + " |")
    print("|---|" + "---:|" * len(queries))
    for n, js in ((na, a), (nb, b)):
        print(f"| `{n}` | " + " | ".join(fr(1e3 * time(js, REF, q), 1 if time(js, REF, q) < 0.1 else 0) for q in queries) + " |")
    print(f"| `{nb}` sur `{na}` | " + " | ".join(fr(time(b, REF, q) / time(a, REF, q)) for q in queries) + " |")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    main()
