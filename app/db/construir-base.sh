#!/usr/bin/env bash
# Construye la base COMPLETA del proyecto propio desde cero en un servidor PostgreSQL (local, contenedor o CI).
# Uso (desde la raíz del repositorio):  PGHOST=... PGPORT=... PGUSER=<superusuario> [PGPASSWORD=...] bash app/db/construir-base.sh
# Variables: DB (por omisión deportes), APP_PW, CONSULTA_PW, ADMIN_PW (claves de los roles de la base; de prueba si no se dan),
#            CLAVE_ADMIN, CLAVE_PERSONAL (claves de las cuentas iniciales de la aplicación; de prueba si no se dan).
set -euo pipefail
cd "$(dirname "$0")/../.."
DB=${DB:-deportes}
: "${APP_PW:=prueba_no_real}" "${CONSULTA_PW:=prueba_no_real}" "${ADMIN_PW:=prueba_no_real}"
: "${CLAVE_ADMIN:=Admin-prueba-2026}" "${CLAVE_PERSONAL:=Personal-prueba-2026}"
P() { psql -X -q -v ON_ERROR_STOP=1 "$@"; }
echo "1/6 base $DB desde cero";  P -d postgres -c "DROP DATABASE IF EXISTS \"$DB\" WITH (FORCE)" -c "CREATE DATABASE \"$DB\""
echo "2/6 esquema (práctica 3) y práctica 4 (dominios, referencias)"
P -d "$DB" -f practicas/practica3/proyecto-propio/sql/esquema.sql -f practicas/practica4/migraciones/001-dominios.sql -f practicas/practica4/migraciones/002-referencias.sql
echo "3/6 roles y permisos (práctica 4)"
P -d "$DB" -v bd="$DB" -v app_pw="$APP_PW" -v consulta_pw="$CONSULTA_PW" -v admin_pw="$ADMIN_PW" -f practicas/practica4/permisos/roles.sql
echo "4/6 catálogos iniciales (deportes, entrenadores, selecciones, actividades)"
P -d "$DB" -f app/db/04-catalogos.sql
echo "5/6 normalización (6-8) y reglas/procedimientos/permisos (006-013)"
for f in practicas/practica6-8/migraciones/*.sql practicas/practica9-12/migraciones/*.sql; do P -d "$DB" -f "$f"; done
echo "6/6 inicio de sesión y firma por pasos (app/migraciones) y cuentas iniciales"
for f in app/migraciones/*.sql; do P -d "$DB" -f "$f"; done
sed "s/__CLAVE_ADMIN__/$CLAVE_ADMIN/; s/__CLAVE_PERSONAL__/$CLAVE_PERSONAL/" app/db/05-personal-y-cuentas.sql | P -d "$DB" -o /dev/null
echo "Listo: base $DB construida."
