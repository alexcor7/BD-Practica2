-- PREGUNTA: ¿Qué selecciones tienen más de 25 estudiantes activos?
-- TEMA: Agrupación: GROUP BY y HAVING
-- COMPRUEBA: WHERE (fecha_baja IS NULL) filtra renglones ANTES de agrupar; HAVING filtra grupos DESPUÉS de contar. Se comprobó contra la tabla seleccion_resumen, que mantiene el disparador de la migración 010: el conteo hecho con GROUP BY y el dato derivado coinciden.
SELECT id_seleccion, count(*) AS activos
FROM estudiante
WHERE fecha_baja IS NULL
GROUP BY id_seleccion
HAVING count(*) > 25
ORDER BY activos DESC, id_seleccion;
