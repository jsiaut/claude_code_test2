#!/bin/sh
# Témoin (docs/V7.md, 38) : le portage Java, sans retouche, compilé et exécuté par
# Oracle GraalVM 25.6.5.1 (JDK 25.0.5.1), dont le compilateur à la volée de dernier niveau est Graal au lieu de C2.
# Mêmes sources, mêmes options, deux niveaux. Le lanceur laisse l'environnement tel qu'il est.
set -e
cd "$(dirname "$0")"
W=$PWD
JDK=/opt/graalvm/bin
rm -rf obj_p obj_s
mkdir -p obj_p obj_s
LINT="-XDignore.symbol.file -Xlint:all,-restricted,-auxiliaryclass"
cd ../../java
$JDK/javac $LINT -d "$W/obj_p/classes" Olap.java Portable.java UnpackGen.java 2>&1 | grep -v 'Picked up' || true
$JDK/javac $LINT,-incubating --add-modules jdk.incubator.vector -d "$W/obj_s/classes" Olap.java Special.java 2>&1 |
  grep -v 'incubat\|Picked up' || true
test -f "$W/obj_p/classes/Olap.class" && test -f "$W/obj_s/classes/Olap.class"
OPTS="-XX:+UseTransparentHugePages --enable-native-access=ALL-UNNAMED --sun-misc-unsafe-memory-access=allow"
printf '#!/bin/sh\nexec %s/java %s -cp %s/obj_p/classes Olap "$@"\n' "$JDK" "$OPTS" "$W" > "$W/olap_p"
printf '#!/bin/sh\nexec %s/java %s --add-modules jdk.incubator.vector -cp %s/obj_s/classes Olap "$@"\n' \
  "$JDK" "$OPTS" "$W" > "$W/olap_s"
chmod +x "$W/olap_p" "$W/olap_s"
