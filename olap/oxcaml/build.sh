#!/bin/sh
# OxCaml 5.4.0-ox7 (ocamlopt -O3, optimiseur flambda2), -unsafe (ni bornes ni division vérifiées) ; bibliothèques
# livrées avec le compilateur : unix, stdlib_upstream_compatible, stdlib_stable (flottants de 32 bits). Trois modules : Base (base.ml), Level et Olap
# (olap.ml) ; Level est portable.ml ou special.ml, copié sous le nom level.ml. unpack_gen.ml (décodage du niveau
# portable) est engendré par gen_unpack.ml ; il est suivi par git, et régénéré ici. Les fichiers du compilateur
# vont dans obj_p et obj_s.
set -e
cd "$(dirname "$0")"
O=/opt/oxcaml/bin/ocamlopt
mkdir -p obj_p obj_s
cp gen_unpack.ml obj_p/
(cd obj_p && $O -o gen_unpack gen_unpack.ml && ./gen_unpack > ../unpack_gen.ml)
# OxCaml signale Domain.spawn par deux alertes (il conseille son module Multicore) : elles sont tues, sans effet sur
# le code produit.
QUIET="-alert -do_not_spawn_domains-unsafe_multidomain"
build() {  # niveau, fichier du niveau, modules à compiler dans l'ordre
  level=$1 file=$2
  shift 2
  cp unpack_gen.ml base.ml olap.ml obj_$level/
  cp $file obj_$level/level.ml
  cd obj_$level
  # Primitives d'adresse, de comptage de bits et, au niveau spécialisé, vectorielles : le compilateur remplace chaque
  # appel par une instruction ([@@builtin]) et aucune n'est jamais appelée, mais l'éditeur de liens demande leurs
  # symboles ; --defsym les lui donne, sans code C.
  DEFS=$(grep -oh '"caml_[a-z0-9_]*"' "$@" | tr -d '"' | sort -u |
    sed 's/^/-ccopt -Wl,--defsym,/; s/$/=0/' | tr '\n' ' ')
  $O -O3 -unsafe $QUIET -I +unix -I +stdlib_upstream_compatible -I +stdlib_stable unix.cmxa \
    stdlib_upstream_compatible.cmxa stdlib_stable.cmxa \
    $DEFS "$@" -o ../olap_$level
  cd ..
}
build p portable.ml unpack_gen.ml base.ml level.ml olap.ml
[ -f special.ml ] && build s special.ml base.ml level.ml olap.ml
exit 0
