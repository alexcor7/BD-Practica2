-- PREGUNTA: ¿Qué entrenadores dirigen una selección en la que hubo solicitudes rechazadas?
-- OPERADORES: σ, π y dos ⨝ naturales encadenadas; antes de unir con la persona se renombra id_personal → id_entrenador para que la reunión natural use esa columna
-- ALGEBRA:
--   R = π id_seleccion ( σ estado = 'rechazada' ( solicitud_justificante ) )
--   P = ρ id_entrenador ← id_personal ( π id_personal, nombre ( personal_deportivo ) )
--   π id_entrenador, nombre ( ( R ⨝ π id_seleccion, id_entrenador ( seleccion ) ) ⨝ P )
-- RELAX:
--   pi id_entrenador, nombre (((pi id_seleccion (sigma estado = 'rechazada' (solicitud_justificante))) natural join (pi id_seleccion, id_entrenador (seleccion))) natural join (rho id_entrenador <- id_personal (pi id_personal, nombre (personal_deportivo))))
SELECT DISTINCT s.id_entrenador, p.nombre
FROM (SELECT DISTINCT id_seleccion FROM solicitud_justificante WHERE estado = 'rechazada') r
JOIN (SELECT DISTINCT id_seleccion, id_entrenador FROM seleccion) s USING (id_seleccion)
JOIN (SELECT DISTINCT id_personal AS id_entrenador, nombre FROM personal_deportivo) p USING (id_entrenador);
