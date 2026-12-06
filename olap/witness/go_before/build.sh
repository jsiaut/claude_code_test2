#!/bin/sh
# Témoin (docs/V7.md, 33) : le portage Go d'avant l'écriture en deux temps des insertions en table et des écritures
# en partition. Sa source est celle du commit abd1522, reprise par git ; mêmes options que le portage, deux niveaux.
# Elle est posée à un chemin fixe (obj_p/src) : le binaire embarque le chemin de ses sources, et son empreinte doit
# être la même d'une construction à l'autre.
set -e
cd "$(dirname "$0")"
W=$PWD
GO=/opt/go127/bin/go
rm -rf "$W/obj_p"
mkdir -p "$W/obj_p/src"
for f in go.mod olap.go portable.go special.go unpack_gen.go; do
  git show "abd1522:olap/go/$f" > "$W/obj_p/src/$f"
done
cd "$W/obj_p/src"
GOAMD64=v4 $GO build -buildvcs=false -o "$W/olap_p" .
GOAMD64=v4 GOEXPERIMENT=simd $GO build -buildvcs=false -o "$W/olap_s" .
