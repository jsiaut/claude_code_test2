#!/bin/sh
# Témoin (docs/V7.md, 38) : le portage Pascal d'aujourd'hui, sans retouche, compilé par la chaîne du 5 décembre :
# Free Pascal 3.3.1 par son générateur LLVM, avec clang 18 et lld 18 (/opt/fpc-llvm) au lieu de clang 23 et lld 23.
# Mêmes options par ailleurs.
set -e
cd "$(dirname "$0")"
W=$PWD
mkdir -p obj_p
F=/opt/fpc-llvm
cd ../../pascal
$F/lib/fpc/3.3.1/ppcx64 -n @$F/etc/fpc.cfg -Clv17.0 -XlS-18 -XLL -FD$F/bin -O3 -CpCOREAVX2 -OpCOREAVX2 -vew -B \
  -FU"$W/obj_p" -FE"$W" -oolap_p olap.pas -ao-march=native > "$W/obj_p/build.log" 2>&1 ||
  { cat "$W/obj_p/build.log"; exit 1; }
