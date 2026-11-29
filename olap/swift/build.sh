#!/bin/sh
# Swift 6.4.2 (LLVM de la chaîne) : module entier, mode de langage Swift 6, cible native, -Ounchecked (ni bornes ni
# débordements vérifiés). unpack_gen.swift est engendré par gen_unpack.swift ; il est suivi par git, et régénéré ici.
set -e
cd "$(dirname "$0")"
SWIFTC=/opt/swift/usr/bin/swiftc
$SWIFTC -O -o gen_unpack gen_unpack.swift
./gen_unpack > unpack_gen.swift
rm -f gen_unpack
$SWIFTC -swift-version 6 -Ounchecked -wmo -target-cpu native -parse-as-library -o olap_p olap.swift portable.swift unpack_gen.swift
