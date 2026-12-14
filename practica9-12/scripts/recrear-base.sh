#!/usr/bin/env bash
# Ejercicio 2.1 · La base desde cero, con un solo script.
#   1. DROP DATABASE + CREATE DATABASE
#   2. esquema de la P3 -> migraciones 001-002 (P4) -> datos CSV (P4) -> roles (P4) -> migraciones 003-005 (P6-8) -> migraciones 006+ (P9-12)
#   3. conteo exacto de renglones por tabla
# Se puede ejecutar cuantas veces se quiera: cada corrida parte de una base nueva.
# Conexión: variables estándar de PostgreSQL (PGHOST, PGPORT, PGUSER, PGPASSWORD). Base a recrear: PGDATABASE (por omisión, deportes).
# Contraseñas de los usuarios de prueba: APP_PW, CONSULTA_PW, ADMIN_PW (por omisión, la de prueba de .env.example; no es real).
set -euo pipefail
cd "$(dirname "$0")/../.."                       # raíz del repositorio
DB="${PGDATABASE:-deportes}"
export APP_PW="${APP_PW:-prueba_no_real}" CONSULTA_PW="${CONSULTA_PW:-prueba_no_real}" ADMIN_PW="${ADMIN_PW:-prueba_no_real}"
ADMIN="psql -X -q -v ON_ERROR_STOP=1 -d postgres"          # base de mantenimiento: no se puede borrar la base a la que se está conectado
P="psql -X -q -v ON_ERROR_STOP=1 -d $DB"

echo ">> 1/7 DROP DATABASE y CREATE DATABASE ($DB)"
$ADMIN -c "DROP DATABASE IF EXISTS \"$DB\" WITH (FORCE)"
$ADMIN -c "CREATE DATABASE \"$DB\""

echo ">> 2/7 esquema (practica3)";                        $P -f practica3/proyecto-propio/sql/esquema.sql
echo ">> 3/7 migraciones 001, 002 (practica4)";           $P -1 -f practica4/migraciones/001-dominios.sql; $P -1 -f practica4/migraciones/002-referencias.sql
echo ">> 4/7 datos (practica4/datos/*.csv)";              (cd practica4 && $P -1 -f poblar/carga.sql)
echo ">> 5/7 roles y permisos (practica4/permisos/roles.sql)"
$P -v bd="$DB" -v app_pw="$APP_PW" -v consulta_pw="$CONSULTA_PW" -v admin_pw="$ADMIN_PW" -f practica4/permisos/roles.sql
echo ">> 6/7 migraciones 003-005 (practica6-8)"
for m in practica6-8/migraciones/*.sql;  do echo "   $(basename "$m")"; $P -f "$m"; done
echo ">> 7/7 migraciones 006+ (practica9-12)"
for m in practica9-12/migraciones/*.sql; do echo "   $(basename "$m")"; $P -f "$m"; done

echo
echo ">> Renglones por tabla (conteo exacto, base $DB)"
$P -f practica9-12/scripts/conteo-tablas.sql
echo ">> Base lista"
