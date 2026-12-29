-- =====================================================================
-- Migración 003 · evaluacion_beca a 3FN (Práctica 6-8, ejercicio 1.3)
--
-- Dependencia que se elimina (regla de negocio, ya escrita como CHECK ck_evaluacion_regla):
--     {promedio, adeudos} -> resultado        (acreedor <=> promedio >= 6.0 AND adeudos <= 1)
-- La clave es {boleta, num_evaluacion}; {promedio, adeudos} no es superclave, y resultado no es primo:
-- dependencia transitiva => viola 3FN (anomalía de actualización: cambiar promedio sin cambiar resultado).
--
-- Descomposición (reunión sin pérdida, los atributos comunes {promedio, adeudos} son clave de R2):
--     R1 evaluacion_beca_dato (boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos)
--     R2 regla_beca           (promedio, adeudos, resultado)   -> función fn_resultado_beca (R2 es infinita: no se almacena)
-- Compatibilidad: la vista `evaluacion_beca` reconstruye R1 ⨝ R2 con el mismo nombre y columnas de antes,
-- y sus disparadores INSTEAD OF aceptan INSERT/UPDATE con `resultado` (lo verifican contra la regla),
-- de modo que los scripts de las prácticas 3-5 y la aplicación siguen funcionando sin cambios.
-- Los datos no se recargan: se conservan los mismos renglones (se comprueba con una instantánea).
-- =====================================================================
BEGIN;

-- 0. Instantánea para demostrar que la migración no pierde ni inventa datos
CREATE TEMP TABLE _antes ON COMMIT DROP AS
    SELECT boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, resultado FROM evaluacion_beca;

-- 1. Los datos existentes deben cumplir la regla (si no, la migración se detiene)
DO $$
DECLARE n bigint;
BEGIN
    SELECT count(*) INTO n FROM evaluacion_beca
     WHERE (resultado = 'acreedor') <> (promedio >= 6.0 AND adeudos <= 1);
    IF n > 0 THEN RAISE EXCEPTION 'Hay % evaluaciones que no cumplen la regla de beca; corríjalas antes de migrar', n; END IF;
END $$;

-- 2. R2: la regla, como función pura (misma regla que el CHECK que se retira)
CREATE FUNCTION fn_resultado_beca(p NUMERIC, a INTEGER) RETURNS VARCHAR(12)
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS
$$ SELECT CASE WHEN p >= 6.0 AND a <= 1 THEN 'acreedor' ELSE 'no_acreedor' END::varchar(12) $$;

-- 3. R1: la tabla pierde la columna dependiente y su CHECK
ALTER TABLE evaluacion_beca RENAME TO evaluacion_beca_dato;
ALTER TABLE evaluacion_beca_dato DROP CONSTRAINT ck_evaluacion_regla;
ALTER TABLE evaluacion_beca_dato DROP CONSTRAINT ck_evaluacion_resultado;
ALTER TABLE evaluacion_beca_dato DROP COLUMN resultado;

-- 4. Vista de reunión R1 ⨝ R2 con el nombre y las columnas originales
CREATE VIEW evaluacion_beca AS
    SELECT boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos,
           fn_resultado_beca(promedio, adeudos) AS resultado
    FROM evaluacion_beca_dato;

CREATE FUNCTION fn_evaluacion_beca_escribe() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.resultado IS NOT NULL AND NEW.resultado NOT IN ('acreedor', 'no_acreedor') THEN
        RAISE EXCEPTION 'resultado "%" no es válido (acreedor | no_acreedor)', NEW.resultado USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.resultado IS NOT NULL AND NEW.resultado <> fn_resultado_beca(NEW.promedio, NEW.adeudos) THEN
        RAISE EXCEPTION 'resultado "%" contradice la regla de beca para promedio % y adeudos % (corresponde "%")',
            NEW.resultado, NEW.promedio, NEW.adeudos, fn_resultado_beca(NEW.promedio, NEW.adeudos)
            USING ERRCODE = 'check_violation';
    END IF;
    IF TG_OP = 'INSERT' THEN
        INSERT INTO evaluacion_beca_dato (boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos)
        VALUES (NEW.boleta, NEW.num_evaluacion, COALESCE(NEW.fecha_evaluacion, CURRENT_DATE), NEW.promedio, NEW.adeudos);
    ELSE
        UPDATE evaluacion_beca_dato
           SET boleta = NEW.boleta, num_evaluacion = NEW.num_evaluacion, fecha_evaluacion = NEW.fecha_evaluacion,
               promedio = NEW.promedio, adeudos = NEW.adeudos
         WHERE boleta = OLD.boleta AND num_evaluacion = OLD.num_evaluacion;
    END IF;
    RETURN NEW;
END $$;

CREATE FUNCTION fn_evaluacion_beca_borra() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    DELETE FROM evaluacion_beca_dato WHERE boleta = OLD.boleta AND num_evaluacion = OLD.num_evaluacion;
    RETURN OLD;
END $$;

CREATE TRIGGER trg_evaluacion_beca_ins INSTEAD OF INSERT ON evaluacion_beca
    FOR EACH ROW EXECUTE FUNCTION fn_evaluacion_beca_escribe();
CREATE TRIGGER trg_evaluacion_beca_upd INSTEAD OF UPDATE ON evaluacion_beca
    FOR EACH ROW EXECUTE FUNCTION fn_evaluacion_beca_escribe();
CREATE TRIGGER trg_evaluacion_beca_del INSTEAD OF DELETE ON evaluacion_beca
    FOR EACH ROW EXECUTE FUNCTION fn_evaluacion_beca_borra();

-- 5. Permisos: los mismos que tenía la tabla (si los roles de la práctica 4 existen)
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_consulta') THEN
        GRANT SELECT ON evaluacion_beca, evaluacion_beca_dato TO rol_consulta;
    END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_app') THEN
        GRANT SELECT, INSERT, UPDATE ON evaluacion_beca, evaluacion_beca_dato TO rol_app;
    END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_admin') THEN
        GRANT ALL ON evaluacion_beca, evaluacion_beca_dato TO rol_admin;
    END IF;
END $$;

-- 6. Prueba de reunión sin pérdida: lo que hay ahora es EXACTAMENTE lo que había antes
DO $$
DECLARE falta bigint; sobra bigint;
BEGIN
    SELECT count(*) INTO falta FROM (SELECT * FROM _antes EXCEPT SELECT boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, resultado FROM evaluacion_beca) x;
    SELECT count(*) INTO sobra FROM (SELECT boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, resultado FROM evaluacion_beca EXCEPT SELECT * FROM _antes) x;
    IF falta <> 0 OR sobra <> 0 THEN RAISE EXCEPTION 'La migración 003 alteró datos (faltan %, sobran %)', falta, sobra; END IF;
    RAISE NOTICE '003 ok: % evaluaciones conservadas, 0 perdidas, 0 espurias', (SELECT count(*) FROM _antes);
END $$;

COMMIT;
