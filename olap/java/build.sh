#!/bin/sh
# v7 : le banc OLAP en Java (JDK 27), niveau portable (olap_p) et niveau spécialisé (olap_s : API vectorielle,
# module en incubation). olap_p et olap_s sont des lanceurs : la machine virtuelle, ses options, les classes ; ils
# laissent l'environnement tel qu'il est, comme ceux des témoins (docs/V7.md, 46).
# UnpackGen.java est engendré par GenUnpack.java (java GenUnpack.java).
set -e
cd "$(dirname "$0")"
JDK=/opt/jdk27/bin
rm -rf classes_p classes_s
# -XDignore.symbol.file : sans l'avertissement « API interne » de sun.misc.Unsafe (employé à dessein, voir Olap.java).
# La machine des sessions fait annoncer ses options à chaque lancement (« Picked up ») : cette ligne est écartée.
LINT="-XDignore.symbol.file -Xlint:all,-restricted,-auxiliaryclass"
$JDK/javac $LINT -d classes_p Olap.java Portable.java UnpackGen.java 2>&1 | grep -v 'Picked up' || true
$JDK/javac $LINT,-incubating --add-modules jdk.incubator.vector -d classes_s Olap.java Special.java 2>&1 |
  grep -v 'incubat\|Picked up' || true
test -f classes_p/Olap.class && test -f classes_s/Olap.class
OPTS="-XX:+UseTransparentHugePages --enable-native-access=ALL-UNNAMED --sun-misc-unsafe-memory-access=allow"
printf '#!/bin/sh\nexec %s/java %s -cp %s/classes_p Olap "$@"\n' "$JDK" "$OPTS" "$PWD" > olap_p
printf '#!/bin/sh\nexec %s/java %s --add-modules jdk.incubator.vector -cp %s/classes_s Olap "$@"\n' \
  "$JDK" "$OPTS" "$PWD" > olap_s
chmod +x olap_p olap_s
