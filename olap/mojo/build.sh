#!/bin/sh
# Mojo 1.2.0 : mojo build (optimisation au niveau 3 par défaut, processeur de la machine), vérifications coupées
# (-D ASSERT=none). Le compilateur écrit à chaque appel une ligne sur son rapporteur d'incidents (Crashpad) : elle est
# retirée de sa sortie.
set -e
cd "$(dirname "$0")"
rm -f olap_p
/opt/mojo-venv/bin/mojo build -D ASSERT=none olap.mojo -o olap_p 2>&1 | grep -v Crashpad >&2 || true
test -x olap_p
