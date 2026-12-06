#!/bin/sh
# Témoin (docs/V7.md, 31) : le portage Go compilé avec un profil. Le profil vient d'une exécution des douze requêtes
# à quatre fils par un binaire instrumenté (la source du portage, plus profile.go et un appel différé dans main) ;
# le binaire mesuré est construit de la source du portage, sans retouche, guidé par ce profil (default.pgo).
# Il faut les données du banc (OLAP_DATA, /opt/olap/data par défaut).
set -e
cd "$(dirname "$0")"
W=$PWD
GO=/opt/go127/bin/go
DATA=${OLAP_DATA:-/opt/olap/data}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
cp ../../go/*.go ../../go/go.mod "$T/"
cp profile.go "$T/"
sed -i 's/^func main() {$/func main() {\n\tdefer stopProfile()/' "$T/olap.go"
(cd "$T" && GOAMD64=v4 $GO build -o olap_prof .)
# exécutions par requête : quelques secondes chacune
for run in t1:20 t6:60 t9:6 t18:4 ts:6 c4:30 c12:30 c16:10 c20:15 c33:4 c36:200 vk:3; do
  q=${run%:*}
  case $q in t*) d=sf10 ;; c*) d=hits20 ;; *) d=sift ;; esac
  OLAP_PROFILE="$T/$q.pprof" "$T/olap_prof" "$q" 4 "${run#*:}" "$DATA/$d" > /dev/null
done
$GO tool pprof -proto "$T"/*.pprof > default.pgo
cd ../../go
GOAMD64=v4 $GO build -buildvcs=false -pgo="$W/default.pgo" -o "$W/olap_p" .
