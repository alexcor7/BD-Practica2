-- =====================================================================
-- Migración 001 · Dominios y restricciones de columna (Práctica 4)
-- Parte de: practicas/practica3/proyecto-propio/sql/esquema.sql
-- Se ejecuta con:  psql -d practica4 -v ON_ERROR_STOP=1 -1 -f 001-dominios.sql
-- Cada restricción lleva su regla del dominio en el comentario.
-- =====================================================================

-- ---------- Dominios que se repiten en varias tablas ------------------
-- Regla: un correo institucional/personal tiene la forma usuario@dominio.tld
CREATE DOMAIN d_correo AS VARCHAR(100)
    CONSTRAINT ck_d_correo CHECK (VALUE ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$');
-- Regla: un teléfono son solo dígitos, de 10 (México) a 15 (E.164)
CREATE DOMAIN d_telefono AS VARCHAR(15)
    CONSTRAINT ck_d_telefono CHECK (VALUE ~ '^[0-9]{10,15}$');
-- Regla: la escala de calificación del IPN va de 0 a 10
CREATE DOMAIN d_calificacion AS NUMERIC(4,2)
    CONSTRAINT ck_d_calificacion CHECK (VALUE BETWEEN 0 AND 10);
-- Regla: no existen cantidades negativas de materias adeudadas
CREATE DOMAIN d_conteo AS SMALLINT
    CONSTRAINT ck_d_conteo CHECK (VALUE >= 0);

-- ---------- Se reemplazan los CHECK sueltos por los dominios ----------
ALTER TABLE personal_deportivo DROP CONSTRAINT ck_personal_correo, DROP CONSTRAINT ck_personal_telefono;
ALTER TABLE personal_deportivo ALTER COLUMN correo   TYPE d_correo,
                               ALTER COLUMN telefono TYPE d_telefono;

ALTER TABLE estudiante DROP CONSTRAINT ck_estudiante_tel,
                       DROP CONSTRAINT ck_estudiante_prom, DROP CONSTRAINT ck_estudiante_adeud;
ALTER TABLE estudiante ALTER COLUMN correo              TYPE d_correo,
                       ALTER COLUMN telefono            TYPE d_telefono,
                       ALTER COLUMN promedio            TYPE d_calificacion,
                       ALTER COLUMN adeudos             TYPE d_conteo;

ALTER TABLE evaluacion_beca DROP CONSTRAINT ck_evaluacion_promedio, DROP CONSTRAINT ck_evaluacion_adeudos;
-- El teléfono de emergencia (multivaluado) usa el mismo dominio
ALTER TABLE estudiante_telefono_emergencia DROP CONSTRAINT ck_telemerg_formato;
ALTER TABLE estudiante_telefono_emergencia ALTER COLUMN telefono TYPE d_telefono;

ALTER TABLE evaluacion_beca ALTER COLUMN promedio TYPE d_calificacion,
                            ALTER COLUMN adeudos  TYPE d_conteo;

-- ---------- NUEVOS CHECK ----------------------------------------------
-- Regla: la carrera debe ser una de las que imparte la escuela
ALTER TABLE estudiante ADD CONSTRAINT ck_estudiante_carrera CHECK (carrera IN ('ISC', 'IIA', 'LCD'));
-- Regla: el contacto de emergencia debe ser otra línea, no el teléfono del propio estudiante.
-- Compara dos tablas, así que no cabe en un CHECK: se usa un disparador (BEFORE INSERT/UPDATE).
CREATE FUNCTION fn_telemerg_distinto() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM estudiante e WHERE e.boleta = NEW.boleta AND e.telefono = NEW.telefono) THEN
        RAISE EXCEPTION 'El teléfono de emergencia % es el mismo teléfono del estudiante %', NEW.telefono, NEW.boleta
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_telemerg_distinto BEFORE INSERT OR UPDATE ON estudiante_telefono_emergencia
    FOR EACH ROW EXECUTE FUNCTION fn_telemerg_distinto();
-- Regla: nombre y primer apellido del estudiante no pueden estar en blanco
ALTER TABLE estudiante ADD CONSTRAINT ck_estudiante_nombre CHECK (btrim(nombre) <> '' AND btrim(apellido_paterno) <> '');
ALTER TABLE personal_deportivo ADD CONSTRAINT ck_personal_nombre CHECK (btrim(nombre) <> '');
-- Regla: el documento médico es un archivo digital en formato admitido
ALTER TABLE documento_medico ADD CONSTRAINT ck_documento_archivo CHECK (archivo ~* '\.(pdf|jpg|jpeg|png)$');
-- Regla: no se aceptan documentos con fechas anteriores al año 2000 (error de captura)
ALTER TABLE documento_medico ADD CONSTRAINT ck_documento_emision_minima CHECK (fecha_emision >= DATE '2000-01-01');
-- Regla: el lugar de la actividad no puede ir vacío
ALTER TABLE actividad_deportiva ADD CONSTRAINT ck_actividad_lugar CHECK (btrim(lugar) <> '');
-- Regla: el motivo de una solicitud debe explicarse (mínimo 5 caracteres)
ALTER TABLE solicitud_justificante ADD CONSTRAINT ck_solicitud_motivo CHECK (char_length(btrim(motivo)) >= 5);
-- Regla: el sistema empieza a operar en 2020; no hay solicitudes anteriores
ALTER TABLE solicitud_justificante ADD CONSTRAINT ck_solicitud_fecha_minima CHECK (fecha_solicitud >= DATE '2020-01-01');

-- Regla: el justificante es un archivo digital en formato admitido
ALTER TABLE justificante ADD CONSTRAINT ck_justificante_archivo CHECK (archivo ~* '\.(pdf|jpg|jpeg|png)$');

-- ---------- NUEVOS UNIQUE --------------------------------------------
-- Regla: un archivo digital corresponde a un solo documento médico
ALTER TABLE documento_medico ADD CONSTRAINT uq_documento_archivo UNIQUE (archivo);
-- Regla: un archivo digital corresponde a un solo justificante
ALTER TABLE justificante ADD CONSTRAINT uq_justificante_archivo UNIQUE (archivo);
-- Regla: una selección no tiene dos actividades que empiecen a la misma hora el mismo día
ALTER TABLE actividad_deportiva ADD CONSTRAINT uq_actividad_horario UNIQUE (id_seleccion, fecha, hora_inicio);
-- Regla: un estudiante se evalúa para la beca como máximo una vez al día
ALTER TABLE evaluacion_beca ADD CONSTRAINT uq_evaluacion_fecha UNIQUE (boleta, fecha_evaluacion);

-- ---------- NUEVOS DEFAULT --------------------------------------------
-- Regla: la fecha de registro es el momento en que el estudiante entra al sistema
ALTER TABLE estudiante ADD COLUMN fecha_registro TIMESTAMPTZ NOT NULL DEFAULT now();
-- Regla: por omisión una actividad es un entrenamiento; un documento se emite hoy
ALTER TABLE actividad_deportiva ALTER COLUMN tipo_actividad SET DEFAULT 'entrenamiento';
ALTER TABLE documento_medico    ALTER COLUMN fecha_emision  SET DEFAULT CURRENT_DATE;
