-- =====================================================================
-- Migración 012 · Estructura de la tabla de medición de rendimiento (ejercicio 3.3)
-- Vive en su propio esquema (bench) para no mezclarla con las tablas del sistema.
-- Las filas (300 000) y el índice NO se crean aquí: los genera rendimiento/medir.sh, que mide antes y después.
-- =====================================================================
BEGIN;
CREATE SCHEMA bench;
COMMENT ON SCHEMA bench IS 'Material de medición del ejercicio 3.3: no forma parte del sistema.';

-- Un registro de asistencia por estudiante y actividad (dato típico de crecimiento: cada actividad pasa lista).
CREATE TABLE bench.asistencia (
    id_asistencia  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    boleta         VARCHAR(10) NOT NULL,
    id_seleccion   INTEGER     NOT NULL,
    num_actividad  SMALLINT    NOT NULL,
    fecha          DATE        NOT NULL,
    hora_llegada   TIME        NOT NULL,
    presente       BOOLEAN     NOT NULL
);
COMMIT;
