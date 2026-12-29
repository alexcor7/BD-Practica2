-- Consulta 26 (WITH + funciones de ventana). Cambios respecto de PostgreSQL:
--   1) date_trunc('month', fecha)::date  →  strftime('%Y-%m-01', fecha). date_trunc y el operador :: son extensiones de PostgreSQL; el estándar es CAST(... AS DATE).
--   2) El resto (WITH, SUM() OVER (ORDER BY ...), SUM() OVER ()) es estándar y SQLite lo acepta desde la versión 3.25.
WITH por_mes AS (
    SELECT strftime('%Y-%m-01', fecha_solicitud) AS mes, count(*) AS solicitudes
    FROM solicitud_justificante
    GROUP BY 1
)
SELECT mes, solicitudes,
       sum(solicitudes) OVER (ORDER BY mes) AS acumuladas,
       round(100.0 * solicitudes / sum(solicitudes) OVER (), 1) AS pct_del_total
FROM por_mes
ORDER BY mes;
