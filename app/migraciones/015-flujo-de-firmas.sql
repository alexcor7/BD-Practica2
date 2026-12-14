-- =====================================================================
-- Migración 015 · Firma de solicitudes, una persona a la vez (flujo real de la aplicación)
-- Flujo: el ENTRENADOR de la selección revisa primero; si autoriza, el GESTOR valida; si ambos autorizan se emite el justificante.
-- Si cualquiera rechaza, la solicitud queda rechazada en ese momento. (El disparador diferido trg_solicitud_firmas del esquema
-- comprueba al COMMIT que el estado concuerda con las firmas.)
-- =====================================================================
BEGIN;
CREATE PROCEDURE sp_firmar_solicitud(
    IN p_id_solicitud INTEGER, IN p_id_personal INTEGER, IN p_resultado VARCHAR, IN p_observacion VARCHAR DEFAULT NULL,
    IN p_vigencia_dias INTEGER DEFAULT 30, INOUT p_estado_final VARCHAR DEFAULT NULL)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE sol RECORD; v_tipo VARCHAR; v_entrenador_sel INTEGER; v_hay_ent BOOLEAN; v_hoy DATE := CURRENT_DATE;
BEGIN
    IF p_resultado NOT IN ('autorizada', 'rechazada') THEN
        RAISE EXCEPTION 'El resultado debe ser "autorizada" o "rechazada"' USING ERRCODE = 'check_violation';
    END IF;
    SELECT s.id_solicitud, s.estado, s.fecha_solicitud, e.id_seleccion INTO sol
      FROM solicitud_justificante_dato s JOIN estudiante e ON e.boleta = s.boleta
     WHERE s.id_solicitud = p_id_solicitud FOR UPDATE OF s;
    IF NOT FOUND THEN RAISE EXCEPTION 'No existe la solicitud %', p_id_solicitud USING ERRCODE = 'no_data_found'; END IF;
    IF sol.estado <> 'pendiente' THEN
        RAISE EXCEPTION 'La solicitud % ya está %', p_id_solicitud, sol.estado USING ERRCODE = 'check_violation';
    END IF;
    SELECT tipo INTO v_tipo FROM personal_deportivo WHERE id_personal = p_id_personal;
    IF v_tipo IS NULL THEN RAISE EXCEPTION 'No existe el personal %', p_id_personal USING ERRCODE = 'no_data_found'; END IF;
    IF v_tipo = 'ENTRENADOR' THEN
        SELECT id_entrenador INTO v_entrenador_sel FROM seleccion WHERE id_seleccion = sol.id_seleccion;
        IF v_entrenador_sel IS DISTINCT FROM p_id_personal THEN
            RAISE EXCEPTION 'El entrenador % no dirige la selección de esta solicitud', p_id_personal USING ERRCODE = 'insufficient_privilege';
        END IF;
    ELSE
        SELECT EXISTS (SELECT 1 FROM autorizacion WHERE id_solicitud = p_id_solicitud AND tipo_revisor = 'ENTRENADOR') INTO v_hay_ent;
        IF NOT v_hay_ent THEN
            RAISE EXCEPTION 'El gestor firma después de que el entrenador revise la solicitud %', p_id_solicitud USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    IF EXISTS (SELECT 1 FROM autorizacion WHERE id_solicitud = p_id_solicitud AND tipo_revisor = v_tipo) THEN
        RAISE EXCEPTION 'La solicitud % ya tiene la firma de % ', p_id_solicitud, lower(v_tipo) USING ERRCODE = 'unique_violation';
    END IF;
    IF v_hoy < sol.fecha_solicitud THEN v_hoy := sol.fecha_solicitud; END IF;

    INSERT INTO autorizacion (id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado, observacion)
    VALUES (p_id_solicitud, p_id_personal, v_tipo, v_hoy, p_resultado, p_observacion);

    p_estado_final := CASE WHEN p_resultado = 'rechazada' THEN 'rechazada' WHEN v_tipo = 'GESTOR' THEN 'autorizada' ELSE 'pendiente' END;
    IF p_estado_final <> 'pendiente' THEN
        UPDATE solicitud_justificante_dato SET estado = p_estado_final, fecha_respuesta = v_hoy WHERE id_solicitud = p_id_solicitud;
    END IF;
    IF p_estado_final = 'autorizada' THEN
        INSERT INTO justificante (id_solicitud, estado_solicitud, fecha_emision, fecha_caducidad, estado, archivo)
        VALUES (p_id_solicitud, 'autorizada', v_hoy, v_hoy + p_vigencia_dias, 'vigente', 'justificantes/S' || lpad(p_id_solicitud::text, 5, '0') || '.pdf');
    END IF;
END $$;
REVOKE EXECUTE ON PROCEDURE sp_firmar_solicitud(INTEGER, INTEGER, VARCHAR, VARCHAR, INTEGER, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_firmar_solicitud(INTEGER, INTEGER, VARCHAR, VARCHAR, INTEGER, VARCHAR) TO rol_app, rol_admin;
COMMIT;
