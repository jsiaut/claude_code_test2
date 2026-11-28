#!/bin/sh
# v7 : le banc OLAP en Nim (2.2.12), compilé en C par clang 23 : -d:danger (aucune vérification), ARC, processeur hôte.
# olap_p : niveau portable (portable.nim) ; olap_s : niveau spécialisé (special.nim, -d:special).
set -e
cd "$(dirname "$0")"
NIM="/opt/nim/bin/nim c -d:danger --mm:arc --threads:on --cc:clang --clang.exe:clang-23 --clang.linkerexe:clang-23 --passC:-march=native --hints:off --warnings:off"
$NIM --nimcache:./nimcache_p -o:olap_p olap.nim
if [ -f special.nim ]; then $NIM -d:special --nimcache:./nimcache_s -o:olap_s olap.nim; fi
