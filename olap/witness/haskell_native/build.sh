#!/bin/sh
# Témoin (docs/V7.md, 31 ; rétracté en 33 et 34). Il devait construire le niveau portable de Haskell pour le jeu
# d'instructions de la machine (AVX-512 et FMA) au lieu de -mbmi2 seul. Il ne le fait pas : GHC ne donne ces options
# qu'à llc, et opt, où sont les vectoriseurs de LLVM, ne les reçoit pas. Gardé tel quel pour sa mesure du 2 décembre ;
# la construction qui vise la machine est celle du portage (olap/haskell/build.sh). Même source.
set -e
cd "$(dirname "$0")"
mkdir -p obj_p
cp ../../haskell/Portable.hs obj_p/Level.hs
/opt/ghc/bin/ghc -v0 -O2 -fllvm -mbmi2 -mfma -mavx512f -optlc=-mattr=+avx512bw,+avx512dq,+avx512vl -threaded -rtsopts \
  -iobj_p -outputdir obj_p -o olap_p ../../haskell/Olap.hs ../../haskell/UnpackGen.hs
