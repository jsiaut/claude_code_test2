#!/bin/sh
# Témoin (docs/V7.md, 46) : le niveau portable du portage Java du 7 décembre (v7.11), d'avant le produit scalaire mené
# sur trois vecteurs à la fois. Sa source est celle du commit b2d8ae5, reprise par git et posée à un chemin fixe ;
# même machine virtuelle (OpenJDK 27), mêmes options. Le lanceur laisse l'environnement tel qu'il est, comme celui du
# portage.
set -e
cd "$(dirname "$0")"
W=$PWD
JDK=/opt/jdk27/bin
rm -rf obj_p
mkdir -p obj_p/src
for f in Olap.java Portable.java UnpackGen.java; do
  git show "b2d8ae5:olap/java/$f" > "$W/obj_p/src/$f"
done
LINT="-XDignore.symbol.file -Xlint:all,-restricted,-auxiliaryclass"
cd obj_p/src
$JDK/javac $LINT -d "$W/obj_p/classes" Olap.java Portable.java UnpackGen.java 2>&1 | grep -v 'Picked up' || true
test -f "$W/obj_p/classes/Olap.class"
OPTS="-XX:+UseTransparentHugePages --enable-native-access=ALL-UNNAMED --sun-misc-unsafe-memory-access=allow"
printf '#!/bin/sh\nexec %s/java %s -cp %s/obj_p/classes Olap "$@"\n' "$JDK" "$OPTS" "$W" > "$W/olap_p"
chmod +x "$W/olap_p"
