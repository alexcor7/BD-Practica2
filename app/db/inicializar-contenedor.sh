#!/usr/bin/env bash
# Se ejecuta una sola vez al crear el volumen del contenedor de PostgreSQL (docker-entrypoint-initdb.d).
set -euo pipefail
export PGUSER=postgres PGDATABASE=postgres
cd /repo && DB=deportes bash app/db/construir-base.sh
