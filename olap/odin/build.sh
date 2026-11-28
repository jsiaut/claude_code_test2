#!/bin/sh
# v7 : le banc OLAP en Odin (dev-2026-10, LLVM 22) : -o:speed, processeur hôte, vérifications de bornes coupées.
# olap_p : niveau portable ; olap_s : niveau spécialisé (-define:SPECIAL=true, special.odin).
set -e
cd "$(dirname "$0")"
ODIN=/opt/src/odin/odin
$ODIN build . -o:speed -microarch:native -no-bounds-check -out:olap_p
if [ -f special.odin ]; then $ODIN build . -o:speed -microarch:native -no-bounds-check -define:SPECIAL=true -out:olap_s; fi
