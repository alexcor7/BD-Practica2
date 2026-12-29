#!/usr/bin/env bash
# Paso 2: carga el catalogo del SSN (CSV en TU computadora) en la BD del contenedor.
# El CSV entra por la entrada estandar de "docker exec -i", no hace falta copiarlo al contenedor.
# Uso: SSN_APP_PASSWORD='...' ./cargar_ssn.sh catalogo.csv [tolerar]
set -euo pipefail
source "$(dirname "$0")/config.sh"
arch="$(readlink -f "${1:?uso: $0 catalogo.csv [tolerar]}")"
tol=0; [ "${2:-}" = "tolerar" ] && tol=1
# el script SQL se envia por docker cp (psql -f necesita un archivo; la entrada estandar es el CSV)
docker cp sql/01_carga.sql "$SSN_CONTENEDOR":/tmp/01_carga.sql
# el catalogo puede venir en latin-1: si no es UTF-8 valido, se avisa a psql
enc=UTF8; iconv -f UTF-8 -t UTF-8 "$arch" >/dev/null 2>&1 || enc=LATIN1
echo "codificacion detectada: $enc"
PGCLIENTENCODING=$enc psql_app -v tolerar="$tol" -f /tmp/01_carga.sql < "$arch"
