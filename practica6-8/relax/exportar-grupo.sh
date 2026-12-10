#!/usr/bin/env bash
# Regenera la muestra y el grupo de RelaX desde la base:   ./exportar-grupo.sh   (usa PGHOST, PGPORT, PGUSER, PGDATABASE, PGPASSWORD)
# Escribe relax/grupo.txt y deja la muestra en el esquema `muestra` (las consultas se ejecutan también sobre ella).
set -euo pipefail
cd "$(dirname "$0")"
psql -v ON_ERROR_STOP=1 -q -f muestra.sql
psql -v ON_ERROR_STOP=1 -q -f emitir-grupo.sql > grupo.txt.tmp
mv grupo.txt.tmp grupo.txt
# Integridad referencial de la muestra (0 huérfanos en cada referencia)
psql -v ON_ERROR_STOP=1 -At -f comprobar-muestra.sql
echo "grupo.txt: $(grep -c ' = {' grupo.txt) tablas, $(wc -l < grupo.txt) líneas"
