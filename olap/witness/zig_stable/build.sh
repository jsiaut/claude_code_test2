#!/bin/sh
# Témoin (docs/V7.md, 31) : le portage Zig par la version stable 0.17.0 (LLVM 22, vectoriseur de boucles coupé),
# mêmes options que par la 0.18 de développement.
set -e
cd "$(dirname "$0")"
/opt/zig/zig build-exe ../../zig/olap_p.zig -O fast -mcpu native -femit-bin=olap_p
rm -f olap_p.o
