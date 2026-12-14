#!/usr/bin/env bash
# Regenera la muestra (esquema "muestra") y el grupo de RelaX de ESTA base. Reutiliza los scripts de la práctica 6-8 sin modificar su grupo.txt:
# la salida va a practica9-12/relax/grupo.txt. Se carga en RelaX (https://dbis-uibk.github.io/relax/) pegando el contenido en la pestaña «Group Editor».
set -euo pipefail
cd "$(dirname "$0")/../.."                      # raíz del repositorio
DB="${PGDATABASE:-deportes}"
P="psql -X -q -v ON_ERROR_STOP=1 -d $DB"
$P -f practica6-8/relax/muestra.sql
$P -f practica6-8/relax/emitir-grupo.sql > practica9-12/relax/grupo.txt.tmp
mv practica9-12/relax/grupo.txt.tmp practica9-12/relax/grupo.txt
$P -At -f practica6-8/relax/comprobar-muestra.sql | grep -v ': 0$' | grep -E 'huérfan|orphan' || true
echo "practica9-12/relax/grupo.txt: $(grep -c ' = {' practica9-12/relax/grupo.txt) tablas, $(wc -l < practica9-12/relax/grupo.txt) líneas"
