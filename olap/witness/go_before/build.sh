#!/bin/sh
# Témoin (docs/V7.md, 33) : le portage Go d'avant l'écriture en deux temps des insertions en table et des écritures
# en partition. Sa source est celle du commit abd1522, reprise par git ; mêmes options que le portage, deux niveaux.
set -e
cd "$(dirname "$0")"
W=$PWD
GO=/opt/go127/bin/go
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
for f in go.mod olap.go portable.go special.go unpack_gen.go; do
  git show "abd1522:olap/go/$f" > "$T/$f"
done
cd "$T"
GOAMD64=v4 $GO build -o "$W/olap_p" .
GOAMD64=v4 GOEXPERIMENT=simd $GO build -o "$W/olap_s" .
