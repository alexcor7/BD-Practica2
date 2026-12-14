#!/usr/bin/env bash
# Construye la base desde cero, levanta PHP y corre la prueba de extremo a extremo.
# Uso (raíz del repo):  PGHOST=... PGPORT=... PGUSER=<superusuario> bash app/pruebas/probar-app.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
export DB=${DB:-app_final}
bash app/db/construir-base.sh
export DB_HOST=${PGHOST:-localhost} DB_PORT=${PGPORT:-5432} DB_NAME=$DB DB_USER=app_deportes DB_PASSWORD=${APP_PW:-prueba_no_real} ADMIN_DB_USER=admin_deportes ADMIN_DB_PASSWORD=${ADMIN_PW:-prueba_no_real} DB_SSLMODE=disable
PUERTO=${PUERTO:-8088}
php -S 127.0.0.1:$PUERTO -t app/web >/tmp/php-probar-app.log 2>&1 & PHP_PID=$!
trap 'kill $PHP_PID 2>/dev/null || true' EXIT
for i in $(seq 1 20); do curl -fs "http://127.0.0.1:$PUERTO/api/salud.php" >/dev/null && break; sleep 0.5; done
BASE="http://127.0.0.1:$PUERTO" PSQL="psql -X -At -h ${PGHOST:-localhost} -p ${PGPORT:-5432} -d $DB" python3 app/pruebas/probar_app.py
