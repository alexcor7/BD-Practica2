-- PREGUNTA: ¿Qué selecciones han tenido actividades de TODOS los tipos (entrenamiento, partido y competencia)?
-- OPERADORES: ÷  — la pregunta con «todos». Dividendo: pares (selección, tipo) que existen; divisor: los tipos que deben cubrirse.
-- ALGEBRA:
--   T = π tipo_actividad ( σ tipo_actividad ≠ 'otro' ( actividad_deportiva ) )
--   π id_seleccion, tipo_actividad ( σ tipo_actividad ≠ 'otro' ( actividad_deportiva ) ) ÷ T
-- RELAX:
--   (pi id_seleccion, tipo_actividad (sigma tipo_actividad != 'otro' (actividad_deportiva))) / (pi tipo_actividad (sigma tipo_actividad != 'otro' (actividad_deportiva)))
SELECT DISTINCT s.id_seleccion
FROM (SELECT DISTINCT id_seleccion FROM actividad_deportiva WHERE tipo_actividad <> 'otro') s
WHERE NOT EXISTS (                                   -- no existe un tipo del divisor...
        SELECT t.tipo_actividad FROM (SELECT DISTINCT tipo_actividad FROM actividad_deportiva WHERE tipo_actividad <> 'otro') t
        WHERE NOT EXISTS (                           -- ...que la selección no tenga
                SELECT 1 FROM actividad_deportiva a
                WHERE a.id_seleccion = s.id_seleccion AND a.tipo_actividad = t.tipo_actividad));
