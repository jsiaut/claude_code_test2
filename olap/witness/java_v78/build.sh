#!/bin/sh
# Témoin (docs/V7.md, 40) : le portage Java du 6 décembre (v7.8), d'avant le profil. Sa source est celle du commit
# d7552e7, reprise par git et posée à un chemin fixe ; même machine virtuelle (OpenJDK 27), mêmes options, deux
# niveaux. Le lanceur laisse l'environnement tel qu'il est.
set -e
cd "$(dirname "$0")"
W=$PWD
JDK=/opt/jdk27/bin
rm -rf obj_p obj_s
mkdir -p obj_p/src obj_s
for f in Olap.java Portable.java Special.java UnpackGen.java; do
  git show "d7552e7:olap/java/$f" > "$W/obj_p/src/$f"
done
LINT="-XDignore.symbol.file -Xlint:all,-restricted,-auxiliaryclass"
cd obj_p/src
$JDK/javac $LINT -d "$W/obj_p/classes" Olap.java Portable.java UnpackGen.java 2>&1 | grep -v 'Picked up' || true
$JDK/javac $LINT,-incubating --add-modules jdk.incubator.vector -d "$W/obj_s/classes" Olap.java Special.java 2>&1 |
  grep -v 'incubat\|Picked up' || true
test -f "$W/obj_p/classes/Olap.class" && test -f "$W/obj_s/classes/Olap.class"
OPTS="-XX:+UseTransparentHugePages --enable-native-access=ALL-UNNAMED --sun-misc-unsafe-memory-access=allow"
printf '#!/bin/sh\nexec %s/java %s -cp %s/obj_p/classes Olap "$@"\n' "$JDK" "$OPTS" "$W" > "$W/olap_p"
printf '#!/bin/sh\nexec %s/java %s --add-modules jdk.incubator.vector -cp %s/obj_s/classes Olap "$@"\n' \
  "$JDK" "$OPTS" "$W" > "$W/olap_s"
chmod +x "$W/olap_p" "$W/olap_s"
