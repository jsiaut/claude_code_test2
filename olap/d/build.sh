#!/bin/sh
# v7 : le banc OLAP en D. LDC 1.43 (LLVM 21), -O3 -release, vérifications de bornes coupées, processeur hôte ; les
# modules sont compilés en un seul objet. olap_p : niveau portable (portable.d) ; olap_s : niveau spécialisé
# (special.d).
set -e
cd "$(dirname "$0")"
LDC=/opt/ldc/bin/ldc2
$LDC -O3 -release -boundscheck=off -mcpu=native -singleobj -of=olap_p olap.d portable.d
if [ -f special.d ]; then $LDC -O3 -release -boundscheck=off -mcpu=native -singleobj -of=olap_s olap.d special.d; fi
rm -f olap_p.o olap_s.o
