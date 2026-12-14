-- =====================================================================
-- Migración 016 · Gestión de cuentas y catálogos desde la aplicación
--  * El personal inicia sesión con su CORREO (el usuario es el correo en minúsculas).
--  * Alta pública de entrenadores: queda PENDIENTE hasta que el administrador la apruebe (nadie se vuelve entrenador solo).
--  * El administrador crea personal, restablece claves, y administra deportes, selecciones y su entrenador, sin tocar la base a mano.
-- Se puede aplicar sobre una base que ya tiene la migración 014/015 (una vez) o desde cero.
-- =====================================================================
BEGIN;
DROP VIEW IF EXISTS v_usuario_lista;

ALTER TABLE usuario DROP CONSTRAINT IF EXISTS ck_usuario_nombre;
ALTER TABLE usuario ALTER COLUMN nombre_usuario TYPE VARCHAR(100);
ALTER TABLE acceso_bitacora ALTER COLUMN nombre_usuario TYPE VARCHAR(100);
ALTER TABLE usuario ADD CONSTRAINT ck_usuario_nombre CHECK (nombre_usuario ~ '^[a-z0-9][a-z0-9._@+-]{2,99}$');
ALTER TABLE usuario ADD COLUMN IF NOT EXISTS estado VARCHAR(10) NOT NULL DEFAULT 'activa';
ALTER TABLE usuario DROP CONSTRAINT IF EXISTS ck_usuario_estado;
ALTER TABLE usuario ADD CONSTRAINT ck_usuario_estado CHECK (estado IN ('activa', 'pendiente', 'rechazada'));

DO $$ DECLARE c TEXT; BEGIN
    FOR c IN SELECT conname FROM pg_constraint WHERE conrelid = 'acceso_bitacora'::regclass AND contype = 'c' AND pg_get_constraintdef(oid) LIKE '%evento%' LOOP
        EXECUTE format('ALTER TABLE acceso_bitacora DROP CONSTRAINT %I', c);
    END LOOP;
END $$;
ALTER TABLE acceso_bitacora ADD CONSTRAINT ck_acceso_evento CHECK (evento IN
    ('login_ok', 'login_fallido', 'bloqueo', 'cambio_clave', 'usuario_creado', 'cuenta_estudiante',
     'cuenta_pendiente', 'cuenta_aprobada', 'cuenta_rechazada', 'clave_restablecida'));

-- El personal entra con su correo: las cuentas que ya existían pasan de "entrenador.xxx" al correo.
UPDATE usuario u SET nombre_usuario = lower(p.correo) FROM personal_deportivo p WHERE p.id_personal = u.id_personal;

-- ---------------------------------------------------------------------
-- Inicio de sesión: ahora distingue las cuentas pendientes de aprobación (solo si la clave es correcta).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_autenticar(p_nombre VARCHAR, p_clave TEXT)
RETURNS TABLE (resultado TEXT, id_usuario INTEGER, rol VARCHAR, boleta VARCHAR, id_personal INTEGER, nombre_mostrar TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE u usuario%ROWTYPE; v_nombre TEXT; v_id TEXT := lower(btrim(COALESCE(p_nombre, '')));
BEGIN
    SELECT * INTO u FROM usuario x WHERE x.nombre_usuario = v_id;
    IF NOT FOUND OR u.estado = 'rechazada' OR (NOT u.activo AND u.estado <> 'pendiente') THEN
        PERFORM crypt(COALESCE(p_clave, ''), '$2a$10$abcdefghijklmnopqrstuuK0J0nZ1x3h5GqkS8o7hQeW2rYVd3b6a');
        INSERT INTO acceso_bitacora (nombre_usuario, evento) VALUES (left(v_id, 100), 'login_fallido');
        RETURN QUERY SELECT 'invalido'::TEXT, NULL::INTEGER, NULL::VARCHAR, NULL::VARCHAR, NULL::INTEGER, NULL::TEXT; RETURN;
    END IF;
    IF u.bloqueado_hasta IS NOT NULL AND u.bloqueado_hasta > now() THEN
        RETURN QUERY SELECT 'bloqueado'::TEXT, NULL::INTEGER, NULL::VARCHAR, NULL::VARCHAR, NULL::INTEGER, NULL::TEXT; RETURN;
    END IF;
    IF u.hash_clave = crypt(p_clave, u.hash_clave) THEN
        IF u.estado = 'pendiente' THEN
            RETURN QUERY SELECT 'pendiente'::TEXT, NULL::INTEGER, NULL::VARCHAR, NULL::VARCHAR, NULL::INTEGER, NULL::TEXT; RETURN;
        END IF;
        UPDATE usuario x SET intentos_fallidos = 0, bloqueado_hasta = NULL, ultimo_acceso = now() WHERE x.id_usuario = u.id_usuario;
        INSERT INTO acceso_bitacora (id_usuario, nombre_usuario, evento) VALUES (u.id_usuario, u.nombre_usuario, 'login_ok');
        SELECT CASE u.rol
                 WHEN 'estudiante' THEN (SELECT e.nombre || ' ' || e.apellido_paterno FROM estudiante e WHERE e.boleta = u.boleta)
                 WHEN 'admin' THEN 'Administración'
                 ELSE (SELECT p.nombre FROM personal_deportivo p WHERE p.id_personal = u.id_personal) END INTO v_nombre;
        RETURN QUERY SELECT 'ok'::TEXT, u.id_usuario, u.rol, u.boleta, u.id_personal, v_nombre; RETURN;
    END IF;
    UPDATE usuario x SET intentos_fallidos = x.intentos_fallidos + 1,
                         bloqueado_hasta = CASE WHEN x.intentos_fallidos + 1 >= 5 THEN now() + interval '15 minutes' END
     WHERE x.id_usuario = u.id_usuario;
    INSERT INTO acceso_bitacora (id_usuario, nombre_usuario, evento)
    VALUES (u.id_usuario, u.nombre_usuario, CASE WHEN u.intentos_fallidos + 1 >= 5 THEN 'bloqueo' ELSE 'login_fallido' END);
    RETURN QUERY SELECT 'invalido'::TEXT, NULL::INTEGER, NULL::VARCHAR, NULL::VARCHAR, NULL::INTEGER, NULL::TEXT;
END $$;

-- ---------------------------------------------------------------------
-- Alta pública del entrenador: ficha + cuenta, todo atómico, con la cuenta PENDIENTE (no puede entrar ni firmar hasta que el admin la apruebe).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_registrar_entrenador(IN p_nombre VARCHAR, IN p_telefono VARCHAR, IN p_correo VARCHAR, IN p_certificacion VARCHAR, IN p_clave TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_id INTEGER;
BEGIN
    PERFORM fn_clave_valida(p_clave);
    IF btrim(COALESCE(p_nombre, '')) = '' THEN RAISE EXCEPTION 'El nombre no puede estar en blanco' USING ERRCODE = 'check_violation'; END IF;
    INSERT INTO personal_deportivo (nombre, telefono, correo, tipo) VALUES (btrim(p_nombre), p_telefono, lower(btrim(p_correo)), 'ENTRENADOR') RETURNING id_personal INTO v_id;
    INSERT INTO entrenador (id_personal, certificacion) VALUES (v_id, NULLIF(btrim(COALESCE(p_certificacion, '')), ''));
    INSERT INTO usuario (nombre_usuario, hash_clave, rol, id_personal, tipo_personal, activo, estado)
    VALUES (lower(btrim(p_correo)), crypt(p_clave, gen_salt('bf', 10)), 'entrenador', v_id, 'ENTRENADOR', FALSE, 'pendiente');
    INSERT INTO acceso_bitacora (nombre_usuario, evento) VALUES (lower(btrim(p_correo)), 'cuenta_pendiente');
END $$;

-- ---------------------------------------------------------------------
-- Funciones del administrador
-- ---------------------------------------------------------------------
-- Crea al personal (ficha + subtipo + cuenta activa) en un solo paso. p_detalle = certificación (entrenador) o cargo (gestor).
CREATE FUNCTION fn_crear_personal(p_nombre VARCHAR, p_telefono VARCHAR, p_correo VARCHAR, p_tipo VARCHAR, p_detalle VARCHAR, p_clave TEXT)
RETURNS INTEGER LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_id INTEGER; v_uid INTEGER; v_correo TEXT := lower(btrim(p_correo));
BEGIN
    IF p_tipo NOT IN ('ENTRENADOR', 'GESTOR') THEN RAISE EXCEPTION 'El tipo debe ser ENTRENADOR o GESTOR' USING ERRCODE = 'check_violation'; END IF;
    IF btrim(COALESCE(p_nombre, '')) = '' THEN RAISE EXCEPTION 'El nombre no puede estar en blanco' USING ERRCODE = 'check_violation'; END IF;
    PERFORM fn_clave_valida(p_clave);
    INSERT INTO personal_deportivo (nombre, telefono, correo, tipo) VALUES (btrim(p_nombre), p_telefono, v_correo, p_tipo) RETURNING id_personal INTO v_id;
    IF p_tipo = 'ENTRENADOR' THEN INSERT INTO entrenador (id_personal, certificacion) VALUES (v_id, NULLIF(btrim(COALESCE(p_detalle, '')), ''));
    ELSE INSERT INTO gestor_deportivo (id_personal, cargo, nivel_acceso) VALUES (v_id, COALESCE(NULLIF(btrim(COALESCE(p_detalle, '')), ''), 'Gestión deportiva'), 2); END IF;
    INSERT INTO usuario (nombre_usuario, hash_clave, rol, id_personal, tipo_personal)
    VALUES (v_correo, crypt(p_clave, gen_salt('bf', 10)), lower(CASE p_tipo WHEN 'GESTOR' THEN 'gestor' ELSE 'entrenador' END), v_id, p_tipo) RETURNING id_usuario INTO v_uid;
    INSERT INTO acceso_bitacora (id_usuario, nombre_usuario, evento) VALUES (v_uid, v_correo, 'usuario_creado');
    RETURN v_uid;
END $$;

-- Aprueba o rechaza una cuenta pendiente. Rechazar elimina la ficha (así la persona puede volver a registrarse).
CREATE FUNCTION fn_resolver_cuenta(p_id_usuario INTEGER, p_aprobar BOOLEAN) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE u usuario%ROWTYPE;
BEGIN
    SELECT * INTO u FROM usuario WHERE id_usuario = p_id_usuario AND estado = 'pendiente';
    IF NOT FOUND THEN RAISE EXCEPTION 'No hay una solicitud de cuenta pendiente con ese número' USING ERRCODE = 'no_data_found'; END IF;
    IF p_aprobar THEN
        UPDATE usuario SET estado = 'activa', activo = TRUE WHERE id_usuario = u.id_usuario;
        INSERT INTO acceso_bitacora (id_usuario, nombre_usuario, evento) VALUES (u.id_usuario, u.nombre_usuario, 'cuenta_aprobada');
    ELSE
        INSERT INTO acceso_bitacora (nombre_usuario, evento) VALUES (u.nombre_usuario, 'cuenta_rechazada');
        DELETE FROM personal_deportivo WHERE id_personal = u.id_personal;      -- borra también entrenador y usuario (ON DELETE CASCADE)
    END IF;
END $$;

CREATE FUNCTION fn_restablecer_clave(p_id_usuario INTEGER, p_nueva TEXT) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE u usuario%ROWTYPE;
BEGIN
    SELECT * INTO u FROM usuario WHERE id_usuario = p_id_usuario;
    IF NOT FOUND THEN RAISE EXCEPTION 'No existe esa cuenta' USING ERRCODE = 'no_data_found'; END IF;
    PERFORM fn_clave_valida(p_nueva);
    UPDATE usuario SET hash_clave = crypt(p_nueva, gen_salt('bf', 10)), intentos_fallidos = 0, bloqueado_hasta = NULL WHERE id_usuario = p_id_usuario;
    INSERT INTO acceso_bitacora (id_usuario, nombre_usuario, evento) VALUES (u.id_usuario, u.nombre_usuario, 'clave_restablecida');
END $$;

CREATE OR REPLACE FUNCTION fn_establecer_activo(p_id_usuario INTEGER, p_activo BOOLEAN) RETURNS VOID
LANGUAGE sql SECURITY DEFINER SET search_path = public, pg_temp AS $$
    UPDATE usuario SET activo = p_activo, intentos_fallidos = 0, bloqueado_hasta = NULL WHERE id_usuario = p_id_usuario AND rol <> 'admin' AND estado = 'activa';
$$;

CREATE VIEW v_usuario_lista AS
SELECT u.id_usuario, u.nombre_usuario, u.rol, u.activo, u.boleta, u.id_personal, u.intentos_fallidos, u.bloqueado_hasta, u.ultimo_acceso, u.creado,
       CASE u.rol WHEN 'estudiante' THEN (SELECT e.nombre || ' ' || e.apellido_paterno FROM estudiante e WHERE e.boleta = u.boleta)
                  WHEN 'admin' THEN 'Administración'
                  ELSE (SELECT p.nombre FROM personal_deportivo p WHERE p.id_personal = u.id_personal) END AS nombre,
       u.estado,
       CASE WHEN u.rol IN ('entrenador', 'gestor') THEN (SELECT p.telefono FROM personal_deportivo p WHERE p.id_personal = u.id_personal) END AS telefono,
       CASE WHEN u.rol = 'entrenador' THEN (SELECT en.certificacion FROM entrenador en WHERE en.id_personal = u.id_personal) END AS certificacion
FROM usuario u;

-- Catálogos: deportes y selecciones
CREATE FUNCTION fn_crear_deporte(p_nombre VARCHAR, p_descripcion VARCHAR) RETURNS INTEGER
LANGUAGE sql SECURITY DEFINER SET search_path = public, pg_temp AS $$
    INSERT INTO deporte (nombre, descripcion) VALUES (btrim(p_nombre), NULLIF(btrim(COALESCE(p_descripcion, '')), '')) RETURNING id_deporte;
$$;
CREATE FUNCTION fn_crear_seleccion(p_nombre VARCHAR, p_rama VARCHAR, p_id_deporte INTEGER, p_id_entrenador INTEGER) RETURNS INTEGER
LANGUAGE sql SECURITY DEFINER SET search_path = public, pg_temp AS $$
    INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES (btrim(p_nombre), p_rama, p_id_deporte, p_id_entrenador) RETURNING id_seleccion;
$$;
CREATE FUNCTION fn_asignar_entrenador(p_id_seleccion INTEGER, p_id_entrenador INTEGER) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    UPDATE seleccion SET id_entrenador = p_id_entrenador WHERE id_seleccion = p_id_seleccion;
    IF NOT FOUND THEN RAISE EXCEPTION 'La selección no existe' USING ERRCODE = 'no_data_found'; END IF;
END $$;
CREATE FUNCTION fn_estado_seleccion(p_id_seleccion INTEGER, p_estado VARCHAR) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    UPDATE seleccion SET estado = p_estado WHERE id_seleccion = p_id_seleccion;
    IF NOT FOUND THEN RAISE EXCEPTION 'La selección no existe' USING ERRCODE = 'no_data_found'; END IF;
END $$;

CREATE VIEW v_seleccion_admin AS
SELECT s.id_seleccion, s.nombre, s.rama, s.estado, s.id_deporte, d.nombre AS deporte, s.id_entrenador, p.nombre AS entrenador, p.correo AS correo_entrenador,
       (SELECT count(*) FROM estudiante e WHERE e.id_seleccion = s.id_seleccion AND e.fecha_baja IS NULL) AS estudiantes
FROM seleccion s JOIN deporte d USING (id_deporte) JOIN personal_deportivo p ON p.id_personal = s.id_entrenador;
CREATE VIEW v_entrenador_lista AS
SELECT p.id_personal, p.nombre, p.correo, u.estado AS estado_cuenta,
       (SELECT s.id_seleccion FROM seleccion s WHERE s.id_entrenador = p.id_personal) AS id_seleccion
FROM personal_deportivo p JOIN entrenador en ON en.id_personal = p.id_personal LEFT JOIN usuario u ON u.id_personal = p.id_personal;

-- Permisos
REVOKE EXECUTE ON FUNCTION fn_crear_personal(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT), fn_resolver_cuenta(INTEGER, BOOLEAN), fn_restablecer_clave(INTEGER, TEXT),
      fn_crear_deporte(VARCHAR, VARCHAR), fn_crear_seleccion(VARCHAR, VARCHAR, INTEGER, INTEGER), fn_asignar_entrenador(INTEGER, INTEGER),
      fn_estado_seleccion(INTEGER, VARCHAR) FROM PUBLIC;
REVOKE EXECUTE ON PROCEDURE sp_registrar_entrenador(VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_crear_personal(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT), fn_resolver_cuenta(INTEGER, BOOLEAN), fn_restablecer_clave(INTEGER, TEXT),
      fn_crear_deporte(VARCHAR, VARCHAR), fn_crear_seleccion(VARCHAR, VARCHAR, INTEGER, INTEGER), fn_asignar_entrenador(INTEGER, INTEGER),
      fn_estado_seleccion(INTEGER, VARCHAR) TO rol_admin;
GRANT EXECUTE ON PROCEDURE sp_registrar_entrenador(VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT) TO rol_app, rol_admin;
GRANT SELECT ON v_usuario_lista, v_seleccion_admin, v_entrenador_lista TO rol_admin;
COMMIT;
