#!/bin/sh
# Témoin (docs/V7.md, 33) : le portage Haskell construit comme avant le 5 décembre 2026, quand opt ne recevait ni
# processeur ni jeu d'instructions et travaillait, comme llc, pour un x86-64 de base. Même source, deux niveaux.
set -e
cd "$(dirname "$0")"
H=../../haskell
GHC="/opt/ghc/bin/ghc -v0 -O2 -fforce-recomp -fllvm -mbmi2 -threaded -rtsopts"
mkdir -p obj_p obj_s
cp $H/Portable.hs obj_p/Level.hs
$GHC -iobj_p -outputdir obj_p -o olap_p $H/Olap.hs $H/UnpackGen.hs
cp $H/Special.hs obj_s/Level.hs
$GHC -mavx512f -mfma -optlc=-mattr=+avx512bw,+avx512dq,+avx512vl -iobj_s -outputdir obj_s -o olap_s \
  $H/Olap.hs $H/UnpackGen.hs
