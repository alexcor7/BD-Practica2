# Pruebas de integridad referencial — proyecto propio (Práctica 5, ejercicio 2.3)

## 1. Una prueba por cada acción usada, con datos reales

### Prueba 1 · ON DELETE CASCADE: borrar un estudiante arrastra documentos, evaluaciones, teléfonos de emergencia, solicitudes, firmas y justificantes

```sql
SELECT s.boleta AS b FROM solicitud_justificante s JOIN justificante j USING (id_solicitud) GROUP BY s.boleta ORDER BY count(*) DESC, s.boleta LIMIT 1 \gset
BEGIN;
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
SELECT (SELECT count(*) FROM documento_medico WHERE boleta = :'b') AS docs_del_alumno,
       (SELECT count(*) FROM evaluacion_beca WHERE boleta = :'b') AS evals_del_alumno,
       (SELECT count(*) FROM estudiante_telefono_emergencia WHERE boleta = :'b') AS telefonos_del_alumno,
       (SELECT count(*) FROM solicitud_justificante WHERE boleta = :'b') AS solicitudes_del_alumno,
       (SELECT count(*) FROM autorizacion a JOIN solicitud_justificante s USING (id_solicitud) WHERE s.boleta = :'b') AS firmas_del_alumno;
DELETE FROM estudiante WHERE boleta = :'b';
SELECT 'DESPUES' AS momento, pg_temp.cuenta();
ROLLBACK;
```

```
BEGIN
 momento |                                                                      cuenta
 ANTES   | seleccion=14 estudiante=320 documento=538 evaluacion=534 solicitud=600 firma=883 justificante=326 actividad=252 entrenador=16 tel_emergencia=545
(1 row)
 docs_del_alumno | evals_del_alumno | telefonos_del_alumno | solicitudes_del_alumno | firmas_del_alumno
               2 |                2 |                    1 |                      8 |                13
(1 row)
DELETE 1
 momento |                                                                      cuenta
 DESPUES | seleccion=14 estudiante=319 documento=536 evaluacion=532 solicitud=592 firma=870 justificante=320 actividad=252 entrenador=16 tel_emergencia=544
(1 row)
ROLLBACK
```

**Antes → después:** estudiante 320 → 319, documento 538 → 536, evaluación 534 → 532, solicitud 600 → 592, firma 883 → 870, justificante 326 → 320, teléfono de emergencia 545 → 544. El alumno tenía 2 documentos, 2 evaluaciones, 1 teléfono, 8 solicitudes (con 13 firmas) y 6 justificantes; todo se fue con él, en cascada de dos niveles (estudiante → solicitud → firma y justificante). Selecciones y actividades no cambian.

### Prueba 2 · ON DELETE CASCADE: borrar una selección sin solicitudes arrastra sus actividades

```sql
BEGIN;
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Prueba Cascada', 'varonil', 1, 16);
INSERT INTO actividad_deportiva (id_seleccion, num_actividad, fecha, hora_inicio, hora_fin, lugar)
  SELECT currval(pg_get_serial_sequence('seleccion','id_seleccion')), n, DATE '2027-02-01' + n, '10:00', '12:00', 'Cancha 1 ESCOM' FROM generate_series(1,3) n;
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
DELETE FROM seleccion WHERE nombre = 'Prueba Cascada';
SELECT 'DESPUES' AS momento, pg_temp.cuenta();
ROLLBACK;
```

```
BEGIN
INSERT 0 1
INSERT 0 3
 momento |                                                                      cuenta
 ANTES   | seleccion=15 estudiante=320 documento=538 evaluacion=534 solicitud=600 firma=883 justificante=326 actividad=255 entrenador=16 tel_emergencia=545
(1 row)
DELETE 1
 momento |                                                                      cuenta
 DESPUES | seleccion=14 estudiante=320 documento=538 evaluacion=534 solicitud=600 firma=883 justificante=326 actividad=252 entrenador=16 tel_emergencia=545
(1 row)
ROLLBACK
```

**Antes → después:** selección 15 → 14, actividad 255 → 252 (las 3 actividades de la selección de prueba).

### Prueba 3 · ON DELETE RESTRICT (cadena): borrar una selección cuya actividad ya tiene una solicitud

```sql
BEGIN;
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Prueba Cadena', 'femenil', 1, 16);
INSERT INTO actividad_deportiva (id_seleccion, num_actividad, fecha, hora_inicio, hora_fin, lugar)
  VALUES (currval(pg_get_serial_sequence('seleccion','id_seleccion')), 1, DATE '2027-03-01', '10:00', '12:00', 'Cancha 1 ESCOM');
INSERT INTO solicitud_justificante (boleta, id_seleccion, num_actividad, motivo)
  SELECT min(boleta), currval(pg_get_serial_sequence('seleccion','id_seleccion')), 1, 'Prueba de la cadena' FROM estudiante;
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
DELETE FROM seleccion WHERE nombre = 'Prueba Cadena';
ROLLBACK;
SELECT 'DESPUES (revertido)' AS momento, pg_temp.cuenta();
```

```
BEGIN
INSERT 0 1
INSERT 0 1
INSERT 0 1
 momento |                                                                      cuenta
 ANTES   | seleccion=15 estudiante=320 documento=538 evaluacion=534 solicitud=601 firma=883 justificante=326 actividad=253 entrenador=16 tel_emergencia=545
(1 row)
ERROR:  update or delete on table "actividad_deportiva" violates foreign key constraint "fk_solicitud_actividad" on table "solicitud_justificante"
DETAIL:  Key (id_seleccion, num_actividad)=(16, 1) is still referenced from table "solicitud_justificante".
ROLLBACK
       momento       |                                                                      cuenta
 DESPUES (revertido) | seleccion=14 estudiante=320 documento=538 evaluacion=534 solicitud=600 firma=883 justificante=326 actividad=252 entrenador=16 tel_emergencia=545
(1 row)
```

El borrado falla y **nada cambia** (al revertir: 14 selecciones, 252 actividades, 600 solicitudes). Aunque `fk_actividad_seleccion` es CASCADE, la actividad de la selección de prueba tiene una solicitud y `fk_solicitud_actividad` (RESTRICT) lo impide: la cadena protege el historial.

### Prueba 4 · ON DELETE RESTRICT: borrar una selección que todavía tiene integrantes

```sql
BEGIN;
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Prueba Integrantes', 'varonil', 2, 16);
UPDATE estudiante SET id_seleccion = currval(pg_get_serial_sequence('seleccion','id_seleccion'))
 WHERE boleta IN (SELECT boleta FROM estudiante ORDER BY boleta LIMIT 3);
SELECT 'ANTES  ' AS momento, pg_temp.cuenta(), (SELECT count(*) FROM estudiante WHERE id_seleccion = currval(pg_get_serial_sequence('seleccion','id_seleccion'))) AS integrantes;
DELETE FROM seleccion WHERE nombre = 'Prueba Integrantes';
ROLLBACK;
SELECT 'DESPUES (revertido)' AS momento, pg_temp.cuenta();
```

```
BEGIN
INSERT 0 1
UPDATE 3
 momento |                                                                      cuenta                                                                      | integrantes
 ANTES   | seleccion=15 estudiante=320 documento=538 evaluacion=534 solicitud=600 firma=883 justificante=326 actividad=252 entrenador=16 tel_emergencia=545 |           3
(1 row)
ERROR:  update or delete on table "seleccion" violates foreign key constraint "fk_estudiante_seleccion" on table "estudiante"
DETAIL:  Key (id_seleccion)=(17) is still referenced from table "estudiante".
ROLLBACK
       momento       |                                                                      cuenta
 DESPUES (revertido) | seleccion=14 estudiante=320 documento=538 evaluacion=534 solicitud=600 firma=883 justificante=326 actividad=252 entrenador=16 tel_emergencia=545
(1 row)
```

El borrado falla y **nada cambia**: los 3 integrantes siguen en la selección. Con el diseño actual (`estudiante.id_seleccion` NOT NULL y `fk_estudiante_seleccion` RESTRICT) una selección con integrantes no se puede borrar; primero hay que reasignarlos (se prueba en `integrantes/alexis-cortes.md`).

### Prueba 5 · ON DELETE RESTRICT: borrar un deporte con selecciones

```sql
DELETE FROM deporte WHERE id_deporte = 1;
```

```
ERROR:  update or delete on table "deporte" violates foreign key constraint "fk_seleccion_deporte" on table "seleccion"
DETAIL:  Key (id_deporte)=(1) is still referenced from table "seleccion".
```

RESTRICT: el deporte no desaparece mientras haya selecciones que lo practican.

### Prueba 6 · ON DELETE RESTRICT: borrar un entrenador que dirige una selección

```sql
BEGIN;
INSERT INTO personal_deportivo (nombre, telefono, correo, tipo) VALUES ('Nuevo Entrenador', '5512345678', 'nuevo.entrenador@ipn.mx', 'ENTRENADOR');
INSERT INTO entrenador (id_personal) VALUES (currval(pg_get_serial_sequence('personal_deportivo','id_personal')));
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador) VALUES ('Prueba Restrict', 'femenil', 3, currval(pg_get_serial_sequence('personal_deportivo','id_personal')));
DELETE FROM personal_deportivo WHERE correo = 'nuevo.entrenador@ipn.mx';
ROLLBACK;
```

```
BEGIN
INSERT 0 1
INSERT 0 1
INSERT 0 1
ERROR:  update or delete on table "entrenador" violates foreign key constraint "fk_seleccion_entrenador" on table "seleccion"
DETAIL:  Key (id_personal)=(21) is still referenced from table "seleccion".
ROLLBACK
```

RESTRICT: no se puede borrar a un entrenador que dirige una selección (se creó un entrenador nuevo, con su fila de supertipo y de subtipo, y una selección propia dentro de una transacción que se revierte). El borrado de `personal_deportivo` baja en cascada al subtipo `entrenador`, y ahí lo detiene `fk_seleccion_entrenador`.

### Prueba 7 · ON DELETE RESTRICT: borrar a un gestor que ya firmó solicitudes (tabla autorizacion)

```sql
DELETE FROM personal_deportivo WHERE id_personal = 17;
```

```
ERROR:  update or delete on table "personal_deportivo" violates foreign key constraint "fk_autorizacion_personal" on table "autorizacion"
DETAIL:  Key (id_personal, tipo)=(17, GESTOR) is still referenced from table "autorizacion".
```

RESTRICT: un gestor que firmó solicitudes no se borra (es la evidencia de quién autorizó); `autorizacion` apunta a `personal_deportivo` con la clave compuesta `fk_autorizacion_personal` (id_personal, tipo_revisor).

### Prueba 8 · ON DELETE CASCADE (jerarquía): borrar a un entrenador sin selección ni firmas se lleva su fila de subtipo

```sql
BEGIN;
SELECT 'ANTES  ' AS momento, pg_temp.cuenta();
DELETE FROM personal_deportivo WHERE id_personal = 16;
SELECT 'DESPUES' AS momento, pg_temp.cuenta();
ROLLBACK;
```

```
BEGIN
 momento |                                                                      cuenta
 ANTES   | seleccion=14 estudiante=320 documento=538 evaluacion=534 solicitud=600 firma=883 justificante=326 actividad=252 entrenador=16 tel_emergencia=545
(1 row)
DELETE 1
 momento |                                                                      cuenta
 DESPUES | seleccion=14 estudiante=320 documento=538 evaluacion=534 solicitud=600 firma=883 justificante=326 actividad=252 entrenador=15 tel_emergencia=545
(1 row)
ROLLBACK
```

**Antes → después:** entrenador 16 → 15; ninguna otra tabla cambia. Borrar la fila de `personal_deportivo` se lleva la del subtipo por CASCADE (`fk_entrenador_personal`), así que el supertipo y el subtipo desaparecen juntos. Se revirtió para no perder el dato.

### Prueba 9 · ON UPDATE CASCADE: cambiar la boleta de un estudiante; sus hijos la siguen

```sql
SELECT boleta AS b2 FROM estudiante e WHERE EXISTS (SELECT 1 FROM documento_medico d WHERE d.boleta = e.boleta) ORDER BY boleta LIMIT 1 \gset
BEGIN;
SELECT count(*) AS docs_antes FROM documento_medico WHERE boleta = :'b2';
UPDATE estudiante SET boleta = '2099630001' WHERE boleta = :'b2';
SELECT (SELECT count(*) FROM documento_medico WHERE boleta = '2099630001') AS docs_con_boleta_nueva,
       (SELECT count(*) FROM documento_medico WHERE boleta = :'b2') AS docs_con_boleta_vieja,
       (SELECT count(*) FROM solicitud_justificante WHERE boleta = '2099630001') AS solicitudes_con_boleta_nueva;
ROLLBACK;
```

```
BEGIN
 docs_antes
          1
(1 row)
UPDATE 1
 docs_con_boleta_nueva | docs_con_boleta_vieja | solicitudes_con_boleta_nueva
                     1 |                     0 |                            1
(1 row)
ROLLBACK
```

El estudiante tenía 1 documento: tras el cambio de boleta, 1 documento y 1 solicitud usan la boleta nueva y 0 la vieja. ON UPDATE CASCADE hizo seguir a los hijos.

### Prueba 10 · ON UPDATE RESTRICT: no se puede rechazar una solicitud que ya generó justificante

```sql
UPDATE solicitud_justificante SET estado = 'rechazada' WHERE id_solicitud = (SELECT id_solicitud FROM justificante ORDER BY 1 LIMIT 1);
```

```
ERROR:  update or delete on table "solicitud_justificante" violates foreign key constraint "fk_justificante_solicitud" on table "justificante"
DETAIL:  Key (id_solicitud, estado)=(1, autorizada) is still referenced from table "justificante".
```

ON UPDATE RESTRICT en `fk_justificante_solicitud`: una solicitud con justificante no puede cambiar de estado.

### Prueba 11 · INSERT con clave foránea inexistente (selección 999)

```sql
UPDATE estudiante SET id_seleccion = 999 WHERE boleta = :'b2';
INSERT INTO documento_medico (boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, archivo) VALUES ('0000000000', 'OF-001', 'examen', CURRENT_DATE, CURRENT_DATE + 30, 'docs/huerfano.pdf');
```

```
ERROR:  insert or update on table "estudiante" violates foreign key constraint "fk_estudiante_seleccion"
DETAIL:  Key (id_seleccion)=(999) is not present in table "seleccion".
ERROR:  insert or update on table "documento_medico" violates foreign key constraint "fk_documento_estudiante"
DETAIL:  Key (boleta)=(0000000000) is not present in table "estudiante".
```

Las dos inserciones apuntan a un padre que no existe (selección 999 y boleta `0000000000`); el gestor las rechaza con `Key (...) is not present in table`.

**Acción no usada: SET DEFAULT.** Ninguna clave foránea del esquema la necesita (ver `referencias.md`).

## 2. Inserción con clave foránea inexistente

Es la prueba 11 de arriba: el gestor responde `violates foreign key constraint "fk_estudiante_seleccion"` y `Key (id_seleccion)=(999) is not present in table "seleccion"`.

## 3. Orden de carga

Script: `sql/orden-de-carga.sql`; salida: `evidencias/02-orden-de-carga.txt`, sobre una base vacía.

```
Intento 1: documento_medico (hija) ANTES que estudiante (padre)
ERROR:  insert or update on table "documento_medico" violates foreign key constraint "fk_documento_estudiante"
DETAIL:  Key (boleta)=(2022630518) is not present in table "estudiante".

Intento 2: estudiante ANTES que seleccion (todo estudiante exige una selección)
ERROR:  insert or update on table "estudiante" violates foreign key constraint "fk_estudiante_seleccion"
DETAIL:  Key (id_seleccion)=(11) is not present in table "seleccion".

Intento 3: deporte, personal_deportivo, entrenador, gestor_deportivo, seleccion, estudiante, documento_medico
INSERT 0 12 / 20 / 16 / 4 / 14 / 320 / 538, COMMIT
```

**Cómo se resuelve.** `poblar/carga.sql` carga en orden de dependencia: deporte → personal_deportivo → entrenador / gestor_deportivo → seleccion → estudiante → estudiante_telefono_emergencia / documento_medico / actividad_deportiva / evaluacion_beca → solicitud_justificante → autorizacion → justificante. Se descartó declarar las FK `DEFERRABLE` y usar `SET CONSTRAINTS ALL DEFERRED`: obligaría a recrear las 14 claves y escondería los errores de orden hasta el `COMMIT`; con una carga todo-o-nada, ordenar las tablas es más simple y el error aparece en el renglón culpable. (Sí se usa verificación diferida en dos disparadores —concordancia de las firmas con el estado de la solicitud—, pero no para una FK: por eso `solicitud_justificante` y `autorizacion` se cargan en la misma transacción.)

## 4. Comprobaciones que deben salir vacías

Script único para ambas bases: `sql/checks-integridad.sql` (recorre el catálogo, así que cubre todas las FK y todas las PK/UNIQUE sin escribirlas a mano).

| Comprobación | Proyecto propio (`practica4`) | Almacén asignado (`almacen`) |
|---|---|---|
| FK huérfanas | 14 comprobadas, **0** renglones | 4 comprobadas, **0** renglones |
| Duplicados en PK/UNIQUE | 28 comprobadas, **0** | 4 comprobadas, **0** |
| Nulos en columnas NOT NULL | 39 comprobadas, **0**; vacíos en texto NOT NULL: 32, **0** | 4 comprobadas, **0** |
| Informativo: `id_*` que admiten NULL | ninguna: toda FK del esquema es obligatoria (mínimo 1) | ninguna |

Salidas: `evidencias/03-checks-proyecto-propio.txt` y `evidencias/06-checks-almacen.txt`. Las comprobaciones salen vacías en el almacén porque sus FK sí están declaradas; lo que **no** revisa un script genérico, porque el esquema no lo declara, está en `integridad-almacen.md`.
