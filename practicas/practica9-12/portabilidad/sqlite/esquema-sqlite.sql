-- Esquema del proyecto propio llevado a SQLite (ejercicio 2.3). Es una traducción A MANO de las tablas que usan las consultas
-- probadas; cada diferencia con PostgreSQL está comentada y resumida en portabilidad.md.
-- NO se portan: los disparadores y procedimientos (PL/pgSQL), las vistas con INSTEAD OF, los roles y permisos (SQLite no tiene usuarios),
-- las tablas de la bitácora y del archivo. Sí se portan las tablas y sus claves.
PRAGMA foreign_keys = ON;          -- en SQLite las claves foráneas NO se verifican a menos que se active esto en cada conexión

-- PostgreSQL: INTEGER GENERATED ALWAYS AS IDENTITY → SQLite: INTEGER PRIMARY KEY (alias del rowid, se autoincrementa)
-- PostgreSQL: VARCHAR(n) → SQLite: TEXT. La longitud NO se exige (VARCHAR(10) acepta 50 caracteres).
-- PostgreSQL: DATE / TIMESTAMPTZ → SQLite no tiene tipo fecha: se guardan como texto ISO 'AAAA-MM-DD' (se ordenan y comparan bien como texto).
-- PostgreSQL: CREATE DOMAIN (migración 001) → SQLite no tiene dominios: cada regla se repite como CHECK en la columna.
CREATE TABLE deporte (
    id_deporte  INTEGER PRIMARY KEY,
    nombre      TEXT NOT NULL UNIQUE,
    descripcion TEXT,
    estado      TEXT NOT NULL CHECK (estado IN ('activo', 'inactivo'))
);
CREATE TABLE personal_deportivo (
    id_personal INTEGER PRIMARY KEY,
    nombre      TEXT NOT NULL,
    telefono    TEXT NOT NULL,
    correo      TEXT NOT NULL UNIQUE,
    tipo        TEXT NOT NULL CHECK (tipo IN ('ENTRENADOR', 'GESTOR'))
);
CREATE TABLE seleccion (
    id_seleccion  INTEGER PRIMARY KEY,
    nombre        TEXT NOT NULL,
    rama          TEXT NOT NULL CHECK (rama IN ('varonil', 'femenil')),
    estado        TEXT NOT NULL CHECK (estado IN ('activa', 'inactiva')),
    id_deporte    INTEGER NOT NULL REFERENCES deporte (id_deporte),
    id_entrenador INTEGER NOT NULL UNIQUE REFERENCES personal_deportivo (id_personal),
    UNIQUE (nombre, rama)
);
CREATE TABLE estudiante (
    boleta           TEXT PRIMARY KEY CHECK (boleta GLOB '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),   -- PostgreSQL usa una expresión regular (~ '^[0-9]{10}$')
    nombre           TEXT NOT NULL,
    apellido_paterno TEXT NOT NULL,
    apellido_materno TEXT,
    telefono         TEXT NOT NULL,
    correo           TEXT NOT NULL UNIQUE,
    nss              TEXT UNIQUE CHECK (nss IS NULL OR nss GLOB '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),   -- ^[0-9]{11}$ en PostgreSQL
    carrera          TEXT NOT NULL CHECK (carrera IN ('ISC', 'IIA', 'LCD')),
    promedio         NUMERIC NOT NULL CHECK (promedio BETWEEN 0 AND 10),      -- NUMERIC(4,2) en PostgreSQL: aquí es afinidad numérica, se guarda como REAL
    adeudos          INTEGER NOT NULL DEFAULT 0 CHECK (adeudos >= 0),
    id_seleccion     INTEGER REFERENCES seleccion (id_seleccion),
    fecha_registro   TEXT NOT NULL,
    fecha_baja       TEXT
);
CREATE TABLE actividad_deportiva (
    id_seleccion   INTEGER NOT NULL REFERENCES seleccion (id_seleccion),
    num_actividad  INTEGER NOT NULL,
    tipo_actividad TEXT NOT NULL CHECK (tipo_actividad IN ('entrenamiento', 'partido', 'competencia', 'otro')),
    fecha          TEXT NOT NULL,
    hora_inicio    TEXT NOT NULL,
    hora_fin       TEXT NOT NULL,
    lugar          TEXT NOT NULL,
    PRIMARY KEY (id_seleccion, num_actividad),
    UNIQUE (id_seleccion, fecha, hora_inicio),
    CHECK (num_actividad > 0),
    CHECK (hora_fin > hora_inicio)
);
-- En PostgreSQL esta es la VISTA solicitud_justificante (tabla base solicitud_justificante_dato JOIN estudiante, migración 004).
-- SQLite también tiene vistas, pero aquí se carga como tabla para no repetir el diseño de dos niveles.
CREATE TABLE solicitud_justificante (
    id_solicitud    INTEGER PRIMARY KEY,
    boleta          TEXT NOT NULL REFERENCES estudiante (boleta),
    id_seleccion    INTEGER NOT NULL,
    num_actividad   INTEGER NOT NULL,
    fecha_solicitud TEXT NOT NULL,
    motivo          TEXT NOT NULL,
    estado          TEXT NOT NULL CHECK (estado IN ('pendiente', 'autorizada', 'rechazada')),
    fecha_respuesta TEXT,
    UNIQUE (boleta, num_actividad),
    FOREIGN KEY (id_seleccion, num_actividad) REFERENCES actividad_deportiva (id_seleccion, num_actividad),
    -- misma regla que ck_solicitud_respuesta de PostgreSQL: pendiente ⇔ sin fecha de respuesta
    CHECK ((estado = 'pendiente' AND fecha_respuesta IS NULL) OR (estado <> 'pendiente' AND fecha_respuesta IS NOT NULL))
);
CREATE TABLE justificante (
    id_justificante  INTEGER PRIMARY KEY,
    id_solicitud     INTEGER NOT NULL UNIQUE REFERENCES solicitud_justificante (id_solicitud),
    estado_solicitud TEXT NOT NULL CHECK (estado_solicitud = 'autorizada'),
    fecha_emision    TEXT NOT NULL,
    fecha_caducidad  TEXT NOT NULL,
    estado           TEXT NOT NULL CHECK (estado IN ('vigente', 'cancelado')),
    -- PostgreSQL: archivo ~* '\.(pdf|jpg|jpeg|png)$' (regex sin distinguir mayúsculas). SQLite no trae regex: se reescribe con LIKE (que ya ignora mayúsculas en ASCII).
    archivo          TEXT NOT NULL UNIQUE CHECK (archivo LIKE '%.pdf' OR archivo LIKE '%.jpg' OR archivo LIKE '%.jpeg' OR archivo LIKE '%.png'),
    CHECK (fecha_caducidad >= fecha_emision)
);
CREATE TABLE documento_medico (
    boleta            TEXT NOT NULL REFERENCES estudiante (boleta),
    num_oficio        TEXT NOT NULL,
    tipo_documento    TEXT NOT NULL CHECK (tipo_documento IN ('constancia', 'examen', 'certificado', 'otro')),
    fecha_emision     TEXT NOT NULL,
    fecha_vencimiento TEXT NOT NULL,
    archivo           TEXT NOT NULL UNIQUE CHECK (archivo LIKE '%.pdf' OR archivo LIKE '%.jpg' OR archivo LIKE '%.jpeg' OR archivo LIKE '%.png'),
    PRIMARY KEY (boleta, num_oficio),
    CHECK (fecha_vencimiento > fecha_emision)
);
