-- Carga todo-o-nada. Se ejecuta con psql -1 (una transacción) y ON_ERROR_STOP.
-- Orden: primero las tablas de las que dependen las demás (padres -> hijas).
\set ON_ERROR_STOP on
\timing off
SET client_min_messages = notice;

-- cargar(tabla, columnas): copia el CSV a una tabla temporal y lo inserta.
-- Repetible: ON CONFLICT DO NOTHING ignora los renglones que ya existen.
CREATE FUNCTION pg_temp.cargar(tabla text, cols text) RETURNS void LANGUAGE plpgsql AS $f$
DECLARE leidos bigint; nuevos bigint;
BEGIN
    EXECUTE format('SELECT count(*) FROM stg_%s', tabla) INTO leidos;
    EXECUTE format('INSERT INTO %I (%s) OVERRIDING SYSTEM VALUE SELECT %s FROM stg_%s ON CONFLICT DO NOTHING', tabla, cols, cols, tabla);
    GET DIAGNOSTICS nuevos = ROW_COUNT;
    RAISE NOTICE '% | leidos=% insertados=% ya_existian=% rechazados=0', rpad(tabla, 31), leidos, nuevos, leidos - nuevos;
END $f$;

CREATE TEMP TABLE stg_deporte                 ON COMMIT DROP AS SELECT id_deporte, nombre, descripcion, estado FROM deporte WITH NO DATA;
CREATE TEMP TABLE stg_personal_deportivo      ON COMMIT DROP AS SELECT id_personal, nombre, telefono, correo, tipo FROM personal_deportivo WITH NO DATA;
CREATE TEMP TABLE stg_entrenador              ON COMMIT DROP AS SELECT id_personal, tipo, certificacion FROM entrenador WITH NO DATA;
CREATE TEMP TABLE stg_gestor_deportivo        ON COMMIT DROP AS SELECT id_personal, tipo, cargo, nivel_acceso FROM gestor_deportivo WITH NO DATA;
CREATE TEMP TABLE stg_seleccion               ON COMMIT DROP AS SELECT id_seleccion, nombre, rama, estado, id_deporte, id_entrenador FROM seleccion WITH NO DATA;
CREATE TEMP TABLE stg_estudiante              ON COMMIT DROP AS SELECT boleta, nombre, apellido_paterno, apellido_materno, telefono, correo, nss, carrera, promedio, adeudos, id_seleccion FROM estudiante WITH NO DATA;
CREATE TEMP TABLE stg_estudiante_telefono_emergencia ON COMMIT DROP AS SELECT boleta, telefono FROM estudiante_telefono_emergencia WITH NO DATA;
CREATE TEMP TABLE stg_documento_medico        ON COMMIT DROP AS SELECT boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, archivo FROM documento_medico WITH NO DATA;
CREATE TEMP TABLE stg_actividad_deportiva     ON COMMIT DROP AS SELECT id_seleccion, num_actividad, tipo_actividad, fecha, hora_inicio, hora_fin, lugar FROM actividad_deportiva WITH NO DATA;
CREATE TEMP TABLE stg_evaluacion_beca         ON COMMIT DROP AS SELECT boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, resultado FROM evaluacion_beca WITH NO DATA;
CREATE TEMP TABLE stg_solicitud_justificante  ON COMMIT DROP AS SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta FROM solicitud_justificante WITH NO DATA;
CREATE TEMP TABLE stg_autorizacion            ON COMMIT DROP AS SELECT id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado, observacion FROM autorizacion WITH NO DATA;
CREATE TEMP TABLE stg_justificante            ON COMMIT DROP AS SELECT id_justificante, id_solicitud, estado_solicitud, fecha_emision, fecha_caducidad, estado, archivo FROM justificante WITH NO DATA;

\copy stg_deporte                 FROM 'datos/deporte.csv'                 CSV HEADER
\copy stg_personal_deportivo      FROM 'datos/personal_deportivo.csv'      CSV HEADER
\copy stg_entrenador              FROM 'datos/entrenador.csv'              CSV HEADER
\copy stg_gestor_deportivo        FROM 'datos/gestor_deportivo.csv'        CSV HEADER
\copy stg_seleccion               FROM 'datos/seleccion.csv'               CSV HEADER
\copy stg_estudiante              FROM 'datos/estudiante.csv'              CSV HEADER
\copy stg_estudiante_telefono_emergencia FROM 'datos/estudiante_telefono_emergencia.csv' CSV HEADER
\copy stg_documento_medico        FROM 'datos/documento_medico.csv'        CSV HEADER
\copy stg_actividad_deportiva     FROM 'datos/actividad_deportiva.csv'     CSV HEADER
\copy stg_evaluacion_beca         FROM 'datos/evaluacion_beca.csv'         CSV HEADER
\copy stg_solicitud_justificante  FROM 'datos/solicitud_justificante.csv'  CSV HEADER
\copy stg_autorizacion            FROM 'datos/autorizacion.csv'            CSV HEADER
\copy stg_justificante            FROM 'datos/justificante.csv'            CSV HEADER

\o /dev/null
SELECT pg_temp.cargar('deporte', 'id_deporte, nombre, descripcion, estado');
SELECT pg_temp.cargar('personal_deportivo', 'id_personal, nombre, telefono, correo, tipo');
SELECT pg_temp.cargar('entrenador', 'id_personal, tipo, certificacion');
SELECT pg_temp.cargar('gestor_deportivo', 'id_personal, tipo, cargo, nivel_acceso');
SELECT pg_temp.cargar('seleccion', 'id_seleccion, nombre, rama, estado, id_deporte, id_entrenador');
SELECT pg_temp.cargar('estudiante', 'boleta, nombre, apellido_paterno, apellido_materno, telefono, correo, nss, carrera, promedio, adeudos, id_seleccion');
SELECT pg_temp.cargar('estudiante_telefono_emergencia', 'boleta, telefono');
SELECT pg_temp.cargar('documento_medico', 'boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, archivo');
SELECT pg_temp.cargar('actividad_deportiva', 'id_seleccion, num_actividad, tipo_actividad, fecha, hora_inicio, hora_fin, lugar');
SELECT pg_temp.cargar('evaluacion_beca', 'boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, resultado');
SELECT pg_temp.cargar('solicitud_justificante', 'id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta');
SELECT pg_temp.cargar('autorizacion', 'id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado, observacion');
SELECT pg_temp.cargar('justificante', 'id_justificante, id_solicitud, estado_solicitud, fecha_emision, fecha_caducidad, estado, archivo');

-- Las claves cargadas explícitamente dejan atrás a las secuencias: se realinean.
SELECT setval(pg_get_serial_sequence('deporte', 'id_deporte'),                       (SELECT max(id_deporte) FROM deporte));
SELECT setval(pg_get_serial_sequence('personal_deportivo', 'id_personal'),           (SELECT max(id_personal) FROM personal_deportivo));
SELECT setval(pg_get_serial_sequence('seleccion', 'id_seleccion'),                   (SELECT max(id_seleccion) FROM seleccion));
SELECT setval(pg_get_serial_sequence('solicitud_justificante', 'id_solicitud'),      (SELECT max(id_solicitud) FROM solicitud_justificante));
SELECT setval(pg_get_serial_sequence('justificante', 'id_justificante'),             (SELECT max(id_justificante) FROM justificante));
\o
