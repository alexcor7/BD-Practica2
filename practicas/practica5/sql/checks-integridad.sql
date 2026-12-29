-- Comprobaciones que deben salir VACÍAS (Práctica 5, ejercicio 2.3.4). Sirve para cualquier base:
--   psql -d practica4 -f checks-integridad.sql      (proyecto propio)
--   psql -d almacen   -f checks-integridad.sql      (almacén asignado)
-- 1) claves foráneas huérfanas  2) duplicados en columnas únicas / PK  3) nulos en columnas obligatorias o vacíos disfrazados
CREATE FUNCTION pg_temp.verificar() RETURNS TABLE (comprobacion text, objeto text, renglones_con_problema bigint)
LANGUAGE plpgsql AS $f$
DECLARE r record; n bigint; q text; cols text; join_on text; nulos text;
BEGIN
  -- 1. FK huérfanas: renglones hijo cuya clave (no nula) no existe en el padre
  FOR r IN SELECT c.conname, c.conrelid::regclass AS hijo, c.confrelid::regclass AS padre, c.conkey, c.confkey, c.conrelid, c.confrelid AS padre_oid
           FROM pg_constraint c WHERE c.contype = 'f' AND c.connamespace = 'public'::regnamespace LOOP
    SELECT string_agg(format('h.%I = p.%I', a.attname, b.attname), ' AND '),
           string_agg(format('h.%I IS NOT NULL', a.attname), ' AND ')
      INTO join_on, nulos
      FROM unnest(r.conkey, r.confkey) AS k(hc, pc)
      JOIN pg_attribute a ON a.attrelid = r.conrelid AND a.attnum = k.hc
      JOIN pg_attribute b ON b.attrelid = r.padre_oid AND b.attnum = k.pc;
    q := format('SELECT count(*) FROM %s h WHERE %s AND NOT EXISTS (SELECT 1 FROM %s p WHERE %s)', r.hijo, nulos, r.padre, join_on);
    EXECUTE q INTO n;
    comprobacion := 'FK huérfana'; objeto := r.conname || ' (' || r.hijo || ' → ' || r.padre || ')'; renglones_con_problema := n; RETURN NEXT;
  END LOOP;
  -- 2. Duplicados en PK / UNIQUE (ignorando renglones con algún NULL, como hace UNIQUE)
  FOR r IN SELECT c.conname, c.conrelid::regclass AS t, c.conkey, c.conrelid FROM pg_constraint c
           WHERE c.contype IN ('p','u') AND c.connamespace = 'public'::regnamespace LOOP
    SELECT string_agg(format('%I', a.attname), ', '), string_agg(format('%I IS NOT NULL', a.attname), ' AND ')
      INTO cols, nulos FROM unnest(r.conkey) AS k(hc) JOIN pg_attribute a ON a.attrelid = r.conrelid AND a.attnum = k.hc;
    EXECUTE format('SELECT count(*) FROM (SELECT %s FROM %s WHERE %s GROUP BY %s HAVING count(*) > 1) d', cols, r.t, nulos, cols) INTO n;
    comprobacion := 'Duplicado'; objeto := r.conname || ' (' || r.t || ': ' || cols || ')'; renglones_con_problema := n; RETURN NEXT;
  END LOOP;
  -- 3a. Columnas NOT NULL con NULL: imposible en una columna declarada así, se comprueba igualmente.
--     Las id_* que admiten NULL se reportan aparte como informativas.
  -- 3b. Columnas de la llave del almacén (cuyo esquema no declara PK ni NOT NULL): NULL o cadena vacía
  FOR r IN SELECT c.oid AS t, c.relname, a.attname, a.attnotnull, format_type(a.atttypid, a.atttypmod) AS tipo
           FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
           WHERE c.relkind = 'r' AND c.relnamespace = 'public'::regnamespace
             AND (a.attnotnull OR a.attname ~ '^id_') LOOP
    IF r.tipo LIKE 'character%' OR r.tipo = 'text' THEN
      EXECUTE format('SELECT count(*) FROM %s WHERE %I IS NULL OR btrim(%I) = %L', r.t::regclass, r.attname, r.attname, '') INTO n;
      comprobacion := CASE WHEN r.attnotnull THEN 'Nulo/vacío en NOT NULL' ELSE 'Informativo: id_* que admite NULL' END;
    ELSE
      EXECUTE format('SELECT count(*) FROM %s WHERE %I IS NULL', r.t::regclass, r.attname) INTO n;
      comprobacion := CASE WHEN r.attnotnull THEN 'Nulo en NOT NULL' ELSE 'Informativo: id_* que admite NULL' END;
    END IF;
    objeto := r.relname || '.' || r.attname; renglones_con_problema := n; RETURN NEXT;
  END LOOP;
END $f$;

\echo '=== Resumen por tipo de comprobación ==='
SELECT comprobacion, count(*) AS comprobaciones, count(*) FILTER (WHERE renglones_con_problema > 0) AS con_problemas
FROM pg_temp.verificar() GROUP BY comprobacion ORDER BY comprobacion;
\echo '=== Detalle: solo lo que NO salió vacío (si no hay filas, todo está bien) ==='
SELECT * FROM pg_temp.verificar() WHERE renglones_con_problema > 0 AND comprobacion NOT LIKE 'Informativo%' ORDER BY comprobacion, objeto;
\echo '=== Informativo: columnas id_* que admiten NULL (esperado si la cardinalidad mínima de la relación es 0) ==='
SELECT objeto, renglones_con_problema AS renglones_con_null FROM pg_temp.verificar() WHERE comprobacion LIKE 'Informativo%' AND renglones_con_problema > 0 ORDER BY objeto;
