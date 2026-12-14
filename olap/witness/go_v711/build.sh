#!/bin/sh
# Témoin (docs/V7.md, 46) : le portage Go du 7 décembre (v7.11), d'avant le décodage par tables et le produit scalaire
# mené sur trois vecteurs à la fois. Sa source est celle du commit b2d8ae5, reprise par git et posée à un chemin fixe
# (le binaire embarque le chemin de ses sources) ; mêmes options que le portage, niveau portable.
set -e
cd "$(dirname "$0")"
W=$PWD
GO=/opt/go127/bin/go
rm -rf "$W/obj_p"
mkdir -p "$W/obj_p/src"
for f in go.mod olap.go portable.go special.go unpack_gen.go; do
  git show "b2d8ae5:olap/go/$f" > "$W/obj_p/src/$f"
done
cd "$W/obj_p/src"
GOAMD64=v4 $GO build -buildvcs=false -o "$W/olap_p" .
