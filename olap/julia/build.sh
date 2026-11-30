#!/bin/sh
# v7 : le banc OLAP en Julia (1.13.3). Rien n'est compilé d'avance : olap_p et olap_s lancent julia -O3, sans
# vérification de bornes, avec autant de fils que le demande leur deuxième argument ; le code est compilé à la
# première exécution de chaque requête, que la mesure écarte (échauffement). olap_s demande le niveau spécialisé
# (special.jl à la place de portable.jl) par la variable OLAP_LEVEL.
set -e
cd "$(dirname "$0")"
for level in p s; do
  cat > olap_$level <<EOT
#!/bin/sh
OLAP_LEVEL=$level exec /opt/julia/bin/julia --startup-file=no -O3 --check-bounds=no -t "\$2" $(pwd)/olap.jl "\$@"
EOT
  chmod +x olap_$level
done
