-- =====================================================================
-- Migración 002 · Referencias, borrado lógico e índices (Práctica 5)
-- =====================================================================

-- Borrado lógico: un estudiante dado de baja conserva su historial.
-- Regla: la baja registra la fecha; NULL significa que sigue activo.
ALTER TABLE estudiante ADD COLUMN fecha_baja DATE;
ALTER TABLE estudiante ADD CONSTRAINT ck_estudiante_baja CHECK (fecha_baja IS NULL OR fecha_baja >= DATE '2020-01-01');

CREATE VIEW v_estudiante_activo AS
    SELECT * FROM estudiante WHERE fecha_baja IS NULL;

-- PostgreSQL no indexa automáticamente las columnas de una clave foránea.
-- Sin índice, cada DELETE/UPDATE en el padre recorre toda la tabla hija para
-- aplicar la acción referencial. Se indexan las FK que no son prefijo de una PK/UNIQUE.
CREATE INDEX ix_seleccion_deporte      ON seleccion (id_deporte);
CREATE INDEX ix_estudiante_seleccion   ON estudiante (id_seleccion);
CREATE INDEX ix_solicitud_boleta       ON solicitud_justificante (boleta);
CREATE INDEX ix_solicitud_actividad    ON solicitud_justificante (id_seleccion, num_actividad);
CREATE INDEX ix_autorizacion_personal  ON autorizacion (id_personal, tipo_revisor);
