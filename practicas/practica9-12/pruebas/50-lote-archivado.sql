-- =====================================================================
-- Ejercicio 2.4 · Edición de valores en lote: archivar las solicitudes RESUELTAS de actividades anteriores a una fecha de corte.
-- Situación del dominio: con el tiempo, las solicitudes ya resueltas estorban en las listas operativas (el entrenador solo
-- quiere ver lo vigente), pero no se pueden perder: un justificante puede reclamarse meses después.
-- Combina INSERT ... SELECT (copia al histórico), UPDATE (cierra el lote) y DELETE con subconsulta (retira lo archivado;
-- las firmas y el justificante caen por ON DELETE CASCADE). Todo en UNA transacción: o se archiva todo o nada.
--
-- Uso:  psql -f 50-lote-archivado.sql                       → muestra todo y termina con ROLLBACK (la base queda igual)
--       psql -v aplicar=true -v corte=2026-10-01 -f ...      → COMMIT: el archivado queda hecho
-- =====================================================================
\set ON_ERROR_STOP on
\pset pager off
SET client_min_messages = notice;
\if :{?corte} \else \set corte '2026-10-01' \endif
\if :{?aplicar} \else \set aplicar false \endif
\echo Fecha de corte: :corte    · aplicar (COMMIT): :aplicar

BEGIN;

-- ── 0. Conteos ANTES ────────────────────────────────────────────────────────────
CREATE TEMP TABLE conteo (momento text, solicitud int, autorizacion int, justificante int,
                          sol_arch int, aut_arch int, just_arch int) ON COMMIT DROP;
CREATE PROCEDURE pg_temp.contar(m text) LANGUAGE sql AS $$
    INSERT INTO conteo SELECT m, (SELECT count(*) FROM solicitud_justificante_dato), (SELECT count(*) FROM autorizacion),
        (SELECT count(*) FROM justificante), (SELECT count(*) FROM solicitud_archivada),
        (SELECT count(*) FROM autorizacion_archivada), (SELECT count(*) FROM justificante_archivado) $$;
CALL pg_temp.contar('1 antes');

-- Instantánea de lo que se va a mover (para comparar contenido, no solo cantidades)
CREATE TEMP TABLE cand_sol ON COMMIT DROP AS
SELECT s.id_solicitud, s.boleta, e.id_seleccion, s.num_actividad, s.fecha_solicitud, s.motivo, s.estado, s.fecha_respuesta
FROM solicitud_justificante_dato s
JOIN estudiante e          ON e.boleta = s.boleta
JOIN actividad_deportiva a ON a.id_seleccion = e.id_seleccion AND a.num_actividad = s.num_actividad
WHERE s.estado <> 'pendiente' AND a.fecha < :'corte'::date;
CREATE TEMP TABLE cand_aut ON COMMIT DROP AS SELECT au.* FROM autorizacion au WHERE au.id_solicitud IN (SELECT id_solicitud FROM cand_sol);
CREATE TEMP TABLE cand_jus ON COMMIT DROP AS
    SELECT j.id_justificante, j.id_solicitud, j.fecha_emision, j.fecha_caducidad, j.estado, j.archivo FROM justificante j WHERE j.id_solicitud IN (SELECT id_solicitud FROM cand_sol);

-- ── 1. INSERT desde una consulta: se abre el lote y se copian solicitud, firmas y justificante ───
INSERT INTO lote_archivo (fecha_corte) VALUES (:'corte'::date) RETURNING id_lote \gset
INSERT INTO solicitud_archivada (id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta, id_lote)
SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta, :id_lote FROM cand_sol;
INSERT INTO autorizacion_archivada (id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado, observacion)
SELECT au.id_solicitud, au.id_personal, au.tipo_revisor, au.fecha_autorizacion, au.resultado, au.observacion
FROM autorizacion au WHERE au.id_solicitud IN (SELECT id_solicitud FROM solicitud_archivada WHERE id_lote = :id_lote);
INSERT INTO justificante_archivado (id_justificante, id_solicitud, fecha_emision, fecha_caducidad, estado, archivo)
SELECT j.id_justificante, j.id_solicitud, j.fecha_emision, j.fecha_caducidad, j.estado, j.archivo
FROM justificante j WHERE j.id_solicitud IN (SELECT id_solicitud FROM solicitud_archivada WHERE id_lote = :id_lote);
CALL pg_temp.contar('2 tras copiar (aún sin borrar)');

-- ── 2. DELETE con subconsulta: se retira de las tablas operativas lo que ya está en el histórico ───
DELETE FROM solicitud_justificante_dato
WHERE id_solicitud IN (SELECT id_solicitud FROM solicitud_archivada WHERE id_lote = :id_lote);

-- ── 3. UPDATE: se cierra el lote con lo que realmente se movió ───
UPDATE lote_archivo
   SET filas_solicitud    = (SELECT count(*) FROM solicitud_archivada    WHERE id_lote = :id_lote),
       filas_autorizacion = (SELECT count(*) FROM autorizacion_archivada WHERE id_solicitud IN (SELECT id_solicitud FROM solicitud_archivada WHERE id_lote = :id_lote)),
       filas_justificante = (SELECT count(*) FROM justificante_archivado WHERE id_solicitud IN (SELECT id_solicitud FROM solicitud_archivada WHERE id_lote = :id_lote)),
       estado = 'cerrado'
 WHERE id_lote = :id_lote;
CALL pg_temp.contar('3 después');

\echo
\echo '── Conteos antes y después ──'
SELECT * FROM conteo ORDER BY momento;
\echo '── Lote ──'
SELECT * FROM lote_archivo WHERE id_lote = :id_lote;

-- ── 4. Comprobaciones: ningún renglón se perdió ni se duplicó ───
\echo
\echo '── Comprobaciones ──'
SELECT
  (SELECT a.solicitud + a.sol_arch FROM conteo a WHERE momento LIKE '1%') = (SELECT d.solicitud + d.sol_arch FROM conteo d WHERE momento LIKE '3%')       AS "solicitudes: operativas+archivo no cambian",
  (SELECT a.autorizacion + a.aut_arch FROM conteo a WHERE momento LIKE '1%') = (SELECT d.autorizacion + d.aut_arch FROM conteo d WHERE momento LIKE '3%')  AS "firmas: operativas+archivo no cambian",
  (SELECT a.justificante + a.just_arch FROM conteo a WHERE momento LIKE '1%') = (SELECT d.justificante + d.just_arch FROM conteo d WHERE momento LIKE '3%') AS "justificantes: operativos+archivo no cambian",
  (SELECT count(*) FROM solicitud_justificante_dato s JOIN solicitud_archivada a USING (id_solicitud)) = 0                                               AS "ninguna solicitud en los dos lados",
  (SELECT count(*) FROM solicitud_archivada) = (SELECT count(*) FROM cand_sol)                                                                            AS "se archivó exactamente lo seleccionado",
  NOT EXISTS (SELECT 1 FROM solicitud_archivada WHERE estado = 'pendiente')                                                                               AS "ninguna pendiente se archivó";
SELECT
  (SELECT count(*) FROM (SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta FROM solicitud_archivada
                         EXCEPT SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta FROM cand_sol) x) AS solicitudes_distintas_en_archivo,
  (SELECT count(*) FROM (SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta FROM cand_sol
                         EXCEPT SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta FROM solicitud_archivada) x) AS solicitudes_perdidas,
  (SELECT count(*) FROM ((SELECT * FROM cand_aut EXCEPT SELECT id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado, observacion FROM autorizacion_archivada)
                         UNION ALL (SELECT id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado, observacion FROM autorizacion_archivada EXCEPT SELECT * FROM cand_aut)) x) AS firmas_distintas,
  (SELECT count(*) FROM ((SELECT * FROM cand_jus EXCEPT SELECT id_justificante, id_solicitud, fecha_emision, fecha_caducidad, estado, archivo FROM justificante_archivado)
                         UNION ALL (SELECT id_justificante, id_solicitud, fecha_emision, fecha_caducidad, estado, archivo FROM justificante_archivado EXCEPT SELECT * FROM cand_jus)) x) AS justificantes_distintos;
DO $$
DECLARE r record;
BEGIN
    SELECT a.*, d.solicitud AS d_sol, d.sol_arch AS d_sa, d.autorizacion AS d_aut, d.aut_arch AS d_aa, d.justificante AS d_j, d.just_arch AS d_ja INTO r
      FROM conteo a, conteo d WHERE a.momento LIKE '1%' AND d.momento LIKE '3%';
    IF r.solicitud + r.sol_arch <> r.d_sol + r.d_sa OR r.autorizacion + r.aut_arch <> r.d_aut + r.d_aa OR r.justificante + r.just_arch <> r.d_j + r.d_ja THEN
        RAISE EXCEPTION 'FALLA: se perdió o se duplicó algún renglón';
    END IF;
    IF r.d_sa <> (SELECT count(*) FROM cand_sol) OR r.d_aa <> (SELECT count(*) FROM cand_aut) OR r.d_ja <> (SELECT count(*) FROM cand_jus) THEN
        RAISE EXCEPTION 'FALLA: lo archivado no coincide con lo seleccionado';
    END IF;
    IF EXISTS (SELECT 1 FROM solicitud_justificante_dato s JOIN solicitud_archivada a USING (id_solicitud)) THEN
        RAISE EXCEPTION 'FALLA: una solicitud quedó en los dos lados';
    END IF;
    RAISE NOTICE 'OK: ningún renglón se perdió ni se duplicó';
END $$;

-- ── 5. Segunda corrida con la misma fecha: no hay nada más que mover (el lote es repetible) ───
\echo
\echo '── Segunda corrida con la misma fecha de corte: ¿qué queda por archivar? ──'
SELECT count(*) AS por_archivar_en_segunda_corrida
FROM solicitud_justificante_dato s JOIN estudiante e USING (boleta)
JOIN actividad_deportiva a ON a.id_seleccion = e.id_seleccion AND a.num_actividad = s.num_actividad
WHERE s.estado <> 'pendiente' AND a.fecha < :'corte'::date;

\if :aplicar
    COMMIT;
    \echo COMMIT: el archivado quedó aplicado.
\else
    ROLLBACK;
    \echo ROLLBACK: la base quedó como estaba (use -v aplicar=true para aplicarlo).
\endif
