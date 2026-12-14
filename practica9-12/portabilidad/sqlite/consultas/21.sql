-- Consulta 21 (tablas derivadas, LEFT JOIN, ROUND). Cambio respecto de PostgreSQL: NINGUNO en la sintaxis (ROUND(x, 1) existe en ambos).
-- Diferencia de comportamiento: 100.0 * entero / entero es real en ambos; PostgreSQL devuelve NUMERIC exacto y SQLite REAL (coma flotante).
SELECT t.id_seleccion, t.solicitudes, coalesce(a.autorizadas, 0) AS autorizadas,
       round(100.0 * coalesce(a.autorizadas, 0) / t.solicitudes, 1) AS pct_autorizadas
FROM (SELECT id_seleccion, count(*) AS solicitudes FROM solicitud_justificante GROUP BY id_seleccion) t
LEFT JOIN (SELECT id_seleccion, count(*) AS autorizadas FROM solicitud_justificante WHERE estado = 'autorizada' GROUP BY id_seleccion) a
       ON a.id_seleccion = t.id_seleccion
ORDER BY pct_autorizadas DESC, t.id_seleccion;
