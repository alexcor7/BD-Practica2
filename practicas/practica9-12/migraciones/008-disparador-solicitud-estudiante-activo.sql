-- =====================================================================
-- Migración 008 · Disparador BEFORE que rechaza una operación (ejercicio 4.2, disparador 1)
--
-- REGLA DEL DOMINIO: un estudiante dado de baja (fecha_baja no nula) no puede abrir solicitudes de justificante nuevas.
--   (La baja de la migración 002 conserva el historial del estudiante, pero ya no pertenece a ninguna actividad vigente.)
-- ¿Por qué no basta CHECK, UNIQUE o una clave foránea?
--   * CHECK solo ve el renglón que se escribe; la baja está en OTRA tabla (estudiante), y un CHECK con subconsulta no está permitido.
--   * La clave foránea comprueba que el estudiante EXISTA, no que esté activo; no puede mirar el valor de fecha_baja.
--   * Una clave foránea hacia una vista de activos tampoco existe en SQL.
-- La aplicación ya filtra por fecha_baja IS NULL (app/web/api/solicitar.php); el disparador garantiza lo mismo
-- cuando escribe cualquier otro programa, un script o un administrador.
-- Solo actúa en INSERT: las solicitudes que el estudiante ya tenía antes de su baja se pueden seguir resolviendo.
-- Nivel: por FILA (necesita el boleta de cada renglón nuevo).
-- Se pone sobre la tabla base (solicitud_justificante_dato): la vista solicitud_justificante escribe ahí.
-- =====================================================================
BEGIN;

CREATE FUNCTION fn_solicitud_estudiante_activo() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE baja DATE;
BEGIN
    SELECT e.fecha_baja INTO baja FROM estudiante e WHERE e.boleta = NEW.boleta;
    IF baja IS NOT NULL THEN
        RAISE EXCEPTION 'El estudiante % está dado de baja desde % y no puede solicitar justificantes', NEW.boleta, baja
            USING ERRCODE = 'check_violation',
                  HINT = 'Solo los estudiantes activos (fecha_baja IS NULL) pueden abrir solicitudes nuevas.';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_solicitud_estudiante_activo
    BEFORE INSERT ON solicitud_justificante_dato
    FOR EACH ROW EXECUTE FUNCTION fn_solicitud_estudiante_activo();

COMMIT;
