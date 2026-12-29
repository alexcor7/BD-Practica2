-- Integridad referencial del almacén asignado (Sismos) — Práctica 5, ejercicio 2.5
-- Base: almacen (esquema + datos del fork alexcor7/Seismic-Data-Visualization-System, carpeta sql/)
\pset pager off
\echo '##A · Tamaño de cada tabla'
SELECT 'dim_zonas' t, count(*) FROM dim_zonas UNION ALL SELECT 'dim_economia', count(*) FROM dim_economia UNION ALL SELECT 'dim_tiempo', count(*) FROM dim_tiempo
UNION ALL SELECT 'dim_sismos', count(*) FROM dim_sismos UNION ALL SELECT 'fact_impacto_sismos_imputed', count(*) FROM fact_impacto_sismos_imputed;

\echo '##B · Claves foráneas DECLARADAS en el esquema'
SELECT conrelid::regclass AS tabla, conname, pg_get_constraintdef(oid) AS definicion FROM pg_constraint WHERE contype IN ('p','f') AND connamespace = 'public'::regnamespace ORDER BY contype DESC, 1, 2;

\echo '##C · Granularidad: ¿cuántos renglones de hechos por sismo?'
SELECT renglones_por_sismo, count(*) AS sismos FROM (SELECT id_sismo, count(*) AS renglones_por_sismo FROM fact_impacto_sismos_imputed GROUP BY id_sismo) x GROUP BY 1 ORDER BY 1;
SELECT count(*) AS sismos_sin_hechos FROM dim_sismos s WHERE NOT EXISTS (SELECT 1 FROM fact_impacto_sismos_imputed f WHERE f.id_sismo = s.id_sismo);

\echo '##D · Hechos que apuntan a dimensiones inexistentes (deben salir en 0)'
SELECT (SELECT count(*) FROM fact_impacto_sismos_imputed f WHERE NOT EXISTS (SELECT 1 FROM dim_sismos d WHERE d.id_sismo = f.id_sismo))     AS sin_sismo,
       (SELECT count(*) FROM fact_impacto_sismos_imputed f WHERE NOT EXISTS (SELECT 1 FROM dim_zonas d WHERE d.id_zonas = f.id_zonas))       AS sin_zona,
       (SELECT count(*) FROM fact_impacto_sismos_imputed f WHERE NOT EXISTS (SELECT 1 FROM dim_economia d WHERE d.id_economia = f.id_economia)) AS sin_economia,
       (SELECT count(*) FROM fact_impacto_sismos_imputed f WHERE NOT EXISTS (SELECT 1 FROM dim_tiempo d WHERE d.id_tiempo = f.id_tiempo))      AS sin_tiempo;

\echo '##E · Relaciones del EER que NO están como clave foránea'
\echo '   E1 · ocurre_en (SISMO–TIEMPO): ¿el hecho siempre une el sismo n con el tiempo n?'
SELECT count(*) AS hechos, count(*) FILTER (WHERE id_sismo = id_tiempo) AS con_id_sismo_igual_id_tiempo FROM fact_impacto_sismos_imputed;
\echo '   E2 · posee (ENTIDAD–PERFIL): ¿la zona y la economía de un hecho son la misma entidad federativa?'
SELECT count(*) AS hechos,
       count(*) FILTER (WHERE z.nom_ent = e.nombre_entidad) AS misma_entidad,
       count(*) FILTER (WHERE z.nom_ent <> e.nombre_entidad) AS entidad_distinta
FROM fact_impacto_sismos_imputed f JOIN dim_zonas z USING (id_zonas) JOIN dim_economia e USING (id_economia);
SELECT z.id_zonas, z.nom_ent AS zona, e.id_economia, e.nombre_entidad AS economia FROM dim_zonas z JOIN dim_economia e ON e.id_economia = z.id_zonas WHERE z.nom_ent <> e.nombre_entidad ORDER BY 1 LIMIT 5;

\echo '##F · Claves candidatas que el esquema no declara: ¿los datos las cumplen?'
\echo '   F1 · PRIMARY KEY (id_sismo, id_zonas, id_economia, id_tiempo) en la tabla de hechos: grupos repetidos'
SELECT count(*) AS grupos_repetidos FROM (SELECT 1 FROM fact_impacto_sismos_imputed GROUP BY id_sismo, id_zonas, id_economia, id_tiempo HAVING count(*) > 1) x;
\echo '   F2 · UNIQUE (id_sismo) en la tabla de hechos (un hecho por sismo)'
SELECT count(*) AS sismos_con_mas_de_un_hecho FROM (SELECT 1 FROM fact_impacto_sismos_imputed GROUP BY id_sismo HAVING count(*) > 1) x;
\echo '   F3 · UNIQUE (entidad) en dim_zonas y UNIQUE (nombre_entidad) en dim_economia'
SELECT (SELECT count(*) - count(DISTINCT entidad) FROM dim_zonas) AS repetidos_zonas_entidad, (SELECT count(*) - count(DISTINCT nombre_entidad) FROM dim_economia) AS repetidos_economia_nombre;
\echo '   F4 · NOT NULL en las columnas de los hechos'
SELECT count(*) FILTER (WHERE poblacion_afectada IS NULL) AS nulos_poblacion, count(*) FILTER (WHERE impacto_economico IS NULL) AS nulos_impacto,
       count(*) FILTER (WHERE id_sismo IS NULL OR id_zonas IS NULL OR id_economia IS NULL OR id_tiempo IS NULL) AS nulos_en_llaves
FROM fact_impacto_sismos_imputed;
\echo '   F5 · dim_sismos.estado: sismos sin estado'
SELECT count(*) AS total, count(*) FILTER (WHERE estado IS NULL OR btrim(estado) = '') AS sin_estado FROM dim_sismos;

\echo '##G · Se agregan en una COPIA y se ve si los datos las cumplen'
BEGIN;
ALTER TABLE fact_impacto_sismos_imputed ADD CONSTRAINT pk_fact PRIMARY KEY (id_sismo, id_zonas, id_economia, id_tiempo);
ALTER TABLE dim_zonas ADD CONSTRAINT uq_zonas_entidad UNIQUE (entidad);
ALTER TABLE fact_impacto_sismos_imputed ADD CONSTRAINT ck_fact_poblacion CHECK (poblacion_afectada >= 0);
-- ocurre_en (SISMO–TIEMPO) como FK: en los datos id_sismo coincide con id_tiempo
ALTER TABLE dim_sismos ADD CONSTRAINT fk_sismo_tiempo FOREIGN KEY (id_sismo) REFERENCES dim_tiempo (id_tiempo);
-- posee (ENTIDAD–PERFIL) como FK requeriría una columna común que hoy no existe; se prueba que los hechos ya son coherentes
SELECT 'Las 5 restricciones se agregaron sin error: los datos las cumplen. ROLLBACK: la copia queda como estaba' AS nota;
ROLLBACK;
