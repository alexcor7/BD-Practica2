-- Anomalías de la tabla plana norm_demo.solicitud_plana (se deshace todo con ROLLBACK)
\echo '--- 1) Redundancia: cuántas veces se repite el nombre de la selección 1'
SELECT count(*) AS renglones_con_nombre_repetido FROM norm_demo.solicitud_plana WHERE id_seleccion = 1;
\echo '--- 2) Anomalía de actualización: cambiar el nombre en UN renglón deja dos nombres para la misma selección'
BEGIN;
UPDATE norm_demo.solicitud_plana SET nombre_seleccion = 'Nombre editado' WHERE id_solicitud = (SELECT min(id_solicitud) FROM norm_demo.solicitud_plana WHERE id_seleccion = 1);
SELECT id_seleccion, count(DISTINCT nombre_seleccion) AS nombres_distintos FROM norm_demo.solicitud_plana WHERE id_seleccion = 1 GROUP BY 1;
ROLLBACK;
\echo '--- 3) Misma operación en la versión normalizada: un solo UPDATE, sin inconsistencia posible'
BEGIN;
UPDATE norm_demo.seleccion SET nombre = 'Nombre editado' WHERE id_seleccion = 1;
SELECT id_seleccion, count(DISTINCT nombre_seleccion) AS nombres_distintos FROM norm_demo.v_reunion WHERE id_seleccion = 1 GROUP BY 1;
ROLLBACK;
\echo '--- 4) Anomalía de inserción: en la plana no se puede dar de alta una selección nueva sin inventar una solicitud'
BEGIN;
INSERT INTO norm_demo.solicitud_plana (id_seleccion, nombre_seleccion, rama, id_deporte, nombre_deporte, id_entrenador, nombre_entrenador)
VALUES (99, 'Selección nueva', 'varonil', 1, 'Deporte', 1, 'Entrenador');
ROLLBACK;
\echo '--- 5) Anomalía de borrado: al borrar sus solicitudes desaparece el único dato de la selección'
BEGIN;
DELETE FROM norm_demo.solicitud_plana WHERE id_seleccion = 1;
SELECT count(*) AS renglones_que_hablan_de_la_seleccion_1 FROM norm_demo.solicitud_plana WHERE id_seleccion = 1;
ROLLBACK;
\echo '--- 6) Tupla espuria: descomposición MALA (separar en {id_solicitud, rama} y {rama, id_deporte}); la rama no determina el deporte'
SELECT count(*) AS reunion_correcta FROM norm_demo.v_reunion;
SELECT count(*) AS reunion_mala_por_rama FROM (SELECT DISTINCT id_solicitud, rama FROM norm_demo.solicitud_plana) a JOIN (SELECT DISTINCT rama, id_deporte FROM norm_demo.solicitud_plana) b USING (rama);
