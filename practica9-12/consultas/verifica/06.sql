-- Formulación alternativa de la consulta 06-agregadas-estudiantes: debe devolver exactamente las mismas filas.
SELECT (SELECT count(*) FROM estudiante WHERE fecha_baja IS NULL),
       (SELECT count(*) FROM estudiante WHERE fecha_baja IS NULL AND apellido_materno IS NOT NULL),
       (SELECT count(*) FROM (SELECT DISTINCT carrera FROM estudiante WHERE fecha_baja IS NULL) c),
       (SELECT round(sum(promedio) / count(promedio), 2) FROM estudiante WHERE fecha_baja IS NULL),
       (SELECT promedio FROM estudiante WHERE fecha_baja IS NULL ORDER BY promedio ASC  LIMIT 1),
       (SELECT promedio FROM estudiante WHERE fecha_baja IS NULL ORDER BY promedio DESC LIMIT 1),
       (SELECT sum(adeudos) FROM estudiante WHERE fecha_baja IS NULL);
