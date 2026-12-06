#!/bin/sh
# v7 : le banc OLAP en Pascal. Free Pascal 3.3.1, version de développement (commit 0cbc16b5), par son générateur de
# code LLVM : exception à la règle des versions publiées, comme pour Zig (docs/V7.md, 35 à 39). Le générateur émet du
# code LLVM, que compile le clang du banc (clang 23, nommé par -XlS-23 ; -Clv17.0 déclare la version la plus haute que
# le compilateur annonce) ; -XLL lie par lld, pris dans /opt/fpc-llvm23/bin, l'éditeur de liens GNU refusant les
# tables d'exceptions produites ; ce qui suit -ao va à clang : le processeur de la machine, que le compilateur ne lui
# donne pas. La 3.2.2, le générateur natif de la 3.3.1 et ce générateur avec clang 18 sont mesurés par des témoins
# (olap/witness/pascal_before, pascal_native, pascal_v77, pascal_llvm18).
# Niveau portable seulement (olap_p) : pas de SIMD explicite. Les routines de décodage (unpack_gen.inc) sont
# engendrées par gen_unpack.pas et livrées avec lui : fpc gen_unpack.pas && ./gen_unpack
set -e
cd "$(dirname "$0")"
mkdir -p obj
F=/opt/fpc-llvm23
$F/lib/fpc/3.3.1/ppcx64 -n @$F/etc/fpc.cfg -Clv17.0 -XlS-23 -XLL -FD$F/bin -O3 -CpCOREAVX2 -OpCOREAVX2 -vew -B \
  -FUobj -FE. -oolap_p olap.pas -ao-march=native > obj/build.log 2>&1 || { cat obj/build.log; exit 1; }
