-- =====================================================================
-- Migración 004 · solicitud_justificante a 2FN/3FN (Práctica 6-8, ejercicio 1.3)
--
-- Regla de dominio (confirmada por el equipo): un estudiante pertenece a UNA sola selección a la vez; puede
-- cambiarse de selección, pero no se conserva historial de pertenencia. Por eso, en la solicitud:
--     boleta -> id_seleccion       (la selección de la solicitud es siempre la del estudiante)
-- Con esa dependencia la clave candidata mínima es {boleta, num_actividad} (ya no {boleta, id_seleccion, num_actividad}) y
-- id_seleccion es un atributo no primo que depende de una PARTE de la clave => viola 2FN (redundancia: la selección se
-- guarda en cada solicitud y en el estudiante; si el estudiante cambia de selección hay que cambiarla en los dos lados).
--
-- Descomposición (reunión sin pérdida: lo común es {boleta}, clave de R1):
--     R1 estudiante (boleta, ..., id_seleccion)   -> YA existe: no se crea nada, la dependencia vive ahí
--     R2 solicitud_justificante_dato (id_solicitud, boleta, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta)
-- La referencia a la actividad, antes una FK compuesta (id_seleccion, num_actividad), ya no se puede declarar con FOREIGN KEY
-- (id_seleccion está en otra tabla): se conserva con disparadores (es el costo de normalizar; ver normalizacion.md).
--   * Al insertar/cambiar una solicitud: la actividad debe existir en la selección actual del estudiante      (antes: FK, SQLSTATE 23503)
--   * Al borrar una actividad con solicitudes: se rechaza                                                      (antes: ON DELETE RESTRICT)
--   * Al cambiar el número de una actividad: se propaga a sus solicitudes                                      (antes: ON UPDATE CASCADE)
--   * Al cambiar a un estudiante de selección: se rechaza si tiene solicitudes (hay que resolverlas antes)      (decisión; sin historial)
-- Compatibilidad: la vista `solicitud_justificante` reconstruye R1 ⨝ R2 con el nombre y las columnas de siempre (incluida id_seleccion),
-- y sus disparadores INSTEAD OF aceptan INSERT/UPDATE/DELETE como antes: las prácticas 3-5 y la aplicación siguen sin cambios.
-- Los datos no se recargan: son los mismos renglones (se comprueba con una instantánea).
-- =====================================================================
BEGIN;

CREATE TEMP TABLE _antes ON COMMIT DROP AS
    SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta FROM solicitud_justificante;

-- 1. Los datos deben cumplir la regla (si no, la migración se detiene)
DO $$
DECLARE n bigint;
BEGIN
    SELECT count(*) INTO n FROM solicitud_justificante s JOIN estudiante e USING (boleta) WHERE e.id_seleccion <> s.id_seleccion;
    IF n > 0 THEN RAISE EXCEPTION 'Hay % solicitudes cuya selección no es la del estudiante; corríjalas antes de migrar', n; END IF;
END $$;

-- 2. R2: la tabla pierde id_seleccion (y con ella uq_solicitud_natural, fk_solicitud_actividad e ix_solicitud_actividad)
ALTER TABLE solicitud_justificante RENAME TO solicitud_justificante_dato;
ALTER TABLE solicitud_justificante_dato DROP COLUMN id_seleccion;
ALTER TABLE solicitud_justificante_dato ADD CONSTRAINT uq_solicitud_boleta_actividad UNIQUE (boleta, num_actividad);
CREATE INDEX ix_solicitud_num_actividad ON solicitud_justificante_dato (num_actividad);

-- 3. Disparadores que sustituyen a la FK compuesta
CREATE FUNCTION fn_solicitud_actividad_valida() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estudiante e JOIN actividad_deportiva a ON a.id_seleccion = e.id_seleccion
                   WHERE e.boleta = NEW.boleta AND a.num_actividad = NEW.num_actividad) THEN
        RAISE EXCEPTION 'La actividad % no existe en la selección del estudiante %', NEW.num_actividad, NEW.boleta
            USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_solicitud_actividad';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_solicitud_actividad BEFORE INSERT OR UPDATE OF boleta, num_actividad ON solicitud_justificante_dato
    FOR EACH ROW EXECUTE FUNCTION fn_solicitud_actividad_valida();

CREATE FUNCTION fn_actividad_con_solicitudes() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF EXISTS (SELECT 1 FROM solicitud_justificante_dato s JOIN estudiante e USING (boleta)
                   WHERE e.id_seleccion = OLD.id_seleccion AND s.num_actividad = OLD.num_actividad) THEN
            RAISE EXCEPTION 'La actividad % de la selección % tiene solicitudes de justificante; no se puede borrar', OLD.num_actividad, OLD.id_seleccion
                USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_solicitud_actividad';
        END IF;
        RETURN OLD;
    END IF;
    -- UPDATE: un cambio en cascada (p. ej. de la clave de la selección) ya mueve también a los estudiantes
    IF pg_trigger_depth() > 1 THEN RETURN NEW; END IF;
    IF NEW.num_actividad IS DISTINCT FROM OLD.num_actividad AND NEW.id_seleccion = OLD.id_seleccion THEN
        UPDATE solicitud_justificante_dato s SET num_actividad = NEW.num_actividad
         WHERE s.num_actividad = OLD.num_actividad AND s.boleta IN (SELECT boleta FROM estudiante WHERE id_seleccion = OLD.id_seleccion);
    ELSIF NEW.id_seleccion IS DISTINCT FROM OLD.id_seleccion AND EXISTS (
            SELECT 1 FROM solicitud_justificante_dato s JOIN estudiante e USING (boleta)
            WHERE e.id_seleccion = OLD.id_seleccion AND s.num_actividad = OLD.num_actividad) THEN
        RAISE EXCEPTION 'La actividad % tiene solicitudes; no se puede pasar a otra selección', OLD.num_actividad
            USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_solicitud_actividad';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_actividad_borra BEFORE DELETE ON actividad_deportiva
    FOR EACH ROW EXECUTE FUNCTION fn_actividad_con_solicitudes();
CREATE TRIGGER trg_actividad_cambia AFTER UPDATE OF id_seleccion, num_actividad ON actividad_deportiva
    FOR EACH ROW EXECUTE FUNCTION fn_actividad_con_solicitudes();

CREATE FUNCTION fn_estudiante_cambia_seleccion() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF pg_trigger_depth() > 1 THEN RETURN NEW; END IF;      -- cascada de la clave de la selección
    IF EXISTS (SELECT 1 FROM solicitud_justificante_dato WHERE boleta = OLD.boleta) THEN
        RAISE EXCEPTION 'El estudiante % tiene solicitudes de la selección actual; resuélvalas o elimínelas antes de cambiarlo de selección', OLD.boleta
            USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_solicitud_actividad';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_estudiante_cambia_seleccion BEFORE UPDATE OF id_seleccion ON estudiante
    FOR EACH ROW WHEN (OLD.id_seleccion IS DISTINCT FROM NEW.id_seleccion) EXECUTE FUNCTION fn_estudiante_cambia_seleccion();

-- 4. Vista de reunión R1 ⨝ R2 con el nombre y las columnas originales
CREATE VIEW solicitud_justificante AS
    SELECT s.id_solicitud, s.boleta, e.id_seleccion, s.num_actividad, s.fecha_solicitud, s.motivo, s.estado, s.fecha_respuesta
    FROM solicitud_justificante_dato s JOIN estudiante e USING (boleta);

CREATE FUNCTION fn_solicitud_escribe() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE sel integer;
BEGIN
    SELECT id_seleccion INTO sel FROM estudiante WHERE boleta = NEW.boleta;
    IF sel IS NOT NULL AND NEW.id_seleccion IS NOT NULL AND NEW.id_seleccion <> sel THEN
        RAISE EXCEPTION 'La solicitud debe ser de una actividad de la selección del estudiante (%), no de la %', sel, NEW.id_seleccion
            USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_solicitud_actividad';
    END IF;
    NEW.id_seleccion := sel;
    IF TG_OP = 'INSERT' THEN
        NEW.fecha_solicitud := COALESCE(NEW.fecha_solicitud, CURRENT_DATE);
        NEW.estado := COALESCE(NEW.estado, 'pendiente');
        INSERT INTO solicitud_justificante_dato (boleta, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta)
        VALUES (NEW.boleta, NEW.num_actividad, NEW.fecha_solicitud, NEW.motivo, NEW.estado, NEW.fecha_respuesta)
        RETURNING id_solicitud INTO NEW.id_solicitud;
    ELSE
        UPDATE solicitud_justificante_dato
           SET boleta = NEW.boleta, num_actividad = NEW.num_actividad, fecha_solicitud = NEW.fecha_solicitud,
               motivo = NEW.motivo, estado = NEW.estado, fecha_respuesta = NEW.fecha_respuesta
         WHERE id_solicitud = OLD.id_solicitud;
    END IF;
    RETURN NEW;
END $$;
CREATE FUNCTION fn_solicitud_borra() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN DELETE FROM solicitud_justificante_dato WHERE id_solicitud = OLD.id_solicitud; RETURN OLD; END $$;
CREATE TRIGGER trg_solicitud_ins INSTEAD OF INSERT ON solicitud_justificante FOR EACH ROW EXECUTE FUNCTION fn_solicitud_escribe();
CREATE TRIGGER trg_solicitud_upd INSTEAD OF UPDATE ON solicitud_justificante FOR EACH ROW EXECUTE FUNCTION fn_solicitud_escribe();
CREATE TRIGGER trg_solicitud_del INSTEAD OF DELETE ON solicitud_justificante FOR EACH ROW EXECUTE FUNCTION fn_solicitud_borra();

-- 5. Permisos: los mismos que tenía la tabla (si los roles de la práctica 4 existen)
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_consulta') THEN
        GRANT SELECT ON solicitud_justificante, solicitud_justificante_dato TO rol_consulta;
    END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_app') THEN
        GRANT SELECT, INSERT, UPDATE, DELETE ON solicitud_justificante, solicitud_justificante_dato TO rol_app;
    END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_admin') THEN
        GRANT ALL ON solicitud_justificante, solicitud_justificante_dato TO rol_admin;
    END IF;
END $$;

-- 6. Prueba de reunión sin pérdida: la vista devuelve EXACTAMENTE lo que había antes
DO $$
DECLARE falta bigint; sobra bigint;
BEGIN
    SELECT count(*) INTO falta FROM (SELECT * FROM _antes EXCEPT SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta FROM solicitud_justificante) x;
    SELECT count(*) INTO sobra FROM (SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta FROM solicitud_justificante EXCEPT SELECT * FROM _antes) x;
    IF falta <> 0 OR sobra <> 0 THEN RAISE EXCEPTION 'La migración 004 alteró datos (faltan %, sobran %)', falta, sobra; END IF;
    RAISE NOTICE '004 ok: % solicitudes conservadas, 0 perdidas, 0 espurias', (SELECT count(*) FROM _antes);
END $$;

COMMIT;
