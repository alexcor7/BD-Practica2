#!/usr/bin/env bash
# Paso 1 (administrador, una vez): crea ssn_catalogo, ssn_rechazo y el rol app_sismos en la BD del proyecto.
# Uso: SSN_APP_PASSWORD='una-clave' ./preparar.sh
set -euo pipefail
source "$(dirname "$0")/config.sh"
: "${SSN_APP_PASSWORD:?defina SSN_APP_PASSWORD}"
psql_admin -v clave_app="$SSN_APP_PASSWORD" -f - < sql/00_preparacion.sql
