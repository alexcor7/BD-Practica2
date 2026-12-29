# Configuracion comun (se carga con "source"). Valores por defecto = el proyecto de Alexis (docker-compose.yml del fork).
SSN_CONTENEDOR="${SSN_CONTENEDOR:-seismic-data-visualization-system-db-1}"   # docker ps
SSN_DB="${SSN_DB:-datawarehouse}"                                            # POSTGRES_DB del compose
SSN_ADMIN="${SSN_ADMIN:-postgres}"                                           # POSTGRES_USER del compose
cd "$(dirname "${BASH_SOURCE[0]}")"
# psql dentro del contenedor, como administrador / como rol de aplicacion (la clave solo viaja por entorno)
psql_admin() { docker exec -i "$SSN_CONTENEDOR" psql -U "$SSN_ADMIN" -d "${SSN_DB_OVERRIDE:-$SSN_DB}" "$@"; }
psql_app()   { docker exec -i -e PGCLIENTENCODING="${PGCLIENTENCODING:-UTF8}" -e PGPASSWORD="${SSN_APP_PASSWORD:?defina SSN_APP_PASSWORD}" "$SSN_CONTENEDOR" psql -U app_sismos -d "${SSN_DB_OVERRIDE:-$SSN_DB}" "$@"; }
