-- Pruebas de restricciones de dominio (Práctica 4, ejercicio 1.5).
-- Las columnas obligatorias de ESTUDIANTE (teléfono, NSS, selección) se llenan para que cada
-- prueba falle por la restricción que quiere demostrar.
-- Se ejecuta sobre la base ya poblada, SIN ON_ERROR_STOP; todo se revierte (BEGIN/ROLLBACK).
\set VERBOSITY default
SELECT min(boleta) AS b FROM estudiante \gset
SELECT correo AS c_exist, telefono AS t_exist FROM estudiante WHERE boleta = :'b' \gset
SELECT id_seleccion AS s, fecha AS f, hora_inicio AS h FROM actividad_deportiva WHERE id_seleccion = 1 AND num_actividad = 1 \gset
SELECT boleta AS be, fecha_evaluacion AS fe FROM evaluacion_beca WHERE num_evaluacion = 1 AND boleta = :'b' \gset

\echo '##CASO 1 · NOT NULL'
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, promedio, id_seleccion) VALUES ('2026630001', 'Luis', 'Soto', '5599999999', 'lsoto@alumno.ipn.mx', '99999990001', 8, 1);
\echo '##CASO 2 · DEFAULT'
BEGIN;
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('2026630002', 'Luis', 'Soto', '5599999999', 'lsoto2@alumno.ipn.mx', '99999990002', 'ISC', 8, 1) RETURNING boleta, adeudos, fecha_registro IS NOT NULL AS tiene_fecha_registro, fecha_baja;
ROLLBACK;
\echo '##CASO 3 · UNIQUE simple (correo)'
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('2026630003', 'Luis', 'Soto', '5599999999', :'c_exist', '99999990003', 'ISC', 8, 1);
\echo '##CASO 4 · UNIQUE compuesta (selección, fecha, hora de inicio)'
INSERT INTO actividad_deportiva (id_seleccion, num_actividad, fecha, hora_inicio, hora_fin, lugar) VALUES (:s, 99, :'f', :'h', '23:00', 'Cancha 1 ESCOM');
\echo '##CASO 5 · CHECK de rango (promedio 0-10, dominio d_calificacion)'
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('2026630004', 'Luis', 'Soto', '5599999999', 'lsoto4@alumno.ipn.mx', '99999990004', 'ISC', 11.5, 1);
\echo '##CASO 6 · CHECK de formato (correo sin arroba, dominio d_correo)'
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('2026630005', 'Luis', 'Soto', '5599999999', 'lsoto.alumno.ipn.mx', '99999990005', 'ISC', 8, 1);
\echo '##CASO 7 · CHECK de formato (boleta de 10 dígitos)'
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('ABC123', 'Luis', 'Soto', '5599999999', 'lsoto7@alumno.ipn.mx', '99999990006', 'ISC', 8, 1);
\echo '##CASO 8 · CHECK de lista de valores (carrera)'
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('2026630008', 'Luis', 'Soto', '5599999999', 'lsoto8@alumno.ipn.mx', '99999990007', 'MED', 8, 1);
\echo '##CASO 9 · CHECK entre columnas (hora_fin posterior a hora_inicio)'
INSERT INTO actividad_deportiva (id_seleccion, num_actividad, fecha, hora_inicio, hora_fin, lugar) VALUES (1, 98, DATE '2027-01-10', '18:00', '17:00', 'Cancha 1 ESCOM');
\echo '##CASO 10 · Disparador entre tablas (teléfono de emergencia distinto del propio)'
INSERT INTO estudiante_telefono_emergencia (boleta, telefono) VALUES (:'b', :'t_exist');
\echo '##CASO 11 · CHECK de formato (archivo del documento médico)'
INSERT INTO documento_medico (boleta, num_oficio, fecha_emision, fecha_vencimiento, tipo_documento, archivo) VALUES (:'b', 'OF-050', CURRENT_DATE, CURRENT_DATE + 365, 'examen', 'docs/virus.exe');
\echo '##CASO 12 · UNIQUE compuesta (una evaluación por estudiante y día)'
INSERT INTO evaluacion_beca (boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, resultado) VALUES (:'be', 50, :'fe', 9, 0, 'acreedor');
\echo '##CASO 13 · CHECK de regla de negocio (acreedor con 3 adeudos)'
INSERT INTO evaluacion_beca (boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, resultado) VALUES (:'be', 51, DATE '2020-01-15', 9, 3, 'acreedor');

\echo '##CASO 14 · CHECK de formato (archivo del justificante)'
INSERT INTO justificante (id_solicitud, fecha_caducidad, archivo) VALUES (1, CURRENT_DATE + 30, 'justificantes/J99999.exe');
