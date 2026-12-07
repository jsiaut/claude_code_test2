#!/bin/sh
# Témoin (docs/V7.md, 42) : le niveau portable du portage OxCaml du 6 décembre (v7.8), d'avant le décodage par paires et
# par tables et la lecture unique aux positions retenues. Sa source est celle du commit d7552e7, reprise par git ;
# mêmes options (olap/oxcaml/build.sh). Le niveau spécialisé du portage n'a pas changé : il n'a pas de témoin.
set -e
cd "$(dirname "$0")"
O=/opt/oxcaml/bin/ocamlopt
FILES="unpack_gen.ml base.ml level.ml olap.ml"
rm -rf obj_p
mkdir -p obj_p
for f in unpack_gen.ml base.ml olap.ml; do git show "d7552e7:olap/oxcaml/$f" > obj_p/$f; done
git show "d7552e7:olap/oxcaml/portable.ml" > obj_p/level.ml
cd obj_p
DEFS=$(grep -oh '"caml_[a-z0-9_]*"' $FILES | tr -d '"' | sort -u |
  sed 's/^/-ccopt -Wl,--defsym,/; s/$/=0/' | tr '\n' ' ')
$O -O3 -unsafe -alert -do_not_spawn_domains-unsafe_multidomain \
  -I +unix -I +stdlib_upstream_compatible -I +stdlib_stable unix.cmxa \
  stdlib_upstream_compatible.cmxa stdlib_stable.cmxa \
  $DEFS $FILES -o ../olap_p
