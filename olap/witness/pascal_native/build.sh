#!/bin/sh
# Témoin (docs/V7.md, 35) : la source du portage Pascal d'avant le 5 décembre (commit 9a8f6ea, reprise par git),
# compilée par le générateur de code natif de Free Pascal 3.3.1, avec les options d'alors : ce que la version de
# développement rend à elle seule, sans LLVM et sans retouche de la source.
set -e
cd "$(dirname "$0")"
W=$PWD
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
for f in olap.pas unpack_gen.inc; do git show "9a8f6ea:olap/pascal/$f" > "$T/$f"; done
mkdir -p obj_p
cd "$T"
F=/opt/fpc-dev
$F/lib/fpc/3.3.1/ppcx64 -n @$F/etc/fpc.cfg -O3 -CpCOREAVX2 -OpCOREAVX2 -vew -B -FU"$W/obj_p" -FE"$W" -oolap_p olap.pas \
  > "$W/obj_p/build.log" || { cat "$W/obj_p/build.log"; exit 1; }
