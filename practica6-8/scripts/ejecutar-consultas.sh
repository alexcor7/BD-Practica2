#!/usr/bin/env bash
# Ejecuta cada consulta de consultas/*.sql en orden y muestra: la pregunta, la expresión en álgebra y el resultado.
# El resultado se obtiene dos veces: en la MUESTRA (esquema `muestra`, lo mismo que contiene relax/grupo.txt, o sea lo que debe dar RelaX)
# y en la BASE COMPLETA (solo el número de renglones). Usa PGHOST, PGPORT, PGUSER, PGPASSWORD, PGDATABASE.
set -euo pipefail
cd "$(dirname "$0")/.."
LIM="${LIMITE_RENGLONES:-12}"
total=0
for f in consultas/*.sql integrantes/*/*.sql; do
  total=$((total + 1))
  nombre="$(basename "$f" .sql)"
  echo
  echo "════════════════════════════════════════════════════════════════════════"
  echo "[$nombre]"
  sed -n 's/^-- PREGUNTA: /PREGUNTA: /p' "$f"
  echo "ÁLGEBRA:"
  sed -n '/^-- ALGEBRA:/,/^-- RELAX:/p' "$f" | sed '1d;$d' | sed 's/^--  *//; s/^/    /'
  body="$(grep -v '^--' "$f")"; body="${body%;}"
  echo "RESULTADO EN LA MUESTRA (lo que debe dar RelaX con grupo.txt; primeros $LIM renglones):"
  psql -X -q -v ON_ERROR_STOP=1 <<SQL
SET search_path = muestra, public;
SELECT * FROM ( $body ) q ORDER BY q::text LIMIT $LIM;
SELECT count(*) AS renglones_en_la_muestra FROM ( $body ) q;
SET search_path = public;
SELECT count(*) AS renglones_en_la_base_completa FROM ( $body ) q;
SQL
done
echo
echo "Consultas ejecutadas sin error: $total"
