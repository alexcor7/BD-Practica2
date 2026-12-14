-- Formulación alternativa de la consulta 24-correlacionada-todos-competencias: debe devolver exactamente las mismas filas.
SELECT e.boleta, e.nombre, e.apellido_paterno, e.id_seleccion
FROM estudiante e
WHERE (SELECT count(*) FROM solicitud_justificante s
       JOIN actividad_deportiva a ON a.id_seleccion = s.id_seleccion AND a.num_actividad = s.num_actividad
       WHERE s.boleta = e.boleta AND a.tipo_actividad = 'competencia')
    = (SELECT count(*) FROM actividad_deportiva a WHERE a.id_seleccion = e.id_seleccion AND a.tipo_actividad = 'competencia')
ORDER BY e.boleta;
