-- Formulación alternativa de la consulta 25-analitica-with-ranking: debe devolver exactamente las mismas filas.
SELECT e.id_seleccion,
       (SELECT count(*) + 1 FROM estudiante x WHERE x.fecha_baja IS NULL AND x.id_seleccion = e.id_seleccion AND x.promedio > e.promedio) AS lugar,
       e.boleta, e.nombre, e.apellido_paterno, e.promedio
FROM estudiante e
WHERE e.fecha_baja IS NULL
  AND (SELECT count(*) + 1 FROM estudiante x WHERE x.fecha_baja IS NULL AND x.id_seleccion = e.id_seleccion AND x.promedio > e.promedio) <= 3
ORDER BY e.id_seleccion, lugar, e.boleta;
