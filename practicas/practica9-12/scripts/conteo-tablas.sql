-- Conteo exacto (no estimado) de renglones por tabla y por vista, en orden alfabético.
SELECT table_schema AS esquema, table_name AS tabla,
       CASE table_type WHEN 'BASE TABLE' THEN 'tabla' ELSE 'vista' END AS tipo,
       (xpath('/row/c/text()', query_to_xml(format('SELECT count(*) AS c FROM %I.%I', table_schema, table_name), false, true, '')))[1]::text::int AS renglones
FROM information_schema.tables
WHERE table_schema NOT IN ('pg_catalog', 'information_schema')
ORDER BY table_schema, table_type, table_name;
