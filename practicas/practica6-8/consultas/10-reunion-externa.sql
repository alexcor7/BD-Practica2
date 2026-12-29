-- PREGUNTA: Todos los estudiantes con el folio de sus solicitudes, incluidos los que no tienen ninguna
-- OPERADORES: ⟕ (reunión externa izquierda). La reunión natural de las mismas relaciones PIERDE a los estudiantes sin solicitud;
--             la externa los conserva con id_solicitud = null.
-- ALGEBRA:
--   A = π boleta, nombre, apellido_paterno ( estudiante )
--   B = π id_solicitud, boleta ( solicitud_justificante )
--   A ⟕ B        (natural, por boleta)
-- RELAX:
--   (pi boleta, nombre, apellido_paterno (estudiante)) left outer join (pi id_solicitud, boleta (solicitud_justificante))
SELECT DISTINCT a.boleta, a.nombre, a.apellido_paterno, b.id_solicitud
FROM (SELECT DISTINCT boleta, nombre, apellido_paterno FROM estudiante) a
LEFT JOIN (SELECT DISTINCT id_solicitud, boleta FROM solicitud_justificante) b USING (boleta);
