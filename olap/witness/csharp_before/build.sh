#!/bin/sh
# Témoin (docs/V7.md, 35 et 36) : le niveau portable du portage C# d'avant le 5 décembre, dont le produit scalaire
# n'était pas marqué pour l'intégration en ligne. Sa source est celle du commit 9a8f6ea, reprise par git ; mêmes
# options. Elle est posée à un chemin fixe (obj_p/src), et le SDK n'interroge pas git : l'empreinte de l'assemblage
# doit être la même d'une construction à l'autre et d'un commit à l'autre.
set -e
cd "$(dirname "$0")"
W=$PWD
DOTNET=/opt/dotnet/dotnet
rm -rf "$W/obj_p"
mkdir -p "$W/obj_p/src"
for f in Olap.cs Portable.cs Special.cs UnpackGen.cs GenUnpack.cs olap.csproj; do
  git show "9a8f6ea:olap/csharp/$f" > "$W/obj_p/src/$f"
done
(cd "$W/obj_p/src" && $DOTNET build -c Release -o "$W/obj_p/bin" --nologo -v q \
  -p:EnableSourceControlManagerQueries=false 2>&1 | grep -E "error|warn" | grep -v "0 Warn" |
  head -40 || true)
test -f "$W/obj_p/bin/olap.dll"
printf '#!/bin/sh\nexec %s %s/obj_p/bin/olap.dll "$@"\n' "$DOTNET" "$W" > "$W/olap_p"
chmod +x "$W/olap_p"
