-- Formulación alternativa de la consulta 15-conjuntos-union-revision: debe devolver exactamente las mismas filas.
SELECT DISTINCT boleta, motivo FROM (
    SELECT boleta, 'documento médico vencido' AS motivo FROM documento_medico WHERE fecha_vencimiento < DATE '2026-12-01'
    UNION ALL
    SELECT boleta, 'más de un adeudo' FROM estudiante WHERE adeudos > 1 AND fecha_baja IS NULL) t
ORDER BY boleta, motivo;
