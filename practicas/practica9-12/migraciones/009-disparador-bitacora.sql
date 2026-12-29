-- =====================================================================
-- Migración 009 · Disparador AFTER de auditoría (ejercicio 4.2, disparador 2)
--
-- REGLA DEL DOMINIO: todo cambio a los datos de un estudiante y a sus solicitudes debe dejar rastro de quién lo hizo,
-- cuándo y qué cambió (un justificante o una baja pueden ser reclamados después).
-- ¿Por qué no basta una restricción declarativa? Ninguna restricción (CHECK, UNIQUE, FK) escribe en otra tabla ni sabe quién
-- es el usuario: la auditoría es un EFECTO, no una condición. Hace falta código que se ejecute después del cambio.
--
-- Diseño:
--   * AFTER ... FOR EACH ROW: se necesita el valor anterior y el nuevo de cada renglón (OLD y NEW).
--   * "quién" es session_user (el usuario que abrió la conexión), no current_user: dentro de un procedimiento
--     SECURITY DEFINER current_user sería el dueño del procedimiento.
--   * La función es SECURITY DEFINER: ningún rol de aplicación tiene permiso de escribir en bitacora_cambio; solo el
--     disparador lo hace. Así nadie puede falsificar ni borrar su propio rastro.
--   * En un UPDATE solo se guardan las columnas que cambiaron; si no cambió ninguna, no se escribe nada.
--   * Los datos personales (nss, telefono, correo) NO se copian a la bitácora: se registra '***' (se sabe que cambiaron, no sus valores).
-- =====================================================================
BEGIN;

CREATE TABLE bitacora_cambio (
    id_cambio    BIGINT GENERATED ALWAYS AS IDENTITY,
    cambiado_en  TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    usuario      TEXT        NOT NULL,
    tabla        TEXT        NOT NULL,
    operacion    CHAR(1)     NOT NULL,
    clave        TEXT        NOT NULL,
    antes        JSONB,
    despues      JSONB,
    CONSTRAINT pk_bitacora_cambio PRIMARY KEY (id_cambio),
    CONSTRAINT ck_bitacora_operacion CHECK (operacion IN ('I', 'U', 'D')),
    CONSTRAINT ck_bitacora_contenido CHECK (
        (operacion = 'I' AND antes IS NULL     AND despues IS NOT NULL) OR
        (operacion = 'U' AND antes IS NOT NULL AND despues IS NOT NULL) OR
        (operacion = 'D' AND antes IS NOT NULL AND despues IS NULL))
);
CREATE INDEX ix_bitacora_tabla_clave ON bitacora_cambio (tabla, clave, cambiado_en);

CREATE FUNCTION fn_bitacora() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    sensibles TEXT[] := ARRAY['nss', 'telefono', 'correo'];
    columna   TEXT := TG_ARGV[0];              -- nombre de la columna que identifica el renglón (boleta, id_solicitud)
    viejo JSONB; nuevo JSONB; d_antes JSONB; d_despues JSONB;
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN viejo := to_jsonb(OLD); END IF;
    IF TG_OP IN ('UPDATE', 'INSERT') THEN nuevo := to_jsonb(NEW); END IF;

    -- datos personales: se enmascaran
    IF viejo IS NOT NULL THEN
        SELECT viejo || COALESCE(jsonb_object_agg(c, '***'), '{}') INTO viejo FROM unnest(sensibles) c WHERE viejo ? c;
    END IF;
    IF nuevo IS NOT NULL THEN
        SELECT nuevo || COALESCE(jsonb_object_agg(c, '***'), '{}') INTO nuevo FROM unnest(sensibles) c WHERE nuevo ? c;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        -- solo lo que cambió (para los datos personales el valor enmascarado no distingue: se compara contra el renglón real)
        SELECT jsonb_object_agg(k, viejo -> k), jsonb_object_agg(k, nuevo -> k)
          INTO d_antes, d_despues
          FROM jsonb_object_keys(to_jsonb(NEW)) k
         WHERE to_jsonb(OLD) -> k IS DISTINCT FROM to_jsonb(NEW) -> k;
        IF d_antes IS NULL THEN RETURN NULL; END IF;            -- UPDATE que no cambió nada: no se audita
        viejo := d_antes; nuevo := d_despues;
    END IF;

    INSERT INTO bitacora_cambio (usuario, tabla, operacion, clave, antes, despues)
    VALUES (session_user, TG_TABLE_NAME, left(TG_OP, 1),
            COALESCE(to_jsonb(NEW) ->> columna, to_jsonb(OLD) ->> columna), viejo, nuevo);
    RETURN NULL;                                                  -- en un AFTER el valor de retorno se ignora
END $$;

CREATE TRIGGER trg_bitacora AFTER INSERT OR UPDATE OR DELETE ON estudiante
    FOR EACH ROW EXECUTE FUNCTION fn_bitacora('boleta');
CREATE TRIGGER trg_bitacora AFTER INSERT OR UPDATE OR DELETE ON solicitud_justificante_dato
    FOR EACH ROW EXECUTE FUNCTION fn_bitacora('id_solicitud');

COMMIT;
