-- Proyecto asignado (Sismos): las tres consultas del documento consultas-algebra.md
-- Base: datawarehouse (contenedor seismic-data-visualization-system-db-1 del fork)
-- Uso: docker exec -i seismic-data-visualization-system-db-1 psql -U postgres -d datawarehouse < consultas.sql

\echo '== Q1: entidades con mas de 5 millones de habitantes (sismo.php, zonas pobladas)'
SELECT nom_ent, pobtot
FROM dim_zonas
WHERE pobtot > 5000000
ORDER BY pobtot DESC;

\echo '== Q2: sismos de magnitud >= 7 en 2017 (sismo.php, consulta de sismos)'
SELECT ds.id_sismo, ds.latitud, ds.longitud, ds.magnitud, dt.fecha, ds.profundidad, ds.referencia_de_localizacion
FROM dim_sismos ds
JOIN dim_tiempo dt ON ds.id_sismo = dt.id_tiempo
WHERE ds.magnitud >= 7 AND dt.anio = 2017
ORDER BY ds.magnitud DESC;

\echo '== Q3: poblacion afectada por entidad en sismos de magnitud >= 7 (datos_sismicos.php, poblacion en riesgo + filtro magnitud_min)'
SELECT z.nom_ent, SUM(f.poblacion_afectada) AS poblacion_riesgo
FROM dim_sismos s
JOIN fact_impacto_sismos_imputed f ON s.id_sismo = f.id_sismo
JOIN dim_zonas z ON f.id_zonas = z.id_zonas
WHERE s.magnitud >= 7
GROUP BY z.nom_ent
ORDER BY poblacion_riesgo DESC;
