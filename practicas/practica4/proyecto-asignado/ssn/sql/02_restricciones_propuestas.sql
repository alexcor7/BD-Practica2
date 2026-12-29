-- Ejercicio 1.7 (3) - Restricciones de dominio que faltan en el almacen.
-- SE PRUEBA EN UNA COPIA:  probar_restricciones.sh (copia dw_restricciones)
-- Primero se cuentan los renglones que las violan (si hay alguno, la restriccion no se puede agregar).
\set ON_ERROR_STOP on
\echo '== 1) Renglones reales que violarian cada propuesta'
SELECT 'ck_magnitud_rango      (magnitud BETWEEN 0 AND 10)'   AS propuesta, count(*) AS violan FROM dim_sismos WHERE magnitud IS NULL OR magnitud NOT BETWEEN 0 AND 10
UNION ALL SELECT 'ck_profundidad_no_neg   (profundidad >= 0)',  count(*) FROM dim_sismos WHERE profundidad IS NULL OR profundidad < 0
UNION ALL SELECT 'ck_coordenadas_region   (lat 5..40, lon -125..-80)', count(*) FROM dim_sismos WHERE latitud NOT BETWEEN 5 AND 40 OR longitud NOT BETWEEN -125 AND -80
UNION ALL SELECT 'RECHAZADA caja estricta de Mexico (lat 14..33, lon -119..-86)', count(*) FROM dim_sismos WHERE latitud NOT BETWEEN 14 AND 33 OR longitud NOT BETWEEN -119 AND -86
UNION ALL SELECT 'RECHAZADA UNIQUE(fecha, hora_utc) en dim_tiempo', count(*) FROM (SELECT 1 FROM dim_tiempo GROUP BY fecha, hora_utc HAVING count(*) > 1) x;

\echo '== 2) Agregarlas (las tres propuestas)'
BEGIN;
ALTER TABLE dim_sismos
  ADD CONSTRAINT ck_magnitud_rango     CHECK (magnitud BETWEEN 0 AND 10),
  ADD CONSTRAINT ck_profundidad_no_neg CHECK (profundidad >= 0),
  ADD CONSTRAINT ck_coordenadas_region CHECK (latitud BETWEEN 5 AND 40 AND longitud BETWEEN -125 AND -80);
ALTER TABLE dim_sismos
  ALTER COLUMN magnitud SET NOT NULL, ALTER COLUMN latitud SET NOT NULL,
  ALTER COLUMN longitud SET NOT NULL, ALTER COLUMN profundidad SET NOT NULL;
COMMIT;

\echo '== 3) Pruebas negativas (cada INSERT debe ser rechazado)'
\set ON_ERROR_STOP off
INSERT INTO dim_sismos VALUES (-1, 11.5, 20, -100, 10, 'x', 'JAL', 'Jalisco');   -- magnitud > 10
INSERT INTO dim_sismos VALUES (-2, 5.0, 20, -100, -3, 'x', 'JAL', 'Jalisco');    -- profundidad negativa
INSERT INTO dim_sismos VALUES (-3, 5.0, 60, 100, 10, 'x', 'JAL', 'Jalisco');     -- coordenadas fuera de la region
INSERT INTO dim_sismos VALUES (-4, NULL, 20, -100, 10, 'x', 'JAL', 'Jalisco');   -- magnitud nula
\echo '== 4) Un renglon valido SI entra (y se deshace)'
BEGIN; INSERT INTO dim_sismos VALUES (-5, 5.0, 20, -100, 10, 'x', 'JAL', 'Jalisco'); ROLLBACK;
