#!/bin/sh
# Témoin (docs/V7.md, 46) : le niveau portable du portage OxCaml du 7 décembre (v7.11), d'avant le produit scalaire
# mené sur trois vecteurs à la fois. Sa source est celle du commit b2d8ae5, reprise par git ; mêmes options que le
# portage (olap/oxcaml/build.sh).
set -e
cd "$(dirname "$0")"
O=/opt/oxcaml/bin/ocamlopt
FILES="unpack_gen.ml base.ml level.ml olap.ml"
rm -rf obj_p
mkdir -p obj_p
for f in unpack_gen.ml base.ml olap.ml; do git show "b2d8ae5:olap/oxcaml/$f" > obj_p/$f; done
git show "b2d8ae5:olap/oxcaml/portable.ml" > obj_p/level.ml
cd obj_p
DEFS=$(grep -oh '"caml_[a-z0-9_]*"' $FILES | tr -d '"' | sort -u |
  sed 's/^/-ccopt -Wl,--defsym,/; s/$/=0/' | tr '\n' ' ')
$O -O3 -unsafe -alert -do_not_spawn_domains-unsafe_multidomain \
  -I +unix -I +stdlib_upstream_compatible -I +stdlib_stable unix.cmxa \
  stdlib_upstream_compatible.cmxa stdlib_stable.cmxa \
  $DEFS $FILES -o ../olap_p
