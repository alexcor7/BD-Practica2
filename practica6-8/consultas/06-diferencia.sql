-- PREGUNTA: ¿Qué estudiantes nunca han pedido un justificante?
-- OPERADORES: −  (la única forma de expresar «no existe»: el álgebra no tiene negación directa)
-- ALGEBRA:
--   π boleta ( estudiante ) − π boleta ( solicitud_justificante )
-- RELAX:
--   (pi boleta (estudiante)) \ (pi boleta (solicitud_justificante))
SELECT boleta FROM estudiante
EXCEPT
SELECT boleta FROM solicitud_justificante;
