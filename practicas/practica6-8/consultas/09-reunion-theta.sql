-- PREGUNTA: ¿Qué estudiantes tuvieron una evaluación de beca posterior con un promedio MÁS BAJO que una anterior?
-- OPERADORES: ⨝θ con la propia relación (autorreunión) y una condición de desigualdad: no es una reunión natural ni de igualdad pura
-- ALGEBRA:
--   E1 = π boleta, num_evaluacion, promedio ( evaluacion_beca )
--   E2 = ρ b2 ← boleta, n2 ← num_evaluacion, p2 ← promedio ( E1 )
--   π boleta, num_evaluacion, promedio, n2, p2 ( E1 ⨝ boleta = b2 ∧ num_evaluacion < n2 ∧ promedio > p2 ( E2 ) )
-- RELAX:
--   pi boleta, num_evaluacion, promedio, n2, p2 ((pi boleta, num_evaluacion, promedio (evaluacion_beca)) join boleta = b2 and num_evaluacion < n2 and promedio > p2 (rho b2 <- boleta, n2 <- num_evaluacion, p2 <- promedio (pi boleta, num_evaluacion, promedio (evaluacion_beca))))
SELECT DISTINCT e1.boleta, e1.num_evaluacion, e1.promedio, e2.num_evaluacion AS n2, e2.promedio AS p2
FROM (SELECT DISTINCT boleta, num_evaluacion, promedio FROM evaluacion_beca) e1
JOIN (SELECT DISTINCT boleta AS b2, num_evaluacion, promedio FROM evaluacion_beca) e2
  ON e1.boleta = e2.b2 AND e1.num_evaluacion < e2.num_evaluacion AND e1.promedio > e2.promedio;
