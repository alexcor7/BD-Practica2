-- Ejercicio 2.6 · Alexis Cortés (alexcor7)
-- Relación elegida: R3 ESTUDIANTE *pertenece* SELECCION  (fk_estudiante_seleccion)
-- Diseño actual (Práctica 3): id_seleccion NOT NULL, ON DELETE RESTRICT (participación total (1,1)).
-- Cambio propuesto: ON DELETE RESTRICT -> ON DELETE CASCADE, probado en una COPIA de la base
--   (createdb -T practica4 practica5_alexis). Cada bloque corre en una transacción que se revierte.
\pset pager off
CREATE FUNCTION pg_temp.cuenta() RETURNS text LANGUAGE sql AS $$
  SELECT format('selecciones=%s estudiantes=%s documentos=%s evaluaciones=%s solicitudes=%s firmas=%s justificantes=%s',
   (SELECT count(*) FROM seleccion), (SELECT count(*) FROM estudiante), (SELECT count(*) FROM documento_medico),
   (SELECT count(*) FROM evaluacion_beca), (SELECT count(*) FROM solicitud_justificante), (SELECT count(*) FROM autorizacion), (SELECT count(*) FROM justificante)) $$;

\echo '##PREPARACION · una selección nueva con 5 integrantes que ya tienen historial (los 5 con más solicitudes)'
\echo '(se repite dentro de cada bloque para comparar en igualdad de condiciones)'

\echo '##OPCION A · ON DELETE RESTRICT (el diseño actual)'
BEGIN;
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Selección que se disuelve', 'varonil', 1, 16);
UPDATE estudiante SET id_seleccion = currval(pg_get_serial_sequence('seleccion','id_seleccion'))
 WHERE boleta IN (SELECT boleta FROM solicitud_justificante GROUP BY boleta ORDER BY count(*) DESC, boleta LIMIT 5);
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
DELETE FROM seleccion WHERE nombre = 'Selección que se disuelve';
ROLLBACK;
SELECT 'DESPUES (revertido)' AS momento, pg_temp.cuenta();

\echo '##OPCION B · ON DELETE CASCADE (el cambio propuesto)'
BEGIN;
ALTER TABLE estudiante DROP CONSTRAINT fk_estudiante_seleccion;
ALTER TABLE estudiante ADD CONSTRAINT fk_estudiante_seleccion FOREIGN KEY (id_seleccion) REFERENCES seleccion (id_seleccion) ON DELETE CASCADE ON UPDATE CASCADE;
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Selección que se disuelve', 'varonil', 1, 16);
UPDATE estudiante SET id_seleccion = currval(pg_get_serial_sequence('seleccion','id_seleccion'))
 WHERE boleta IN (SELECT boleta FROM solicitud_justificante GROUP BY boleta ORDER BY count(*) DESC, boleta LIMIT 5);
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
DELETE FROM seleccion WHERE nombre = 'Selección que se disuelve';
SELECT 'DESPUES' AS momento, pg_temp.cuenta();
ROLLBACK;

\echo '##OPCION C · ON DELETE SET NULL: no es posible, porque id_seleccion es NOT NULL'
BEGIN;
ALTER TABLE estudiante DROP CONSTRAINT fk_estudiante_seleccion;
ALTER TABLE estudiante ADD CONSTRAINT fk_estudiante_seleccion FOREIGN KEY (id_seleccion) REFERENCES seleccion (id_seleccion) ON DELETE SET NULL ON UPDATE CASCADE;
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Selección que se disuelve', 'varonil', 1, 16);
UPDATE estudiante SET id_seleccion = currval(pg_get_serial_sequence('seleccion','id_seleccion'))
 WHERE boleta IN (SELECT boleta FROM solicitud_justificante GROUP BY boleta ORDER BY count(*) DESC, boleta LIMIT 5);
DELETE FROM seleccion WHERE nombre = 'Selección que se disuelve';
ROLLBACK;

\echo '##OPCION D · con RESTRICT, la forma correcta de disolver una selección: reasignar a sus integrantes y luego borrarla'
BEGIN;
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Selección que se disuelve', 'varonil', 1, 16);
UPDATE estudiante SET id_seleccion = currval(pg_get_serial_sequence('seleccion','id_seleccion'))
 WHERE boleta IN (SELECT boleta FROM solicitud_justificante GROUP BY boleta ORDER BY count(*) DESC, boleta LIMIT 5);
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
UPDATE estudiante SET id_seleccion = 2 WHERE id_seleccion = currval(pg_get_serial_sequence('seleccion','id_seleccion'));
DELETE FROM seleccion WHERE nombre = 'Selección que se disuelve';
SELECT 'DESPUES' AS momento, pg_temp.cuenta();
ROLLBACK;
\echo '##VERIFICACION · la copia quedó con la acción original'
SELECT confdeltype AS accion_on_delete_actual FROM pg_constraint WHERE conname = 'fk_estudiante_seleccion';
