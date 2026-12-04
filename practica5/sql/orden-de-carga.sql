-- Demostración: el orden de carga lo imponen las claves foráneas.
-- Se ejecuta sobre una base vacía (esquema + migraciones), sin datos, desde la raíz del repositorio.
\set ON_ERROR_STOP off
\echo '--- Intento 1: documento_medico (hija) ANTES que estudiante (padre) ---'
CREATE TEMP TABLE stg_doc AS SELECT boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, archivo FROM documento_medico WITH NO DATA;
\copy stg_doc FROM 'practica4/datos/documento_medico.csv' CSV HEADER
INSERT INTO documento_medico SELECT * FROM stg_doc;
\echo '--- Intento 2: estudiante ANTES que seleccion (todo estudiante exige una selección) ---'
CREATE TEMP TABLE stg_est AS SELECT boleta, nombre, apellido_paterno, apellido_materno, telefono, correo, nss, carrera, promedio, adeudos, id_seleccion FROM estudiante WITH NO DATA;
\copy stg_est FROM 'practica4/datos/estudiante.csv' CSV HEADER
INSERT INTO estudiante SELECT * FROM stg_est;
\echo '--- Intento 3: el orden de poblar/carga.sql: deporte, personal_deportivo, entrenador, seleccion, estudiante, documento_medico ---'
BEGIN;
CREATE TEMP TABLE stg_dep AS SELECT * FROM deporte WITH NO DATA;
CREATE TEMP TABLE stg_per AS SELECT id_personal, nombre, telefono, correo, tipo FROM personal_deportivo WITH NO DATA;
CREATE TEMP TABLE stg_ent AS SELECT id_personal, tipo, certificacion FROM entrenador WITH NO DATA;
CREATE TEMP TABLE stg_sel AS SELECT id_seleccion, nombre, rama, estado, id_deporte, id_entrenador FROM seleccion WITH NO DATA;
CREATE TEMP TABLE stg_ges AS SELECT id_personal, tipo, cargo, nivel_acceso FROM gestor_deportivo WITH NO DATA;
\copy stg_dep FROM 'practica4/datos/deporte.csv' CSV HEADER
\copy stg_per FROM 'practica4/datos/personal_deportivo.csv' CSV HEADER
\copy stg_ent FROM 'practica4/datos/entrenador.csv' CSV HEADER
\copy stg_ges FROM 'practica4/datos/gestor_deportivo.csv' CSV HEADER
\copy stg_sel FROM 'practica4/datos/seleccion.csv' CSV HEADER
INSERT INTO deporte OVERRIDING SYSTEM VALUE SELECT * FROM stg_dep;
INSERT INTO personal_deportivo OVERRIDING SYSTEM VALUE SELECT * FROM stg_per;
INSERT INTO entrenador SELECT * FROM stg_ent;
INSERT INTO gestor_deportivo SELECT * FROM stg_ges;
INSERT INTO seleccion OVERRIDING SYSTEM VALUE SELECT * FROM stg_sel;
INSERT INTO estudiante SELECT * FROM stg_est;
INSERT INTO documento_medico SELECT * FROM stg_doc;
COMMIT;
SELECT (SELECT count(*) FROM seleccion) AS selecciones, (SELECT count(*) FROM estudiante) AS estudiantes, (SELECT count(*) FROM documento_medico) AS documentos;
