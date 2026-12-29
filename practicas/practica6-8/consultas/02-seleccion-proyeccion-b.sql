-- PREGUNTA: ¿Qué exámenes médicos vencen antes del 31 de diciembre de 2026?
-- OPERADORES: σ con dos condiciones (∧) y π; las fechas se comparan como texto ISO
-- ALGEBRA:
--   π boleta, num_oficio, fecha_vencimiento ( σ tipo_documento = 'examen' ∧ fecha_vencimiento < '2026-12-31' ( documento_medico ) )
-- RELAX:
--   pi boleta, num_oficio, fecha_vencimiento (sigma tipo_documento = 'examen' and fecha_vencimiento < '2026-12-31' (documento_medico))
SELECT DISTINCT boleta, num_oficio, fecha_vencimiento
FROM documento_medico
WHERE tipo_documento = 'examen' AND fecha_vencimiento < DATE '2026-12-31';
