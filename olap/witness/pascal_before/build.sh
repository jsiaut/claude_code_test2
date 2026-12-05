#!/bin/sh
# Témoin (docs/V7.md, 35) : le portage Pascal d'avant le 5 décembre, celui de la campagne publiée. Sa source est celle
# du commit 9a8f6ea, reprise par git ; elle est compilée par Free Pascal 3.2.2, avec ses options d'alors.
set -e
cd "$(dirname "$0")"
W=$PWD
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
for f in olap.pas unpack_gen.inc; do git show "9a8f6ea:olap/pascal/$f" > "$T/$f"; done
mkdir -p obj_p
cd "$T"
/opt/fpc/bin/fpc -n @/opt/fpc/etc/fpc.cfg -O3 -CpCOREAVX2 -OpCOREAVX2 -vew -B -FU"$W/obj_p" -FE"$W" -oolap_p olap.pas \
  > "$W/obj_p/build.log" || { cat "$W/obj_p/build.log"; exit 1; }
