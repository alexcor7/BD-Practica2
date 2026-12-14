-- Formulación alternativa de la consulta 11-reunion-interna-justificantes: debe devolver exactamente las mismas filas.
SELECT j.id_justificante, e.boleta, e.nombre || ' ' || e.apellido_paterno, j.fecha_caducidad
FROM justificante j, solicitud_justificante s, estudiante e
WHERE s.id_solicitud = j.id_solicitud AND e.boleta = s.boleta AND j.estado = 'vigente'
ORDER BY j.fecha_caducidad DESC, j.id_justificante;
