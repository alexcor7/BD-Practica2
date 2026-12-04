#!/usr/bin/env bash
# Prueba de punta a punta: formulario (API) -> base -> SELECT. Genera la evidencia en pantalla.
# Uso local:     ./probar-registro.sh                        (docker compose arriba)
# Uso publicado: BASE=https://escom-deportes.onrender.com \
#                PSQL='docker run --rm -i postgres:17 psql <URL de Neon del DUENO>' ./probar-registro.sh
set -u
BASE="${BASE:-http://localhost:8080}"
PSQL="${PSQL:-docker exec -i deportes-db psql -U postgres -d deportes}"
sel=$($PSQL -At -c "SELECT id_seleccion FROM seleccion ORDER BY id_seleccion LIMIT 1")
post() { curl -s -w '  [HTTP %{http_code}]\n' -X POST "$BASE/api/registrar.php" -H 'Content-Type: application/json' -d "$1"; }
base='"nombre":"Ana","apellido_paterno":"Lopez","apellido_materno":"Diaz","telefono":"5511112222","carrera":"ISC","promedio":"8.7","id_seleccion":"'$sel'","telefono_emergencia":"5533334444"'

echo "== 1) Registro valido (lo que haria el formulario)"
post '{"boleta":"2024630001","correo":"ana.lopez@alumno.ipn.mx","nss":"12345678901",'"$base"'}'
echo; echo "== 1b) Consulta del perfil por la API (SELECT del backend; telefono enmascarado, sin NSS)"
curl -s "$BASE/api/perfil.php?boleta=2024630001" | head -c 420; echo
echo; echo "== 2) Verificacion en el gestor: SELECT por la clave (boleta)"
$PSQL -v boleta=2024630001 < "$(dirname "$0")/verificar.sql"
echo "== 3) Rechazos: la base protege los datos (mensaje al usuario + estado)"
echo "-- boleta repetida:";            post '{"boleta":"2024630001","correo":"otra@alumno.ipn.mx","nss":"10000000001",'"$base"'}'
echo "-- correo repetido:";            post '{"boleta":"2024630002","correo":"ana.lopez@alumno.ipn.mx","nss":"10000000002",'"$base"'}'
echo "-- carrera invalida:";           post '{"boleta":"2024630003","correo":"c3@alumno.ipn.mx","nss":"10000000003",'"$(echo "$base" | sed 's/"ISC"/"XXX"/')"'}'
echo "-- promedio 11:";                post '{"boleta":"2024630004","correo":"c4@alumno.ipn.mx","nss":"10000000004",'"$(echo "$base" | sed 's/"8.7"/"11"/')"'}'
echo "-- seleccion inexistente:";      post '{"boleta":"2024630005","correo":"c5@alumno.ipn.mx","nss":"10000000005",'"$(echo "$base" | sed 's/"id_seleccion":"[0-9]*"/"id_seleccion":"9999"/')"'}'
echo "-- campos faltantes:";           post '{"boleta":"2024630006"}'
echo; echo "== 4) Todo o nada: el telefono de emergencia igual al del estudiante falla en la 2.a tabla"
post '{"boleta":"2024630007","correo":"c7@alumno.ipn.mx","nss":"10000000007",'"$(echo "$base" | sed 's/"5533334444"/"5511112222"/')"'}'
echo "   filas del estudiante 2024630007 despues del error (debe ser 0):"
$PSQL -At -c "SELECT count(*) FROM estudiante WHERE boleta = '2024630007'"
echo "== 4b) Solicitud de justificante (INSERT en solicitud_justificante) y su verificacion"
curl -s -w '  [HTTP %{http_code}]\n' -X POST "$BASE/api/solicitar.php" -H 'Content-Type: application/json' -d '{"boleta":"2024630001","num_actividad":"2","motivo":"Partido representativo"}'
$PSQL -c "SELECT id_solicitud, boleta, id_seleccion, num_actividad, estado, motivo FROM solicitud_justificante WHERE boleta = '2024630001'"
echo "-- misma solicitud otra vez (debe rechazarse por duplicada):"
curl -s -w '  [HTTP %{http_code}]\n' -X POST "$BASE/api/solicitar.php" -H 'Content-Type: application/json' -d '{"boleta":"2024630001","num_actividad":"2","motivo":"Otra vez"}'
echo "== 5) Total de estudiantes en la base (solo el 2024630001 quedo)"
$PSQL -At -c "SELECT count(*) FROM estudiante"
