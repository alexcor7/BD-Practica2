-- Formulación alternativa de la consulta 21-tabla-derivada-tasa-autorizacion: debe devolver exactamente las mismas filas.
SELECT id_seleccion, count(*) AS solicitudes, count(*) FILTER (WHERE estado = 'autorizada') AS autorizadas,
       round(100.0 * count(*) FILTER (WHERE estado = 'autorizada') / count(*), 1) AS pct_autorizadas
FROM solicitud_justificante
GROUP BY id_seleccion
ORDER BY pct_autorizadas DESC, id_seleccion;
