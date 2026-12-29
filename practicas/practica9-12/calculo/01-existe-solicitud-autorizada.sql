-- PREGUNTA: ¿Qué estudiantes tienen al menos una solicitud de justificante autorizada?
-- CALCULO:  ∃ → EXISTS
SELECT e.boleta, e.nombre
FROM estudiante e
WHERE EXISTS (SELECT 1 FROM solicitud_justificante s WHERE s.boleta = e.boleta AND s.estado = 'autorizada');
