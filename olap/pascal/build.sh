#!/bin/sh
# v7 : le banc OLAP en Pascal. Free Pascal 3.2.2, -O3, processeur cible COREAVX2 (le plus récent que connaisse cette
# version). Niveau portable seulement (olap_p) : le langage n'a pas de SIMD explicite. Les routines de décodage
# (unpack_gen.inc) sont engendrées par gen_unpack.pas et livrées avec lui : fpc gen_unpack.pas && ./gen_unpack
set -e
cd "$(dirname "$0")"
mkdir -p obj
/opt/fpc/bin/fpc -n @/opt/fpc/etc/fpc.cfg -O3 -CpCOREAVX2 -OpCOREAVX2 -vew -B -FUobj -FE. -oolap_p olap.pas > obj/build.log \
  || { cat obj/build.log; exit 1; }
