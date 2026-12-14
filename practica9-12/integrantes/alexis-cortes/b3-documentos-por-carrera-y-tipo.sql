SELECT e.carrera, d.tipo_documento, count(*) AS documentos
FROM documento_medico d
JOIN estudiante e USING (boleta)
GROUP BY e.carrera, d.tipo_documento
ORDER BY e.carrera, d.tipo_documento;
