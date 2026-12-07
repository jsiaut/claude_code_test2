#!/bin/sh
# Témoin (docs/V7.md, 40) : le portage C# du 6 décembre (v7.8), d'avant le profil. Sa source est celle du commit
# d7552e7, reprise par git et posée à un chemin fixe ; mêmes options, deux niveaux.
set -e
cd "$(dirname "$0")"
W=$PWD
DOTNET=/opt/dotnet/dotnet
rm -rf "$W/obj_p" "$W/obj_s"
mkdir -p "$W/obj_p/src"
for f in Olap.cs Portable.cs Special.cs UnpackGen.cs GenUnpack.cs olap.csproj; do
  git show "d7552e7:olap/csharp/$f" > "$W/obj_p/src/$f"
done
cd "$W/obj_p/src"
$DOTNET build -c Release -o "$W/obj_p/bin" --nologo -v q -p:IntermediateOutputPath=obj/p/ 2>&1 |
  grep -E "error|warn" | grep -v "0 Warn" | head -40 || true
$DOTNET build -c Release -o "$W/obj_s/bin" --nologo -v q -p:IntermediateOutputPath=obj/s/ -p:DefineConstants=SPECIAL 2>&1 |
  grep -E "error|warn" | grep -v "0 Warn" | head -40 || true
test -f "$W/obj_p/bin/olap.dll" && test -f "$W/obj_s/bin/olap.dll"
printf '#!/bin/sh\nexec %s %s/obj_p/bin/olap.dll "$@"\n' "$DOTNET" "$W" > "$W/olap_p"
printf '#!/bin/sh\nexec %s %s/obj_s/bin/olap.dll "$@"\n' "$DOTNET" "$W" > "$W/olap_s"
chmod +x "$W/olap_p" "$W/olap_s"
