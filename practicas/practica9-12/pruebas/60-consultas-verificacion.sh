#!/usr/bin/env bash
# Ejercicio 3.1 · Comprobación automática: cada consulta de consultas/NN-*.sql se compara con su formulación alternativa
# consultas/verifica/NN.sql (EXCEPT ALL en ambos sentidos debe dar 0 filas) y debe devolver al menos una fila.
# Termina con error si alguna consulta no coincide con su alternativa.
cd "$(dirname "$0")/.." || exit 1
DB="${PGDATABASE:-deportes}"
limpiar() { grep -v '^[[:space:]]*--' "$1" | sed -e ':a' -e '/^[[:space:]]*$/{$d;N;ba' -e '}' | sed -e 's/;[[:space:]]*$//'; }
fallas=0
for f in consultas/[0-9][0-9]-*.sql; do
  n="$(basename "$f" | cut -c1-2)"; alt="consultas/verifica/$n.sql"
  Q="$(limpiar "$f")"; A="$(limpiar "$alt")"
  filas="$(psql -X -At -v ON_ERROR_STOP=1 -d "$DB" -c "SELECT count(*) FROM ($Q) q" 2>&1)" || { echo "  ✘ $n: la consulta falla: $filas"; fallas=$((fallas+1)); continue; }
  menos="$(psql -X -At -v ON_ERROR_STOP=1 -d "$DB" -c "SELECT count(*) FROM ((SELECT * FROM ($Q) q1) EXCEPT ALL (SELECT * FROM ($A) a1)) d" 2>&1)" || { echo "  ✘ $n: la alternativa falla: $menos"; fallas=$((fallas+1)); continue; }
  mas="$(psql -X -At -v ON_ERROR_STOP=1 -d "$DB" -c "SELECT count(*) FROM ((SELECT * FROM ($A) a2) EXCEPT ALL (SELECT * FROM ($Q) q2)) d" 2>&1)" || { echo "  ✘ $n: $mas"; fallas=$((fallas+1)); continue; }
  if [ "$menos" = "0" ] && [ "$mas" = "0" ] && [ "$filas" -gt 0 ]; then printf '  ✔ %s  %-42s %5s filas = alternativa\n' "$n" "$(basename "$f" .sql | cut -c4-)" "$filas"
  else printf '  ✘ %s  %s: filas=%s  solo_en_consulta=%s  solo_en_alternativa=%s\n' "$n" "$(basename "$f" .sql)" "$filas" "$menos" "$mas"; fallas=$((fallas+1)); fi
done
[ "$fallas" -eq 0 ] && echo "Las 27 consultas coinciden con su formulación alternativa." || { echo "$fallas consulta(s) no coinciden"; exit 1; }
