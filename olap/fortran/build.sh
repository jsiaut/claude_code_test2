#!/bin/sh
# v7 : le banc OLAP en Fortran. gfortran 16 (GCC), préprocesseur (routines de décodage par largeur), OpenMP (fils),
# -fwrapv (multiplications des hachages sur des entiers signés qui débordent), -fwhole-program (le fichier est le
# programme entier : les procédures du module deviennent locales, donc intégrables en ligne). Niveau portable
# seulement (olap_p) : le langage n'a pas de SIMD explicite.
set -e
cd "$(dirname "$0")"
/opt/gcc-16/bin/gfortran-16 -cpp -ffree-line-length-none -O3 -march=native -fwrapv -fwhole-program -fopenmp -Wall \
  -Wno-unused-dummy-argument -Wno-unused-function -o olap_p olap.F90
rm -f olap_m.mod
