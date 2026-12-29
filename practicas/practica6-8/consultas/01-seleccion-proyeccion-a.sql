-- PREGUNTA: ¿Qué estudiantes de ISC tienen promedio de 8.5 o más?
-- OPERADORES: σ (filtra renglones) compuesta con π (elige columnas)
-- ALGEBRA:
--   π boleta, nombre, apellido_paterno, promedio ( σ carrera = 'ISC' ∧ promedio >= 8.5 ( estudiante ) )
-- RELAX:
--   pi boleta, nombre, apellido_paterno, promedio (sigma carrera = 'ISC' and promedio >= 8.5 (estudiante))
SELECT DISTINCT boleta, nombre, apellido_paterno, promedio
FROM estudiante
WHERE carrera = 'ISC' AND promedio >= 8.5;
