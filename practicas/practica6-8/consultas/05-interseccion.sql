-- PREGUNTA: ¿Qué estudiantes con promedio de 8.5 o más tienen un examen médico registrado?
-- OPERADORES: ∩ (se podría escribir con una reunión; la intersección exige compatibilidad de unión y devuelve solo la clave)
-- ALGEBRA:
--   A = π boleta ( σ promedio >= 8.5 ( estudiante ) )
--   B = π boleta ( σ tipo_documento = 'examen' ( documento_medico ) )
--   A ∩ B        (equivale a A − (A − B))
-- RELAX:
--   (pi boleta (sigma promedio >= 8.5 (estudiante))) intersect (pi boleta (sigma tipo_documento = 'examen' (documento_medico)))
SELECT boleta FROM estudiante WHERE promedio >= 8.5
INTERSECT
SELECT boleta FROM documento_medico WHERE tipo_documento = 'examen';
