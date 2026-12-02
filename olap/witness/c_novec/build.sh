#!/bin/sh
# Témoin (docs/V7.md, 31) : la référence C sans les vectoriseurs de clang (boucles et code en ligne droite).
set -e
cd "$(dirname "$0")"
clang-23 -std=c23 -O3 -march=native -Wall -Wextra -pthread -fno-vectorize -fno-slp-vectorize -o olap_p ../../c/olap.c
