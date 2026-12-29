-- =====================================================================
-- Migración 006 · Tres vistas con propósito distinto (Práctica 9-12, ejercicio 2.2)
-- Los permisos sobre estas vistas se otorgan en la migración 013.
-- =====================================================================
BEGIN;

-- ---------------------------------------------------------------------
-- 1. Vista de REPORTE: oculta una reunión de siete tablas.
--    Quien la consulta no necesita saber que una solicitud llega a su actividad a través
--    de la selección del estudiante (migración 004) ni que el entrenador está en personal_deportivo.
-- ---------------------------------------------------------------------
CREATE VIEW v_solicitud_detalle AS
SELECT s.id_solicitud,
       s.fecha_solicitud,
       s.estado                              AS estado_solicitud,
       e.boleta,
       e.nombre || ' ' || e.apellido_paterno AS estudiante,
       e.carrera,
       d.nombre                              AS deporte,
       sel.nombre                            AS seleccion,
       sel.rama,
       p.nombre                              AS entrenador,
       a.tipo_actividad,
       a.fecha                               AS fecha_actividad,
       a.lugar,
       j.id_justificante,
       j.estado                              AS estado_justificante
FROM solicitud_justificante_dato s
JOIN estudiante          e   ON e.boleta        = s.boleta
JOIN seleccion           sel ON sel.id_seleccion = e.id_seleccion
JOIN deporte             d   ON d.id_deporte     = sel.id_deporte
JOIN personal_deportivo  p   ON p.id_personal    = sel.id_entrenador
JOIN actividad_deportiva a   ON a.id_seleccion   = e.id_seleccion AND a.num_actividad = s.num_actividad
LEFT JOIN justificante   j   ON j.id_solicitud   = s.id_solicitud;      -- externa: una solicitud sin justificante también aparece

COMMENT ON VIEW v_solicitud_detalle IS 'Reporte: solicitud + estudiante + selección + deporte + entrenador + actividad + justificante (7 tablas).';

-- ---------------------------------------------------------------------
-- 2. Vista de SEGURIDAD: el estudiante sin sus datos de contacto ni su NSS.
--    nss, telefono y correo son datos personales; los reportes y tableros (rol_consulta) no los necesitan.
--    promedio y adeudos se conservan porque los reportes de beca los usan (y ya están en evaluacion_beca).
--    A diferencia de v_estudiante_activo (SELECT *), nombra sus columnas: una columna sensible que se agregue
--    mañana a estudiante NO aparece sola en esta vista.
-- ---------------------------------------------------------------------
CREATE VIEW v_estudiante_publico AS
SELECT boleta, nombre, apellido_paterno, apellido_materno, carrera, id_seleccion, promedio, adeudos, fecha_baja
FROM estudiante;

COMMENT ON VIEW v_estudiante_publico IS 'Seguridad: estudiante sin nss, telefono ni correo. Es lo único de estudiante que lee rol_consulta.';

-- ---------------------------------------------------------------------
-- 3. Vista que INTENTA admitir UPDATE: los datos de contacto del estudiante activo.
--    PostgreSQL la acepta como actualizable sin ningún disparador porque cumple las condiciones de una vista
--    "simple": un solo FROM (una sola tabla), sin DISTINCT, GROUP BY, HAVING, LIMIT, UNION ni funciones de
--    agregado o de ventana, y sin columnas calculadas que se quieran actualizar. Una escritura sobre la vista
--    se reescribe como escritura sobre estudiante (y por eso también dispara los disparadores de estudiante).
--    WITH LOCAL CHECK OPTION: no permite que un UPDATE o INSERT deje un renglón que la propia vista ya no vería
--    (por ejemplo, ponerle fecha_baja a un estudiante activo a través de ella).
-- ---------------------------------------------------------------------
CREATE VIEW v_estudiante_contacto AS
SELECT boleta, nombre, apellido_paterno, apellido_materno, telefono, correo, fecha_baja
FROM estudiante
WHERE fecha_baja IS NULL
WITH LOCAL CHECK OPTION;

COMMENT ON VIEW v_estudiante_contacto IS 'Vista actualizable (simple, una tabla) con WITH CHECK OPTION: el contacto del estudiante activo.';

COMMIT;
