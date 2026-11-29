#!/bin/sh
# OxCaml 5.4.0-ox7 (ocamlopt -O3, optimiseur flambda2), -unsafe (ni bornes ni division vérifiées) ; bibliothèques
# livrées avec le compilateur : unix, stdlib_upstream_compatible. unpack_gen.ml est engendré par gen_unpack.ml ; il
# est suivi par git, et régénéré ici. Les fichiers du compilateur vont dans obj_p.
set -e
cd "$(dirname "$0")"
O=/opt/oxcaml/bin/ocamlopt
mkdir -p obj_p
cp gen_unpack.ml olap.ml obj_p/
cd obj_p
$O -o gen_unpack gen_unpack.ml
./gen_unpack > ../unpack_gen.ml
cp ../unpack_gen.ml .
# OxCaml signale Domain.spawn par deux alertes (il conseille son module Multicore) : elles sont tues, sans effet sur
# le code produit.
QUIET="-alert -do_not_spawn_domains-unsafe_multidomain"
# Primitives d'adresse et de comptage de bits : le compilateur remplace chaque appel par une instruction
# ([@@builtin]) et aucune n'est jamais appelée, mais l'éditeur de liens demande leurs symboles ; --defsym les lui
# donne, sans code C.
DEFS=$(grep -oh '"caml_[a-z0-9_]*"' olap.ml unpack_gen.ml | tr -d '"' | sort -u |
  sed 's/^/-ccopt -Wl,--defsym,/; s/$/=0/' | tr '\n' ' ')
$O -O3 -unsafe $QUIET -I +unix -I +stdlib_upstream_compatible unix.cmxa stdlib_upstream_compatible.cmxa \
  $DEFS unpack_gen.ml olap.ml -o ../olap_p
