#!/usr/bin/env bash
set -euo pipefail; cd "$(dirname "$0")"
: "${PGDATABASE:?}" "${APP_PW:?}" "${CONSULTA_PW:?}" "${ADMIN_PW:?}"
CONTAINER="${PGCONTAINER:-BD-practica1}"
docker exec -i "$CONTAINER" psql -U "${PGSUPER:-postgres}" -d "$PGDATABASE" -X -q -v ON_ERROR_STOP=1 -v bd="$PGDATABASE" -v app_pw="$APP_PW" -v consulta_pw="$CONSULTA_PW" -v admin_pw="$ADMIN_PW" < roles.sql