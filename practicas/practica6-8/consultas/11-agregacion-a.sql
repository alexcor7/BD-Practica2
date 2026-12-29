-- PREGUNTA: ¿Cuántos estudiantes tiene cada selección y cuál es su mejor promedio?
-- OPERADORES: γ con agrupación por id_seleccion y dos funciones de agregación (count, max)
-- ALGEBRA:
--   γ id_seleccion ; count(boleta) → n_estudiantes, max(promedio) → mejor_promedio ( estudiante )
-- RELAX:
--   gamma id_seleccion; count(boleta) -> n_estudiantes, max(promedio) -> mejor_promedio (estudiante)
SELECT id_seleccion, count(boleta) AS n_estudiantes, max(promedio) AS mejor_promedio
FROM estudiante
GROUP BY id_seleccion;
