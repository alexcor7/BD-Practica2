-- Pruebas de integridad referencial con datos reales (Práctica 5, ejercicio 2.3).
-- Cada prueba corre dentro de BEGIN ... ROLLBACK: la base queda intacta.
-- Se ejecuta SIN ON_ERROR_STOP:  psql -d practica4 -f pruebas-referenciales.sql
CREATE FUNCTION pg_temp.cuenta() RETURNS text LANGUAGE sql AS $$
  SELECT format('seleccion=%s estudiante=%s documento=%s evaluacion=%s solicitud=%s firma=%s justificante=%s actividad=%s entrenador=%s tel_emergencia=%s',
    (SELECT count(*) FROM seleccion), (SELECT count(*) FROM estudiante), (SELECT count(*) FROM documento_medico),
    (SELECT count(*) FROM evaluacion_beca), (SELECT count(*) FROM solicitud_justificante), (SELECT count(*) FROM autorizacion), (SELECT count(*) FROM justificante),
    (SELECT count(*) FROM actividad_deportiva), (SELECT count(*) FROM entrenador), (SELECT count(*) FROM estudiante_telefono_emergencia)) $$;

\echo '##PRUEBA 1 · ON DELETE CASCADE: borrar un estudiante arrastra documentos, evaluaciones, teléfonos de emergencia, solicitudes, firmas y justificantes'
SELECT s.boleta AS b FROM solicitud_justificante s JOIN justificante j USING (id_solicitud) GROUP BY s.boleta ORDER BY count(*) DESC, s.boleta LIMIT 1 \gset
BEGIN;
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
SELECT (SELECT count(*) FROM documento_medico WHERE boleta = :'b') AS docs_del_alumno,
       (SELECT count(*) FROM evaluacion_beca WHERE boleta = :'b') AS evals_del_alumno,
       (SELECT count(*) FROM estudiante_telefono_emergencia WHERE boleta = :'b') AS telefonos_del_alumno,
       (SELECT count(*) FROM solicitud_justificante WHERE boleta = :'b') AS solicitudes_del_alumno,
       (SELECT count(*) FROM autorizacion a JOIN solicitud_justificante s USING (id_solicitud) WHERE s.boleta = :'b') AS firmas_del_alumno;
DELETE FROM estudiante WHERE boleta = :'b';
SELECT 'DESPUES' AS momento, pg_temp.cuenta();
ROLLBACK;

\echo '##PRUEBA 2 · ON DELETE CASCADE: borrar una selección sin solicitudes arrastra sus actividades'
BEGIN;
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Prueba Cascada', 'varonil', 1, 16);
INSERT INTO actividad_deportiva (id_seleccion, num_actividad, fecha, hora_inicio, hora_fin, lugar)
  SELECT currval(pg_get_serial_sequence('seleccion','id_seleccion')), n, DATE '2027-02-01' + n, '10:00', '12:00', 'Cancha 1 ESCOM' FROM generate_series(1,3) n;
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
DELETE FROM seleccion WHERE nombre = 'Prueba Cascada';
SELECT 'DESPUES' AS momento, pg_temp.cuenta();
ROLLBACK;

\echo '##PRUEBA 3 · ON DELETE RESTRICT (cadena): borrar una selección cuya actividad ya tiene una solicitud'
BEGIN;
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Prueba Cadena', 'femenil', 1, 16);
INSERT INTO actividad_deportiva (id_seleccion, num_actividad, fecha, hora_inicio, hora_fin, lugar)
  VALUES (currval(pg_get_serial_sequence('seleccion','id_seleccion')), 1, DATE '2027-03-01', '10:00', '12:00', 'Cancha 1 ESCOM');
INSERT INTO solicitud_justificante (boleta, id_seleccion, num_actividad, motivo)
  SELECT min(boleta), currval(pg_get_serial_sequence('seleccion','id_seleccion')), 1, 'Prueba de la cadena' FROM estudiante;
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
DELETE FROM seleccion WHERE nombre = 'Prueba Cadena';
ROLLBACK;
SELECT 'DESPUES (revertido)' AS momento, pg_temp.cuenta();

\echo '##PRUEBA 4 · ON DELETE RESTRICT: borrar una selección que todavía tiene integrantes'
BEGIN;
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Prueba Integrantes', 'varonil', 2, 16);
UPDATE estudiante SET id_seleccion = currval(pg_get_serial_sequence('seleccion','id_seleccion'))
 WHERE boleta IN (SELECT boleta FROM estudiante ORDER BY boleta LIMIT 3);
SELECT 'ANTES  ' AS momento, pg_temp.cuenta(), (SELECT count(*) FROM estudiante WHERE id_seleccion = currval(pg_get_serial_sequence('seleccion','id_seleccion'))) AS integrantes;
DELETE FROM seleccion WHERE nombre = 'Prueba Integrantes';
ROLLBACK;
SELECT 'DESPUES (revertido)' AS momento, pg_temp.cuenta();

\echo '##PRUEBA 5 · ON DELETE RESTRICT: borrar un deporte con selecciones'
DELETE FROM deporte WHERE id_deporte = 1;
\echo '##PRUEBA 6 · ON DELETE RESTRICT: borrar un entrenador que dirige una selección'
BEGIN;
INSERT INTO personal_deportivo (nombre, telefono, correo, tipo) VALUES ('Nuevo Entrenador', '5512345678', 'nuevo.entrenador@ipn.mx', 'ENTRENADOR');
INSERT INTO entrenador (id_personal) VALUES (currval(pg_get_serial_sequence('personal_deportivo','id_personal')));
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Prueba Restrict', 'femenil', 3, currval(pg_get_serial_sequence('personal_deportivo','id_personal')));
DELETE FROM personal_deportivo WHERE correo = 'nuevo.entrenador@ipn.mx';
ROLLBACK;
\echo '##PRUEBA 7 · ON DELETE RESTRICT: borrar a un gestor que ya firmó solicitudes (tabla autorizacion)'
DELETE FROM personal_deportivo WHERE id_personal = 17;

\echo '##PRUEBA 8 · ON DELETE CASCADE (jerarquía): borrar a un entrenador sin selección ni firmas se lleva su fila de subtipo'
BEGIN;
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
DELETE FROM personal_deportivo WHERE id_personal = 16;
SELECT 'DESPUES' AS momento, pg_temp.cuenta();
ROLLBACK;

\echo '##PRUEBA 9 · ON UPDATE CASCADE: cambiar la boleta de un estudiante; sus hijos la siguen'
SELECT boleta AS b2 FROM estudiante e WHERE EXISTS (SELECT 1 FROM documento_medico d WHERE d.boleta = e.boleta) ORDER BY boleta LIMIT 1 \gset
BEGIN;
SELECT count(*) AS docs_antes FROM documento_medico WHERE boleta = :'b2';
UPDATE estudiante SET boleta = '2099630001' WHERE boleta = :'b2';
SELECT (SELECT count(*) FROM documento_medico WHERE boleta = '2099630001') AS docs_con_boleta_nueva,
       (SELECT count(*) FROM documento_medico WHERE boleta = :'b2') AS docs_con_boleta_vieja,
       (SELECT count(*) FROM solicitud_justificante WHERE boleta = '2099630001') AS solicitudes_con_boleta_nueva;
ROLLBACK;

\echo '##PRUEBA 10 · ON UPDATE RESTRICT: no se puede rechazar una solicitud que ya generó justificante'
UPDATE solicitud_justificante SET estado = 'rechazada' WHERE id_solicitud = (SELECT id_solicitud FROM justificante ORDER BY 1 LIMIT 1);

\echo '##PRUEBA 11 · INSERT con clave foránea inexistente (selección 999)'
UPDATE estudiante SET id_seleccion = 999 WHERE boleta = :'b2';
INSERT INTO documento_medico (boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, archivo) VALUES ('0000000000', 'OF-001', 'examen', CURRENT_DATE, CURRENT_DATE + 30, 'docs/huerfano.pdf');
