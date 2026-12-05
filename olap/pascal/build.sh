#!/bin/sh
# v7 : le banc OLAP en Pascal. Free Pascal 3.2.2 (2021), -O3, processeur cible COREAVX2 : le plus récent que connaisse
# cette version ; sa branche de développement va jusqu'à Zen 5 et à AVX-512, et n'est pas mesurée (docs/V7.md, 33
# et 34). Niveau portable seulement (olap_p) : cette version n'a pas de SIMD explicite. Les routines de décodage
# (unpack_gen.inc) sont engendrées par gen_unpack.pas et livrées avec lui : fpc gen_unpack.pas && ./gen_unpack
set -e
cd "$(dirname "$0")"
mkdir -p obj
/opt/fpc/bin/fpc -n @/opt/fpc/etc/fpc.cfg -O3 -CpCOREAVX2 -OpCOREAVX2 -vew -B -FUobj -FE. -oolap_p olap.pas > obj/build.log \
  || { cat obj/build.log; exit 1; }
