-- Edición de valores con DML y transacciones (Práctica 5, ejercicio 2.4).
-- Se ejecuta sobre una COPIA de la base:  createdb -T practica4 practica5_copia
--   psql -d practica5_copia -f edicion-de-valores.sql      (sin ON_ERROR_STOP: se ve el error del caso 6)
\pset pager off

\echo '##CASO 1 · INSERT ... SELECT: abrir la evaluación de beca del semestre para todo estudiante activo'
\echo 'Situación: al cierre del semestre se evalúa a todo estudiante activo (todos pertenecen a una selección), copiando su promedio y adeudos actuales.'
SELECT count(*) AS evaluaciones_antes FROM evaluacion_beca;
INSERT INTO evaluacion_beca (boleta, num_evaluacion, promedio, adeudos, resultado)
SELECT e.boleta,
       COALESCE((SELECT max(v.num_evaluacion) FROM evaluacion_beca v WHERE v.boleta = e.boleta), 0) + 1,
       e.promedio, e.adeudos,
       CASE WHEN e.promedio >= 6.0 AND e.adeudos <= 1 THEN 'acreedor' ELSE 'no_acreedor' END
FROM estudiante e
WHERE e.fecha_baja IS NULL;
SELECT count(*) AS evaluaciones_despues FROM evaluacion_beca;

\echo '##CASO 1b · El renglón ya existe: la misma carga corre otra vez el mismo día'
\echo 'Sin ON CONFLICT el gestor rechaza (una evaluación por estudiante y día):'
INSERT INTO evaluacion_beca (boleta, num_evaluacion, promedio, adeudos, resultado)
SELECT e.boleta, 99, e.promedio, e.adeudos,
       CASE WHEN e.promedio >= 6.0 AND e.adeudos <= 1 THEN 'acreedor' ELSE 'no_acreedor' END
FROM estudiante e ORDER BY e.boleta LIMIT 1;
\echo 'Con ON CONFLICT ... DO UPDATE la evaluación del día se actualiza en lugar de duplicarse:'
INSERT INTO evaluacion_beca (boleta, num_evaluacion, promedio, adeudos, resultado)
SELECT e.boleta,
       COALESCE((SELECT max(v.num_evaluacion) FROM evaluacion_beca v WHERE v.boleta = e.boleta), 0) + 1,
       e.promedio, e.adeudos,
       CASE WHEN e.promedio >= 6.0 AND e.adeudos <= 1 THEN 'acreedor' ELSE 'no_acreedor' END
FROM estudiante e
WHERE e.fecha_baja IS NULL
ON CONFLICT ON CONSTRAINT uq_evaluacion_fecha
DO UPDATE SET promedio = EXCLUDED.promedio, adeudos = EXCLUDED.adeudos, resultado = EXCLUDED.resultado;
SELECT count(*) AS evaluaciones_tras_repetir FROM evaluacion_beca;

\echo '##CASO 2a · UPDATE que depende de otra tabla (UPDATE ... FROM) junto con las firmas'
\echo 'Situación: una solicitud que sigue pendiente cuando la actividad ya pasó se rechaza: el gestor registra su firma "rechazada" y la solicitud pasa a rechazada. Ambas cosas van en una transacción porque el estado debe concordar con las firmas.'
SELECT count(*) AS pendientes_de_actividades_pasadas
FROM solicitud_justificante s JOIN actividad_deportiva a USING (id_seleccion, num_actividad)
WHERE s.estado = 'pendiente' AND a.fecha < CURRENT_DATE;
BEGIN;
INSERT INTO autorizacion (id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado, observacion)
SELECT s.id_solicitud, (SELECT min(id_personal) FROM gestor_deportivo), 'GESTOR', CURRENT_DATE, 'rechazada', 'La actividad ya se realizó sin resolverse'
  FROM solicitud_justificante s JOIN actividad_deportiva a USING (id_seleccion, num_actividad)
 WHERE s.estado = 'pendiente' AND a.fecha < CURRENT_DATE
ON CONFLICT (id_solicitud, tipo_revisor) DO UPDATE
   SET resultado = 'rechazada', fecha_autorizacion = CURRENT_DATE, observacion = EXCLUDED.observacion;
UPDATE solicitud_justificante s
   SET estado = 'rechazada', fecha_respuesta = CURRENT_DATE
  FROM actividad_deportiva a
 WHERE a.id_seleccion = s.id_seleccion AND a.num_actividad = s.num_actividad
   AND s.estado = 'pendiente' AND a.fecha < CURRENT_DATE;
COMMIT;
SELECT estado, count(*) FROM solicitud_justificante GROUP BY estado ORDER BY estado;

\echo '##CASO 2b · UPDATE con CASE: clasificar el estado de cada selección por número de integrantes activos'
\echo 'Regla: al menos un integrante activo -> activa; ninguno -> inactiva (el esquema solo admite esos dos estados).'
SELECT estado, count(*) AS selecciones_antes FROM seleccion GROUP BY estado ORDER BY estado;
UPDATE seleccion s
   SET estado = CASE WHEN n.integrantes >= 1 THEN 'activa' ELSE 'inactiva' END
  FROM (SELECT sl.id_seleccion, count(e.boleta) AS integrantes
          FROM seleccion sl LEFT JOIN estudiante e ON e.id_seleccion = sl.id_seleccion AND e.fecha_baja IS NULL
         GROUP BY sl.id_seleccion) n
 WHERE n.id_seleccion = s.id_seleccion;
SELECT estado, count(*) AS selecciones_despues FROM seleccion GROUP BY estado ORDER BY estado;

\echo '##CASO 3a · Borrado LÓGICO: dar de baja a quienes ingresaron en 2022 (egresaron)'
SELECT (SELECT count(*) FROM estudiante) AS total, (SELECT count(*) FROM v_estudiante_activo) AS activos_antes;
UPDATE estudiante SET fecha_baja = CURRENT_DATE WHERE boleta LIKE '2022%' AND fecha_baja IS NULL;
SELECT (SELECT count(*) FROM estudiante) AS total, (SELECT count(*) FROM v_estudiante_activo) AS activos_despues;

\echo '##CASO 3b · DELETE con subconsulta: depurar documentos vencidos hace más de 180 días de estudiantes ya dados de baja'
SELECT count(*) AS documentos_antes FROM documento_medico;
DELETE FROM documento_medico
 WHERE fecha_vencimiento < CURRENT_DATE - 180
   AND boleta IN (SELECT boleta FROM estudiante WHERE fecha_baja IS NOT NULL);
SELECT count(*) AS documentos_despues FROM documento_medico;
SELECT count(*) AS estudiantes_de_baja_conservan_su_fila FROM estudiante WHERE fecha_baja IS NOT NULL;

\echo '##CASO 4 · Transacción con 4 tablas, punto de recuperación, reversión parcial y confirmación'
\echo 'Situación: se autorizan tres solicitudes pendientes (firmas faltantes del entrenador y del gestor, estado y justificante). Al autorizar la segunda se advierte que era de otro alumno y se revierte.'
SELECT id_solicitud AS a FROM solicitud_justificante WHERE estado = 'pendiente' AND fecha_solicitud <= CURRENT_DATE ORDER BY id_solicitud LIMIT 1 OFFSET 0 \gset
SELECT id_solicitud AS b FROM solicitud_justificante WHERE estado = 'pendiente' AND fecha_solicitud <= CURRENT_DATE ORDER BY id_solicitud LIMIT 1 OFFSET 1 \gset
SELECT id_solicitud AS c FROM solicitud_justificante WHERE estado = 'pendiente' AND fecha_solicitud <= CURRENT_DATE ORDER BY id_solicitud LIMIT 1 OFFSET 2 \gset
SELECT 'antes' AS momento, id_solicitud, estado, (SELECT count(*) FROM autorizacion x WHERE x.id_solicitud = s.id_solicitud) AS firmas, (SELECT count(*) FROM justificante j WHERE j.id_solicitud = s.id_solicitud) AS justificantes FROM solicitud_justificante s WHERE id_solicitud IN (:a, :b, :c) ORDER BY 2;
-- Autoriza una solicitud completa: firmas que faltan + estado + justificante
CREATE FUNCTION pg_temp.autorizar(p_id int) RETURNS void LANGUAGE sql AS $$
  INSERT INTO autorizacion (id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado)
  SELECT s.id_solicitud, f.id_personal, f.tipo, CURRENT_DATE, 'autorizada'
    FROM solicitud_justificante s
    CROSS JOIN LATERAL (VALUES ((SELECT id_entrenador FROM seleccion WHERE id_seleccion = s.id_seleccion), 'ENTRENADOR'),
                               ((SELECT min(id_personal) FROM gestor_deportivo), 'GESTOR')) f(id_personal, tipo)
   WHERE s.id_solicitud = p_id
  ON CONFLICT (id_solicitud, tipo_revisor) DO NOTHING;
  UPDATE solicitud_justificante SET estado = 'autorizada', fecha_respuesta = CURRENT_DATE WHERE id_solicitud = p_id;
  INSERT INTO justificante (id_solicitud, fecha_caducidad, archivo)
  SELECT s.id_solicitud, a.fecha + 7, 'justificantes/S' || s.id_solicitud || '.pdf'
    FROM solicitud_justificante s JOIN actividad_deportiva a USING (id_seleccion, num_actividad) WHERE s.id_solicitud = p_id;
$$;
BEGIN;
  SELECT pg_temp.autorizar(:a);
  SAVEPOINT despues_de_la_primera;
  SELECT pg_temp.autorizar(:b);
  SELECT 'dentro, tras la 2a' AS momento, id_solicitud, estado FROM solicitud_justificante WHERE id_solicitud IN (:a, :b, :c) ORDER BY 2;
  ROLLBACK TO SAVEPOINT despues_de_la_primera;      -- reversión parcial: solo se deshace la segunda
  SELECT pg_temp.autorizar(:c);
COMMIT;
SELECT 'despues' AS momento, id_solicitud, estado, (SELECT count(*) FROM autorizacion x WHERE x.id_solicitud = s.id_solicitud) AS firmas, (SELECT count(*) FROM justificante j WHERE j.id_solicitud = s.id_solicitud) AS justificantes FROM solicitud_justificante s WHERE id_solicitud IN (:a, :b, :c) ORDER BY 2;

\echo '##CASO 5 · Transacción que falla a la mitad por violar una restricción'
SELECT id_solicitud AS d FROM solicitud_justificante WHERE estado = 'pendiente' AND fecha_solicitud <= CURRENT_DATE ORDER BY id_solicitud LIMIT 1 \gset
SELECT 'antes' AS momento, estado, (SELECT count(*) FROM justificante WHERE id_solicitud = :d) AS justificantes FROM solicitud_justificante WHERE id_solicitud = :d;
BEGIN;
  UPDATE solicitud_justificante SET estado = 'autorizada', fecha_respuesta = CURRENT_DATE WHERE id_solicitud = :d;
  INSERT INTO justificante (id_solicitud, fecha_emision, fecha_caducidad, archivo) VALUES (:d, CURRENT_DATE, CURRENT_DATE - 1, 'justificantes/malo.pdf');   -- caduca antes de emitirse
  SELECT 'esta sentencia ya no se ejecuta' AS nota;
ROLLBACK;
SELECT 'despues' AS momento, estado, (SELECT count(*) FROM justificante WHERE id_solicitud = :d) AS justificantes FROM solicitud_justificante WHERE id_solicitud = :d;
