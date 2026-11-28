#!/bin/sh
# v7 : le banc OLAP en C3 (0.8.5, LLVM 23) : -O3, processeur hôte, mode sans vérification. olap_p : niveau portable
# (portable.c3) ; olap_s : niveau spécialisé (special.c3).
set -e
cd "$(dirname "$0")"
C3C=/opt/src/c3c/build/c3c
$C3C compile olap.c3 portable.c3 -O3 --x86cpu=native -o olap_p
if [ -f special.c3 ]; then $C3C compile olap.c3 special.c3 -O3 --x86cpu=native -o olap_s; fi
