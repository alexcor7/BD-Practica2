-- PREGUNTA: ¿Cuántas solicitudes de justificante ha habido por tipo de actividad?
-- OPERADORES: γ sobre el resultado de una reunión natural (primero se une, después se agrupa)
-- ALGEBRA:
--   γ tipo_actividad ; count(id_solicitud) → solicitudes ( solicitud_justificante ⨝ actividad_deportiva )
-- RELAX:
--   gamma tipo_actividad; count(id_solicitud) -> solicitudes (solicitud_justificante natural join actividad_deportiva)
SELECT a.tipo_actividad, count(s.id_solicitud) AS solicitudes
FROM solicitud_justificante s
NATURAL JOIN actividad_deportiva a
GROUP BY a.tipo_actividad;
