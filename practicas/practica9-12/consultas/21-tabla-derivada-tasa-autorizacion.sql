-- PREGUNTA: ¿Qué porcentaje de las solicitudes de cada selección se autoriza?
-- TEMA: Subconsultas en FROM
-- COMPRUEBA: Dos tablas derivadas (todas y solo las autorizadas) se unen por selección. Es un LEFT JOIN a propósito: con una reunión interna, una selección sin ninguna autorizada desaparecería del reporte en lugar de aparecer con 0 %. Con los datos actuales las 14 selecciones tienen autorizadas, así que interna y externa darían las mismas 14 filas: el LEFT JOIN protege al reporte cuando una selección nueva todavía no tenga ninguna. Se comprobó con una sola pasada usando FILTER; los totales deben sumar 600 y 326.
SELECT t.id_seleccion, t.solicitudes, coalesce(a.autorizadas, 0) AS autorizadas,
       round(100.0 * coalesce(a.autorizadas, 0) / t.solicitudes, 1) AS pct_autorizadas
FROM (SELECT id_seleccion, count(*) AS solicitudes FROM solicitud_justificante GROUP BY id_seleccion) t
LEFT JOIN (SELECT id_seleccion, count(*) AS autorizadas FROM solicitud_justificante WHERE estado = 'autorizada' GROUP BY id_seleccion) a
       ON a.id_seleccion = t.id_seleccion
ORDER BY pct_autorizadas DESC, t.id_seleccion;
