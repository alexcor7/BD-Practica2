# Edición de valores con DML y transacciones — proyecto propio (Práctica 5, ejercicio 2.4)

Se ejecutó `sql/edicion-de-valores.sql` sobre una **copia** de la base (`createdb -T practica4 practica5_copia`). Salida completa: `evidencias/04-edicion-de-valores.txt`.

## Caso 1 · INSERT ... SELECT: abrir la evaluación de beca del semestre para todo estudiante activo

```sql
SELECT count(*) AS evaluaciones_antes FROM evaluacion_beca;
INSERT INTO evaluacion_beca (boleta, num_evaluacion, promedio, adeudos, resultado)
SELECT e.boleta,
       COALESCE((SELECT max(v.num_evaluacion) FROM evaluacion_beca v WHERE v.boleta = e.boleta), 0) + 1,
       e.promedio, e.adeudos,
       CASE WHEN e.promedio >= 6.0 AND e.adeudos <= 1 THEN 'acreedor' ELSE 'no_acreedor' END
FROM estudiante e
WHERE e.fecha_baja IS NULL;
SELECT count(*) AS evaluaciones_despues FROM evaluacion_beca;
```

**Resultado**

```
Situación: al cierre del semestre se evalúa a todo estudiante activo (todos pertenecen a una selección), copiando su promedio y adeudos actuales.
 evaluaciones_antes
                534
(1 row)
INSERT 0 320
 evaluaciones_despues
                  854
(1 row)
```

**Qué resuelve.** Una sola sentencia crea 320 evaluaciones (una por cada estudiante activo; todos pertenecen a una selección) en lugar de 320 INSERT escritos a mano; el número de evaluación se calcula como `max + 1` por estudiante y el resultado con la misma regla de la beca.

## Caso 1b · El renglón ya existe: la misma carga corre otra vez el mismo día

```sql
INSERT INTO evaluacion_beca (boleta, num_evaluacion, promedio, adeudos, resultado)
SELECT e.boleta, 99, e.promedio, e.adeudos,
       CASE WHEN e.promedio >= 6.0 AND e.adeudos <= 1 THEN 'acreedor' ELSE 'no_acreedor' END
FROM estudiante e ORDER BY e.boleta LIMIT 1;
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
```

**Resultado**

```
Sin ON CONFLICT el gestor rechaza (una evaluación por estudiante y día):
ERROR:  duplicate key value violates unique constraint "uq_evaluacion_fecha"
DETAIL:  Key (boleta, fecha_evaluacion)=(2022630019, 2026-11-29) already exists.
Con ON CONFLICT ... DO UPDATE la evaluación del día se actualiza en lugar de duplicarse:
INSERT 0 320
 evaluaciones_tras_repetir
                       854
(1 row)
```

**Qué resuelve.** Si el proceso se repite el mismo día, la restricción `uq_evaluacion_fecha` rechaza el duplicado. `ON CONFLICT ... DO UPDATE` lo convierte en una actualización: sigue habiendo 854 evaluaciones, no 1 174. Se eligió `DO UPDATE` y no `DO NOTHING` porque el promedio pudo cambiar entre una corrida y otra.

## Caso 2a · UPDATE que depende de otra tabla (UPDATE ... FROM) junto con las firmas

```sql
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
```

**Resultado**

```
Situación: una solicitud que sigue pendiente cuando la actividad ya pasó se rechaza: el gestor registra su firma "rechazada" y la solicitud pasa a rechazada. Ambas cosas van en una transacci
 pendientes_de_actividades_pasadas
                               139
(1 row)
BEGIN
INSERT 0 139
UPDATE 139
COMMIT
   estado   | count
 autorizada |   326
 pendiente  |    38
 rechazada  |   236
(3 rows)
```

**Qué resuelve.** <br>139 solicitudes seguían pendientes con la actividad ya pasada. El UPDATE toma la fecha de otra tabla (`actividad_deportiva`) y debe ir en la misma transacción que las 139 firmas «rechazada» del gestor: el disparador diferido `trg_solicitud_firmas` exige que el estado concuerde con las firmas y que `fecha_respuesta` sea la de la última firma (también respeta `ck_solicitud_respuesta`). Si alguna ya tenía la firma del entrenador, se conserva; si ya tenía una del gestor, `ON CONFLICT ... DO UPDATE` la cambia a rechazada. Pasaron de 177 pendientes a 38 (rechazadas: 97 → 236).

## Caso 2b · UPDATE con CASE: clasificar el estado de cada selección por número de integrantes activos

```sql
SELECT estado, count(*) AS selecciones_antes FROM seleccion GROUP BY estado ORDER BY estado;
UPDATE seleccion s
   SET estado = CASE WHEN n.integrantes >= 1 THEN 'activa' ELSE 'inactiva' END
  FROM (SELECT sl.id_seleccion, count(e.boleta) AS integrantes
          FROM seleccion sl LEFT JOIN estudiante e ON e.id_seleccion = sl.id_seleccion AND e.fecha_baja IS NULL
         GROUP BY sl.id_seleccion) n
 WHERE n.id_seleccion = s.id_seleccion;
SELECT estado, count(*) AS selecciones_despues FROM seleccion GROUP BY estado ORDER BY estado;
```

**Resultado**

```
Regla: al menos un integrante activo -> activa; ninguno -> inactiva (el esquema solo admite esos dos estados).
  estado  | selecciones_antes
 activa   |                13
 inactiva |                 1
(2 rows)
UPDATE 14
 estado | selecciones_despues
 activa |                  14
(1 row)
```

**Qué resuelve.**<br> Un solo UPDATE con `CASE` clasifica las 14 selecciones según tengan o no integrantes activos. Con estos datos la selección que figuraba como `inactiva` pero tiene integrantes pasa a `activa`: las 14 quedan activas. El CASE cubre también el caso `inactiva` (una selección sin integrantes). El esquema solo admite esos dos estados.

## Caso 3a · Borrado LÓGICO: dar de baja a quienes ingresaron en 2022 (egresaron)

```sql
SELECT (SELECT count(*) FROM estudiante) AS total, (SELECT count(*) FROM v_estudiante_activo) AS activos_antes;
UPDATE estudiante SET fecha_baja = CURRENT_DATE WHERE boleta LIKE '2022%' AND fecha_baja IS NULL;
SELECT (SELECT count(*) FROM estudiante) AS total, (SELECT count(*) FROM v_estudiante_activo) AS activos_despues;
```

**Resultado**

```
 total | activos_antes
   320 |           320
(1 row)
UPDATE 82
 total | activos_despues
   320 |             238
(1 row)
```

**Borrado lógico.** Se marcan 82 estudiantes de ingreso 2022 con `fecha_baja`; siguen en la tabla (320) pero salen de `v_estudiante_activo` (238). No se pierde ningún dato relacionado.

## Caso 3b · DELETE con subconsulta: depurar documentos vencidos hace más de 180 días de estudiantes ya dados de baja

```sql
SELECT count(*) AS documentos_antes FROM documento_medico;
DELETE FROM documento_medico
 WHERE fecha_vencimiento < CURRENT_DATE - 180
   AND boleta IN (SELECT boleta FROM estudiante WHERE fecha_baja IS NOT NULL);
SELECT count(*) AS documentos_despues FROM documento_medico;
SELECT count(*) AS estudiantes_de_baja_conservan_su_fila FROM estudiante WHERE fecha_baja IS NOT NULL;
```

**Resultado**

```
 documentos_antes
              538
(1 row)
DELETE 24
 documentos_despues
                514
(1 row)
 estudiantes_de_baja_conservan_su_fila
                                    82
(1 row)
```

**DELETE con subconsulta.** Borra 24 documentos vencidos hace más de 180 días de estudiantes ya dados de baja (538 → 514). Los 82 estudiantes conservan su fila.

## Caso 4 · Transacción con 4 tablas, punto de recuperación, reversión parcial y confirmación

```sql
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
```

**Resultado**

```
Situación: se autorizan tres solicitudes pendientes (firmas faltantes del entrenador y del gestor, estado y justificante). Al autorizar la segunda se advierte que era de otro alumno y se rev
 momento | id_solicitud |  estado   | firmas | justificantes
 antes   |          218 | pendiente |      1 |             0
 antes   |          222 | pendiente |      1 |             0
 antes   |          233 | pendiente |      0 |             0
(3 rows)
CREATE FUNCTION
BEGIN
 autorizar
(1 row)
SAVEPOINT
 autorizar
(1 row)
      momento       | id_solicitud |   estado
 dentro, tras la 2a |          218 | autorizada
 dentro, tras la 2a |          222 | autorizada
 dentro, tras la 2a |          233 | pendiente
(3 rows)
ROLLBACK
 autorizar
(1 row)
COMMIT
 momento | id_solicitud |   estado   | firmas | justificantes
 despues |          218 | autorizada |      2 |             1
 despues |          222 | pendiente  |      1 |             0
 despues |          233 | autorizada |      2 |             1
(3 rows)
```

**Qué demuestra.** <br>Tres tablas (`autorizacion`, `solicitud_justificante` y `justificante`) cambian juntas en cada autorización: firmas faltantes, estado y justificante. La segunda autorización (solicitud 222) se deshizo con `ROLLBACK TO SAVEPOINT` sin perder la primera; quedó pendiente, con la firma que ya traía y sin justificante. El `COMMIT` final confirmó solo las solicitudes 218 y 233 (cada una con sus 2 firmas y su justificante). La 218 ya traía una firma; solo se agregó la que faltaba.

## Caso 5 · Transacción que falla a la mitad por violar una restricción

```sql
SELECT id_solicitud AS d FROM solicitud_justificante WHERE estado = 'pendiente' AND fecha_solicitud <= CURRENT_DATE ORDER BY id_solicitud LIMIT 1 \gset
SELECT 'antes' AS momento, estado, (SELECT count(*) FROM justificante WHERE id_solicitud = :d) AS justificantes FROM solicitud_justificante WHERE id_solicitud = :d;
BEGIN;
  UPDATE solicitud_justificante SET estado = 'autorizada', fecha_respuesta = CURRENT_DATE WHERE id_solicitud = :d;
  INSERT INTO justificante (id_solicitud, fecha_emision, fecha_caducidad, archivo) VALUES (:d, CURRENT_DATE, CURRENT_DATE - 1, 'justificantes/malo.pdf');   -- caduca antes de emitirse
  SELECT 'esta sentencia ya no se ejecuta' AS nota;
ROLLBACK;
SELECT 'despues' AS momento, estado, (SELECT count(*) FROM justificante WHERE id_solicitud = :d) AS justificantes FROM solicitud_justificante WHERE id_solicitud = :d;
```

**Resultado**

```
 momento |  estado   | justificantes
 antes   | pendiente |             0
(1 row)
BEGIN
UPDATE 1
ERROR:  new row for relation "justificante" violates check constraint "ck_justificante_fechas"
DETAIL:  Failing row contains (330, 222, autorizada, 2026-11-29, 2026-11-28, vigente, justificantes/malo.pdf).
ERROR:  current transaction is aborted, commands ignored until end of transaction block
ROLLBACK
 momento |  estado   | justificantes
 despues | pendiente |             0
(1 row)
```

**Qué demuestra.** <br>El UPDATE de la solicitud sí se ejecutó, pero el INSERT del justificante violó `ck_justificante_fechas` (caducidad anterior a la emisión). El gestor marca la transacción como abortada ("commands ignored until end of transaction block"). Tras el `ROLLBACK` la solicitud sigue `pendiente` y sin justificante: la base quedó como estaba.

## Borrado lógico frente a borrado físico: cuándo conviene cada uno

| | Borrado lógico (`fecha_baja`) | DELETE (físico) |
|---|---|---|
| Conviene cuando | El renglón tiene historial que importa (un estudiante con solicitudes, justificantes y evaluaciones) o puede reactivarse | El dato es transitorio o erróneo (un documento vencido de alguien dado de baja, un renglón capturado por error) |
| Qué se conserva | Todo: el estudiante y todo lo que cuelga de él | Nada del renglón borrado |
| Costo | Las consultas deben filtrar `fecha_baja IS NULL` (por eso existe la vista `v_estudiante_activo`); los UNIQUE siguen ocupados por los dados de baja | Irreversible sin respaldo |

**Qué se pierde al borrar de verdad, con las acciones del ejercicio 2.2.** <br>Borrar un estudiante dispara CASCADE en `fk_documento_estudiante`, `fk_evaluacion_estudiante`, `fk_telemerg_estudiante` y `fk_solicitud_estudiante`, y esta última arrastra las firmas (`fk_autorizacion_solicitud`) y los justificantes (`fk_justificante_solicitud`). En la prueba 1 de `pruebas-referenciales.md`, borrar a un solo estudiante eliminó 2 documentos, 2 evaluaciones, 1 teléfono de emergencia, 8 solicitudes, 13 firmas y 6 justificantes. Por eso `rol_app` no tiene DELETE sobre `estudiante` y las bajas son lógicas; en cambio sí puede borrar físicamente documentos y solicitudes, que son transitorios.
