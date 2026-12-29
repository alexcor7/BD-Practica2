-- PREGUNTA: ¿Cuántas solicitudes se hicieron cada mes y cuántas van acumuladas?
-- TEMA: Analítica: SUM() OVER (acumulado)
-- COMPRUEBA: Con ORDER BY dentro de OVER la suma es acumulada hasta el renglón actual; con OVER () vacío es el total de todos. Se comprobó con subconsultas escalares que recalculan cada acumulado, y el último acumulado debe ser 600 (el total de solicitudes).
WITH por_mes AS (
    SELECT date_trunc('month', fecha_solicitud)::date AS mes, count(*) AS solicitudes
    FROM solicitud_justificante
    GROUP BY 1
)
SELECT mes, solicitudes,
       sum(solicitudes) OVER (ORDER BY mes) AS acumuladas,
       round(100.0 * solicitudes / sum(solicitudes) OVER (), 1) AS pct_del_total
FROM por_mes
ORDER BY mes;
