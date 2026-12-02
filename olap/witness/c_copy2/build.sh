#!/bin/sh
# Témoin (docs/V7.md, 31) : la référence C, construite telle quelle sous un autre nom. Plancher de bruit de la mesure.
set -e
cd "$(dirname "$0")"
clang-23 -std=c23 -O3 -march=native -Wall -Wextra -pthread -o olap_p ../../c/olap.c
