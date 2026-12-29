#!/usr/bin/env bash
# Regenera la muestra y el grupo de RelaX desde la base: ./exportar-grupo.sh
set -euo pipefail
cd "$(dirname "$0")"

# Si psql existe en el entorno (ej. dentro de Docker en la Parte 3), lo usa directo;
# si estás en Windows (Git Bash) sin psql local, entra al contenedor BD-practica1.
if command -v psql >/dev/null 2>&1; then
  PSQL_CMD=(psql -v ON_ERROR_STOP=1)
else
  PSQL_CMD=(docker exec -i "${DB_CONTAINER:-BD-practica1}" psql -U "${PGUSER:-postgres}" -d "${PGDATABASE:-practica4_5}" -v ON_ERROR_STOP=1)
fi

"${PSQL_CMD[@]}" -q < muestra.sql
"${PSQL_CMD[@]}" -q < emitir-grupo.sql > grupo.txt.tmp
mv grupo.txt.tmp grupo.txt

# Integridad referencial de la muestra (0 huérfanos en cada referencia)
"${PSQL_CMD[@]}" -At < comprobar-muestra.sql
echo "grupo.txt: $(grep -c ' = {' grupo.txt) tablas, $(wc -l < grupo.txt) líneas"