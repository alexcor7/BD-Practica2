#!/usr/bin/env bash
# Runs every query in practica9-12/consultas/ in order, showing its question and its real result (+ row count).
set -euo pipefail
cd "$(dirname "$0")/.."
for f in consultas/[0-9]*.sql; do
  echo; echo "── $(basename "$f")"
  grep -m1 '^-- PREGUNTA' "$f" | sed 's/^-- //'
  psql -X -q -v ON_ERROR_STOP=1 -P pager=off -P footer=on -f "$f"
done
