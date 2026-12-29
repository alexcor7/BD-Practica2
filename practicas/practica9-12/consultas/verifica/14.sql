-- Formulación alternativa de la consulta 14-reunion-cinco-tablas-rechazos: debe devolver exactamente las mismas filas.
SELECT deporte, entrenador, count(*) AS rechazadas
FROM v_solicitud_detalle
WHERE estado_solicitud = 'rechazada'
GROUP BY deporte, entrenador
ORDER BY rechazadas DESC, deporte, entrenador;
