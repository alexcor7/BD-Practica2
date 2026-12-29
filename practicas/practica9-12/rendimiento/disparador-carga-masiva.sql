-- =====================================================================
-- Ejercicio 4.2 · ¿Qué pasa si una carga masiva activa un disparador cien mil veces?
-- Se mide el MISMO INSERT de 100 000 renglones en una tabla de prueba con: (A) ningún disparador, (B) el disparador de auditoría por FILA
-- de la migración 009 (fn_bitacora), (C) una versión por SENTENCIA con tabla de transición. Todo ocurre dentro de una transacción
-- que termina en ROLLBACK (la bitácora y la tabla de prueba no quedan con nada). Los milisegundos dependen de la máquina; lo que cuenta es la proporción.
-- =====================================================================
\set ON_ERROR_STOP on
\pset pager off
SET client_min_messages = notice;
BEGIN;
CREATE TABLE bench.carga (id INTEGER PRIMARY KEY, boleta VARCHAR(10) NOT NULL, valor INTEGER NOT NULL);
CREATE FUNCTION pg_temp.ms(cmd text) RETURNS numeric LANGUAGE plpgsql AS $$
DECLARE t0 timestamptz := clock_timestamp();
BEGIN EXECUTE cmd; RETURN round(extract(epoch FROM clock_timestamp() - t0) * 1000, 0); END $$;
CREATE TEMP TABLE resultado (escenario text, ms numeric, renglones_en_bitacora bigint);

-- (A) sin disparador
INSERT INTO resultado SELECT 'A · sin disparador: INSERT de 100 000 renglones',
    pg_temp.ms('INSERT INTO bench.carga SELECT g, ''2022630019'', g FROM generate_series(1, 100000) g');
UPDATE resultado SET renglones_en_bitacora = (SELECT count(*) FROM bitacora_cambio WHERE tabla = 'carga') WHERE renglones_en_bitacora IS NULL;
TRUNCATE bench.carga;

-- (B) disparador por FILA: la función se ejecuta 100 000 veces y cada una inserta un renglón en la bitácora
CREATE TRIGGER trg_prueba_fila AFTER INSERT OR UPDATE OR DELETE ON bench.carga FOR EACH ROW EXECUTE FUNCTION fn_bitacora('id');
INSERT INTO resultado SELECT 'B · disparador por FILA (el de la migración 009), mismo INSERT',
    pg_temp.ms('INSERT INTO bench.carga SELECT g, ''2022630019'', g FROM generate_series(1, 100000) g');
UPDATE resultado SET renglones_en_bitacora = (SELECT count(*) FROM bitacora_cambio WHERE tabla = 'carga') WHERE renglones_en_bitacora IS NULL;
INSERT INTO resultado SELECT 'B2 · el mismo disparador por FILA, UPDATE de los 100 000 renglones',
    pg_temp.ms('UPDATE bench.carga SET valor = valor + 1');
UPDATE resultado SET renglones_en_bitacora = (SELECT count(*) FROM bitacora_cambio WHERE tabla = 'carga') WHERE renglones_en_bitacora IS NULL;
DROP TRIGGER trg_prueba_fila ON bench.carga;
TRUNCATE bench.carga;
DELETE FROM bitacora_cambio WHERE tabla = 'carga';

-- (C) disparador por SENTENCIA con tabla de transición: se ejecuta UNA vez y escribe todos los renglones de golpe
CREATE FUNCTION pg_temp.bitacora_sentencia() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO bitacora_cambio (usuario, tabla, operacion, clave, despues)
    SELECT session_user, TG_TABLE_NAME, 'I', n.id::text, to_jsonb(n) FROM nuevas n;
    RETURN NULL;
END $$;
CREATE TRIGGER trg_prueba_sentencia AFTER INSERT ON bench.carga
    REFERENCING NEW TABLE AS nuevas FOR EACH STATEMENT EXECUTE FUNCTION pg_temp.bitacora_sentencia();
INSERT INTO resultado SELECT 'C · disparador por SENTENCIA con tabla de transición, mismo INSERT',
    pg_temp.ms('INSERT INTO bench.carga SELECT g, ''2022630019'', g FROM generate_series(1, 100000) g');
UPDATE resultado SET renglones_en_bitacora = (SELECT count(*) FROM bitacora_cambio WHERE tabla = 'carga') WHERE renglones_en_bitacora IS NULL;

SELECT escenario, ms AS milisegundos,
       round(ms / (SELECT ms FROM resultado WHERE escenario LIKE 'A%'), 1) AS veces_el_tiempo_de_A,
       renglones_en_bitacora AS bitacora_acumulada
FROM resultado ORDER BY escenario;
ROLLBACK;
\echo ROLLBACK: la bitácora y la tabla de prueba quedaron como estaban.
