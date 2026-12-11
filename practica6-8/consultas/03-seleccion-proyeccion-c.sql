-- PREGUNTA: ¿Qué solicitudes de justificante fueron rechazadas y con qué motivo?
-- OPERADORES: σ y π (la proyección va DESPUÉS de la selección: no se puede filtrar por una columna ya descartada)
-- ALGEBRA:
--   π id_solicitud, boleta, motivo ( σ estado = 'rechazada' ( solicitud_justificante ) )
-- RELAX:
--   pi id_solicitud, boleta, motivo (sigma estado = 'rechazada' (solicitud_justificante))
SELECT DISTINCT id_solicitud, boleta, motivo
FROM solicitud_justificante
WHERE estado = 'rechazada';
