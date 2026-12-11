-- PREGUNTA: ¿Qué selecciones tienen estudiantes de TODAS las carreras que hay en la base?
-- OPERADORES: ÷  (el divisor son las carreras que existen; el dividendo, los pares selección–carrera que se dan)
-- ALGEBRA:
--   C = π carrera ( estudiante )
--   π id_seleccion, carrera ( estudiante ) ÷ C
-- RELAX:
--   (pi id_seleccion, carrera (estudiante)) / (pi carrera (estudiante))
SELECT DISTINCT s.id_seleccion
FROM (SELECT DISTINCT id_seleccion FROM estudiante) s
WHERE NOT EXISTS (
        SELECT c.carrera FROM (SELECT DISTINCT carrera FROM estudiante) c
        WHERE NOT EXISTS (SELECT 1 FROM estudiante e WHERE e.id_seleccion = s.id_seleccion AND e.carrera = c.carrera));
