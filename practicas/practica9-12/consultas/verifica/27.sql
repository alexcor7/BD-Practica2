-- Formulación alternativa de la consulta 27-analitica-lag-evaluaciones: debe devolver exactamente las mismas filas.
SELECT e.boleta, e.num_evaluacion, e.fecha_evaluacion, p.promedio AS promedio_anterior, e.promedio, round(e.promedio - p.promedio, 2)
FROM evaluacion_beca e
JOIN evaluacion_beca p ON p.boleta = e.boleta
 AND p.fecha_evaluacion = (SELECT max(x.fecha_evaluacion) FROM evaluacion_beca x WHERE x.boleta = e.boleta AND x.fecha_evaluacion < e.fecha_evaluacion)
WHERE e.promedio < p.promedio
ORDER BY 6, e.boleta;
