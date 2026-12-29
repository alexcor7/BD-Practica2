-- =====================================================================
-- Migración 005 · Ejercicio de normalización con una tabla desnormalizada a propósito
-- (el esquema ya quedó en 3FN con las migraciones 003 y 004: ver normalizacion.md). Se construye con datos del dominio una tabla plana,
-- como la que alimentaría un reporte administrativo, y se normaliza MOVIENDO sus renglones.
--
-- Dependencias funcionales (reglas del negocio):
--   F1  id_solicitud            -> boleta, num_actividad, estado_solicitud ;  {boleta, num_actividad} -> id_solicitud
--   F2  boleta                  -> nombre_estudiante, carrera, id_seleccion     (un estudiante, una sola selección a la vez)
--   F3  id_seleccion, num_actividad -> tipo_actividad, fecha_actividad
--   F4  id_seleccion            -> nombre_seleccion, rama, id_deporte, id_entrenador
--   F5  id_deporte              -> nombre_deporte
--   F6  id_entrenador           -> nombre_entrenador
-- Claves candidatas de la tabla plana: {id_solicitud} y {boleta, num_actividad}.
-- F2 es una dependencia PARCIAL de la clave {boleta, num_actividad} (viola 2FN); F3..F6 son transitivas (violan 3FN).
-- Todo en el esquema norm_demo; no toca las tablas del proyecto.
-- =====================================================================
BEGIN;
CREATE SCHEMA norm_demo;

-- Tabla desnormalizada: un renglón por solicitud con todo lo que el reporte necesita
CREATE TABLE norm_demo.solicitud_plana AS
SELECT s.id_solicitud, s.boleta, e.nombre || ' ' || e.apellido_paterno AS nombre_estudiante, e.carrera,
       s.id_seleccion, sel.nombre AS nombre_seleccion, sel.rama,
       d.id_deporte, d.nombre AS nombre_deporte,
       sel.id_entrenador, p.nombre AS nombre_entrenador,
       s.num_actividad, a.tipo_actividad, a.fecha AS fecha_actividad, s.estado AS estado_solicitud
FROM solicitud_justificante s
JOIN estudiante e            USING (boleta)
JOIN seleccion sel           ON sel.id_seleccion = s.id_seleccion
JOIN deporte d               ON d.id_deporte = sel.id_deporte
JOIN personal_deportivo p    ON p.id_personal = sel.id_entrenador
JOIN actividad_deportiva a   ON a.id_seleccion = s.id_seleccion AND a.num_actividad = s.num_actividad;
ALTER TABLE norm_demo.solicitud_plana ADD PRIMARY KEY (id_solicitud);

-- Descomposición a 3FN (síntesis): una relación por determinante, y los renglones se MUEVEN con SELECT DISTINCT
CREATE TABLE norm_demo.deporte      AS SELECT DISTINCT id_deporte, nombre_deporte AS nombre FROM norm_demo.solicitud_plana;
CREATE TABLE norm_demo.entrenador   AS SELECT DISTINCT id_entrenador, nombre_entrenador AS nombre FROM norm_demo.solicitud_plana;
CREATE TABLE norm_demo.seleccion    AS SELECT DISTINCT id_seleccion, nombre_seleccion AS nombre, rama, id_deporte, id_entrenador FROM norm_demo.solicitud_plana;
CREATE TABLE norm_demo.estudiante   AS SELECT DISTINCT boleta, nombre_estudiante AS nombre, carrera, id_seleccion FROM norm_demo.solicitud_plana;
CREATE TABLE norm_demo.actividad    AS SELECT DISTINCT id_seleccion, num_actividad, tipo_actividad, fecha_actividad AS fecha FROM norm_demo.solicitud_plana;
CREATE TABLE norm_demo.solicitud    AS SELECT id_solicitud, boleta, num_actividad, estado_solicitud AS estado FROM norm_demo.solicitud_plana;

-- Claves y referencias (las dependencias se hacen cumplir con las claves: cada determinante es clave de su relación)
ALTER TABLE norm_demo.deporte    ADD PRIMARY KEY (id_deporte);
ALTER TABLE norm_demo.entrenador ADD PRIMARY KEY (id_entrenador);
ALTER TABLE norm_demo.seleccion  ADD PRIMARY KEY (id_seleccion),
    ADD FOREIGN KEY (id_deporte) REFERENCES norm_demo.deporte, ADD FOREIGN KEY (id_entrenador) REFERENCES norm_demo.entrenador;
ALTER TABLE norm_demo.estudiante ADD PRIMARY KEY (boleta), ADD FOREIGN KEY (id_seleccion) REFERENCES norm_demo.seleccion;
ALTER TABLE norm_demo.actividad  ADD PRIMARY KEY (id_seleccion, num_actividad),
    ADD FOREIGN KEY (id_seleccion) REFERENCES norm_demo.seleccion;
-- solicitud ya no lleva id_seleccion (sale de estudiante), así que su referencia a actividad no se puede declarar como FK
-- (igual que en la migración 004 de las tablas reales; allí la sustituyen disparadores).
ALTER TABLE norm_demo.solicitud  ADD PRIMARY KEY (id_solicitud), ADD UNIQUE (boleta, num_actividad),
    ADD FOREIGN KEY (boleta) REFERENCES norm_demo.estudiante;

-- Reunión sin pérdida: R1 ⨝ R2 ⨝ ... = la tabla plana, ni un renglón de más ni de menos
CREATE VIEW norm_demo.v_reunion AS
SELECT s.id_solicitud, s.boleta, e.nombre AS nombre_estudiante, e.carrera,
       e.id_seleccion, sel.nombre AS nombre_seleccion, sel.rama, d.id_deporte, d.nombre AS nombre_deporte,
       sel.id_entrenador, en.nombre AS nombre_entrenador,
       s.num_actividad, a.tipo_actividad, a.fecha AS fecha_actividad, s.estado AS estado_solicitud
FROM norm_demo.solicitud s
JOIN norm_demo.estudiante e USING (boleta)
JOIN norm_demo.actividad a ON a.id_seleccion = e.id_seleccion AND a.num_actividad = s.num_actividad
JOIN norm_demo.seleccion sel ON sel.id_seleccion = e.id_seleccion
JOIN norm_demo.deporte d USING (id_deporte)
JOIN norm_demo.entrenador en USING (id_entrenador);

DO $$
DECLARE falta bigint; sobra bigint;
BEGIN
    SELECT count(*) INTO falta FROM (SELECT * FROM norm_demo.solicitud_plana EXCEPT SELECT * FROM norm_demo.v_reunion) x;
    SELECT count(*) INTO sobra FROM (SELECT * FROM norm_demo.v_reunion EXCEPT SELECT * FROM norm_demo.solicitud_plana) x;
    IF falta <> 0 OR sobra <> 0 THEN RAISE EXCEPTION 'Reunión con pérdida: faltan %, sobran %', falta, sobra; END IF;
    RAISE NOTICE '005 ok: plana=% renglones; deporte=% entrenador=% seleccion=% estudiante=% actividad=% solicitud=%',
        (SELECT count(*) FROM norm_demo.solicitud_plana), (SELECT count(*) FROM norm_demo.deporte),
        (SELECT count(*) FROM norm_demo.entrenador), (SELECT count(*) FROM norm_demo.seleccion),
        (SELECT count(*) FROM norm_demo.estudiante), (SELECT count(*) FROM norm_demo.actividad), (SELECT count(*) FROM norm_demo.solicitud);
END $$;
COMMIT;
