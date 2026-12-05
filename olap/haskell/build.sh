#!/bin/sh
# GHC 9.14.1, backend LLVM (-fllvm, LLVM 18), -O2, exécutif à plusieurs fils (-threaded) ; paquets livrés avec GHC
# seulement. Le module Level est Portable.hs ou Special.hs, copié sous le nom Level.hs ; le niveau spécialisé
# demande à GHC ses vecteurs de 512 bits (-mavx512f), la multiplication-addition fusionnée (-mfma), et à LLVM les
# instructions d'octets qui vont avec.
# LLVM vise le processeur de la machine, comme le -march=native des autres portages. GHC ne donne ses options de
# processeur qu'à llc : opt, où sont les vectoriseurs, travaillait sinon pour un x86-64 de base. -optlo=-mcpu=native
# le lui donne ; opt l'inscrit sur chaque fonction, et llc suit. GHC retire sa liste de passes dès qu'une option
# -optlo est donnée : elle est redonnée (docs/V7.md, 33). GHC ne recompile pas quand seules ces options changent :
# -fforce-recomp le lui impose.
# UnpackGen.hs est engendré par gen_unpack.hs ; il est suivi par git, et régénéré ici. Les fichiers du compilateur
# vont dans obj_p et obj_s.
set -e
cd "$(dirname "$0")"
GHC=/opt/ghc/bin/ghc
HOST='-optlo=-passes=default<O2> -optlo=-mcpu=native'
mkdir -p obj_p obj_s
$GHC -v0 -O0 -outputdir obj_p/gen -o obj_p/gen_unpack gen_unpack.hs
obj_p/gen_unpack > UnpackGen.hs
cp Portable.hs obj_p/Level.hs
$GHC -v0 -O2 -fforce-recomp -fllvm -mbmi2 $HOST -threaded -rtsopts \
  -iobj_p -outputdir obj_p -o olap_p Olap.hs UnpackGen.hs
cp Special.hs obj_s/Level.hs
$GHC -v0 -O2 -fforce-recomp -fllvm -mbmi2 -mavx512f -mfma -optlc=-mattr=+avx512bw,+avx512dq,+avx512vl $HOST \
  -threaded -rtsopts -iobj_s -outputdir obj_s -o olap_s Olap.hs UnpackGen.hs
