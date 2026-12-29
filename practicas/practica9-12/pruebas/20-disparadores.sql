-- =====================================================================
-- Pruebas de los tres disparadores (ejercicio 4.2). Todo ocurre dentro de una transacción que termina en ROLLBACK:
-- la base queda como estaba. Si una comprobación falla, RAISE EXCEPTION detiene psql (ON_ERROR_STOP) y el script termina con error.
-- Se ejecuta como superusuario; para probar "quién" se cambia la sesión a app_deportes con SET SESSION AUTHORIZATION.
-- =====================================================================
\set ON_ERROR_STOP on
\pset pager off
\pset null '∅'
SET client_min_messages = notice;
BEGIN;
CREATE FUNCTION pg_temp.ok(t text) RETURNS void LANGUAGE plpgsql AS $$ BEGIN RAISE NOTICE '  ✔ %', t; END $$;
CREATE FUNCTION pg_temp.descuadres() RETURNS int LANGUAGE sql AS $$
    SELECT count(*)::int FROM seleccion s JOIN seleccion_resumen r USING (id_seleccion)
    WHERE r.total_activos <> (SELECT count(*) FROM estudiante e WHERE e.id_seleccion = s.id_seleccion AND e.fecha_baja IS NULL) $$;

\echo
\echo '══ DISPARADOR 1 · BEFORE · un estudiante dado de baja no puede abrir solicitudes (trg_solicitud_estudiante_activo)'
DO $$
DECLARE b varchar; n1 smallint; n2 smallint; msg text; filas int;
BEGIN
    SELECT e.boleta, a.num_actividad INTO b, n1
      FROM estudiante e JOIN actividad_deportiva a ON a.id_seleccion = e.id_seleccion
     WHERE NOT EXISTS (SELECT 1 FROM solicitud_justificante_dato s WHERE s.boleta = e.boleta AND s.num_actividad = a.num_actividad)
     ORDER BY e.boleta, a.num_actividad LIMIT 1;
    SELECT a.num_actividad INTO n2 FROM estudiante e JOIN actividad_deportiva a ON a.id_seleccion = e.id_seleccion
     WHERE e.boleta = b AND a.num_actividad <> n1
       AND NOT EXISTS (SELECT 1 FROM solicitud_justificante_dato s WHERE s.boleta = e.boleta AND s.num_actividad = a.num_actividad)
     ORDER BY a.num_actividad LIMIT 1;

    -- NO debe actuar: estudiante activo
    INSERT INTO solicitud_justificante_dato (boleta, num_actividad, motivo) VALUES (b, n1, 'Competencia interpolitécnica');
    PERFORM pg_temp.ok(format('estudiante activo %s: la solicitud de la actividad %s se registra', b, n1));

    UPDATE estudiante SET fecha_baja = DATE '2026-11-01' WHERE boleta = b;

    -- DEBE actuar: el mismo estudiante, ya dado de baja
    BEGIN
        INSERT INTO solicitud_justificante_dato (boleta, num_actividad, motivo) VALUES (b, n2, 'Entrenamiento extraordinario');
        RAISE EXCEPTION 'FALLA: el disparador dejó pasar la solicitud de un estudiante dado de baja';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS msg = MESSAGE_TEXT;
        IF msg NOT LIKE '%dado de baja%' THEN RAISE EXCEPTION 'FALLA: mensaje inesperado: %', msg; END IF;
        PERFORM pg_temp.ok('estudiante dado de baja: rechazada con «' || msg || '»');
    END;

    -- NO debe actuar: UPDATE de una solicitud que el estudiante ya tenía antes de la baja (el disparador es solo BEFORE INSERT)
    UPDATE solicitud_justificante_dato SET motivo = 'Competencia interpolitécnica (corregido)' WHERE boleta = b AND num_actividad = n1;
    GET DIAGNOSTICS filas = ROW_COUNT;
    IF filas <> 1 THEN RAISE EXCEPTION 'FALLA: no se pudo actualizar la solicitud previa a la baja'; END IF;
    PERFORM pg_temp.ok('la solicitud anterior a la baja se sigue pudiendo actualizar (el disparador solo revisa INSERT)');
END $$;

\echo
\echo '══ DISPARADOR 2 · AFTER · bitácora de cambios (trg_bitacora)'
SELECT coalesce(max(id_cambio), 0) AS ultimo FROM bitacora_cambio \gset
SELECT min(boleta) AS b FROM estudiante WHERE fecha_baja IS NULL \gset
SELECT promedio AS promedio_antes, telefono AS telefono_antes FROM estudiante WHERE boleta = :'b' \gset
SET SESSION AUTHORIZATION app_deportes;                               -- a partir de aquí quien cambia es el usuario de la aplicación
UPDATE estudiante SET promedio = least(promedio + 0.5, 10) WHERE boleta = :'b';
UPDATE estudiante SET promedio = promedio WHERE boleta = :'b';       -- NO debe actuar: no cambió ningún valor
UPDATE estudiante SET telefono = '5599999999' WHERE boleta = :'b';   -- dato personal: se registra enmascarado
RESET SESSION AUTHORIZATION;
SELECT id_cambio > :ultimo AS nuevo, usuario, tabla, operacion AS op, clave, antes, despues
FROM bitacora_cambio WHERE id_cambio > :ultimo ORDER BY id_cambio;
DO $$
DECLARE n int; mal int;
BEGIN
    SELECT count(*) INTO n FROM bitacora_cambio WHERE tabla = 'estudiante' AND operacion = 'U' AND usuario = 'app_deportes'
       AND id_cambio > (SELECT max(id_cambio) - 2 FROM bitacora_cambio);
    IF n <> 2 THEN RAISE EXCEPTION 'FALLA: se esperaban 2 renglones de bitácora (promedio y teléfono) y hay %', n; END IF;
    PERFORM pg_temp.ok('2 UPDATE con cambio → 2 renglones; el UPDATE sin cambio no dejó renglón');
    SELECT count(*) INTO mal FROM bitacora_cambio WHERE despues::text LIKE '%5599999999%' OR antes::text LIKE '%5599999999%';
    IF mal <> 0 THEN RAISE EXCEPTION 'FALLA: el teléfono apareció sin enmascarar en la bitácora'; END IF;
    PERFORM pg_temp.ok('el teléfono nuevo no está en la bitácora (se guarda ***); el usuario registrado es app_deportes, no postgres');
END $$;

\echo
\echo '══ DISPARADOR 3 · dato derivado · seleccion_resumen.total_activos (trg_total_activos)'
SELECT pg_temp.descuadres() AS descuadres_al_inicio;
-- 1) alta de estudiante
SELECT id_seleccion AS sel_a FROM seleccion ORDER BY id_seleccion LIMIT 1 \gset
SELECT id_seleccion AS sel_b FROM seleccion ORDER BY id_seleccion DESC LIMIT 1 \gset
SELECT total_activos AS a_antes FROM seleccion_resumen WHERE id_seleccion = :sel_a \gset
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, adeudos, id_seleccion)
VALUES ('2099999999', 'Prueba', 'Disparador', '5512345678', 'prueba.disparador@example.org', '99999999999', 'ISC', 8.0, 0, :sel_a);
SELECT total_activos AS a_despues, :a_antes AS a_antes, pg_temp.descuadres() AS descuadres FROM seleccion_resumen WHERE id_seleccion = :sel_a;
-- 2) cambio de selección (el estudiante nuevo no tiene solicitudes, así que la migración 004 lo permite)
UPDATE estudiante SET id_seleccion = :sel_b WHERE boleta = '2099999999';
SELECT id_seleccion, total_activos, pg_temp.descuadres() AS descuadres FROM seleccion_resumen WHERE id_seleccion IN (:sel_a, :sel_b) ORDER BY 1;
-- 3) baja
UPDATE estudiante SET fecha_baja = DATE '2026-11-15' WHERE boleta = '2099999999';
SELECT id_seleccion, total_activos, pg_temp.descuadres() AS descuadres FROM seleccion_resumen WHERE id_seleccion IN (:sel_a, :sel_b) ORDER BY 1;
-- 4) reingreso (baja → NULL)
UPDATE estudiante SET fecha_baja = NULL WHERE boleta = '2099999999';
SELECT id_seleccion, total_activos, pg_temp.descuadres() AS descuadres FROM seleccion_resumen WHERE id_seleccion IN (:sel_a, :sel_b) ORDER BY 1;
-- 5) NO debe actuar: un UPDATE de una columna que no está en la lista del disparador. Se descuadra a propósito el dato (99)
--    y se comprueba que el UPDATE de promedio no lo toca; solo el UPDATE de fecha_baja lo activa.
UPDATE seleccion_resumen SET total_activos = 99 WHERE id_seleccion = :sel_b;
UPDATE estudiante SET promedio = 7.5 WHERE boleta = '2099999999';
SELECT total_activos AS total_tras_update_de_promedio FROM seleccion_resumen WHERE id_seleccion = :sel_b;
DO $$ BEGIN
    IF (SELECT total_activos FROM seleccion_resumen WHERE id_seleccion = (SELECT id_seleccion FROM seleccion ORDER BY id_seleccion DESC LIMIT 1)) <> 99
    THEN RAISE EXCEPTION 'FALLA: un UPDATE de promedio activó el disparador'; END IF;
    PERFORM pg_temp.ok('UPDATE de promedio: el disparador NO se activa (el 99 sigue ahí)');
    IF fn_recalcular_total_activos() <> 1 THEN RAISE EXCEPTION 'FALLA: fn_recalcular_total_activos debía corregir exactamente 1 renglón'; END IF;
    PERFORM pg_temp.ok('fn_recalcular_total_activos() detectó y corrigió el renglón descuadrado a propósito');
END $$;
-- 6) borrado del estudiante
DELETE FROM estudiante WHERE boleta = '2099999999';
SELECT id_seleccion, total_activos, pg_temp.descuadres() AS descuadres FROM seleccion_resumen WHERE id_seleccion IN (:sel_a, :sel_b) ORDER BY 1;
DO $$ BEGIN
    IF pg_temp.descuadres() <> 0 THEN RAISE EXCEPTION 'FALLA: quedaron selecciones descuadradas'; END IF;
    PERFORM pg_temp.ok('tras alta, cambio de selección, baja, reingreso y borrado: 0 selecciones descuadradas');
END $$;

ROLLBACK;
\echo
\echo 'Pruebas de disparadores terminadas: todo se deshizo con ROLLBACK.'
