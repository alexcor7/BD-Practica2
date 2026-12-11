-- PREGUNTA: ¿Qué actividades corresponden a la selección de cada estudiante?  (se muestra por qué el × casi nunca se usa solo)
-- OPERADORES: ×  seguido de σ; el producto solo, estudiante × actividad, tiene |estudiante|·|actividad| renglones, casi todos absurdos
--             (un estudiante emparejado con actividades de otras selecciones). Con la σ que ata las selecciones, × + σ = reunión.
-- ALGEBRA:
--   A = ρ a_sel ← id_seleccion ( π id_seleccion, num_actividad ( actividad_deportiva ) )
--   π boleta, num_actividad ( σ id_seleccion = a_sel ( π boleta, id_seleccion ( estudiante ) × A ) )
-- RELAX:
--   pi boleta, num_actividad (sigma id_seleccion = a_sel ((pi boleta, id_seleccion (estudiante)) cross join (rho a_sel <- id_seleccion (pi id_seleccion, num_actividad (actividad_deportiva)))))
SELECT DISTINCT e.boleta, a.num_actividad
FROM (SELECT DISTINCT boleta, id_seleccion FROM estudiante) e
CROSS JOIN (SELECT DISTINCT id_seleccion AS a_sel, num_actividad FROM actividad_deportiva) a
WHERE e.id_seleccion = a.a_sel;
