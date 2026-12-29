-- Formulación alternativa de la consulta 22-correlacionada-exists-competencia: debe devolver exactamente las mismas filas.
SELECT DISTINCT e.boleta, e.nombre, e.apellido_paterno
FROM estudiante e
JOIN solicitud_justificante s ON s.boleta = e.boleta
JOIN actividad_deportiva a    ON a.id_seleccion = s.id_seleccion AND a.num_actividad = s.num_actividad
WHERE s.estado = 'autorizada' AND a.tipo_actividad = 'competencia'
ORDER BY e.boleta;
