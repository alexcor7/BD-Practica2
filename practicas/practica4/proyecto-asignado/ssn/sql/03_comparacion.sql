-- Ejercicio 1.7 (2) - Comparar lo cargado (ssn_catalogo) con el almacen del fork. Solo lectura.
-- Uso: psql -d almacen -f sql/03_comparacion.sql > salida_comparacion.txt
\echo '== Totales'
SELECT (SELECT count(*) FROM ssn_catalogo)          AS ssn_cargados,
       (SELECT count(*) FROM ssn_rechazo)           AS ssn_rechazados,
       (SELECT count(*) FROM dim_sismos)            AS almacen_dim_sismos,
       (SELECT count(*) FROM fact_impacto_sismos_imputed) AS almacen_hechos;
\echo '== Periodo'
SELECT min(fecha_utc) AS ssn_desde, max(fecha_utc) AS ssn_hasta,
       (SELECT min(fecha) FROM dim_tiempo) AS alm_desde, (SELECT max(fecha) FROM dim_tiempo) AS alm_hasta
FROM ssn_catalogo;
\echo '== Calidad del SSN (candidatos a "corte" o "problema de carga")'
SELECT count(*) FILTER (WHERE magnitud IS NULL)     AS sin_magnitud,
       count(*) FILTER (WHERE profundidad IS NULL)  AS sin_profundidad,
       count(*) FILTER (WHERE magnitud NOT BETWEEN 0 AND 10) AS magnitud_fuera_rango,
       count(*) FILTER (WHERE profundidad < 0)      AS profundidad_negativa,
       count(*) FILTER (WHERE latitud NOT BETWEEN 5 AND 40 OR longitud NOT BETWEEN -125 AND -80) AS fuera_de_region,
       count(*) FILTER (WHERE estatus IS DISTINCT FROM 'revisado') AS no_revisados
FROM ssn_catalogo;
SELECT estatus, count(*) FROM ssn_catalogo GROUP BY 1 ORDER BY 2 DESC;
\echo '== Por anio: SSN vs almacen (diferencia = SSN - almacen)'
SELECT COALESCE(s.anio, a.anio) AS anio, COALESCE(s.n,0) AS ssn, COALESCE(a.n,0) AS almacen,
       COALESCE(s.n,0) - COALESCE(a.n,0) AS diferencia
FROM (SELECT extract(year FROM fecha_utc)::int anio, count(*) n FROM ssn_catalogo GROUP BY 1) s
FULL JOIN (SELECT anio, count(*) n FROM dim_tiempo GROUP BY 1) a USING (anio)
ORDER BY anio;
\echo '== Eventos del SSN que no estan en el almacen (misma fecha UTC y hora UTC)'
SELECT count(*) AS ssn_sin_par_en_almacen
FROM ssn_catalogo c
WHERE NOT EXISTS (SELECT 1 FROM dim_tiempo t WHERE t.fecha = c.fecha_utc AND t.hora_utc = c.hora_utc);
\echo '== Magnitud minima por decada (el catalogo antiguo solo registra sismos grandes)'
SELECT (extract(year FROM fecha_utc)::int/10)*10 AS decada, min(magnitud), count(*) FROM ssn_catalogo GROUP BY 1 ORDER BY 1;
