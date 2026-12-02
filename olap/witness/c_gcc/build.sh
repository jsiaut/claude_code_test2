#!/bin/sh
# Témoin (docs/V7.md, 31) : la référence C par gcc 16, mêmes options que par clang.
set -e
cd "$(dirname "$0")"
/opt/gcc-16/bin/gcc-16 -std=c23 -O3 -march=native -Wall -Wextra -pthread -o olap_p ../../c/olap.c
