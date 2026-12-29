#!/usr/bin/env bash
# Ejercicio 3.3 · Efecto de un índice: 300 000 renglones de asistencia, plan real antes y después, y el costo del índice.
# Usa bench.asistencia (migración 012). Es repetible: borra y vuelve a generar todo cada vez. Los tiempos dependen de la máquina; lo que
# se compara es la relación entre "antes" y "después" medida en la MISMA corrida.
cd "$(dirname "$0")/.." || exit 1
DB="${PGDATABASE:-deportes}"
P() { psql -X -q -v ON_ERROR_STOP=1 -d "$DB" "$@"; }
# plan "titulo" "consulta": 3 ejecuciones con EXPLAIN ANALYZE; muestra el plan de la última y deja el mejor tiempo en $MEJOR
plan() {
    local titulo="$1" q="$2" t out mejor=999999
    echo; echo "── $titulo"; echo "   $q"
    for i in 1 2 3; do
        out="$(P -At -c "EXPLAIN (ANALYZE, BUFFERS) $q")"
        t="$(grep -o 'Execution Time: [0-9.]*' <<<"$out" | awk '{print $3}')"
        echo "   ejecución $i: $t ms"
        mejor="$(awk -v a="$mejor" -v b="$t" 'BEGIN{print (b<a)?b:a}')"
    done
    sed 's/^/   | /' <<<"$out"
    MEJOR="$mejor"; echo "   → mejor tiempo: $MEJOR ms"
}
echo "Servidor: $(P -At -c 'SELECT version()')"
echo "Fecha de la medición: $(date -u '+%Y-%m-%d %H:%M UTC')"

echo; echo "══ 1. Datos: 300 000 asistencias generadas con los estudiantes y actividades REALES de la base"
P -c "DROP TABLE IF EXISTS bench.ins_sin_indice, bench.ins_con_indice; TRUNCATE bench.asistencia RESTART IDENTITY; DROP INDEX IF EXISTS bench.ix_asistencia_boleta_fecha;"
P <<'SQL'
\timing on
SELECT setseed(0.42);
-- cada estudiante × cada actividad de su selección, repetido semana a semana (sem) para simular varios periodos
INSERT INTO bench.asistencia (boleta, id_seleccion, num_actividad, fecha, hora_llegada, presente)
SELECT e.boleta, e.id_seleccion, a.num_actividad, a.fecha + (sem * 7), a.hora_inicio + (floor(random() * 20) || ' minutes')::interval, random() < 0.85
FROM estudiante e
JOIN actividad_deportiva a ON a.id_seleccion = e.id_seleccion
CROSS JOIN generate_series(0, 60) AS sem
ORDER BY e.boleta, a.num_actividad, sem
LIMIT 300000;
\timing off
SQL
P -At -c "SELECT 'renglones: ' || count(*) || ' · estudiantes distintos: ' || count(DISTINCT boleta) || ' · fechas de ' || min(fecha) || ' a ' || max(fecha) FROM bench.asistencia"
P -At -c "SELECT 'tamaño de la tabla: ' || pg_size_pretty(pg_relation_size('bench.asistencia'))"
P -c "ANALYZE bench.asistencia"

B="2022630019"; Q1="SELECT count(*) AS asistencias, count(*) FILTER (WHERE presente) AS presentes FROM bench.asistencia WHERE boleta = '$B' AND fecha BETWEEN DATE '2026-09-01' AND DATE '2026-12-31'"
echo; echo "══ 2. Consulta con filtro: asistencias de un estudiante en un periodo"
echo "   (la consulta devuelve:)"; P -c "$Q1" | sed 's/^/   /'
plan "ANTES del índice (después de ANALYZE)" "$Q1"; ANTES="$MEJOR"

echo; echo "══ 3. CREATE INDEX y ANALYZE"
P <<'SQL'
\timing on
CREATE INDEX ix_asistencia_boleta_fecha ON bench.asistencia (boleta, fecha);
\timing off
ANALYZE bench.asistencia;
SQL
plan "DESPUÉS del índice (ANALYZE ya ejecutado)" "$Q1"; DESPUES="$MEJOR"
echo; echo "   RESUMEN: antes $ANTES ms · después $DESPUES ms · el índice la hizo $(awk -v a="$ANTES" -v d="$DESPUES" 'BEGIN{printf "%.0f", a/d}') veces más rápida"

echo; echo "══ 4. Consultas que NO aprovechan ese índice"
plan "4a. rango sobre la SEGUNDA columna del índice (fecha) sin acotar la primera (boleta): el índice no sirve para encontrar esas filas" \
     "SELECT * FROM bench.asistencia WHERE fecha BETWEEN DATE '2026-10-01' AND DATE '2026-10-31'"; SOLO_FECHA="$MEJOR"
plan "4b. aplica una función a la columna indexada (right(boleta, 4)): el índice está ordenado por boleta, no por sus 4 últimos dígitos" \
     "SELECT count(*) FROM bench.asistencia WHERE right(boleta, 4) = '0019'"; FUNCION="$MEJOR"
plan "4c. LIKE con comodín al principio" \
     "SELECT count(*) FROM bench.asistencia WHERE boleta LIKE '%630019'"; COMODIN="$MEJOR"

plan "4d. caso intermedio: igualdad solo en fecha (columna no inicial)" \
     "SELECT id_asistencia, boleta, hora_llegada FROM bench.asistencia WHERE fecha = DATE '2026-10-01'"; IGUALDAD_FECHA="$MEJOR"
echo "   (aquí el gestor SÍ usa el índice, pero recorriéndolo completo: el índice está ordenado por boleta y dentro de cada boleta por fecha,"
echo "    así que las fechas iguales están dispersas por todo el índice. Con la boleta fija leyó ~187 páginas; recorrer todo el índice, más de mil.)"

echo; echo "══ 5. El costo del índice"
P -At <<'SQL'
SELECT 'tabla:  ' || pg_size_pretty(pg_relation_size('bench.asistencia'));
SELECT 'índice: ' || pg_size_pretty(pg_relation_size('bench.ix_asistencia_boleta_fecha')) || '  ('
       || round(100.0 * pg_relation_size('bench.ix_asistencia_boleta_fecha') / pg_relation_size('bench.asistencia')) || ' % del tamaño de la tabla)';
-- dos tablas gemelas, ambas con su llave primaria; solo una tiene además el índice (boleta, fecha)
CREATE TABLE bench.ins_sin_indice (LIKE bench.asistencia INCLUDING DEFAULTS);
CREATE TABLE bench.ins_con_indice (LIKE bench.asistencia INCLUDING DEFAULTS);
ALTER TABLE bench.ins_sin_indice ADD PRIMARY KEY (id_asistencia);
ALTER TABLE bench.ins_con_indice ADD PRIMARY KEY (id_asistencia);
CREATE INDEX ix_ins_con_indice ON bench.ins_con_indice (boleta, fecha);
SQL
for t in ins_sin_indice ins_con_indice ins_sin_indice ins_con_indice; do
    P -At -c "TRUNCATE bench.$t" >/dev/null
    ms="$(P -At -c "EXPLAIN (ANALYZE) INSERT INTO bench.$t (id_asistencia,boleta,id_seleccion,num_actividad,fecha,hora_llegada,presente) SELECT id_asistencia,boleta,id_seleccion,num_actividad,fecha,hora_llegada,presente FROM bench.asistencia ORDER BY id_asistencia LIMIT 100000" | grep -o 'Execution Time: [0-9.]*' | awk '{print $3}')"
    echo "   INSERT de 100 000 renglones en bench.$t: $ms ms"
    eval "T_$t=\$ms"
done
echo "   (se repitió cada uno dos veces; la segunda ya con la tabla y el caché en calor)"
echo "   → el índice encarece el INSERT masivo $(awk -v a="$T_ins_sin_indice" -v b="$T_ins_con_indice" 'BEGIN{printf "%.1f", b/a}') veces (última pareja de corridas)"
P -c "DROP TABLE bench.ins_sin_indice, bench.ins_con_indice"
echo; echo "Listo. El índice ix_asistencia_boleta_fecha queda en bench.asistencia."
