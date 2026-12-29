-- Vuelca el esquema `muestra` al formato de grupo de RelaX (pestaña «Editor de Grupo»).
-- Números como number, todo lo demás (texto, fechas, horas) como string con comillas; null como null.
-- Las fechas van como texto ISO 'AAAA-MM-DD', que se ordena igual que como fechas.
\set QUIET on
\pset tuples_only on
\pset format unaligned
CREATE OR REPLACE FUNCTION pg_temp.relax_bloque(tab text) RETURNS text LANGUAGE plpgsql AS $f$
DECLARE cols text[]; enc text; res text; r record; vals text[]; c text; j jsonb; t text;
BEGIN
    SELECT array_agg(column_name::text ORDER BY ordinal_position) INTO cols
      FROM information_schema.columns WHERE table_schema = 'muestra' AND table_name = tab;
    SELECT string_agg(column_name || ':' || CASE WHEN data_type IN ('integer','smallint','bigint','numeric') THEN 'number' ELSE 'string' END,
                      ', ' ORDER BY ordinal_position) INTO enc
      FROM information_schema.columns WHERE table_schema = 'muestra' AND table_name = tab;
    res := tab || E' = {\n    ' || enc || E'\n';
    FOR r IN EXECUTE format('SELECT to_jsonb(t) AS j FROM muestra.%I t ORDER BY t.ctid', tab) LOOP
        vals := '{}';
        FOREACH c IN ARRAY cols LOOP
            j := r.j -> c;
            vals := vals || CASE jsonb_typeof(j)
                WHEN 'null'   THEN 'null'
                WHEN 'number' THEN j::text
                ELSE '''' || replace(j #>> '{}', '''', '’') || ''''
            END;
        END LOOP;
        res := res || '    ' || array_to_string(vals, ', ') || E'\n';
    END LOOP;
    RETURN res || E'}\n';
END $f$;

SELECT 'group: Deportes' || E'\n';
SELECT pg_temp.relax_bloque(t) FROM unnest(ARRAY[
  'deporte','personal_deportivo','entrenador','gestor_deportivo','seleccion','estudiante','estudiante_telefono_emergencia',
  'documento_medico','actividad_deportiva','evaluacion_beca','solicitud_justificante','autorizacion','justificante']) AS t;
