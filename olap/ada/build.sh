#!/bin/sh
# v7 : le banc OLAP en Ada. GNAT 16 (GCC), Ada 2022, -O3 -march=native ; les vérifications à l'exécution sont
# coupées dans la source (pragma Suppress). Les primitives qui dépendent du niveau sont une sous-unité, dont le
# fichier est choisi par un pragma de configuration : engine-level_p.adb (portable, olap_p), engine-level_s.adb
# (spécialisé, olap_s).
set -e
cd "$(dirname "$0")"
export PATH=/opt/gcc-16/bin:$PATH
for level in p s; do
  [ -f engine-level_$level.adb ] || continue
  mkdir -p obj_$level
  echo "pragma Source_File_Name (Engine.Level, Body_File_Name => \"engine-level_$level.adb\");" > obj_$level/level.adc
  gnatmake-16 -q -O3 -gnat2022 -gnatn -gnatwa -D obj_$level -gnatec=obj_$level/level.adc olap.adb -o olap_$level \
    -cargs -march=native -largs -pthread
done
