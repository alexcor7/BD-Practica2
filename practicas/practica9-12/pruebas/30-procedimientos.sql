-- =====================================================================
-- Pruebas de los procedimientos almacenados (ejercicio 4.3): una llamada exitosa y varias rechazadas por cada uno,
-- con los conteos antes y después. Todo termina en ROLLBACK. Si algo no sale como se espera, RAISE EXCEPTION detiene el script.
-- =====================================================================
\set ON_ERROR_STOP on
\pset pager off
SET client_min_messages = notice;
BEGIN;
CREATE FUNCTION pg_temp.cuentas() RETURNS text LANGUAGE sql AS $$
    SELECT format('solicitudes=%s autorizaciones=%s justificantes=%s evaluaciones=%s',
        (SELECT count(*) FROM solicitud_justificante_dato), (SELECT count(*) FROM autorizacion),
        (SELECT count(*) FROM justificante), (SELECT count(*) FROM evaluacion_beca_dato)) $$;
-- Ejecuta una llamada que DEBE fallar con el SQLSTATE esperado y comprueba que la base quedó idéntica.
CREATE PROCEDURE pg_temp.rechazada(descripcion text, cmd text, esperado text) LANGUAGE plpgsql AS $$
DECLARE antes text := pg_temp.cuentas(); despues text; st text := 'sin error'; msg text := '';
BEGIN
    BEGIN EXECUTE cmd; EXCEPTION WHEN OTHERS THEN GET STACKED DIAGNOSTICS st = RETURNED_SQLSTATE, msg = MESSAGE_TEXT; END;
    despues := pg_temp.cuentas();
    IF st <> esperado THEN RAISE EXCEPTION 'FALLA (%): se esperaba SQLSTATE % y se obtuvo % %', descripcion, esperado, st, msg; END IF;
    IF antes <> despues THEN RAISE EXCEPTION 'FALLA (%): la base cambió a pesar del error: % -> %', descripcion, antes, despues; END IF;
    RAISE NOTICE '  ✔ RECHAZADA · % → [%] %', descripcion, st, msg;
    RAISE NOTICE '        antes:   %', antes;
    RAISE NOTICE '        después: %  (idénticos)', despues;
END $$;

\echo
\echo '══ sp_registrar_solicitud(boleta, num_actividad, motivo) ─ toca estudiante, actividad_deportiva y solicitud'
SELECT e.boleta AS b, a.num_actividad AS n
  FROM estudiante e JOIN actividad_deportiva a ON a.id_seleccion = e.id_seleccion
 WHERE e.fecha_baja IS NULL
   AND NOT EXISTS (SELECT 1 FROM solicitud_justificante_dato s WHERE s.boleta = e.boleta AND s.num_actividad = a.num_actividad)
 ORDER BY e.boleta, a.num_actividad LIMIT 1 \gset
SELECT id_seleccion AS sel FROM estudiante WHERE boleta = :'b' \gset
SELECT pg_temp.cuentas() AS antes \gset
\echo llamada exitosa:
CALL sp_registrar_solicitud(:'b', :n::smallint, 'Partido de la liga interpolitécnica', NULL);
SELECT :'antes' AS antes, pg_temp.cuentas() AS despues;
SELECT id_solicitud AS folio_1 FROM solicitud_justificante_dato WHERE boleta = :'b' AND num_actividad = :n \gset
CALL pg_temp.rechazada('actividad que no existe en la selección', format('CALL sp_registrar_solicitud(%L, 999::smallint, %L, NULL)', :'b', 'Motivo válido'), '23503');
CALL pg_temp.rechazada('solicitud repetida', format('CALL sp_registrar_solicitud(%L, %s::smallint, %L, NULL)', :'b', :n, 'Otra vez lo mismo'), '23505');
CALL pg_temp.rechazada('estudiante inexistente', 'CALL sp_registrar_solicitud(''0000000000'', 1::smallint, ''Motivo válido'', NULL)', 'P0002');
CALL pg_temp.rechazada('motivo demasiado corto', format('CALL sp_registrar_solicitud(%L, 1::smallint, %L, NULL)', :'b', 'ya'), '23514');
UPDATE estudiante SET fecha_baja = DATE '2026-11-20' WHERE boleta = (SELECT boleta FROM estudiante WHERE id_seleccion = :sel AND boleta <> :'b' AND fecha_baja IS NULL ORDER BY boleta LIMIT 1);
SELECT boleta AS b_baja FROM estudiante WHERE fecha_baja = DATE '2026-11-20' \gset
CALL pg_temp.rechazada('estudiante dado de baja', format('CALL sp_registrar_solicitud(%L, 1::smallint, %L, NULL)', :'b_baja', 'Motivo válido'), 'P0002');

\echo
\echo '══ sp_resolver_solicitud(...) ─ toca autorizacion (2 renglones), solicitud_justificante_dato y justificante'
SELECT id_entrenador AS ent FROM seleccion WHERE id_seleccion = :sel \gset
SELECT min(id_personal) AS ges FROM gestor_deportivo \gset
\echo llamada exitosa (los dos autorizan → se genera el justificante):
SELECT pg_temp.cuentas() AS antes \gset
CALL sp_resolver_solicitud(:folio_1, :ent, 'autorizada', :ges, 'autorizada', 'Visto bueno', CURRENT_DATE, 30, NULL);
SET CONSTRAINTS ALL IMMEDIATE;                      -- fuerza ahora la revisión de los disparadores diferidos de la práctica 3 (en producción ocurre al COMMIT)
SET CONSTRAINTS ALL DEFERRED;
SELECT :'antes' AS antes, pg_temp.cuentas() AS despues;
SELECT s.id_solicitud, s.estado, s.fecha_respuesta, j.archivo, j.fecha_caducidad, (SELECT count(*) FROM autorizacion a WHERE a.id_solicitud = s.id_solicitud) AS firmas
FROM solicitud_justificante_dato s LEFT JOIN justificante j USING (id_solicitud) WHERE s.id_solicitud = :folio_1;

\echo llamada exitosa (el gestor rechaza → no se genera justificante):
SELECT a.num_actividad AS n2 FROM actividad_deportiva a
 WHERE a.id_seleccion = :sel AND NOT EXISTS (SELECT 1 FROM solicitud_justificante_dato s WHERE s.boleta = :'b' AND s.num_actividad = a.num_actividad)
 ORDER BY 1 LIMIT 1 \gset
CALL sp_registrar_solicitud(:'b', :n2::smallint, 'Competencia estatal universitaria', NULL);
SELECT id_solicitud AS folio_2 FROM solicitud_justificante_dato WHERE boleta = :'b' AND num_actividad = :n2 \gset
SELECT pg_temp.cuentas() AS antes \gset
CALL sp_resolver_solicitud(:folio_2, :ent, 'autorizada', :ges, 'rechazada', 'Falta documento médico vigente', CURRENT_DATE, 30, NULL);
SET CONSTRAINTS ALL IMMEDIATE; SET CONSTRAINTS ALL DEFERRED;
SELECT :'antes' AS antes, pg_temp.cuentas() AS despues;
SELECT id_solicitud, estado, (SELECT count(*) FROM justificante j WHERE j.id_solicitud = s.id_solicitud) AS justificantes FROM solicitud_justificante_dato s WHERE id_solicitud = :folio_2;

\echo llamadas rechazadas:
CALL pg_temp.rechazada('la solicitud ya está resuelta', format('CALL sp_resolver_solicitud(%s, %s, ''autorizada'', %s, ''autorizada'', NULL, CURRENT_DATE, 30, NULL)', :folio_1, :ent, :ges), '23514');
SELECT a.num_actividad AS n3 FROM actividad_deportiva a
 WHERE a.id_seleccion = :sel AND NOT EXISTS (SELECT 1 FROM solicitud_justificante_dato s WHERE s.boleta = :'b' AND s.num_actividad = a.num_actividad)
 ORDER BY 1 LIMIT 1 \gset
CALL sp_registrar_solicitud(:'b', :n3::smallint, 'Entrenamiento de preparación física', NULL);
SELECT id_solicitud AS folio_3 FROM solicitud_justificante_dato WHERE boleta = :'b' AND num_actividad = :n3 \gset
CALL pg_temp.rechazada('el «entrenador» que firma es un gestor', format('CALL sp_resolver_solicitud(%s, %s, ''autorizada'', %s, ''autorizada'', NULL, CURRENT_DATE, 30, NULL)', :folio_3, :ges, :ges), '23514');
CALL pg_temp.rechazada('resultado de firma inválido', format('CALL sp_resolver_solicitud(%s, %s, ''quizá'', %s, ''autorizada'', NULL, CURRENT_DATE, 30, NULL)', :folio_3, :ent, :ges), '23514');
CALL pg_temp.rechazada('solicitud inexistente', format('CALL sp_resolver_solicitud(999999, %s, ''autorizada'', %s, ''autorizada'', NULL, CURRENT_DATE, 30, NULL)', :ent, :ges), 'P0002');
\echo ATOMICIDAD: el error ocurre en el ÚLTIMO paso (el justificante), cuando ya se habían escrito las dos firmas y el estado.
\echo La vigencia negativa no se valida antes a propósito: la rechaza el CHECK ck_justificante_fechas al insertar el justificante.
CALL pg_temp.rechazada('vigencia negativa: falla al crear el justificante, tras escribir firmas y estado',
       format('CALL sp_resolver_solicitud(%s, %s, ''autorizada'', %s, ''autorizada'', NULL, CURRENT_DATE, -5, NULL)', :folio_3, :ent, :ges), '23514');
SELECT id_solicitud, estado, (SELECT count(*) FROM autorizacion a WHERE a.id_solicitud = s.id_solicitud) AS firmas
FROM solicitud_justificante_dato s WHERE id_solicitud = :folio_3;

\echo
\echo '══ sp_abrir_evaluacion_beca(fecha) ─ cierre de semestre: una evaluación por estudiante activo'
SELECT count(*) AS activos FROM estudiante WHERE fecha_baja IS NULL \gset
SELECT pg_temp.cuentas() AS antes \gset
CALL sp_abrir_evaluacion_beca(CURRENT_DATE, NULL);
SELECT :'antes' AS antes, pg_temp.cuentas() AS despues;
SELECT pg_temp.cuentas() AS antes \gset
CALL sp_abrir_evaluacion_beca(CURRENT_DATE, NULL);
\echo segunda llamada el mismo día: no duplica (ON CONFLICT):
SELECT :'antes' AS antes, pg_temp.cuentas() AS despues;
CALL pg_temp.rechazada('fecha futura', 'CALL sp_abrir_evaluacion_beca(CURRENT_DATE + 1, NULL)', '23514');
DO $$ BEGIN
    IF (SELECT count(*) FROM evaluacion_beca_dato WHERE fecha_evaluacion = CURRENT_DATE) <> (SELECT count(*) FROM estudiante WHERE fecha_baja IS NULL)
    THEN RAISE EXCEPTION 'FALLA: no hay exactamente una evaluación de hoy por estudiante activo'; END IF;
    RAISE NOTICE '  ✔ una evaluación de hoy por cada estudiante activo, sin duplicados';
    IF EXISTS (SELECT 1 FROM evaluacion_beca WHERE (resultado = 'acreedor') <> (promedio >= 6.0 AND adeudos <= 1))
    THEN RAISE EXCEPTION 'FALLA: alguna evaluación contradice la regla de la beca'; END IF;
    RAISE NOTICE '  ✔ todas las evaluaciones cumplen la regla de la beca (promedio >= 6.0 y a lo más 1 adeudo)';
END $$;

\echo
\echo '══ sp_cancelar_solicitud(id, boleta)'
CALL pg_temp.rechazada('solicitud ya resuelta', format('CALL sp_cancelar_solicitud(%s, %L)', :folio_1, :'b'), '23514');
CALL pg_temp.rechazada('otro estudiante intenta cancelar', format('CALL sp_cancelar_solicitud(%s, %L)', :folio_3, :'b_baja'), 'P0002');
SELECT pg_temp.cuentas() AS antes \gset
CALL sp_cancelar_solicitud(:folio_3, :'b');
SELECT :'antes' AS antes, pg_temp.cuentas() AS despues;

ROLLBACK;
\echo
\echo 'Pruebas de procedimientos terminadas: todo se deshizo con ROLLBACK.'
