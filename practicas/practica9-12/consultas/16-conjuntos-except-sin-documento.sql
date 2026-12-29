-- PREGUNTA: ¿Qué estudiantes con solicitud autorizada no tenían ningún documento médico vigente al 1 de diciembre de 2026?
-- TEMA: Operaciones de conjuntos: EXCEPT
-- COMPRUEBA: A EXCEPT B deja lo de A que no está en B, sin duplicados. Se comprobó con NOT EXISTS (la misma idea escrita como subconsulta) y verificando a mano en un caso que el estudiante devuelto no tiene ningún documento cuyo periodo cubra esa fecha.
SELECT boleta FROM solicitud_justificante WHERE estado = 'autorizada'
EXCEPT
SELECT boleta FROM documento_medico
WHERE fecha_emision <= DATE '2026-12-01' AND fecha_vencimiento >= DATE '2026-12-01'
ORDER BY boleta;
