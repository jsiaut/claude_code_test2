#!/bin/sh
# Garde-fou du dépôt : sans rien mesurer ni compiler, vérifie que ce qui est publié se retrouve à partir des mesures
# brutes et que le dépôt est cohérent. À lancer avant et après tout changement des outils, des résultats ou du README.
#
#   1. analyse : olap/tools/analyze.py recalcule le rapport et l'analyse de la campagne publiée (results/olap_g) et de
#      celle du 1er décembre (results/olap_f), dont elle est rapprochée ; ils doivent être identiques, à l'octet près,
#      à ceux du dépôt ;
#   2. résultats : chaque processus retenu de ces deux campagnes et des onze campagnes à part (results/witness à
#      results/witness11 ; les deux dernières ne mesurent que VK) a rendu, à chaque exécution, l'empreinte du résultat
#      de référence de sa requête (olap/expected/full) ;
#   3. implémentations : chaque répertoire de olap/ qui a un build.sh a sa liste de contrôle (sauf la référence C, que
#      décrit la spécification) ; le relevé de la taille du code (results/olap_g/code.md) est celui que redonne
#      olap/tools/count.py, hors la colonne des octets compressés, qui dépend de la bibliothèque zlib que Python lie ;
#      le relevé ARM (results/olap_g/arm.md), que le garde-fou ne refait pas puisqu'il compile, porte les mêmes comptes
#      de primitives ;
#   4. à côté : les tableaux des témoins (witness.md de la campagne publiée et des onze campagnes à part), le
#      rapprochement des deux campagnes (results/olap_g/compare.md) et les campagnes réunies (results/pool.md) sont
#      ceux que redonnent olap/tools/witness.py, compare.py et pool.py ;
#   5. README : chaque ligne du classement du rapport, du classement au meilleur niveau, des deux relevés, des
#      tableaux des témoins de la campagne, du rapprochement et des campagnes réunies s'y retrouve telle quelle.
#
# Usage : sh tools/check.sh. Demande Python avec numpy à la version de olap/tools/requirements.txt (variable
# OLAP_PYTHON, sinon /opt/olap-venv/bin/python). Quelques secondes.
set -u
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1
PY=${OLAP_PYTHON:-/opt/olap-venv/bin/python}
C=results/olap_g
BEFORE=results/olap_f
SIDE="results/witness results/witness2 results/witness3 results/witness4 results/witness5 results/witness6 results/witness7 results/witness8 results/witness9"
SIDE_VK="results/witness10 results/witness11"
POOL="results/olap_c results/olap_d results/olap_e results/olap_f results/olap_g"
QUERIES=12
fail=0
ok() { echo "  ok     $1"; }
ko() { echo "  ÉCHEC  $1"; fail=1; }

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

echo "1. analyse"
for c in $C $BEFORE; do
  D=$T/$(basename $c)
  mkdir "$D"
  cp $c/raw.jsonl $c/calib.json "$D/"
  if $PY olap/tools/analyze.py "$D" > /dev/null 2> "$T/analyze.err"; then
    for f in report.md analysis.json; do
      if cmp -s "$D/$f" $c/$f; then ok "$c/$f : recalculé à l'identique"; else ko "$c/$f diffère de son recalcul"; fi
    done
  else
    ko "analyze.py, $c : $(tail -1 "$T/analyze.err")"
  fi
done

echo "2. résultats"
for campaign in $C $BEFORE $SIDE $SIDE_VK; do
  case " $SIDE_VK " in *" $campaign "*) n=1 ;; *) n=$QUERIES ;; esac
  if $PY - $campaign $n > "$T/sums.out" 2>&1 << 'EOF'
import json, os, sys
def fnv1a(b):
    h = 0xCBF29CE484222325
    for x in b:
        h = ((h ^ x) * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return f"{h:016x}"
want, n, bad = {}, 0, 0
for r in map(json.loads, open(os.path.join(sys.argv[1], "raw.jsonl"))):
    if not r["ok"] or "sums" not in r:
        continue
    q = r["query"]
    if q not in want:
        want[q] = fnv1a(open(f"olap/expected/full/{q}.txt", "rb").read())
    n += 1
    bad += r["sums"] != [want[q]]
print(f"{n} processus, {len(want)} requêtes")
sys.exit(1 if bad or len(want) != int(sys.argv[2]) else 0)
EOF
  then ok "$campaign, empreintes de référence : $(cat "$T/sums.out")"; else ko "$campaign, empreintes : $(tail -1 "$T/sums.out")"; fi
done

echo "3. implémentations"
n=0
for b in olap/*/build.sh; do
  d=$(dirname "$b")
  n=$((n + 1))
  [ "$d" = olap/c ] || [ -f "$d/CHECKLIST.md" ] || ko "$d : pas de liste de contrôle"
done
ok "$n implémentations"
uncompressed() { awk -F'|' -v OFS='|' '{ $6 = ""; print }' "$1"; }  # sans la colonne des octets compressés
if $PY olap/tools/count.py > "$T/code.md" 2> "$T/count.err" \
   && [ "$(uncompressed "$T/code.md")" = "$(uncompressed $C/code.md)" ]; then
  ok "$C/code.md : recalculé à l'identique, hors octets compressés"
else
  ko "$C/code.md diffère du relevé de count.py"
fi
awk -F'|' 'NR > 2 { print $2 "|" $8 "|" $9 }' $C/code.md > "$T/code.counts"
awk -F'|' 'NR > 2 { print $2 "|" $3 "|" $4 }' $C/arm.md > "$T/arm.counts"
if [ -s "$T/arm.counts" ] && cmp -s "$T/code.counts" "$T/arm.counts"; then
  ok "$C/arm.md : mêmes comptes de primitives que le relevé de la taille du code"
else
  ko "$C/arm.md ne porte pas les comptes de $C/code.md : refaire olap/tools/arm.py"
fi

echo "4. à côté"
for w in $C $SIDE $SIDE_VK; do
  if $PY olap/tools/witness.py $w > "$T/witness.md" 2> "$T/witness.err" && cmp -s "$T/witness.md" $w/witness.md; then
    ok "$w/witness.md : recalculé à l'identique"
  else
    ko "$w/witness.md diffère de son recalcul"
  fi
done
if $PY olap/tools/compare.py $BEFORE $C > "$T/compare.md" 2> "$T/compare.err" && cmp -s "$T/compare.md" $C/compare.md; then
  ok "$C/compare.md : recalculé à l'identique"
else
  ko "$C/compare.md diffère de son recalcul"
fi
if $PY olap/tools/pool.py $POOL > "$T/pool.md" 2> "$T/pool.err" && cmp -s "$T/pool.md" results/pool.md; then
  ok "results/pool.md : recalculé à l'identique"
else
  ko "results/pool.md diffère de son recalcul"
fi

echo "5. README"
in_readme() { # $1 : lignes à retrouver ; $2 : ce qu'elles sont
  miss=$(while IFS= read -r line; do grep -qF -- "$line" README.md || echo x; done < "$1" | wc -l)
  if [ -s "$1" ] && [ "$miss" -eq 0 ]; then ok "$2 : repris tel quel"; else ko "$2 : $miss ligne(s) manquent au README"; fi
}
sed -n '/^## Classement : /,/^Marches\|^Aucune marche/p' $C/report.md | grep '^| *[0-9]' > "$T/rank.rows"
in_readme "$T/rank.rows" "classement du rapport"
sed -n '/^## Classement au meilleur niveau/,/^## Temps/p' $C/report.md | grep '^| *[0-9]' > "$T/best.rows"
in_readme "$T/best.rows" "classement au meilleur niveau"
grep '^| [a-z]' $C/code.md > "$T/code.rows"
in_readme "$T/code.rows" "relevé de la taille du code"
grep '^| [a-z]' $C/arm.md > "$T/arm.rows"
in_readme "$T/arm.rows" "relevé ARM"
sed -n '/^## Témoins/,/^## Temps/p' $C/witness.md | grep '^| [A-Z]' | grep -v '^| Implémentation' > "$T/witness.rows"
in_readme "$T/witness.rows" "tableaux des témoins de la campagne"
sed -n '/^## D.une campagne/,/^## Par requête/p' $C/compare.md | grep '^| [A-Z]' | grep -v '^| Langage' > "$T/compare.rows"
in_readme "$T/compare.rows" "rapprochement des deux campagnes"
grep '^| [A-Z]' results/pool.md | grep -v '^| Langage' > "$T/pool.rows"
in_readme "$T/pool.rows" "campagnes réunies"

if [ $fail -eq 0 ]; then echo "conforme"; else echo "NON CONFORME"; exit 1; fi
