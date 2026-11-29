#!/bin/sh
# v7 : le banc OLAP en Julia (1.13.3). Rien n'est compilé d'avance : olap_p lance julia -O3, sans vérification de
# bornes, avec autant de fils que le demande son deuxième argument ; le code est compilé à la première exécution de
# chaque requête, que la mesure écarte (échauffement).
set -e
cd "$(dirname "$0")"
cat > olap_p <<EOT
#!/bin/sh
exec /opt/julia/bin/julia --startup-file=no -O3 --check-bounds=no -t "\$2" $(pwd)/olap.jl "\$@"
EOT
chmod +x olap_p
