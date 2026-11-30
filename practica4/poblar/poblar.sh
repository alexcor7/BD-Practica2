#!/usr/bin/env bash
# Carga repetible, ordenada y todo-o-nada de la base de Gestión Deportiva.
# Uso: PGDATABASE=practica4_5 PGUSER=postgres ./poblar/poblar.sh
set -euo pipefail
cd "$(dirname "$0")/.."

: "${PGDATABASE:?Defina PGDATABASE}" "${PGUSER:?Defina PGUSER}"
CONTAINER="${PGCONTAINER:-BD-practica1}"

[ -f datos/estudiante.csv ] || python3 poblar/generar_datos.py

inicio=$(python3 -c 'import time; print(time.time())')

# Copiar datos y script al contenedor para que \copy los encuentre
docker cp datos "$CONTAINER":/tmp/datos
docker cp poblar/carga.sql "$CONTAINER":/tmp/carga.sql

if ! docker exec -w /tmp -i "$CONTAINER" psql -U "$PGUSER" -d "$PGDATABASE" -X -q -1 -v ON_ERROR_STOP=1 -f carga.sql 2>&1; then
    echo "ERROR: la carga se revirtió completa (todo o nada). Revise el renglón indicado arriba." >&2
    exit 1
fi

fin=$(python3 -c 'import time; print(time.time())')
python3 -c "print(f'Carga completada en {$fin - $inicio:.2f} s')"

echo "--- Renglones por tabla ---"
docker exec -i "$CONTAINER" psql -U "$PGUSER" -d "$PGDATABASE" -X -At -F ' | ' -c "
SELECT 'deporte', count(*) FROM deporte UNION ALL SELECT 'personal_deportivo', count(*) FROM personal_deportivo
UNION ALL SELECT 'entrenador', count(*) FROM entrenador UNION ALL SELECT 'gestor_deportivo', count(*) FROM gestor_deportivo
UNION ALL SELECT 'estudiante_telefono_emergencia', count(*) FROM estudiante_telefono_emergencia UNION ALL SELECT 'seleccion', count(*) FROM seleccion
UNION ALL SELECT 'estudiante', count(*) FROM estudiante UNION ALL SELECT 'documento_medico', count(*) FROM documento_medico
UNION ALL SELECT 'actividad_deportiva', count(*) FROM actividad_deportiva UNION ALL SELECT 'evaluacion_beca', count(*) FROM evaluacion_beca
UNION ALL SELECT 'solicitud_justificante', count(*) FROM solicitud_justificante UNION ALL SELECT 'autorizacion', count(*) FROM autorizacion UNION ALL SELECT 'justificante', count(*) FROM justificante"