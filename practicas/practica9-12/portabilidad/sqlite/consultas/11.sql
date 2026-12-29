-- Consulta 11 (reunión de 3 tablas con concatenación). Cambio respecto de PostgreSQL: NINGUNO. || concatena en SQLite igual que en PostgreSQL y en el estándar.
-- (En MySQL y MariaDB esta misma sentencia daría 0 en la columna estudiante, sin error: allí || es el OR lógico, salvo con PIPES_AS_CONCAT.)
SELECT j.id_justificante, e.boleta, e.nombre || ' ' || e.apellido_paterno AS estudiante, j.fecha_caducidad
FROM justificante j
JOIN solicitud_justificante s ON s.id_solicitud = j.id_solicitud
JOIN estudiante e             ON e.boleta       = s.boleta
WHERE j.estado = 'vigente'
ORDER BY j.fecha_caducidad DESC, j.id_justificante;
