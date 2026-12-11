-- PREGUNTA: ¿Qué tipo de actividad y qué fecha tiene cada solicitud de justificante?
-- OPERADORES: ⨝ natural. solicitud_justificante y actividad_deportiva comparten exactamente (id_seleccion, num_actividad),
--             que es la llave foránea compuesta; una solicitud sin actividad no existiría (integridad referencial).
-- ALGEBRA:
--   π id_solicitud, boleta, tipo_actividad, fecha ( solicitud_justificante ⨝ actividad_deportiva )
-- RELAX:
--   pi id_solicitud, boleta, tipo_actividad, fecha (solicitud_justificante natural join actividad_deportiva)
SELECT DISTINCT s.id_solicitud, s.boleta, a.tipo_actividad, a.fecha
FROM solicitud_justificante s
NATURAL JOIN actividad_deportiva a;
