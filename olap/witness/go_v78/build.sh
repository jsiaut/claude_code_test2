#!/bin/sh
# Témoin (docs/V7.md, 42) : le portage Go du 6 décembre (v7.8), d'avant le décodage par tables et la lecture unique aux
# positions retenues. Sa source est celle du commit d7552e7, reprise par git ; mêmes options que le portage, deux
# niveaux. Elle est posée à un chemin fixe (obj_p/src) : le binaire embarque le chemin de ses sources, et son empreinte
# doit être la même d'une construction à l'autre.
set -e
cd "$(dirname "$0")"
W=$PWD
GO=/opt/go127/bin/go
rm -rf "$W/obj_p"
mkdir -p "$W/obj_p/src"
for f in go.mod olap.go portable.go special.go unpack_gen.go; do
  git show "d7552e7:olap/go/$f" > "$W/obj_p/src/$f"
done
cd "$W/obj_p/src"
GOAMD64=v4 $GO build -buildvcs=false -o "$W/olap_p" .
GOAMD64=v4 GOEXPERIMENT=simd $GO build -buildvcs=false -o "$W/olap_s" .
