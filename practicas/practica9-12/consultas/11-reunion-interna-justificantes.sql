-- PREGUNTA: ¿Qué estudiantes tienen justificantes vigentes y cuándo caducan?
-- TEMA: Reunión interna
-- COMPRUEBA: Cada justificante tiene exactamente una solicitud y cada solicitud un estudiante (claves foráneas NOT NULL), así que la reunión interna no pierde ni multiplica renglones: el resultado tiene tantas filas como justificantes vigentes (302 en la tabla). Se comprobó con la sintaxis antigua (FROM con comas y condiciones en WHERE).
SELECT j.id_justificante, e.boleta, e.nombre || ' ' || e.apellido_paterno AS estudiante, j.fecha_caducidad
FROM justificante j
JOIN solicitud_justificante s ON s.id_solicitud = j.id_solicitud
JOIN estudiante e             ON e.boleta       = s.boleta
WHERE j.estado = 'vigente'
ORDER BY j.fecha_caducidad DESC, j.id_justificante;
