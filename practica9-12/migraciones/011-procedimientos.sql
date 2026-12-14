-- =====================================================================
-- Migración 011 · Procedimientos almacenados del dominio (ejercicio 4.3)
-- Los tres se llaman con CALL. Un CALL es una sola transacción: si el procedimiento lanza un error, el gestor deshace
-- todo lo que ya había escrito, incluido lo que revisan al COMMIT los disparadores diferidos de la práctica 3.
-- Son SECURITY DEFINER (se ejecutan con los permisos de su dueño) para que rol_app solo necesite EXECUTE (ejercicio 4.4);
-- por eso fijan search_path: sin eso un usuario podría ocultar tablas con objetos propios en su esquema.
-- Códigos de error (SQLSTATE) alineados con los que ya traduce app/web/api/solicitar.php:
--   23505 solicitud repetida · 23503 actividad que no existe en la selección · P0002 estudiante inexistente o dado de baja
-- =====================================================================
BEGIN;

-- ---------------------------------------------------------------------
-- 1. sp_registrar_solicitud: el estudiante pide justificante para una actividad de SU selección
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_registrar_solicitud(
    IN    p_boleta        VARCHAR,
    IN    p_num_actividad SMALLINT,
    IN    p_motivo        VARCHAR,
    INOUT p_id_solicitud  INTEGER DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE est RECORD;
BEGIN
    SELECT boleta, id_seleccion, fecha_baja INTO est FROM estudiante WHERE boleta = p_boleta;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el estudiante con boleta %', p_boleta USING ERRCODE = 'no_data_found';
    END IF;
    IF est.fecha_baja IS NOT NULL THEN
        RAISE EXCEPTION 'El estudiante % está dado de baja desde %', p_boleta, est.fecha_baja USING ERRCODE = 'no_data_found';
    END IF;
    IF p_motivo IS NULL OR char_length(btrim(p_motivo)) < 5 THEN
        RAISE EXCEPTION 'El motivo debe explicarse (mínimo 5 caracteres)' USING ERRCODE = 'check_violation';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM actividad_deportiva a WHERE a.id_seleccion = est.id_seleccion AND a.num_actividad = p_num_actividad) THEN
        RAISE EXCEPTION 'La actividad % no existe en la selección % del estudiante %', p_num_actividad, est.id_seleccion, p_boleta
            USING ERRCODE = 'foreign_key_violation',
                  HINT = 'Solo se puede pedir justificante de actividades de la propia selección.';
    END IF;
    IF EXISTS (SELECT 1 FROM solicitud_justificante_dato s WHERE s.boleta = p_boleta AND s.num_actividad = p_num_actividad) THEN
        RAISE EXCEPTION 'El estudiante % ya solicitó justificante para la actividad %', p_boleta, p_num_actividad
            USING ERRCODE = 'unique_violation';
    END IF;

    INSERT INTO solicitud_justificante_dato (boleta, num_actividad, motivo)
    VALUES (p_boleta, p_num_actividad, btrim(p_motivo))
    RETURNING id_solicitud INTO p_id_solicitud;
END $$;

-- ---------------------------------------------------------------------
-- 2. sp_resolver_solicitud: el entrenador y el gestor firman; si ambos autorizan, se genera el justificante.
--    Toca TRES tablas: autorizacion (2 renglones), solicitud_justificante_dato (estado y fecha) y justificante.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_resolver_solicitud(
    IN p_id_solicitud   INTEGER,
    IN p_id_entrenador  INTEGER,
    IN p_res_entrenador VARCHAR,
    IN p_id_gestor      INTEGER,
    IN p_res_gestor     VARCHAR,
    IN p_observacion    VARCHAR DEFAULT NULL,
    IN p_fecha          DATE    DEFAULT CURRENT_DATE,
    IN p_vigencia_dias  INTEGER DEFAULT 30,
    INOUT p_estado_final VARCHAR DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE sol RECORD; tipo_e VARCHAR; tipo_g VARCHAR; id_just INTEGER;
BEGIN
    SELECT id_solicitud, estado, fecha_solicitud INTO sol FROM solicitud_justificante_dato WHERE id_solicitud = p_id_solicitud FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe la solicitud %', p_id_solicitud USING ERRCODE = 'no_data_found';
    END IF;
    IF sol.estado <> 'pendiente' THEN
        RAISE EXCEPTION 'La solicitud % ya está %: no se puede resolver de nuevo', p_id_solicitud, sol.estado USING ERRCODE = 'check_violation';
    END IF;
    IF p_res_entrenador NOT IN ('autorizada', 'rechazada') OR p_res_gestor NOT IN ('autorizada', 'rechazada') THEN
        RAISE EXCEPTION 'El resultado de cada firma debe ser "autorizada" o "rechazada"' USING ERRCODE = 'check_violation';
    END IF;
    SELECT tipo INTO tipo_e FROM personal_deportivo WHERE id_personal = p_id_entrenador;
    SELECT tipo INTO tipo_g FROM personal_deportivo WHERE id_personal = p_id_gestor;
    IF tipo_e IS DISTINCT FROM 'ENTRENADOR' THEN
        RAISE EXCEPTION 'El personal % no es un entrenador (tipo: %)', p_id_entrenador, COALESCE(tipo_e, 'no existe') USING ERRCODE = 'check_violation';
    END IF;
    IF tipo_g IS DISTINCT FROM 'GESTOR' THEN
        RAISE EXCEPTION 'El personal % no es un gestor deportivo (tipo: %)', p_id_gestor, COALESCE(tipo_g, 'no existe') USING ERRCODE = 'check_violation';
    END IF;
    IF p_fecha < sol.fecha_solicitud THEN
        RAISE EXCEPTION 'La firma (%) no puede ser anterior a la solicitud (%)', p_fecha, sol.fecha_solicitud USING ERRCODE = 'check_violation';
    END IF;

    p_estado_final := CASE WHEN 'rechazada' IN (p_res_entrenador, p_res_gestor) THEN 'rechazada' ELSE 'autorizada' END;

    INSERT INTO autorizacion (id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado, observacion)
    VALUES (p_id_solicitud, p_id_entrenador, 'ENTRENADOR', p_fecha, p_res_entrenador, p_observacion),
           (p_id_solicitud, p_id_gestor,     'GESTOR',     p_fecha, p_res_gestor,     p_observacion);

    UPDATE solicitud_justificante_dato SET estado = p_estado_final, fecha_respuesta = p_fecha WHERE id_solicitud = p_id_solicitud;

    IF p_estado_final = 'autorizada' THEN
        -- el justificante nace de la solicitud autorizada; el nombre del archivo sale del folio de la solicitud
        INSERT INTO justificante (id_solicitud, estado_solicitud, fecha_emision, fecha_caducidad, estado, archivo)
        VALUES (p_id_solicitud, 'autorizada', p_fecha, p_fecha + p_vigencia_dias, 'vigente',
                'justificantes/S' || lpad(p_id_solicitud::text, 5, '0') || '.pdf');
    END IF;
END $$;

-- ---------------------------------------------------------------------
-- 3. sp_abrir_evaluacion_beca: cierre de semestre; una evaluación por estudiante activo (el caso 1 de la práctica 5)
--    Se puede repetir el mismo día: ON CONFLICT actualiza la evaluación del día en lugar de duplicarla.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_abrir_evaluacion_beca(
    IN    p_fecha     DATE    DEFAULT CURRENT_DATE,
    INOUT p_evaluadas INTEGER DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF p_fecha > CURRENT_DATE THEN
        RAISE EXCEPTION 'No se puede abrir una evaluación con fecha futura (%)', p_fecha USING ERRCODE = 'check_violation';
    END IF;
    INSERT INTO evaluacion_beca_dato (boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos)
    SELECT e.boleta,
           COALESCE((SELECT max(v.num_evaluacion) FROM evaluacion_beca_dato v WHERE v.boleta = e.boleta), 0) + 1,
           p_fecha, e.promedio, e.adeudos
    FROM estudiante e
    WHERE e.fecha_baja IS NULL
    ON CONFLICT ON CONSTRAINT uq_evaluacion_fecha
    DO UPDATE SET promedio = EXCLUDED.promedio, adeudos = EXCLUDED.adeudos;
    GET DIAGNOSTICS p_evaluadas = ROW_COUNT;
END $$;

-- ---------------------------------------------------------------------
-- 4. sp_cancelar_solicitud: el estudiante retira una solicitud que sigue pendiente
--    (la aplicación borraba solicitudes pendientes directamente; con el ejercicio 4.4 pasa por aquí)
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_cancelar_solicitud(IN p_id_solicitud INTEGER, IN p_boleta VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE sol RECORD;
BEGIN
    SELECT boleta, estado INTO sol FROM solicitud_justificante_dato WHERE id_solicitud = p_id_solicitud FOR UPDATE;
    IF NOT FOUND OR sol.boleta <> p_boleta THEN
        RAISE EXCEPTION 'El estudiante % no tiene la solicitud %', p_boleta, p_id_solicitud USING ERRCODE = 'no_data_found';
    END IF;
    IF sol.estado <> 'pendiente' THEN
        RAISE EXCEPTION 'Solo se cancelan solicitudes pendientes; la % está %', p_id_solicitud, sol.estado USING ERRCODE = 'check_violation';
    END IF;
    DELETE FROM solicitud_justificante_dato WHERE id_solicitud = p_id_solicitud;     -- sus firmas (si las hubiera) caen por CASCADE
END $$;

COMMIT;
