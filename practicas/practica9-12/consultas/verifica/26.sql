-- Formulación alternativa de la consulta 26-analitica-acumulado-mensual: debe devolver exactamente las mismas filas.
WITH por_mes AS (
    SELECT date_trunc('month', fecha_solicitud)::date AS mes, count(*) AS solicitudes
    FROM solicitud_justificante
    GROUP BY 1
)
SELECT m.mes, m.solicitudes,
       (SELECT sum(x.solicitudes) FROM por_mes x WHERE x.mes <= m.mes) AS acumuladas,
       round(100.0 * m.solicitudes / (SELECT sum(solicitudes) FROM por_mes), 1) AS pct_del_total
FROM por_mes m
ORDER BY m.mes;
