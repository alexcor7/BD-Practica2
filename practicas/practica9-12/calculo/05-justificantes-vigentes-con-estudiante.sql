-- PREGUNTA: ¿De qué estudiante es cada justificante vigente y cuándo caduca?
-- CALCULO:  dos variables libres (e y j, cada una atada a su relación) y un ∃ que las conecta a través de la solicitud → una reunión
SELECT e.boleta, j.id_justificante, j.fecha_caducidad
FROM justificante j
JOIN solicitud_justificante s ON s.id_solicitud = j.id_solicitud
JOIN estudiante e             ON e.boleta       = s.boleta
WHERE j.estado = 'vigente';
