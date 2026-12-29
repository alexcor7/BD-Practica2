-- Formulación alternativa de la consulta 19-subconsulta-all-promedio: debe devolver exactamente las mismas filas.
SELECT e.boleta, e.nombre, e.apellido_paterno, e.id_seleccion, e.promedio
FROM estudiante e
WHERE e.id_seleccion <> 3
  AND e.promedio > (SELECT max(promedio) FROM estudiante WHERE id_seleccion = 3)
ORDER BY e.promedio DESC, e.boleta;
