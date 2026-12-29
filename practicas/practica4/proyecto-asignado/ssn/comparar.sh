#!/usr/bin/env bash
# Paso 4: compara lo cargado con el almacen (solo lectura) -> salida_comparacion.txt
set -euo pipefail
source "$(dirname "$0")/config.sh"
psql_admin -f - < sql/03_comparacion.sql | tee salida_comparacion.txt
