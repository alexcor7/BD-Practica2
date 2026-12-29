-- PREGUNTA: Para cada selección, ¿cuántos estudiantes tiene?, incluidas las selecciones que todavía no tienen ninguno
-- OPERADORES: ⟕ (reunión externa) sobre el resultado de γ; la reunión natural perdería las selecciones sin estudiantes, la externa las deja con n_estudiantes = null
-- ALGEBRA:
--   S = π id_seleccion, nombre ( seleccion )
--   C = γ id_seleccion ; count(boleta) → n_estudiantes ( estudiante )
--   S ⟕ C        (natural, por id_seleccion)
-- RELAX:
--   (pi id_seleccion, nombre (seleccion)) left outer join (gamma id_seleccion; count(boleta) -> n_estudiantes (estudiante))
SELECT DISTINCT s.id_seleccion, s.nombre, c.n_estudiantes
FROM (SELECT DISTINCT id_seleccion, nombre FROM seleccion) s
LEFT JOIN (SELECT id_seleccion, count(boleta) AS n_estudiantes FROM estudiante GROUP BY id_seleccion) c USING (id_seleccion);
