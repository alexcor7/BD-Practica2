-- PREGUNTA: ¿Qué estudiantes requieren revisión por tener un documento médico vencido al 1 de diciembre de 2026 o más de un adeudo, y por cuál motivo?
-- TEMA: Operaciones de conjuntos: UNION
-- COMPRUEBA: UNION elimina duplicados: un estudiante con dos documentos vencidos aparece una sola vez por motivo, pero uno con documento vencido Y adeudos aparece dos veces (motivos distintos). Se comprobó con UNION ALL más DISTINCT, que es lo que UNION hace por dentro.
SELECT boleta, 'documento médico vencido' AS motivo
FROM documento_medico
WHERE fecha_vencimiento < DATE '2026-12-01'
UNION
SELECT boleta, 'más de un adeudo'
FROM estudiante
WHERE adeudos > 1 AND fecha_baja IS NULL
ORDER BY boleta, motivo;
