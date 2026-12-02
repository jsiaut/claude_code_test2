#!/bin/sh
# Témoin (docs/V7.md, 31) : le niveau portable du portage Haskell construit pour le jeu d'instructions de la machine
# (AVX-512 et FMA, comme son niveau spécialisé), au lieu de -mbmi2 seul. Même source.
set -e
cd "$(dirname "$0")"
mkdir -p obj_p
cp ../../haskell/Portable.hs obj_p/Level.hs
/opt/ghc/bin/ghc -v0 -O2 -fllvm -mbmi2 -mfma -mavx512f -optlc=-mattr=+avx512bw,+avx512dq,+avx512vl -threaded -rtsopts \
  -iobj_p -outputdir obj_p -o olap_p ../../haskell/Olap.hs ../../haskell/UnpackGen.hs
