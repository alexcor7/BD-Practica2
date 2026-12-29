#!/usr/bin/env bash
# Paso 3: prueba las 3 restricciones en una COPIA (dw_restricciones); la BD real no se toca.
# (CREATE DATABASE ... TEMPLATE no sirve: el contenedor web mantiene conexiones abiertas a datawarehouse.)
set -euo pipefail
source "$(dirname "$0")/config.sh"
COPIA=dw_restricciones
docker exec "$SSN_CONTENEDOR" sh -c "dropdb -U $SSN_ADMIN --if-exists $COPIA && createdb -U $SSN_ADMIN $COPIA \
  && pg_dump -U $SSN_ADMIN $SSN_DB | psql -q -U $SSN_ADMIN -d $COPIA >/dev/null"
SSN_DB_OVERRIDE=$COPIA psql_admin -f - < sql/02_restricciones_propuestas.sql | tee salida_restricciones.txt
