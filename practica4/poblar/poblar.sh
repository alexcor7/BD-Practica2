#!/usr/bin/env bash
# Carga repetible, ordenada y todo-o-nada de la base de Gestión Deportiva.
# Uso:   PGHOST=localhost PGPORT=5432 PGDATABASE=practica4 PGUSER=app_deportes PGPASSWORD=... ./poblar/poblar.sh
# Sin credenciales dentro del script: la conexión sale de las variables de entorno.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${PGDATABASE:?Defina PGDATABASE}" "${PGUSER:?Defina PGUSER (use el rol de la aplicación)}"
[ -f datos/estudiante.csv ] || python3 poblar/generar_datos.py
inicio=$(date +%s.%N)
if ! psql -X -q -1 -v ON_ERROR_STOP=1 -f poblar/carga.sql 2>&1; then
    echo "ERROR: la carga se revirtió completa (todo o nada). Revise el renglón indicado arriba." >&2
    exit 1
fi
printf 'Carga completada en %.2f s\n' "$(echo "$(date +%s.%N) - $inicio" | bc)"
echo "--- Renglones por tabla ---"
psql -X -At -F ' | ' -c "
SELECT 'deporte', count(*) FROM deporte UNION ALL SELECT 'personal_deportivo', count(*) FROM personal_deportivo
UNION ALL SELECT 'entrenador', count(*) FROM entrenador UNION ALL SELECT 'gestor_deportivo', count(*) FROM gestor_deportivo
UNION ALL SELECT 'estudiante_telefono_emergencia', count(*) FROM estudiante_telefono_emergencia UNION ALL SELECT 'seleccion', count(*) FROM seleccion
UNION ALL SELECT 'estudiante', count(*) FROM estudiante UNION ALL SELECT 'documento_medico', count(*) FROM documento_medico
UNION ALL SELECT 'actividad_deportiva', count(*) FROM actividad_deportiva UNION ALL SELECT 'evaluacion_beca', count(*) FROM evaluacion_beca
UNION ALL SELECT 'solicitud_justificante', count(*) FROM solicitud_justificante UNION ALL SELECT 'autorizacion', count(*) FROM autorizacion UNION ALL SELECT 'justificante', count(*) FROM justificante"
