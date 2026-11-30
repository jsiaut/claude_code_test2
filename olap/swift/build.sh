#!/bin/sh
# Swift 6.4.2 (LLVM de la chaîne) : module entier, mode de langage Swift 6, cible native, -Ounchecked (ni bornes ni
# débordements vérifiés). unpack_gen.swift est engendré par gen_unpack.swift ; il est suivi par git, et régénéré ici.
set -e
cd "$(dirname "$0")"
SWIFTC=/opt/swift/usr/bin/swiftc
$SWIFTC -O -o gen_unpack gen_unpack.swift
./gen_unpack > unpack_gen.swift
rm -f gen_unpack
FLAGS="-swift-version 6 -Ounchecked -wmo -target-cpu native -parse-as-library"
$SWIFTC $FLAGS -o olap_p olap.swift portable.swift unpack_gen.swift
# Niveau spécialisé : special.swift à la place de portable.swift ; le module Builtin de la chaîne (barrière d'écriture,
# préchargement) demande une option.
$SWIFTC $FLAGS -D SPECIAL -enable-experimental-feature BuiltinModule -o olap_s olap.swift special.swift unpack_gen.swift
