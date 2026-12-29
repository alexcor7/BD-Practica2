-- Practica 5, Ejercicio 2.6. Trabajo por integrante
-- Relacion elegida: seleccion (padre) -> estudiante (hijo), columna estudiante.id_seleccion
-- EJECUTAR SOLO EN LA COPIA (deportes_copia), nunca en la base original.
-- Para repetirlo, borrar y recrear la copia:
--   DROP DATABASE deportes_copia;  CREATE DATABASE deportes_copia TEMPLATE deportes;

\echo '=== 0. Preparacion: una seleccion de prueba con dos estudiantes ==='
INSERT INTO seleccion (id_seleccion, nombre, rama, estado, id_deporte, id_entrenador)
VALUES (4, 'Voleibol varonil', 'varonil', 'activo', 3, 2);

UPDATE estudiante SET id_seleccion = 4 WHERE boleta = '2025000006';
INSERT INTO estudiante (boleta, nombre, id_seleccion)
VALUES ('2025000007', 'Raul Vega', 4);

\echo '--- Accion referencial actual ---'
SELECT conname, pg_get_constraintdef(oid) AS definicion
FROM pg_constraint
WHERE conname = 'estudiante_id_seleccion_fkey';

\echo '--- Estudiantes de la seleccion 4 ---'
SELECT boleta, nombre, id_seleccion FROM estudiante WHERE id_seleccion = 4;

\echo '--- Conteos iniciales ---'
SELECT (SELECT COUNT(*) FROM seleccion) AS selecciones,
       (SELECT COUNT(*) FROM estudiante) AS estudiantes,
       (SELECT COUNT(*) FROM estudiante WHERE id_seleccion IS NULL) AS sin_seleccion;

\echo '=== 1. Accion original: ON DELETE RESTRICT ==='
DELETE FROM seleccion WHERE id_seleccion = 4;

\echo '--- Conteos despues (RESTRICT) ---'
SELECT (SELECT COUNT(*) FROM seleccion) AS selecciones,
       (SELECT COUNT(*) FROM estudiante) AS estudiantes,
       (SELECT COUNT(*) FROM estudiante WHERE id_seleccion IS NULL) AS sin_seleccion;

\echo '=== 2. Cambio a ON DELETE SET NULL (se revierte al final) ==='
BEGIN;
ALTER TABLE estudiante
  DROP CONSTRAINT estudiante_id_seleccion_fkey,
  ADD CONSTRAINT estudiante_id_seleccion_fkey
      FOREIGN KEY (id_seleccion) REFERENCES seleccion(id_seleccion)
      ON DELETE SET NULL;

DELETE FROM seleccion WHERE id_seleccion = 4;

\echo '--- Conteos despues (SET NULL) ---'
SELECT (SELECT COUNT(*) FROM seleccion) AS selecciones,
       (SELECT COUNT(*) FROM estudiante) AS estudiantes,
       (SELECT COUNT(*) FROM estudiante WHERE id_seleccion IS NULL) AS sin_seleccion;

\echo '--- Que paso con los estudiantes (SET NULL) ---'
SELECT boleta, nombre, id_seleccion FROM estudiante
WHERE boleta IN ('2025000006', '2025000007');
ROLLBACK;

\echo '=== 3. Cambio a ON DELETE CASCADE (se revierte al final) ==='
BEGIN;
ALTER TABLE estudiante
  DROP CONSTRAINT estudiante_id_seleccion_fkey,
  ADD CONSTRAINT estudiante_id_seleccion_fkey
      FOREIGN KEY (id_seleccion) REFERENCES seleccion(id_seleccion)
      ON DELETE CASCADE;

DELETE FROM seleccion WHERE id_seleccion = 4;

\echo '--- Conteos despues (CASCADE) ---'
SELECT (SELECT COUNT(*) FROM seleccion) AS selecciones,
       (SELECT COUNT(*) FROM estudiante) AS estudiantes,
       (SELECT COUNT(*) FROM estudiante WHERE id_seleccion IS NULL) AS sin_seleccion;

\echo '--- Que paso con los estudiantes (CASCADE) ---'
SELECT boleta, nombre, id_seleccion FROM estudiante
WHERE boleta IN ('2025000006', '2025000007');
ROLLBACK;

\echo '=== 4. Comprobacion: la copia volvio a RESTRICT con sus datos ==='
SELECT conname, pg_get_constraintdef(oid) AS definicion
FROM pg_constraint
WHERE conname = 'estudiante_id_seleccion_fkey';

SELECT (SELECT COUNT(*) FROM seleccion) AS selecciones,
       (SELECT COUNT(*) FROM estudiante) AS estudiantes;
