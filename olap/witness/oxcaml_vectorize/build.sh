#!/bin/sh
# Témoin (docs/V7.md, 33) : le niveau portable du portage OxCaml avec le vectoriseur expérimental du compilateur
# (-vectorize), autorisé sur les blocs de 2 000 instructions au plus : sa limite par défaut, 100, écarte les
# routines de décodage engendrées (de 839 à 1 302 instructions). Même source, mêmes options par ailleurs
# (olap/oxcaml/build.sh).
set -e
cd "$(dirname "$0")"
S=../../oxcaml
O=/opt/oxcaml/bin/ocamlopt
FILES="unpack_gen.ml base.ml level.ml olap.ml"
mkdir -p obj_p
cp $S/unpack_gen.ml $S/base.ml $S/olap.ml obj_p/
cp $S/portable.ml obj_p/level.ml
cd obj_p
DEFS=$(grep -oh '"caml_[a-z0-9_]*"' $FILES | tr -d '"' | sort -u |
  sed 's/^/-ccopt -Wl,--defsym,/; s/$/=0/' | tr '\n' ' ')
$O -O3 -unsafe -vectorize -vectorize-max-block-size 2000 -alert -do_not_spawn_domains-unsafe_multidomain \
  -I +unix -I +stdlib_upstream_compatible -I +stdlib_stable unix.cmxa \
  stdlib_upstream_compatible.cmxa stdlib_stable.cmxa \
  $DEFS $FILES -o ../olap_p
