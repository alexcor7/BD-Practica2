-- PREGUNTA: ¿Qué estudiantes nunca han pedido un justificante?
-- CALCULO:  ¬∃ → NOT EXISTS
SELECT e.boleta, e.nombre, e.carrera
FROM estudiante e
WHERE NOT EXISTS (SELECT 1 FROM solicitud_justificante s WHERE s.boleta = e.boleta);
