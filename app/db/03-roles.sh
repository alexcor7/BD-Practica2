#!/bin/bash
# Crea los roles con las claves que llegan por variables de entorno (no estan en el repositorio).
set -e
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
     -v bd="$POSTGRES_DB" -v app_pw="$APP_PW" -v consulta_pw="$CONSULTA_PW" -v admin_pw="$ADMIN_PW" \
     -f /opt/roles.sql
