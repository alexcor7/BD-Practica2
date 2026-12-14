-- Formulación alternativa de la consulta 23-correlacionada-not-exists-actividades: debe devolver exactamente las mismas filas.
SELECT a.id_seleccion, a.num_actividad, a.tipo_actividad, a.fecha
FROM actividad_deportiva a
LEFT JOIN solicitud_justificante s ON s.id_seleccion = a.id_seleccion AND s.num_actividad = a.num_actividad
WHERE s.id_solicitud IS NULL
ORDER BY a.id_seleccion, a.num_actividad;
