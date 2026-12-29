-- Ejercicio 1.7 - Preparacion (la corre el administrador UNA vez).
-- Uso: ./preparar.sh  (equivale a: psql -d datawarehouse -v clave_app=... -f sql/00_preparacion.sql)
\set ON_ERROR_STOP on
BEGIN;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_sismos') THEN
    CREATE ROLE app_sismos LOGIN;
  END IF;
END $$;
ALTER ROLE app_sismos PASSWORD :'clave_app';   -- la clave viene de una variable, no del repo

CREATE TABLE IF NOT EXISTS ssn_catalogo (
  fecha        date         NOT NULL,   -- fecha local del catalogo
  hora         time         NOT NULL,
  magnitud     numeric(4,2),            -- el SSN puede dejarla vacia
  latitud      numeric(8,4) NOT NULL,
  longitud     numeric(8,4) NOT NULL,
  profundidad  numeric(7,2),
  referencia   varchar(150),
  fecha_utc    date         NOT NULL,
  hora_utc     time         NOT NULL,
  estatus      varchar(20),
  PRIMARY KEY (fecha_utc, hora_utc, latitud, longitud)   -- llave natural: hace la carga repetible
);

CREATE TABLE IF NOT EXISTS ssn_rechazo (
  id_carga  timestamptz NOT NULL,
  linea     text        NOT NULL,
  motivo    text        NOT NULL
);

GRANT CONNECT ON DATABASE :"DBNAME" TO app_sismos;
GRANT USAGE ON SCHEMA public TO app_sismos;
GRANT SELECT, INSERT ON ssn_catalogo, ssn_rechazo TO app_sismos;   -- sin UPDATE/DELETE/DDL
GRANT TEMP ON DATABASE :"DBNAME" TO app_sismos;                     -- para la tabla de paso
COMMIT;
