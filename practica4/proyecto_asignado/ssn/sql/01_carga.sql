-- Ejercicio 1.7 - Carga del catalogo SSN. Se conecta como app_sismos.
-- Todo o nada: una sola transaccion + ON_ERROR_STOP.
-- Uso:  psql [-v tolerar=1] -f sql/01_carga.sql < /ruta/catalogo.csv   (el archivo entra por la entrada estandar)
--   (sin tolerar: cualquier renglon de datos invalido aborta y no se carga nada)
--   (con tolerar=1: se cargan los validos y los invalidos quedan en ssn_rechazo)
\set ON_ERROR_STOP on
\if :{?tolerar} \else \set tolerar 0 \endif
BEGIN;

CREATE TEMP TABLE paso (linea text) ON COMMIT DROP;
-- cada renglon completo en una sola columna (delimitador y comilla que no existen en el archivo)
\copy paso (linea) FROM pstdin WITH (FORMAT csv, DELIMITER E'\x02', QUOTE E'\x01')

CREATE FUNCTION pg_temp.fecha_ok(t text) RETURNS boolean LANGUAGE plpgsql AS
$$ BEGIN PERFORM t::date; RETURN true; EXCEPTION WHEN others THEN RETURN false; END $$;
CREATE FUNCTION pg_temp.hora_ok(t text) RETURNS boolean LANGUAGE plpgsql AS
$$ BEGIN PERFORM t::time; RETURN true; EXCEPTION WHEN others THEN RETURN false; END $$;

-- separar columnas; lo que no tiene forma de dato (encabezado, metadatos, vacios) se ignora
CREATE TEMP TABLE partes ON COMMIT DROP AS
SELECT linea,
       regexp_match(btrim(linea, E' \r'),
        '^(\d{4}-\d\d-\d\d),(\d\d:\d\d:\d\d),([^,]*),([^,]*),([^,]*),([^,]*),(?:"([^"]*)"|([^,]*)),(\d{4}-\d\d-\d\d),(\d\d:\d\d:\d\d),([^,]*)$') AS m
FROM paso;

CREATE TEMP TABLE clasif ON COMMIT DROP AS
SELECT linea, m,
  CASE
    WHEN m IS NULL                                    THEN 'ignorada'
    WHEN NOT pg_temp.fecha_ok(m[1]) OR NOT pg_temp.fecha_ok(m[9])
      OR NOT pg_temp.hora_ok(m[2])  OR NOT pg_temp.hora_ok(m[10]) THEN 'fecha u hora invalida'
    WHEN m[3] <> '' AND m[3] !~ '^-?\d+(\.\d+)?$'      THEN 'magnitud no numerica'
    WHEN m[4] !~ '^-?\d+(\.\d+)?$' OR m[5] !~ '^-?\d+(\.\d+)?$' THEN 'coordenada no numerica'
    WHEN m[6] <> '' AND m[6] !~ '^-?\d+(\.\d+)?$'      THEN 'profundidad no numerica'
    ELSE 'valida'
  END AS estado
FROM partes;

\echo '--- renglones por clasificacion'
SELECT estado, count(*) FROM clasif GROUP BY estado ORDER BY estado;

-- modo estricto: un renglon de datos invalido cancela todo
SELECT count(*) AS invalidos FROM clasif WHERE estado NOT IN ('valida','ignorada') \gset
SELECT (:invalidos > 0 AND :tolerar = 0) AS abortar \gset
\if :abortar
  \echo 'ERROR: hay renglones invalidos; no se carga nada (use tolerar para separarlos)'
  DO $$ BEGIN RAISE EXCEPTION 'carga cancelada: renglones invalidos'; END $$;
\endif

INSERT INTO ssn_rechazo
SELECT now(), linea, estado FROM clasif WHERE estado NOT IN ('valida','ignorada');

WITH ins AS (
  INSERT INTO ssn_catalogo
  SELECT m[1]::date, m[2]::time, NULLIF(m[3],'')::numeric, m[4]::numeric, m[5]::numeric,
         NULLIF(m[6],'')::numeric, COALESCE(m[7], m[8]), m[9]::date, m[10]::time, NULLIF(m[11],'')
  FROM clasif WHERE estado = 'valida'
  ON CONFLICT DO NOTHING                      -- repetible: lo ya cargado se omite
  RETURNING 1)
SELECT count(*) AS insertados FROM ins \gset
SELECT count(*) AS validos FROM clasif WHERE estado='valida' \gset
\echo '--- resumen'
\echo 'validos en el archivo  :' :validos
\echo 'insertados ahora       :' :insertados
SELECT (:validos - :insertados) AS ya_existian_o_duplicados;
COMMIT;
