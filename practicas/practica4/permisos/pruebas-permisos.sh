#!/usr/bin/env bash
# Prueba cada rol con una operación permitida y una negada.
# Uso: PGDATABASE=practica4_5 ./permisos/pruebas-permisos.sh
CONTAINER="${PGCONTAINER:-BD-practica1}"
DB="${PGDATABASE:?Defina PGDATABASE}"
SUPER="${PGSUPER:-postgres}"

BOL=$(docker exec -i "$CONTAINER" psql -X -At -U "$SUPER" -d "$DB" -c "SELECT min(boleta) FROM estudiante")

run() {
    local u=$1
    shift
    echo
    echo ">>> [$u] $*"
    docker exec -i "$CONTAINER" psql -X -U "$u" -d "$DB" -c "$*" 2>&1 | sed 's/^/    /'
}

echo "=== rol_app (usuario app_deportes) ==="
run app_deportes "BEGIN; INSERT INTO documento_medico (boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, archivo) VALUES ('$BOL', 'OF-999', 'examen', CURRENT_DATE, CURRENT_DATE + 365, 'docs/prueba_permiso.pdf'); ROLLBACK;"
run app_deportes "UPDATE estudiante SET adeudos = adeudos WHERE boleta = '$BOL'"
run app_deportes "DELETE FROM estudiante WHERE boleta = '$BOL'"
run app_deportes "UPDATE estudiante SET boleta = '1111111111' WHERE boleta = '$BOL'"
run app_deportes "CREATE TABLE intruso (id int)"

echo; echo "=== rol_consulta (usuario consulta_deportes) ==="
run consulta_deportes "SELECT count(*) AS estudiantes FROM estudiante"
run consulta_deportes "INSERT INTO deporte (nombre) VALUES ('Golf')"
run consulta_deportes "UPDATE estudiante SET promedio = 10"

echo; echo "=== rol_admin (usuario admin_deportes) ==="
run admin_deportes "BEGIN; CREATE TABLE temporal_admin (id int); DROP TABLE temporal_admin; COMMIT;"
run admin_deportes "BEGIN; DELETE FROM justificante WHERE id_justificante = 1; ROLLBACK;"

echo; echo "=== REVOKE: se retira INSERT sobre documento_medico a rol_app ==="
run "$SUPER" "REVOKE INSERT ON documento_medico FROM rol_app"
run app_deportes "BEGIN; INSERT INTO documento_medico (boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, archivo) VALUES ('$BOL', 'OF-999', 'examen', CURRENT_DATE, CURRENT_DATE + 365, 'docs/prueba_permiso.pdf'); ROLLBACK;"
run "$SUPER" "GRANT INSERT ON documento_medico TO rol_app"
run app_deportes "BEGIN; INSERT INTO documento_medico (boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, archivo) VALUES ('$BOL', 'OF-999', 'examen', CURRENT_DATE, CURRENT_DATE + 365, 'docs/prueba_permiso.pdf'); ROLLBACK;"