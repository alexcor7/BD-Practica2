-- =====================================================================
-- Roles y permisos (mínimo privilegio) · Práctica 4, ejercicio 1.6
-- Se ejecuta como administrador. Las contraseñas llegan por variables de entorno:
--   APP_PW=... CONSULTA_PW=... ADMIN_PW=... ./permisos/aplicar-roles.sh
-- Dos niveles: rol de grupo (sin login, lleva los permisos) + usuario (con login, miembro del rol).
-- =====================================================================
\set ON_ERROR_STOP on

-- Roles de grupo
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_app')      THEN CREATE ROLE rol_app      NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_consulta') THEN CREATE ROLE rol_consulta NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_admin')    THEN CREATE ROLE rol_admin    NOLOGIN; END IF;
END $$;

-- Usuarios (uno por rol). La contraseña no está en el repositorio.
SELECT format('CREATE ROLE %I LOGIN PASSWORD %L IN ROLE %I', u, p, r)
FROM (VALUES ('app_deportes',      :'app_pw',      'rol_app'),
             ('consulta_deportes', :'consulta_pw', 'rol_consulta'),
             ('admin_deportes',    :'admin_pw',    'rol_admin')) AS v(u, p, r)
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = u)
\gexec

-- Nadie entra a la base por ser PUBLIC
REVOKE ALL ON DATABASE :"bd" FROM PUBLIC;
GRANT CONNECT ON DATABASE :"bd" TO rol_app, rol_consulta, rol_admin;
-- El script de carga usa tablas temporales de paso (staging): solo la aplicación necesita TEMPORARY
GRANT TEMPORARY ON DATABASE :"bd" TO rol_app, rol_admin;
GRANT USAGE ON SCHEMA public TO rol_app, rol_consulta, rol_admin;

-- Se parte de cero para que el script sea repetible
REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM rol_app, rol_consulta, rol_admin;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM rol_app, rol_consulta, rol_admin;

-- rol_consulta: solo lee (reportes, tableros)
GRANT SELECT ON ALL TABLES IN SCHEMA public TO rol_consulta;

-- rol_app: la aplicación (y el script de carga, que es su ruta de carga masiva).
--   * Lee todo.
--   * Inserta en todas las tablas (la carga inicial llena también los catálogos).
--   * Actualiza solo lo que cambia en la operación diaria; NO actualiza claves ni catálogos.
--   * Borra solo lo que es transitorio: documentos, teléfonos de emergencia y solicitudes (con sus firmas, por CASCADE). Un estudiante NO se borra: se da de baja (fecha_baja).
GRANT SELECT, INSERT ON ALL TABLES IN SCHEMA public TO rol_app;
GRANT UPDATE (telefono, correo, promedio, adeudos, id_seleccion, fecha_baja) ON estudiante TO rol_app;
GRANT UPDATE ON documento_medico, evaluacion_beca, solicitud_justificante, autorizacion, justificante, actividad_deportiva TO rol_app;
GRANT UPDATE (estado) ON seleccion TO rol_app;
GRANT DELETE ON documento_medico, solicitud_justificante, justificante, estudiante_telefono_emergencia TO rol_app;
GRANT USAGE, SELECT, UPDATE ON ALL SEQUENCES IN SCHEMA public TO rol_app;   -- identidades y setval de la carga

-- rol_admin: administra el esquema y los datos
GRANT ALL ON ALL TABLES    IN SCHEMA public TO rol_admin;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO rol_admin;
GRANT CREATE ON SCHEMA public TO rol_admin;
