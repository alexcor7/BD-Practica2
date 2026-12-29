-- PREGUNTA: ¿Cuántos estudiantes activos hay, cuántos tienen apellido materno, y cuáles son su promedio medio, mínimo y máximo y el total de adeudos?
-- TEMA: Funciones agregadas
-- COMPRUEBA: COUNT(*) cuenta renglones y COUNT(columna) solo los no nulos: por eso las dos primeras cifras difieren en los 27 estudiantes sin apellido materno. AVG ignora nulos (aquí no hay promedios nulos). Se recalculó cada cifra por separado con subconsultas (el promedio como SUM/COUNT, el mínimo y el máximo con ORDER BY ... LIMIT 1).
SELECT count(*)                  AS estudiantes,
       count(apellido_materno)    AS con_apellido_materno,
       count(DISTINCT carrera)    AS carreras,
       round(avg(promedio), 2)    AS promedio_medio,
       min(promedio)              AS promedio_min,
       max(promedio)              AS promedio_max,
       sum(adeudos)               AS adeudos_total
FROM estudiante
WHERE fecha_baja IS NULL;
