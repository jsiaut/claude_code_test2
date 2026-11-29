#!/bin/sh
# GHC 9.14.1, backend LLVM (-fllvm, LLVM 18), -O2, exécutif à plusieurs fils (-threaded) ; paquets livrés avec GHC
# seulement. UnpackGen.hs est engendré par gen_unpack.hs ; il est suivi par git, et régénéré ici. Les fichiers du
# compilateur vont dans obj_p.
set -e
cd "$(dirname "$0")"
GHC=/opt/ghc/bin/ghc
mkdir -p obj_p
$GHC -v0 -O0 -outputdir obj_p/gen -o obj_p/gen_unpack gen_unpack.hs
obj_p/gen_unpack > UnpackGen.hs
$GHC -v0 -O2 -fllvm -mbmi2 -threaded -rtsopts -outputdir obj_p -o olap_p Olap.hs UnpackGen.hs
