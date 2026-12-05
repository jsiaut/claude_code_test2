#!/bin/sh
# v7 : le banc OLAP en Pascal. Free Pascal 3.3.1, version de développement (commit 0cbc16b5), par son générateur de
# code LLVM : exception à la règle des versions publiées, comme pour Zig (docs/V7.md, 35 et 36). -Clv17.0 déclare la
# version de LLVM (le compilateur annonce LLVM 7 à 17 ; c'est clang 18 qui est employé, nommé par -XlS-18) ; -XLL lie
# par lld, pris dans /opt/fpc-llvm/bin, l'éditeur de liens GNU refusant les tables d'exceptions produites ; ce qui
# suit -ao va à clang : le processeur de la machine, que le compilateur ne lui donne pas. La 3.2.2 et le générateur
# natif de la 3.3.1 sont mesurés par des témoins (olap/witness/pascal_before, olap/witness/pascal_native).
# Niveau portable seulement (olap_p) : pas de SIMD explicite. Les routines de décodage (unpack_gen.inc) sont
# engendrées par gen_unpack.pas et livrées avec lui : fpc gen_unpack.pas && ./gen_unpack
set -e
cd "$(dirname "$0")"
mkdir -p obj
F=/opt/fpc-llvm
$F/lib/fpc/3.3.1/ppcx64 -n @$F/etc/fpc.cfg -Clv17.0 -XlS-18 -XLL -FD$F/bin -O3 -CpCOREAVX2 -OpCOREAVX2 -vew -B \
  -FUobj -FE. -oolap_p olap.pas -ao-march=native > obj/build.log 2>&1 || { cat obj/build.log; exit 1; }
