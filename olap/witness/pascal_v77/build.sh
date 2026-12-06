#!/bin/sh
# Témoin (docs/V7.md, 38) : le portage Pascal du 5 décembre (v7.7), tel que la campagne à part witness3 l'a mesuré.
# Sa source est celle du commit 8109203, reprise par git ; elle est compilée comme alors : Free Pascal 3.3.1 par son
# générateur LLVM, avec clang 18 et lld 18 (/opt/fpc-llvm).
set -e
cd "$(dirname "$0")"
W=$PWD
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
for f in olap.pas unpack_gen.inc; do git show "8109203:olap/pascal/$f" > "$T/$f"; done
mkdir -p obj_p
F=/opt/fpc-llvm
cd "$T"
$F/lib/fpc/3.3.1/ppcx64 -n @$F/etc/fpc.cfg -Clv17.0 -XlS-18 -XLL -FD$F/bin -O3 -CpCOREAVX2 -OpCOREAVX2 -vew -B \
  -FU"$W/obj_p" -FE"$W" -oolap_p olap.pas -ao-march=native > "$W/obj_p/build.log" 2>&1 ||
  { cat "$W/obj_p/build.log"; exit 1; }
