-- =====================================================================
-- Migración 007 · Tablas históricas para archivar solicitudes resueltas (ejercicio 2.4)
-- Una solicitud RESUELTA (autorizada o rechazada) de una actividad anterior a una fecha de corte sale de las
-- tablas operativas y queda aquí, con sus firmas y su justificante, para que el sistema trabaje con lo vigente.
-- El movimiento lo hace pruebas/lote-archivado.sql dentro de una transacción.
-- =====================================================================
BEGIN;

CREATE TABLE lote_archivo (
    id_lote            INTEGER GENERATED ALWAYS AS IDENTITY,
    fecha_corte        DATE         NOT NULL,
    iniciado_en        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    estado             VARCHAR(10)  NOT NULL DEFAULT 'en_proceso',
    filas_solicitud    INTEGER,
    filas_autorizacion INTEGER,
    filas_justificante INTEGER,
    CONSTRAINT pk_lote_archivo PRIMARY KEY (id_lote),
    CONSTRAINT ck_lote_estado CHECK (estado IN ('en_proceso', 'cerrado'))
);

-- Se conserva la selección que tenía el estudiante al archivar: después puede cambiarse de selección
-- y la actividad ya no se podría reconstruir desde estudiante.
CREATE TABLE solicitud_archivada (
    id_solicitud    INTEGER      NOT NULL,
    boleta          VARCHAR(10)  NOT NULL,
    id_seleccion    INTEGER      NOT NULL,
    num_actividad   SMALLINT     NOT NULL,
    fecha_solicitud DATE         NOT NULL,
    motivo          VARCHAR(250) NOT NULL,
    estado          VARCHAR(10)  NOT NULL,
    fecha_respuesta DATE,
    id_lote         INTEGER      NOT NULL,
    CONSTRAINT pk_solicitud_archivada PRIMARY KEY (id_solicitud),
    CONSTRAINT ck_solicitud_arch_estado CHECK (estado IN ('autorizada', 'rechazada')),   -- las pendientes no se archivan
    CONSTRAINT fk_solicitud_arch_lote FOREIGN KEY (id_lote) REFERENCES lote_archivo (id_lote)
);

CREATE TABLE autorizacion_archivada (
    id_solicitud       INTEGER     NOT NULL,
    id_personal        INTEGER     NOT NULL,
    tipo_revisor       VARCHAR(10) NOT NULL,
    fecha_autorizacion DATE        NOT NULL,
    resultado          VARCHAR(10) NOT NULL,
    observacion        VARCHAR(250),
    CONSTRAINT pk_autorizacion_archivada PRIMARY KEY (id_solicitud, id_personal),
    CONSTRAINT fk_autorizacion_arch_solicitud FOREIGN KEY (id_solicitud) REFERENCES solicitud_archivada (id_solicitud)
);

CREATE TABLE justificante_archivado (
    id_justificante  INTEGER      NOT NULL,
    id_solicitud     INTEGER      NOT NULL,
    fecha_emision    DATE         NOT NULL,
    fecha_caducidad  DATE         NOT NULL,
    estado           VARCHAR(10)  NOT NULL,
    archivo          VARCHAR(255) NOT NULL,
    CONSTRAINT pk_justificante_archivado PRIMARY KEY (id_justificante),
    CONSTRAINT uq_justificante_arch_solicitud UNIQUE (id_solicitud),
    CONSTRAINT fk_justificante_arch_solicitud FOREIGN KEY (id_solicitud) REFERENCES solicitud_archivada (id_solicitud)
);

CREATE INDEX ix_solicitud_arch_lote ON solicitud_archivada (id_lote);

COMMIT;
