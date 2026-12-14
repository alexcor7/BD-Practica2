-- =====================================================================
-- Migración 014 · Inicio de sesión (proyecto propio terminado)
-- Las claves se guardan SOLO como hash bcrypt (pgcrypto: crypt + gen_salt('bf')). PHP las verifica con password_verify (mismo formato).
-- Toda la lógica de seguridad vive en funciones SECURITY DEFINER: la aplicación (rol_app) no puede leer ni escribir la tabla usuario.
-- =====================================================================
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE usuario (
    id_usuario        INTEGER GENERATED ALWAYS AS IDENTITY,
    nombre_usuario    VARCHAR(40)  NOT NULL,
    hash_clave        TEXT         NOT NULL,
    rol               VARCHAR(10)  NOT NULL,
    boleta            VARCHAR(10),
    id_personal       INTEGER,
    tipo_personal     VARCHAR(10),
    activo            BOOLEAN      NOT NULL DEFAULT TRUE,
    intentos_fallidos INTEGER      NOT NULL DEFAULT 0,
    bloqueado_hasta   TIMESTAMPTZ,
    ultimo_acceso     TIMESTAMPTZ,
    creado            TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_usuario PRIMARY KEY (id_usuario),
    CONSTRAINT uq_usuario_nombre UNIQUE (nombre_usuario),
    CONSTRAINT ck_usuario_nombre CHECK (nombre_usuario ~ '^[a-z0-9][a-z0-9._-]{2,39}$'),
    CONSTRAINT ck_usuario_rol CHECK (rol IN ('estudiante', 'entrenador', 'gestor', 'admin')),
    -- cada rol apunta a lo que le corresponde: el estudiante a su boleta, el personal a su fila (del tipo correcto) y el admin a nada
    CONSTRAINT ck_usuario_referencia CHECK (
        (rol = 'estudiante' AND boleta IS NOT NULL AND id_personal IS NULL AND tipo_personal IS NULL) OR
        (rol = 'entrenador' AND boleta IS NULL AND id_personal IS NOT NULL AND tipo_personal = 'ENTRENADOR') OR
        (rol = 'gestor'     AND boleta IS NULL AND id_personal IS NOT NULL AND tipo_personal = 'GESTOR') OR
        (rol = 'admin'      AND boleta IS NULL AND id_personal IS NULL AND tipo_personal IS NULL)),
    CONSTRAINT uq_usuario_boleta   UNIQUE (boleta),
    CONSTRAINT uq_usuario_personal UNIQUE (id_personal),
    CONSTRAINT fk_usuario_estudiante FOREIGN KEY (boleta) REFERENCES estudiante (boleta) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_usuario_personal   FOREIGN KEY (id_personal, tipo_personal) REFERENCES personal_deportivo (id_personal, tipo) ON DELETE CASCADE
);

CREATE TABLE acceso_bitacora (
    id_acceso      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_usuario     INTEGER REFERENCES usuario (id_usuario) ON DELETE SET NULL,
    nombre_usuario VARCHAR(40) NOT NULL,
    evento         VARCHAR(20) NOT NULL CHECK (evento IN ('login_ok', 'login_fallido', 'bloqueo', 'cambio_clave', 'usuario_creado', 'cuenta_estudiante')),
    fecha          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_acceso_fecha ON acceso_bitacora (fecha DESC);
REVOKE ALL ON usuario, acceso_bitacora FROM PUBLIC;

-- Política de claves: mínimo 10 caracteres, con letra y número.
CREATE FUNCTION fn_clave_valida(p_clave TEXT) RETURNS VOID LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    IF p_clave IS NULL OR length(p_clave) < 10 OR p_clave !~ '[A-Za-z]' OR p_clave !~ '[0-9]' THEN
        RAISE EXCEPTION 'La clave debe tener al menos 10 caracteres, con letras y números' USING ERRCODE = 'check_violation';
    END IF;
END $$;

-- Crea una cuenta (la usa el administrador). Devuelve el id del usuario.
CREATE FUNCTION fn_crear_usuario(p_nombre VARCHAR, p_clave TEXT, p_rol VARCHAR, p_boleta VARCHAR DEFAULT NULL, p_id_personal INTEGER DEFAULT NULL)
RETURNS INTEGER LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_id INTEGER; v_tipo VARCHAR;
BEGIN
    PERFORM fn_clave_valida(p_clave);
    IF p_id_personal IS NOT NULL THEN SELECT tipo INTO v_tipo FROM personal_deportivo WHERE id_personal = p_id_personal; END IF;
    INSERT INTO usuario (nombre_usuario, hash_clave, rol, boleta, id_personal, tipo_personal)
    VALUES (lower(p_nombre), crypt(p_clave, gen_salt('bf', 10)), p_rol, p_boleta, p_id_personal, v_tipo)
    RETURNING id_usuario INTO v_id;
    INSERT INTO acceso_bitacora (id_usuario, nombre_usuario, evento) VALUES (v_id, lower(p_nombre), 'usuario_creado');
    RETURN v_id;
END $$;

-- Autoregistro del estudiante: crea al estudiante, su teléfono de emergencia y su cuenta (usuario = boleta) en UN solo paso atómico.
-- Es la única forma en que la aplicación puede crear una cuenta; así nadie reclama la cuenta de un estudiante que ya existe.
CREATE PROCEDURE sp_registrar_estudiante_con_cuenta(
    IN p_boleta VARCHAR, IN p_nombre VARCHAR, IN p_apellido_paterno VARCHAR, IN p_apellido_materno VARCHAR, IN p_telefono VARCHAR,
    IN p_correo VARCHAR, IN p_nss VARCHAR, IN p_carrera VARCHAR, IN p_promedio NUMERIC, IN p_id_seleccion INTEGER,
    IN p_telefono_emergencia VARCHAR, IN p_clave TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    PERFORM fn_clave_valida(p_clave);
    INSERT INTO estudiante (boleta, nombre, apellido_paterno, apellido_materno, telefono, correo, nss, carrera, promedio, id_seleccion)
    VALUES (p_boleta, p_nombre, p_apellido_paterno, p_apellido_materno, p_telefono, p_correo, p_nss, p_carrera, p_promedio, p_id_seleccion);
    INSERT INTO estudiante_telefono_emergencia (boleta, telefono) VALUES (p_boleta, p_telefono_emergencia);
    INSERT INTO usuario (nombre_usuario, hash_clave, rol, boleta) VALUES (p_boleta, crypt(p_clave, gen_salt('bf', 10)), 'estudiante', p_boleta);
    INSERT INTO acceso_bitacora (nombre_usuario, evento) VALUES (p_boleta, 'cuenta_estudiante');
END $$;

-- Inicio de sesión. Devuelve una fila con resultado = 'ok' | 'invalido' | 'bloqueado'. El mensaje al usuario es el mismo para
-- "usuario inexistente" y "clave incorrecta" (no revela qué cuentas existen). 5 fallos seguidos bloquean la cuenta 15 minutos.
CREATE FUNCTION fn_autenticar(p_nombre VARCHAR, p_clave TEXT)
RETURNS TABLE (resultado TEXT, id_usuario INTEGER, rol VARCHAR, boleta VARCHAR, id_personal INTEGER, nombre_mostrar TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE u usuario%ROWTYPE; v_nombre TEXT;
BEGIN
    SELECT * INTO u FROM usuario x WHERE x.nombre_usuario = lower(p_nombre);
    IF NOT FOUND OR NOT u.activo THEN
        PERFORM crypt(COALESCE(p_clave, ''), '$2a$10$abcdefghijklmnopqrstuuK0J0nZ1x3h5GqkS8o7hQeW2rYVd3b6a');   -- gasta el mismo tiempo que una comprobación real
        INSERT INTO acceso_bitacora (nombre_usuario, evento) VALUES (left(COALESCE(lower(p_nombre), ''), 40), 'login_fallido');
        RETURN QUERY SELECT 'invalido'::TEXT, NULL::INTEGER, NULL::VARCHAR, NULL::VARCHAR, NULL::INTEGER, NULL::TEXT; RETURN;
    END IF;
    IF u.bloqueado_hasta IS NOT NULL AND u.bloqueado_hasta > now() THEN
        RETURN QUERY SELECT 'bloqueado'::TEXT, NULL::INTEGER, NULL::VARCHAR, NULL::VARCHAR, NULL::INTEGER, NULL::TEXT; RETURN;
    END IF;
    IF u.hash_clave = crypt(p_clave, u.hash_clave) THEN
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

CREATE FUNCTION fn_cambiar_clave(p_id_usuario INTEGER, p_actual TEXT, p_nueva TEXT)
RETURNS BOOLEAN LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE u usuario%ROWTYPE;
BEGIN
    SELECT * INTO u FROM usuario x WHERE x.id_usuario = p_id_usuario;
    IF NOT FOUND OR u.hash_clave <> crypt(p_actual, u.hash_clave) THEN RETURN FALSE; END IF;
    PERFORM fn_clave_valida(p_nueva);
    UPDATE usuario x SET hash_clave = crypt(p_nueva, gen_salt('bf', 10)) WHERE x.id_usuario = p_id_usuario;
    INSERT INTO acceso_bitacora (id_usuario, nombre_usuario, evento) VALUES (u.id_usuario, u.nombre_usuario, 'cambio_clave');
    RETURN TRUE;
END $$;

-- Permisos: la aplicación solo puede iniciar sesión, cambiar su clave y registrar estudiantes; crear cuentas de personal es del administrador.
REVOKE EXECUTE ON FUNCTION fn_clave_valida(TEXT), fn_crear_usuario(VARCHAR, TEXT, VARCHAR, VARCHAR, INTEGER), fn_autenticar(VARCHAR, TEXT),
      fn_cambiar_clave(INTEGER, TEXT, TEXT) FROM PUBLIC;
REVOKE EXECUTE ON PROCEDURE sp_registrar_estudiante_con_cuenta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, INTEGER, VARCHAR, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_autenticar(VARCHAR, TEXT), fn_cambiar_clave(INTEGER, TEXT, TEXT) TO rol_app, rol_admin;
GRANT EXECUTE ON PROCEDURE sp_registrar_estudiante_con_cuenta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, INTEGER, VARCHAR, TEXT) TO rol_app, rol_admin;
GRANT EXECUTE ON FUNCTION fn_crear_usuario(VARCHAR, TEXT, VARCHAR, VARCHAR, INTEGER) TO rol_admin;
GRANT SELECT ON acceso_bitacora TO rol_admin;

-- Administración de cuentas (solo rol_admin): lista sin el hash, activar/desactivar y desbloquear.
CREATE VIEW v_usuario_lista AS
SELECT u.id_usuario, u.nombre_usuario, u.rol, u.activo, u.boleta, u.id_personal, u.intentos_fallidos, u.bloqueado_hasta, u.ultimo_acceso, u.creado,
       CASE u.rol WHEN 'estudiante' THEN (SELECT e.nombre || ' ' || e.apellido_paterno FROM estudiante e WHERE e.boleta = u.boleta)
                  WHEN 'admin' THEN 'Administración'
                  ELSE (SELECT p.nombre FROM personal_deportivo p WHERE p.id_personal = u.id_personal) END AS nombre
FROM usuario u;
CREATE FUNCTION fn_establecer_activo(p_id_usuario INTEGER, p_activo BOOLEAN) RETURNS VOID
LANGUAGE sql SECURITY DEFINER SET search_path = public, pg_temp AS $$
    UPDATE usuario SET activo = p_activo, intentos_fallidos = 0, bloqueado_hasta = NULL WHERE id_usuario = p_id_usuario AND rol <> 'admin';
$$;
CREATE FUNCTION fn_desbloquear_usuario(p_id_usuario INTEGER) RETURNS VOID
LANGUAGE sql SECURITY DEFINER SET search_path = public, pg_temp AS $$
    UPDATE usuario SET intentos_fallidos = 0, bloqueado_hasta = NULL WHERE id_usuario = p_id_usuario;
$$;
REVOKE EXECUTE ON FUNCTION fn_establecer_activo(INTEGER, BOOLEAN), fn_desbloquear_usuario(INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_establecer_activo(INTEGER, BOOLEAN), fn_desbloquear_usuario(INTEGER) TO rol_admin;
GRANT SELECT ON v_usuario_lista TO rol_admin;
COMMIT;
