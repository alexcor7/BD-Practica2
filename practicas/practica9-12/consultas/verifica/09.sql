-- Formulación alternativa de la consulta 09-agrupacion-carrera-promedio: debe devolver exactamente las mismas filas.
SELECT carrera, estudiantes, promedio_medio
FROM (SELECT carrera, count(*) AS estudiantes, round(avg(promedio), 2) AS promedio_medio, avg(promedio) AS media
      FROM estudiante WHERE fecha_baja IS NULL GROUP BY carrera) t
WHERE estudiantes > 50 AND media >= 8.0
ORDER BY promedio_medio DESC;
