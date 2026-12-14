-- Formulación alternativa de la consulta 20-tabla-derivada-histograma-solicitudes: debe devolver exactamente las mismas filas.
SELECT n_solicitudes, count(DISTINCT boleta)
FROM (SELECT boleta, count(*) OVER (PARTITION BY boleta) AS n_solicitudes FROM solicitud_justificante) t
GROUP BY n_solicitudes
ORDER BY n_solicitudes;
