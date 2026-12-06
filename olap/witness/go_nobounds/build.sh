#!/bin/sh
# Témoin (docs/V7.md, 31) : le portage Go sans vérifications de bornes (-B), mêmes options par ailleurs.
set -e
cd "$(dirname "$0")"
W=$PWD
cd ../../go
GOAMD64=v4 /opt/go127/bin/go build -buildvcs=false -gcflags=all=-B -o "$W/olap_p" .
