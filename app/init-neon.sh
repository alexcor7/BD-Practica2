#!/usr/bin/env bash
# Crea el esquema, las reglas de integridad, los roles y los catalogos en la base de Neon, UNA vez.
# Usa Docker para no instalar psql. Las claves llegan por variables de entorno; nada se guarda en el repositorio.
#
#   export NEON_ADMIN_URL='postgresql://neondb_owner:...@ep-xxxx.region.aws.neon.tech/neondb?sslmode=require'   # el DUENO
#   export APP_PW='...' CONSULTA_PW='...' ADMIN_PW='...'     # claves nuevas para los 3 roles
#   ./init-neon.sh
set -euo pipefail
cd "$(dirname "$0")"
: "${NEON_ADMIN_URL:?defina NEON_ADMIN_URL}" "${APP_PW:?defina APP_PW}" "${CONSULTA_PW:?defina CONSULTA_PW}" "${ADMIN_PW:?defina ADMIN_PW}"
# Base de datos de la URL (para GRANT CONNECT en roles.sql)
BD="$(printf '%s' "$NEON_ADMIN_URL" | sed -E 's#^[a-z]+://[^/]+/([^?]+).*#\1#')"
# Un solo flujo para que las variables de psql (-v) valgan en roles.sql
cat ../../practica3/proyecto-propio/sql/esquema.sql \
    ../../practica4/migraciones/001-dominios.sql \
    ../../practica4/migraciones/002-referencias.sql \
    ../../practica4/permisos/roles.sql \
    db/04-catalogos.sql \
 | docker run --rm -i postgres:17 psql "$NEON_ADMIN_URL" -v ON_ERROR_STOP=1 \
     -v bd="$BD" -v app_pw="$APP_PW" -v consulta_pw="$CONSULTA_PW" -v admin_pw="$ADMIN_PW"
echo "Listo. Cadena para Render (rol app_deportes):"
echo "  $(printf '%s' "$NEON_ADMIN_URL" | sed -E "s#^([a-z]+)://[^@]+@#\1://app_deportes:<APP_PW>@#")"
