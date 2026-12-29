-- Formulación alternativa de la consulta 05-condiciones-fechas-pendientes: debe devolver exactamente las mismas filas.
SELECT s.id_solicitud, s.boleta, a.tipo_actividad, a.fecha
FROM solicitud_justificante s
JOIN actividad_deportiva a ON a.id_seleccion = s.id_seleccion AND a.num_actividad = s.num_actividad
WHERE a.fecha >= DATE '2026-11-01' AND a.fecha <= DATE '2026-11-30'
  AND (a.tipo_actividad = 'partido' OR a.tipo_actividad = 'competencia')
  AND s.estado = 'pendiente'
ORDER BY a.fecha, s.id_solicitud;
