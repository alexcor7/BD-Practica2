-- =====================================================================
-- Migración 013 · Permisos de las vistas, las tablas nuevas y los procedimientos (ejercicios 2.2 y 4.4)
-- Requiere los roles de la práctica 4 (practica4/permisos/roles.sql). Si no existen, se detiene.
-- Orden en la base: roles.sql -> migraciones 003-011 -> esta migración. Si se vuelve a ejecutar roles.sql DESPUÉS de
-- esta migración, devuelve SELECT sobre estudiante a rol_consulta y permisos de escritura sobre solicitud a rol_app
-- (hace REVOKE ALL + GRANT sobre todas las tablas): hay que volver a aplicar esta migración.
-- =====================================================================
DO $$
BEGIN
    IF (SELECT count(*) FROM pg_roles WHERE rolname IN ('rol_app', 'rol_consulta', 'rol_admin')) < 3 THEN
        RAISE EXCEPTION 'Faltan los roles de la práctica 4: ejecute primero practica4/permisos/roles.sql';
    END IF;
END $$;

BEGIN;

-- ---------- 2.2 · Seguridad: rol_consulta deja de leer la tabla estudiante ----------
-- Antes (práctica 4): GRANT SELECT ON ALL TABLES TO rol_consulta, o sea, también nss, telefono y correo.
REVOKE SELECT ON estudiante          FROM rol_consulta;
-- v_estudiante_activo es SELECT * FROM estudiante: una vista se ejecuta con los permisos de su DUEÑO, así que dejarla
-- legible por rol_consulta seguiría entregándole el NSS por otro camino. Se retira.
REVOKE SELECT ON v_estudiante_activo FROM rol_consulta;
GRANT  SELECT ON v_estudiante_publico, v_solicitud_detalle, seleccion_resumen TO rol_consulta;

GRANT  SELECT ON v_estudiante_publico, v_solicitud_detalle, v_estudiante_contacto, seleccion_resumen TO rol_app;
GRANT  UPDATE (telefono, correo) ON v_estudiante_contacto TO rol_app;      -- lo mismo que ya podía sobre estudiante

-- ---------- Tablas nuevas ----------
GRANT SELECT ON seleccion_resumen TO rol_admin;
GRANT ALL ON lote_archivo, solicitud_archivada, autorizacion_archivada, justificante_archivado TO rol_admin;
-- La bitácora solo se LEE (rol_admin). Nadie la escribe directamente: la escribe el disparador (SECURITY DEFINER).
GRANT SELECT ON bitacora_cambio TO rol_admin;
GRANT SELECT ON v_solicitud_detalle, v_estudiante_publico, v_estudiante_contacto TO rol_admin;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO rol_admin;
GRANT USAGE ON SCHEMA bench TO rol_admin;
GRANT ALL ON ALL TABLES IN SCHEMA bench TO rol_admin;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA bench TO rol_admin;

-- ---------- 4.4 · La aplicación escribe solicitudes SOLO a través de procedimientos ----------
-- Por omisión PostgreSQL da EXECUTE a PUBLIC en funciones y procedimientos: se retira.
REVOKE EXECUTE ON PROCEDURE sp_registrar_solicitud(VARCHAR, SMALLINT, VARCHAR, INTEGER)                          FROM PUBLIC;
REVOKE EXECUTE ON PROCEDURE sp_resolver_solicitud(INTEGER, INTEGER, VARCHAR, INTEGER, VARCHAR, VARCHAR, DATE, INTEGER, VARCHAR) FROM PUBLIC;
REVOKE EXECUTE ON PROCEDURE sp_cancelar_solicitud(INTEGER, VARCHAR)                                              FROM PUBLIC;
REVOKE EXECUTE ON PROCEDURE sp_abrir_evaluacion_beca(DATE, INTEGER)                                              FROM PUBLIC;

GRANT EXECUTE ON PROCEDURE sp_registrar_solicitud(VARCHAR, SMALLINT, VARCHAR, INTEGER)                          TO rol_app, rol_admin;
GRANT EXECUTE ON PROCEDURE sp_resolver_solicitud(INTEGER, INTEGER, VARCHAR, INTEGER, VARCHAR, VARCHAR, DATE, INTEGER, VARCHAR) TO rol_app, rol_admin;
GRANT EXECUTE ON PROCEDURE sp_cancelar_solicitud(INTEGER, VARCHAR)                                              TO rol_app, rol_admin;
GRANT EXECUTE ON PROCEDURE sp_abrir_evaluacion_beca(DATE, INTEGER)                                              TO rol_admin;   -- cierre de semestre: no es de la aplicación

-- Se retira la escritura directa (la vista solicitud_justificante y la tabla base que está debajo)
REVOKE INSERT, UPDATE, DELETE ON solicitud_justificante, solicitud_justificante_dato FROM rol_app;

COMMIT;
