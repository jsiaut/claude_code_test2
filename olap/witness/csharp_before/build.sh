#!/bin/sh
# Témoin (docs/V7.md, 35) : le niveau portable du portage C# d'avant le 5 décembre, dont le produit scalaire n'était
# pas marqué pour l'intégration en ligne. Sa source est celle du commit 9a8f6ea, reprise par git ; mêmes options.
set -e
cd "$(dirname "$0")"
W=$PWD
DOTNET=/opt/dotnet/dotnet
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
for f in Olap.cs Portable.cs Special.cs UnpackGen.cs GenUnpack.cs olap.csproj; do
  git show "9a8f6ea:olap/csharp/$f" > "$T/$f"
done
rm -rf "$W/obj_p"
(cd "$T" && $DOTNET build -c Release -o "$W/obj_p" --nologo -v q 2>&1 | grep -E "error|warn" | grep -v "0 Warn" | head -40 || true)
test -f "$W/obj_p/olap.dll"
printf '#!/bin/sh\nexec %s %s/obj_p/olap.dll "$@"\n' "$DOTNET" "$W" > "$W/olap_p"
chmod +x "$W/olap_p"
