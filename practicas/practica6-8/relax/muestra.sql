-- Muestra determinista (sin azar) de la base normalizada: de 10 a 30 renglones por tabla, con integridad referencial.
-- Crea el esquema `muestra` con las mismas tablas que `public`; exportar-grupo.sh la vuelca al formato de grupo de RelaX.
-- Si la base cambia, se vuelve a ejecutar y la muestra (y grupo.txt) se regeneran con el mismo comando.
-- Se omiten nss, telefono y correo de las personas (datos personales que no hacen falta para las consultas).
\set ON_ERROR_STOP on
DROP SCHEMA IF EXISTS muestra CASCADE;
CREATE SCHEMA muestra;
BEGIN;

-- 1. Selecciones: las primeras 5 que tienen actividades de los tres tipos que usan las consultas
CREATE TEMP TABLE m_sel ON COMMIT DROP AS
SELECT s.* FROM seleccion s
WHERE (SELECT count(DISTINCT tipo_actividad) FROM actividad_deportiva a
        WHERE a.id_seleccion = s.id_seleccion AND a.tipo_actividad IN ('entrenamiento','partido','competencia')) = 3
ORDER BY s.id_seleccion LIMIT 5;

-- 1b. Otras 5 selecciones, solo como renglones de la tabla (llegar a 10 renglones); no se les toman estudiantes ni actividades
CREATE TEMP TABLE m_sel_all ON COMMIT DROP AS
SELECT * FROM m_sel
UNION ALL
(SELECT s.* FROM seleccion s WHERE s.id_seleccion NOT IN (SELECT id_seleccion FROM m_sel) ORDER BY s.id_seleccion LIMIT 5);

-- 2. Estudiantes: 6 por selección (los de menor boleta)
CREATE TEMP TABLE m_est ON COMMIT DROP AS
SELECT * FROM (SELECT e.*, row_number() OVER (PARTITION BY e.id_seleccion ORDER BY e.boleta) AS n
               FROM estudiante e WHERE e.id_seleccion IN (SELECT id_seleccion FROM m_sel)) x WHERE n <= 6;

-- 3. Solicitudes de esos estudiantes: 10 autorizadas, 3 rechazadas, 2 pendientes (hay justificantes, rechazos y pendientes)
CREATE TEMP TABLE m_sol ON COMMIT DROP AS
SELECT * FROM (SELECT s.*, row_number() OVER (PARTITION BY s.estado ORDER BY s.id_solicitud) AS n
               FROM solicitud_justificante s WHERE s.boleta IN (SELECT boleta FROM m_est)) x
WHERE (estado = 'autorizada' AND n <= 10) OR (estado = 'rechazada' AND n <= 3) OR (estado = 'pendiente' AND n <= 2);

-- 4. Actividades: las pedidas por las solicitudes + una de cada tipo por selección (para que la división tenga respuesta)
CREATE TEMP TABLE m_act ON COMMIT DROP AS
SELECT id_seleccion, num_actividad, tipo_actividad, fecha, hora_inicio, hora_fin, lugar FROM actividad_deportiva a
WHERE (a.id_seleccion, a.num_actividad) IN (SELECT id_seleccion, num_actividad FROM m_sol)
UNION
SELECT id_seleccion, num_actividad, tipo_actividad, fecha, hora_inicio, hora_fin, lugar
FROM (SELECT a.*, row_number() OVER (PARTITION BY a.id_seleccion, a.tipo_actividad ORDER BY a.num_actividad) AS n
      FROM actividad_deportiva a WHERE a.id_seleccion IN (SELECT id_seleccion FROM m_sel)
        AND a.tipo_actividad IN ('entrenamiento','partido','competencia')) y WHERE n = 1;

-- 5. Tablas que cuelgan: la muestra de cada tabla sale de los padres ya elegidos
CREATE TABLE muestra.deporte AS SELECT * FROM (
SELECT * FROM deporte WHERE id_deporte IN (SELECT id_deporte FROM m_sel_all)
UNION (SELECT * FROM deporte WHERE id_deporte NOT IN (SELECT id_deporte FROM m_sel_all) ORDER BY id_deporte LIMIT GREATEST(0, 10 - (SELECT count(DISTINCT id_deporte) FROM m_sel_all)))) x ORDER BY id_deporte;

CREATE TEMP TABLE m_personal ON COMMIT DROP AS
SELECT p.id_personal FROM personal_deportivo p
WHERE p.id_personal IN (SELECT id_entrenador FROM m_sel_all)
   OR p.id_personal IN (SELECT id_personal FROM autorizacion WHERE id_solicitud IN (SELECT id_solicitud FROM m_sol))
   OR p.tipo = 'GESTOR';
INSERT INTO m_personal   -- relleno hasta 10 entrenadores como mínimo
SELECT id_personal FROM entrenador WHERE id_personal NOT IN (SELECT id_personal FROM m_personal) ORDER BY id_personal
LIMIT GREATEST(0, 10 - (SELECT count(*) FROM entrenador WHERE id_personal IN (SELECT id_personal FROM m_personal)));

CREATE TABLE muestra.personal_deportivo AS SELECT id_personal, nombre, tipo FROM personal_deportivo WHERE id_personal IN (SELECT id_personal FROM m_personal) ORDER BY id_personal;
CREATE TABLE muestra.entrenador         AS SELECT id_personal, certificacion FROM entrenador WHERE id_personal IN (SELECT id_personal FROM m_personal) ORDER BY id_personal;
CREATE TABLE muestra.gestor_deportivo   AS SELECT id_personal, cargo, nivel_acceso FROM gestor_deportivo WHERE id_personal IN (SELECT id_personal FROM m_personal) ORDER BY id_personal;
CREATE TABLE muestra.seleccion          AS SELECT id_seleccion, nombre, rama, estado, id_deporte, id_entrenador FROM m_sel_all ORDER BY id_seleccion;
CREATE TABLE muestra.estudiante         AS SELECT boleta, nombre, apellido_paterno, apellido_materno, carrera, promedio, adeudos, id_seleccion FROM m_est ORDER BY boleta;
CREATE TABLE muestra.estudiante_telefono_emergencia AS
    SELECT boleta, telefono FROM (SELECT t.*, row_number() OVER (PARTITION BY boleta ORDER BY telefono) AS n FROM estudiante_telefono_emergencia t WHERE boleta IN (SELECT boleta FROM m_est)) x WHERE n = 1 ORDER BY boleta;
CREATE TABLE muestra.documento_medico   AS
    SELECT boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento FROM (SELECT d.*, row_number() OVER (PARTITION BY boleta ORDER BY num_oficio) AS n FROM documento_medico d WHERE boleta IN (SELECT boleta FROM m_est)) x WHERE n = 1 ORDER BY boleta;
CREATE TABLE muestra.actividad_deportiva AS SELECT id_seleccion, num_actividad, tipo_actividad, fecha, hora_inicio, hora_fin, lugar FROM m_act ORDER BY id_seleccion, num_actividad;
CREATE TABLE muestra.evaluacion_beca    AS   -- R1 reunida con R2 (resultado), como la vista de la base; 2 evaluaciones para los primeros 15 estudiantes
    SELECT boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, fn_resultado_beca(promedio, adeudos) AS resultado
    FROM (SELECT v.*, row_number() OVER (PARTITION BY boleta ORDER BY num_evaluacion) AS n FROM evaluacion_beca_dato v
          WHERE boleta IN (SELECT boleta FROM (SELECT boleta FROM m_est ORDER BY boleta LIMIT 15) q)) x
    WHERE n <= 2 ORDER BY boleta, num_evaluacion;
CREATE TABLE muestra.solicitud_justificante AS SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta FROM m_sol ORDER BY id_solicitud;
CREATE TABLE muestra.autorizacion       AS SELECT id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado FROM autorizacion WHERE id_solicitud IN (SELECT id_solicitud FROM m_sol) ORDER BY id_solicitud, id_personal;
CREATE TABLE muestra.justificante       AS SELECT id_justificante, id_solicitud, fecha_emision, fecha_caducidad, estado FROM justificante WHERE id_solicitud IN (SELECT id_solicitud FROM m_sol) ORDER BY id_justificante;

COMMIT;
