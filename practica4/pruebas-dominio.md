# Pruebas de restricciones de dominio (Práctica 4, ejercicio 1.5)

Se ejecutaron con `pruebas/pruebas-dominio.sql` sobre la base **ya poblada**. Los 14 casos cubren NOT NULL, DEFAULT, UNIQUE simple y compuesta, CHECK de rango, de formato, de lista y entre columnas, y un disparador para la regla que compara dos tablas (el teléfono de emergencia es multivaluado y vive en otra tabla, por lo que no cabe en un CHECK).

## Caso 1 · NOT NULL

**Operación intentada**

```sql
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, promedio, id_seleccion) VALUES ('2026630001', 'Luis', 'Soto', '5599999999', 'lsoto@alumno.ipn.mx', '99999990001', 8, 1);
```

**Resultado esperado:** Rechazo: `carrera` no puede faltar

**Mensaje del gestor**

```
ERROR:  null value in column "carrera" of relation "estudiante" violates not-null constraint
DETAIL:  Failing row contains (2026630001, Luis, Soto, null, 5599999999, lsoto@alumno.ipn.mx, 99999990001, null, 8.00, 0, 1, 2026-11-29 17:44:45.370448-06, null).
```

**Regla protegida:** Todo estudiante pertenece a una carrera.

## Caso 2 · DEFAULT

**Operación intentada**

```sql
BEGIN;
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('2026630002', 'Luis', 'Soto', '5599999999', 'lsoto2@alumno.ipn.mx', '99999990002', 'ISC', 8, 1) RETURNING boleta, adeudos, fecha_registro IS NOT NULL AS tiene_fecha_registro, fecha_baja;
ROLLBACK;
```

**Resultado esperado:** Se acepta y llena `adeudos = 0` y `fecha_registro` automáticamente

**Mensaje del gestor**

```
BEGIN
   boleta   | adeudos | tiene_fecha_registro | fecha_baja 
------------+---------+----------------------+------------
 2026630002 |       0 | t                    | 
(1 row)
INSERT 0 1
ROLLBACK
```

**Regla protegida:** Un alumno nuevo no debe materias y se registra al momento del alta.

## Caso 3 · UNIQUE simple

**Operación intentada**

```sql
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('2026630003', 'Luis', 'Soto', '5599999999', :'c_exist', '99999990003', 'ISC', 8, 1);
```

**Resultado esperado:** Rechazo por correo repetido

**Mensaje del gestor**

```
ERROR:  duplicate key value violates unique constraint "uq_estudiante_correo"
DETAIL:  Key (correo)=(2022630019@alumno.ipn.mx) already exists.
```

**Regla protegida:** Un correo identifica a una sola persona.

## Caso 4 · UNIQUE compuesta

**Operación intentada**

```sql
INSERT INTO actividad_deportiva (id_seleccion, num_actividad, fecha, hora_inicio, hora_fin, lugar) VALUES (:s, 99, :'f', :'h', '23:00', 'Cancha 1 ESCOM');
```

**Resultado esperado:** Rechazo: misma selección, fecha y hora de inicio

**Mensaje del gestor**

```
ERROR:  duplicate key value violates unique constraint "uq_actividad_horario"
DETAIL:  Key (id_seleccion, fecha, hora_inicio)=(1, 2026-08-07, 18:00:00) already exists.
```

**Regla protegida:** Una selección no empieza dos actividades a la misma hora.

## Caso 5 · CHECK de rango

**Operación intentada**

```sql
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('2026630004', 'Luis', 'Soto', '5599999999', 'lsoto4@alumno.ipn.mx', '99999990004', 'ISC', 11.5, 1);
```

**Resultado esperado:** Rechazo: 11.5 está fuera de 0-10

**Mensaje del gestor**

```
ERROR:  value for domain d_calificacion violates check constraint "ck_d_calificacion"
```

**Regla protegida:** La escala de calificación va de 0 a 10.

## Caso 6 · CHECK de formato

**Operación intentada**

```sql
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('2026630005', 'Luis', 'Soto', '5599999999', 'lsoto.alumno.ipn.mx', '99999990005', 'ISC', 8, 1);
```

**Resultado esperado:** Rechazo: correo sin arroba

**Mensaje del gestor**

```
ERROR:  value for domain d_correo violates check constraint "ck_d_correo"
```

**Regla protegida:** Un correo tiene la forma usuario@dominio.

## Caso 7 · CHECK de formato

**Operación intentada**

```sql
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('ABC123', 'Luis', 'Soto', '5599999999', 'lsoto7@alumno.ipn.mx', '99999990006', 'ISC', 8, 1);
```

**Resultado esperado:** Rechazo: la boleta no tiene 10 dígitos

**Mensaje del gestor**

```
ERROR:  new row for relation "estudiante" violates check constraint "ck_estudiante_boleta"
DETAIL:  Failing row contains (ABC123, Luis, Soto, null, 5599999999, lsoto7@alumno.ipn.mx, 99999990006, ISC, 8.00, 0, 1, 2026-11-29 17:44:45.373357-06, null).
```

**Regla protegida:** La boleta del IPN son 10 dígitos.

## Caso 8 · CHECK de lista

**Operación intentada**

```sql
INSERT INTO estudiante (boleta, nombre, apellido_paterno, telefono, correo, nss, carrera, promedio, id_seleccion) VALUES ('2026630008', 'Luis', 'Soto', '5599999999', 'lsoto8@alumno.ipn.mx', '99999990007', 'MED', 8, 1);
```

**Resultado esperado:** Rechazo: 'MED' no es una carrera de la escuela

**Mensaje del gestor**

```
ERROR:  new row for relation "estudiante" violates check constraint "ck_estudiante_carrera"
DETAIL:  Failing row contains (2026630008, Luis, Soto, null, 5599999999, lsoto8@alumno.ipn.mx, 99999990007, MED, 8.00, 0, 1, 2026-11-29 17:44:45.373619-06, null).
```

**Regla protegida:** Solo existen ISC, IIA y LCD.

## Caso 9 · CHECK entre columnas

**Operación intentada**

```sql
INSERT INTO actividad_deportiva (id_seleccion, num_actividad, fecha, hora_inicio, hora_fin, lugar) VALUES (1, 98, DATE '2027-01-10', '18:00', '17:00', 'Cancha 1 ESCOM');
```

**Resultado esperado:** Rechazo: termina antes de empezar

**Mensaje del gestor**

```
ERROR:  new row for relation "actividad_deportiva" violates check constraint "ck_actividad_horas"
DETAIL:  Failing row contains (1, 98, entrenamiento, 2027-01-10, 18:00:00, 17:00:00, Cancha 1 ESCOM).
```

**Regla protegida:** La actividad termina después de empezar.

## Caso 10 · Disparador entre tablas

**Operación intentada**

```sql
INSERT INTO estudiante_telefono_emergencia (boleta, telefono) VALUES (:'b', :'t_exist');
```

**Resultado esperado:** Rechazo: contacto de emergencia igual al teléfono propio

**Mensaje del gestor**

```
ERROR:  El teléfono de emergencia 5510539093 es el mismo teléfono del estudiante 2022630019
CONTEXT:  PL/pgSQL function fn_telemerg_distinto() line 4 at RAISE
```

**Regla protegida:** El contacto de emergencia es otra persona/línea.

## Caso 11 · CHECK de formato

**Operación intentada**

```sql
INSERT INTO documento_medico (boleta, num_oficio, fecha_emision, fecha_vencimiento, tipo_documento, archivo) VALUES (:'b', 'OF-050', CURRENT_DATE, CURRENT_DATE + 365, 'examen', 'docs/virus.exe');
```

**Resultado esperado:** Rechazo: `.exe` no es un formato de documento

**Mensaje del gestor**

```
ERROR:  new row for relation "documento_medico" violates check constraint "ck_documento_archivo"
DETAIL:  Failing row contains (2022630019, OF-050, examen, 2026-11-29, 2027-11-29, docs/virus.exe).
```

**Regla protegida:** Los documentos médicos son .pdf, .jpg o .png.

## Caso 12 · UNIQUE compuesta

**Operación intentada**

```sql
INSERT INTO evaluacion_beca (boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, resultado) VALUES (:'be', 50, :'fe', 9, 0, 'acreedor');
```

**Resultado esperado:** Rechazo: segunda evaluación el mismo día

**Mensaje del gestor**

```
ERROR:  duplicate key value violates unique constraint "uq_evaluacion_fecha"
DETAIL:  Key (boleta, fecha_evaluacion)=(2022630019, 2026-03-01) already exists.
```

**Regla protegida:** Un estudiante se evalúa una vez al día.

## Caso 13 · CHECK de regla de negocio

**Operación intentada**

```sql
INSERT INTO evaluacion_beca (boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, resultado) VALUES (:'be', 51, DATE '2020-01-15', 9, 3, 'acreedor');
```

**Resultado esperado:** Rechazo: 'acreedor' con 3 adeudos

**Mensaje del gestor**

```
ERROR:  new row for relation "evaluacion_beca" violates check constraint "ck_evaluacion_regla"
DETAIL:  Failing row contains (2022630019, 51, 2020-01-15, 9.00, 3, acreedor).
```

**Regla protegida:** Es acreedor solo con promedio ≥ 6.0 y como máximo 1 adeudo.

## Caso 14 · CHECK de formato

**Operación intentada**

```sql
INSERT INTO justificante (id_solicitud, fecha_caducidad, archivo) VALUES (1, CURRENT_DATE + 30, 'justificantes/J99999.exe');
```

**Resultado esperado:** Rechazo: `.exe` no es un formato de justificante

**Mensaje del gestor**

```
ERROR:  new row for relation "justificante" violates check constraint "ck_justificante_archivo"
DETAIL:  Failing row contains (327, 1, autorizada, 2026-11-29, 2026-12-29, vigente, justificantes/J99999.exe).
```

**Regla protegida:** Los justificantes son .pdf, .jpg o .png.
