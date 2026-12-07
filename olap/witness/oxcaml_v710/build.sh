#!/bin/sh
# Témoin (docs/V7.md, 44) : le portage OxCaml d'avant le profil du 7 décembre (v7.11), avec son décodage de la v7.10 :
# sélection par deux comparaisons, trois boucles d'expressions sur T1, tri, hachage et recherche de sous-chaîne par
# adresses étiquetées. Sa source est celle du commit 883e9d0, reprise par git ; mêmes options que le portage
# (olap/oxcaml/build.sh), deux niveaux : le tri, le hachage et la recherche sont communs aux deux.
set -e
cd "$(dirname "$0")"
O=/opt/oxcaml/bin/ocamlopt
QUIET="-alert -do_not_spawn_domains-unsafe_multidomain"
build() {  # niveau, fichier du niveau, modules à compiler dans l'ordre
  level=$1 file=$2
  shift 2
  rm -rf obj_$level
  mkdir -p obj_$level
  for f in unpack_gen.ml base.ml olap.ml; do git show "883e9d0:olap/oxcaml/$f" > obj_$level/$f; done
  git show "883e9d0:olap/oxcaml/$file" > obj_$level/level.ml
  cd obj_$level
  DEFS=$(grep -oh '"caml_[a-z0-9_]*"' "$@" | tr -d '"' | sort -u |
    sed 's/^/-ccopt -Wl,--defsym,/; s/$/=0/' | tr '\n' ' ')
  $O -O3 -unsafe $QUIET -I +unix -I +stdlib_upstream_compatible -I +stdlib_stable unix.cmxa \
    stdlib_upstream_compatible.cmxa stdlib_stable.cmxa \
    $DEFS "$@" -o ../olap_$level
  cd ..
}
build p portable.ml unpack_gen.ml base.ml level.ml olap.ml
build s special.ml base.ml level.ml olap.ml
