# Álgebra relacional del proyecto propio (Prácticas 6, 7 y 8 · ISC)

## Cómo está armado

* **Muestra y grupo (2.1).** `relax/exportar-grupo.sh` construye una muestra determinista de 10 a 30 renglones por tabla (`relax/muestra.sql`) con integridad
  referencial (0 huérfanos en las 14 llaves foráneas: `relax/comprobar-muestra.sql`) y la escribe como grupo de RelaX en `relax/grupo.txt`; se ejecuta solo en el contenedor,
  por lo que si la base cambia el grupo se regenera con el mismo comando. Excepción: `gestor_deportivo` tiene 4 renglones porque la base completa solo tiene 4; las demás tablas quedan entre 10 y 30.
  Las fechas se exportan como texto ISO (`'2026-12-31'`), que ordena igual que una fecha; se omiten `nss`, `telefono` y `correo` (datos personales que las consultas no necesitan).
* **Dos resultados por consulta.** El contenedor ejecuta cada SQL sobre la **muestra** (mismos datos que `grupo.txt`, es lo que debe dar RelaX) y cuenta los renglones en la **base completa**.
* **Semántica de conjuntos.** El álgebra de RelaX no tiene renglones repetidos; por eso el SQL usa `DISTINCT`, `UNION`, `INTERSECT` y `EXCEPT` (que ya eliminan duplicados).
* **Las tablas `evaluacion_beca` y `solicitud_justificante`** del grupo son las reuniones R1 ⨝ R2 de las migraciones 003 y 004 (con `resultado` y con `id_seleccion`), igual que las vistas de la base; por eso las consultas no cambian aunque las tablas se hayan normalizado.

## Cobertura de operadores (ejercicio 2.2)

| Operador | Pide | Consultas |
|---|:-:|---|
| σ y π | 3 | 1, 2, 3 |
| ∪, −, ∩ | 3 | 4, 6, 5 |
| × | 1 | 7 |
| ⨝ natural, theta y externa | 3 | 8, 9, 10 |
| γ | 2 | 11, 12 |
| ÷ | 1 | 13 |

Observaciones que piden los ejercicios: la **compatibilidad de unión** se explica en la consulta 4 (dos `π boleta`; unir `π boleta` con `π id_solicitud` sería inválido);
el producto cartesiano de la consulta 7 genera 30 × 25 = **750** renglones de los que solo **150** son útiles, y la `σ` que ata las selecciones lo convierte en una reunión;
la reunión natural de la consulta 10 sin «externa» devolvería **15** renglones y **perdería a los 16 estudiantes sin solicitud**, que la reunión externa conserva con `id_solicitud = null` (15 + 16 = 31).

# Consultas del equipo (ejercicio 2.2)

## Selección σ y proyección π

### Consulta 1 · `consultas/01-seleccion-proyeccion-a.sql`

**Pregunta:** ¿Qué estudiantes de ISC tienen promedio de 8.5 o más?

**Qué demuestra:** σ (filtra renglones) compuesta con π (elige columnas)

**Álgebra:**

```text
π boleta, nombre, apellido_paterno, promedio ( σ carrera = 'ISC' ∧ promedio >= 8.5 ( estudiante ) )
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
pi boleta, nombre, apellido_paterno, promedio (sigma carrera = 'ISC' and promedio >= 8.5 (estudiante))
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/01-seleccion-proyeccion-a.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT DISTINCT boleta, nombre, apellido_paterno, promedio
FROM estudiante
WHERE carrera = 'ISC' AND promedio >= 8.5;
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
   boleta   | nombre  | apellido_paterno | promedio 
------------+---------+------------------+----------
 2022630259 | Mariana | Herrera          |     9.42
 2022630368 | Mariana | González         |     8.70
 2022630544 | Frida   | Navarro          |     8.70
 2022630836 | Camila  | López            |     8.59
(4 rows)
```

Renglones: **4** en la muestra · 64 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.

### Consulta 2 · `consultas/02-seleccion-proyeccion-b.sql`

**Pregunta:** ¿Qué exámenes médicos vencen antes del 31 de diciembre de 2026?

**Qué demuestra:** σ con dos condiciones (∧) y π; las fechas se comparan como texto ISO

**Álgebra:**

```text
π boleta, num_oficio, fecha_vencimiento ( σ tipo_documento = 'examen' ∧ fecha_vencimiento < '2026-12-31' ( documento_medico ) )
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
pi boleta, num_oficio, fecha_vencimiento (sigma tipo_documento = 'examen' and fecha_vencimiento < '2026-12-31' (documento_medico))
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/02-seleccion-proyeccion-b.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT DISTINCT boleta, num_oficio, fecha_vencimiento
FROM documento_medico
WHERE tipo_documento = 'examen' AND fecha_vencimiento < DATE '2026-12-31';
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
   boleta   | num_oficio | fecha_vencimiento 
------------+------------+-------------------
 2022630219 | OF-001     | 2026-11-29
 2022630296 | OF-001     | 2025-12-18
 2022630368 | OF-001     | 2026-03-23
 2022630912 | OF-001     | 2026-06-06
 2023630236 | OF-001     | 2026-05-17
 2023630629 | OF-001     | 2026-12-11
(6 rows)
```

Renglones: **6** en la muestra · 145 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.

### Consulta 3 · `consultas/03-seleccion-proyeccion-c.sql`

**Pregunta:** ¿Qué solicitudes de justificante fueron rechazadas y con qué motivo?

**Qué demuestra:** σ y π (la proyección va DESPUÉS de la selección: no se puede filtrar por una columna ya descartada)

**Álgebra:**

```text
π id_solicitud, boleta, motivo ( σ estado = 'rechazada' ( solicitud_justificante ) )
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
pi id_solicitud, boleta, motivo (sigma estado = 'rechazada' (solicitud_justificante))
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/03-seleccion-proyeccion-c.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT DISTINCT id_solicitud, boleta, motivo
FROM solicitud_justificante
WHERE estado = 'rechazada';
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
 id_solicitud |   boleta   |              motivo               
--------------+------------+-----------------------------------
          141 | 2022630290 | Entrenamiento en horario de clase
          179 | 2023630511 | Examen medico deportivo
           63 | 2022630395 | Torneo estatal
(3 rows)
```

Renglones: **3** en la muestra · 97 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.


## Unión, diferencia e intersección

### Consulta 4 · `consultas/04-union.sql`

**Pregunta:** ¿Qué estudiantes tienen una solicitud rechazada o un documento médico de tipo certificado?

**Qué demuestra:** ∪. Compatibilidad de unión: las dos relaciones son π boleta, o sea, un atributo del mismo dominio (VARCHAR(10)) y el mismo nombre. Unir π boleta con π id_solicitud sería inválido: distinto nombre y distinto dominio.

**Álgebra:**

```text
A = π boleta ( σ estado = 'rechazada' ( solicitud_justificante ) )
B = π boleta ( σ tipo_documento = 'certificado' ( documento_medico ) )
A ∪ B
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
(pi boleta (sigma estado = 'rechazada' (solicitud_justificante))) union (pi boleta (sigma tipo_documento = 'certificado' (documento_medico)))
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/04-union.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT boleta FROM solicitud_justificante WHERE estado = 'rechazada'
UNION
SELECT boleta FROM documento_medico WHERE tipo_documento = 'certificado';
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
   boleta   
------------
 2022630259
 2022630290
 2022630395
 2022630482
 2022630592
 2022630878
 2023630511
(7 rows)
```

Renglones: **7** en la muestra · 173 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.

### Consulta 5 · `consultas/05-interseccion.sql`

**Pregunta:** ¿Qué estudiantes con promedio de 8.5 o más tienen un examen médico registrado?

**Qué demuestra:** ∩ (se podría escribir con una reunión; la intersección exige compatibilidad de unión y devuelve solo la clave)

**Álgebra:**

```text
A = π boleta ( σ promedio >= 8.5 ( estudiante ) )
B = π boleta ( σ tipo_documento = 'examen' ( documento_medico ) )
A ∩ B        (equivale a A − (A − B))
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
(pi boleta (sigma promedio >= 8.5 (estudiante))) intersect (pi boleta (sigma tipo_documento = 'examen' (documento_medico)))
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/05-interseccion.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT boleta FROM estudiante WHERE promedio >= 8.5
INTERSECT
SELECT boleta FROM documento_medico WHERE tipo_documento = 'examen';
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
   boleta   
------------
 2022630368
(1 row)
```

Renglones: **1** en la muestra · 75 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.

### Consulta 6 · `consultas/06-diferencia.sql`

**Pregunta:** ¿Qué estudiantes nunca han pedido un justificante?

**Qué demuestra:** −  (la única forma de expresar «no existe»: el álgebra no tiene negación directa)

**Álgebra:**

```text
π boleta ( estudiante ) − π boleta ( solicitud_justificante )
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
(pi boleta (estudiante)) \ (pi boleta (solicitud_justificante))
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/06-diferencia.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT boleta FROM estudiante
EXCEPT
SELECT boleta FROM solicitud_justificante;
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
   boleta   
------------
 2022630212
 2022630259
 2022630296
 2022630308
 2022630342
 2022630434
 2022630482
 2022630525
 2022630543
 2022630544
 2022630592
 2022630912
(12 rows)
```

Renglones: **16** en la muestra · 37 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.


## Producto cartesiano ×

### Consulta 7 · `consultas/07-producto-cartesiano.sql`

**Pregunta:** ¿Qué actividades corresponden a la selección de cada estudiante?  (se muestra por qué el × casi nunca se usa solo)

**Qué demuestra:** ×  seguido de σ; el producto solo, estudiante × actividad, tiene |estudiante|·|actividad| renglones, casi todos absurdos (un estudiante emparejado con actividades de otras selecciones). Con la σ que ata las selecciones, × + σ = reunión.

**Álgebra:**

```text
A = ρ a_sel ← id_seleccion ( π id_seleccion, num_actividad ( actividad_deportiva ) )
π boleta, num_actividad ( σ id_seleccion = a_sel ( π boleta, id_seleccion ( estudiante ) × A ) )
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
pi boleta, num_actividad (sigma id_seleccion = a_sel ((pi boleta, id_seleccion (estudiante)) cross join (rho a_sel <- id_seleccion (pi id_seleccion, num_actividad (actividad_deportiva)))))
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/07-producto-cartesiano.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT DISTINCT e.boleta, a.num_actividad
FROM (SELECT DISTINCT boleta, id_seleccion FROM estudiante) e
CROSS JOIN (SELECT DISTINCT id_seleccion AS a_sel, num_actividad FROM actividad_deportiva) a
WHERE e.id_seleccion = a.a_sel;
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
   boleta   | num_actividad 
------------+---------------
 2022630178 |             1
 2022630178 |            12
 2022630178 |             2
 2022630178 |             7
 2022630178 |             9
 2022630212 |             1
 2022630212 |            18
 2022630212 |             3
 2022630212 |             4
 2022630212 |             5
 2022630219 |             1
 2022630219 |            16
(12 rows)
```

Renglones: **150** en la muestra · 5760 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.


## Reunión natural, theta y externa

### Consulta 8 · `consultas/08-reunion-natural.sql`

**Pregunta:** ¿Qué tipo de actividad y qué fecha tiene cada solicitud de justificante?

**Qué demuestra:** ⨝ natural. solicitud_justificante y actividad_deportiva comparten exactamente (id_seleccion, num_actividad), que es la llave foránea compuesta; una solicitud sin actividad no existiría (integridad referencial).

**Álgebra:**

```text
π id_solicitud, boleta, tipo_actividad, fecha ( solicitud_justificante ⨝ actividad_deportiva )
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
pi id_solicitud, boleta, tipo_actividad, fecha (solicitud_justificante natural join actividad_deportiva)
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/08-reunion-natural.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT DISTINCT s.id_solicitud, s.boleta, a.tipo_actividad, a.fecha
FROM solicitud_justificante s
NATURAL JOIN actividad_deportiva a;
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
 id_solicitud |   boleta   | tipo_actividad |   fecha    
--------------+------------+----------------+------------
          141 | 2022630290 | entrenamiento  | 2026-08-13
          164 | 2023630506 | partido        | 2026-11-20
          173 | 2023630090 | partido        | 2026-11-20
          177 | 2022630673 | entrenamiento  | 2026-09-15
          179 | 2023630511 | entrenamiento  | 2026-08-03
          185 | 2022630368 | entrenamiento  | 2026-12-28
          210 | 2022630219 | entrenamiento  | 2026-09-27
           24 | 2022630836 | competencia    | 2026-09-17
           36 | 2022630270 | partido        | 2026-11-14
           39 | 2022630878 | entrenamiento  | 2026-08-18
           44 | 2022630178 | otro           | 2026-10-05
            5 | 2023630511 | competencia    | 2026-12-19
(12 rows)
```

Renglones: **15** en la muestra · 600 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.

### Consulta 9 · `consultas/09-reunion-theta.sql`

**Pregunta:** ¿Qué estudiantes tuvieron una evaluación de beca posterior con un promedio MÁS BAJO que una anterior?

**Qué demuestra:** ⨝θ con la propia relación (autorreunión) y una condición de desigualdad: no es una reunión natural ni de igualdad pura

**Álgebra:**

```text
E1 = π boleta, num_evaluacion, promedio ( evaluacion_beca )
E2 = ρ b2 ← boleta, n2 ← num_evaluacion, p2 ← promedio ( E1 )
π boleta, num_evaluacion, promedio, n2, p2 ( E1 ⨝ boleta = b2 ∧ num_evaluacion < n2 ∧ promedio > p2 ( E2 ) )
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
pi boleta, num_evaluacion, promedio, n2, p2 ((pi boleta, num_evaluacion, promedio (evaluacion_beca)) join boleta = b2 and num_evaluacion < n2 and promedio > p2 (rho b2 <- boleta, n2 <- num_evaluacion, p2 <- promedio (pi boleta, num_evaluacion, promedio (evaluacion_beca))))
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/09-reunion-theta.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT DISTINCT e1.boleta, e1.num_evaluacion, e1.promedio, e2.num_evaluacion AS n2, e2.promedio AS p2
FROM (SELECT DISTINCT boleta, num_evaluacion, promedio FROM evaluacion_beca) e1
JOIN (SELECT DISTINCT boleta AS b2, num_evaluacion, promedio FROM evaluacion_beca) e2
  ON e1.boleta = e2.b2 AND e1.num_evaluacion < e2.num_evaluacion AND e1.promedio > e2.promedio;
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
   boleta   | num_evaluacion | promedio | n2 |  p2  
------------+----------------+----------+----+------
 2022630212 |              1 |     7.34 |  2 | 7.20
 2022630290 |              1 |     8.24 |  2 | 8.05
 2022630342 |              1 |     8.25 |  2 | 8.21
 2022630368 |              1 |     8.70 |  2 | 8.61
 2022630395 |              1 |     8.47 |  2 | 7.99
 2022630482 |              1 |     7.99 |  2 | 7.92
(6 rows)
```

Renglones: **6** en la muestra · 108 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.

### Consulta 10 · `consultas/10-reunion-externa.sql`

**Pregunta:** Todos los estudiantes con el folio de sus solicitudes, incluidos los que no tienen ninguna

**Qué demuestra:** ⟕ (reunión externa izquierda). La reunión natural de las mismas relaciones PIERDE a los estudiantes sin solicitud; la externa los conserva con id_solicitud = null.

**Álgebra:**

```text
A = π boleta, nombre, apellido_paterno ( estudiante )
B = π id_solicitud, boleta ( solicitud_justificante )
A ⟕ B        (natural, por boleta)
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
(pi boleta, nombre, apellido_paterno (estudiante)) left outer join (pi id_solicitud, boleta (solicitud_justificante))
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/10-reunion-externa.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT DISTINCT a.boleta, a.nombre, a.apellido_paterno, b.id_solicitud
FROM (SELECT DISTINCT boleta, nombre, apellido_paterno FROM estudiante) a
LEFT JOIN (SELECT DISTINCT id_solicitud, boleta FROM solicitud_justificante) b USING (boleta);
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
   boleta   |  nombre   | apellido_paterno | id_solicitud 
------------+-----------+------------------+--------------
 2022630178 | Adrián    | Sánchez          |           44
 2022630212 | Ximena    | Sánchez          |             
 2022630219 | Gael      | Campos           |          210
 2022630245 | Abril     | Pérez            |            9
 2022630259 | Mariana   | Herrera          |             
 2022630270 | Carlos    | Soto             |           36
 2022630290 | Frida     | Chávez           |          141
 2022630296 | Jorge     | Pérez            |             
 2022630308 | Alejandra | Vargas           |             
 2022630342 | José      | Soto             |             
 2022630368 | Mariana   | González         |          185
 2022630395 | Gael      | Medina           |           63
(12 rows)
```

Renglones: **31** en la muestra · 637 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.


## Agregación y agrupación γ

### Consulta 11 · `consultas/11-agregacion-a.sql`

**Pregunta:** ¿Cuántos estudiantes tiene cada selección y cuál es su mejor promedio?

**Qué demuestra:** γ con agrupación por id_seleccion y dos funciones de agregación (count, max)

**Álgebra:**

```text
γ id_seleccion ; count(boleta) → n_estudiantes, max(promedio) → mejor_promedio ( estudiante )
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
gamma id_seleccion; count(boleta) -> n_estudiantes, max(promedio) -> mejor_promedio (estudiante)
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/11-agregacion-a.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT id_seleccion, count(boleta) AS n_estudiantes, max(promedio) AS mejor_promedio
FROM estudiante
GROUP BY id_seleccion;
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
 id_seleccion | n_estudiantes | mejor_promedio 
--------------+---------------+----------------
            1 |             6 |           8.80
            2 |             6 |           8.70
            3 |             6 |           8.70
            4 |             6 |           9.42
            5 |             6 |           8.24
(5 rows)
```

Renglones: **5** en la muestra · 14 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.

### Consulta 12 · `consultas/12-agregacion-b.sql`

**Pregunta:** ¿Cuántas solicitudes de justificante ha habido por tipo de actividad?

**Qué demuestra:** γ sobre el resultado de una reunión natural (primero se une, después se agrupa)

**Álgebra:**

```text
γ tipo_actividad ; count(id_solicitud) → solicitudes ( solicitud_justificante ⨝ actividad_deportiva )
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
gamma tipo_actividad; count(id_solicitud) -> solicitudes (solicitud_justificante natural join actividad_deportiva)
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/12-agregacion-b.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT a.tipo_actividad, count(s.id_solicitud) AS solicitudes
FROM solicitud_justificante s
NATURAL JOIN actividad_deportiva a
GROUP BY a.tipo_actividad;
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
 tipo_actividad | solicitudes 
----------------+-------------
 competencia    |           2
 entrenamiento  |           9
 otro           |           1
 partido        |           3
(4 rows)
```

Renglones: **4** en la muestra · 4 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.


## División ÷

### Consulta 13 · `consultas/13-division.sql`

**Pregunta:** ¿Qué selecciones han tenido actividades de TODOS los tipos (entrenamiento, partido y competencia)?

**Qué demuestra:** ÷  — la pregunta con «todos». Dividendo: pares (selección, tipo) que existen; divisor: los tipos que deben cubrirse.

**Álgebra:**

```text
T = π tipo_actividad ( σ tipo_actividad ≠ 'otro' ( actividad_deportiva ) )
π id_seleccion, tipo_actividad ( σ tipo_actividad ≠ 'otro' ( actividad_deportiva ) ) ÷ T
```

**Para RelaX** (pestaña *Relational Algebra*, con `relax/grupo.txt` cargado):

```text
(pi id_seleccion, tipo_actividad (sigma tipo_actividad != 'otro' (actividad_deportiva))) / (pi tipo_actividad (sigma tipo_actividad != 'otro' (actividad_deportiva)))
```

**Captura de RelaX** (árbol + resultado): `evidencias/relax/13-division.png` — *pendiente de capturar* (ver «Cómo comprobar en RelaX»).

**SQL equivalente:**

```sql
SELECT DISTINCT s.id_seleccion
FROM (SELECT DISTINCT id_seleccion FROM actividad_deportiva WHERE tipo_actividad <> 'otro') s
WHERE NOT EXISTS (                                   -- no existe un tipo del divisor...
        SELECT t.tipo_actividad FROM (SELECT DISTINCT tipo_actividad FROM actividad_deportiva WHERE tipo_actividad <> 'otro') t
        WHERE NOT EXISTS (                           -- ...que la selección no tenga
                SELECT 1 FROM actividad_deportiva a
                WHERE a.id_seleccion = s.id_seleccion AND a.tipo_actividad = t.tipo_actividad));
```

**Resultado en el gestor sobre la muestra** (el mismo que debe dar RelaX; primeros 12 renglones):

```text
 id_seleccion 
--------------
            1
            2
            3
            4
            5
(5 rows)
```

Renglones: **5** en la muestra · 14 en la base completa. Comprobado con el evaluador independiente (`scripts/verificar-algebra.py`): mismas filas.

## Ejercicio 2.3 · El álgebra del proyecto asignado (Sismos)

Tres consultas del sistema asignado (fork `alexcor7/Seismic-Data-Visualization-System`, base `datawarehouse`), escritas en álgebra, con su árbol y el operador que hace el trabajo.
Consultas ejecutables en `asignado/consultas-sismos.sql`; grupo de RelaX con los datos de las tres: `relax/sismos-grupo.txt` (una muestra que no cambia las respuestas: las 32 entidades, los sismos de magnitud ≥ 7 y sus hechos).


Sistema: fork `alexcor7/Seismic-Data-Visualization-System`, base `datawarehouse` en el contenedor `seismic-data-visualization-system-db-1`.
Las tres consultas salen del backend PHP del propio fork (`src/sismo.php` y `src/datos_sismicos.php`); en cada una se indica de dónde.
Grupo de RelaX con los datos: `relax/sismos-grupo.txt`.

**Esquema usado** (solo lo necesario): `dim_zonas(id_zonas, entidad, nom_ent, pobtot, pobfem, pobmas)`, `dim_sismos(id_sismo, magnitud, latitud, longitud, profundidad, referencia_de_localizacion, …)`, `dim_tiempo(id_tiempo, hora_utc, fecha, anio, mes, dia, trimestre)`, `fact_impacto_sismos_imputed(id_sismo, id_zonas, id_economia, id_tiempo, poblacion_afectada, …)`.

| Consulta | Operadores | Operador principal |
|---|---|---|
| Q1 | selección + proyección | **π** (raíz); la que filtra es σ |
| Q2 | selección + proyección + reunión (theta) | **π** (raíz); el núcleo es la reunión ⨝ |
| Q3 | selección + dos reuniones naturales + agrupación | **γ** (raíz) |


### Q1. ¿Qué entidades tienen más de 5 millones de habitantes?

*Origen:* `sismo.php`, consulta de zonas pobladas (`WHERE pobtot > 50000`). Con ese umbral salen las 32 entidades, así que aquí se usa 5 000 000 para que la selección sí discrimine (8 de 32).

**Álgebra relacional**

```
π nom_ent, pobtot ( σ pobtot > 5000000 ( dim_zonas ) )
```

**Árbol de operadores**

```
π nom_ent, pobtot                  ← operador principal (raíz): decide las columnas
 └─ σ pobtot > 5 000 000           ← filtra renglones
     └─ dim_zonas                  ← relación base (32 renglones)
```

**SQL equivalente**

```sql
SELECT nom_ent, pobtot FROM dim_zonas WHERE pobtot > 5000000 ORDER BY pobtot DESC;
```

**Resultado** (8 renglones)

| nom_ent | pobtot |
|---|---|
| Mexico | 16 992 418 |
| Ciudad de Mexico | 9 209 944 |
| Jalisco | 8 348 151 |
| Veracruz de Ignacio de la Llave | 8 062 579 |
| Puebla | 6 583 278 |
| Guanajuato | 6 166 934 |
| Nuevo Leon | 5 784 442 |
| Chiapas | 5 543 828 |

**Correspondencia con el SQL.** `WHERE` = σ (qué renglones), lista del `SELECT` = π (qué columnas), `FROM` = la relación base. `ORDER BY` no existe en el álgebra (una relación no tiene orden).

**RelaX:** `π nom_ent, pobtot (σ pobtot > 5000000 (dim_zonas))`


### Q2. ¿Qué sismos de magnitud 7 o mayor hubo en 2017, con su fecha?

*Origen:* `sismo.php`, consulta de sismos (`dim_sismos` unida con `dim_tiempo`, filtros de magnitud mínima y año). El backend toma el año con `EXTRACT(YEAR FROM fecha)`; aquí se usa la columna `anio` de `dim_tiempo`, que es equivalente (0 renglones incoherentes entre `anio` y `fecha`).

**Álgebra relacional**

```
π id_sismo, latitud, longitud, magnitud, fecha, profundidad, referencia_de_localizacion
  ( σ magnitud >= 7 ∧ anio = 2017
      ( dim_sismos ⨝ id_sismo = id_tiempo dim_tiempo ) )
```

La reunión es **theta** (no natural) porque la columna que une se llama distinto en cada tabla: en este almacén `id_sismo = id_tiempo` (el sismo n tiene el tiempo n).

**Árbol de operadores**

```
π id_sismo, latitud, longitud, magnitud, fecha, profundidad, referencia   ← raíz
 └─ σ magnitud ≥ 7 ∧ anio = 2017
     └─ ⨝ id_sismo = id_tiempo                                            ← operador central
         ├─ dim_sismos
         └─ dim_tiempo
```

Árbol equivalente y más eficiente (selección antes de la reunión): `σ magnitud ≥ 7` sobre `dim_sismos` y `σ anio = 2017` sobre `dim_tiempo`, y después ⨝ y π. Da el mismo resultado; el gestor hace este reordenamiento solo.

**SQL equivalente**

```sql
SELECT ds.id_sismo, ds.latitud, ds.longitud, ds.magnitud, dt.fecha, ds.profundidad, ds.referencia_de_localizacion
FROM dim_sismos ds JOIN dim_tiempo dt ON ds.id_sismo = dt.id_tiempo
WHERE ds.magnitud >= 7 AND dt.anio = 2017;
```

**Resultado** (2 renglones)

| id_sismo | latitud | longitud | magnitud | fecha | profundidad | referencia |
|---|---|---|---|---|---|---|
| 91665 | 14.761 | −94.103 | 8.2 | 2017-09-07 | 45.9 | 140 km al SUROESTE de PIJIJIAPAN, CHIS |
| 94787 | 18.3297 | −98.6712 | 7.1 | 2017-09-19 | 51.2 | 8 km al NOROESTE de CHIAUTLA DE TAPIA, PUE |

Son los terremotos de Chiapas (7 de septiembre) y de Puebla–Morelos (19 de septiembre).

**Correspondencia con el SQL.** `JOIN … ON` = ⨝ con su condición; `WHERE` con dos condiciones unidas por `AND` = σ con ∧; lista del `SELECT` = π.

**RelaX:** `π id_sismo, latitud, longitud, magnitud, fecha, profundidad, referencia (σ magnitud >= 7 and anio = 2017 (dim_sismos ⨝ id_sismo = id_tiempo dim_tiempo))` (en el grupo la columna se llama `referencia`).


### Q3. ¿Cuánta población quedó afectada por entidad en sismos de magnitud 7 o mayor?

*Origen:* `datos_sismicos.php`, `getPopulationData` (población en riesgo por entidad: `fact` unido con `dim_zonas`, `GROUP BY nom_ent`) con el filtro de magnitud mínima de esa misma página, que obliga a unir también `dim_sismos`.

**Álgebra relacional**

```
γ nom_ent ; SUM(poblacion_afectada) → poblacion_riesgo
  ( σ magnitud >= 7
      ( ( dim_sismos ⨝ fact_impacto ) ⨝ dim_zonas ) )
```

Las dos reuniones son naturales: `dim_sismos` y `fact_impacto` comparten solo `id_sismo`; el resultado y `dim_zonas` comparten solo `id_zonas`.

**Árbol de operadores**

```
γ nom_ent ; SUM(poblacion_afectada) → poblacion_riesgo      ← operador principal (raíz)
 └─ σ magnitud ≥ 7
     └─ ⨝ (id_zonas)
         ├─ ⨝ (id_sismo)
         │   ├─ dim_sismos
         │   └─ fact_impacto
         └─ dim_zonas
```

**SQL equivalente**

```sql
SELECT z.nom_ent, SUM(f.poblacion_afectada) AS poblacion_riesgo
FROM dim_sismos s
JOIN fact_impacto_sismos_imputed f ON s.id_sismo = f.id_sismo
JOIN dim_zonas z ON f.id_zonas = z.id_zonas
WHERE s.magnitud >= 7
GROUP BY z.nom_ent;
```

**Resultado** (7 entidades; 51 hechos de impacto con magnitud ≥ 7)

| nom_ent | poblacion_riesgo |
|---|---|
| Oaxaca | 66 114 368 |
| Guerrero | 63 732 330 |
| Jalisco | 50 088 906 |
| Puebla | 19 749 834 |
| Baja California Sur | 3 992 235 |
| Sinaloa | 3 026 943 |
| Colima | 1 462 782 |

**Correspondencia con el SQL.** `GROUP BY nom_ent` = el subíndice de γ (las columnas de agrupación); `SUM(...) AS` = la función de agregación con su nombre; `WHERE` = σ (se aplica **antes** de agrupar); los `JOIN` = ⨝. Importa que la selección esté debajo de γ: filtrar después de agrupar sería un `HAVING` y daría otra cosa.

**Observación sobre el resultado.** Oaxaca suma 66 millones y tiene unos 4 millones de habitantes: `poblacion_afectada` se **suma por sismo**, así que una misma persona cuenta una vez por cada sismo que la afectó. Es «personas-evento», no personas distintas.

**RelaX:** `γ nom_ent; sum(poblacion_afectada) -> poblacion_riesgo (σ magnitud >= 7 (dim_sismos ⨝ fact_impacto ⨝ dim_zonas))`
### Qué operador hace el trabajo pesado en cada una

| Consulta | Operador que más cuesta | Por qué |
|---|---|---|
| Q1 | **σ** sobre `dim_zonas` | Es una sola lectura de 32 renglones; π solo recorta columnas. Es trivial: ninguna otra operación pesa. |
| Q2 | **⨝ theta** `id_sismo = id_tiempo` | Une las dos dimensiones grandes del almacén (una fila de tiempo por sismo). Por eso conviene aplicar σ **antes** de la reunión (σ magnitud ≥ 7 deja solo 87 sismos); el gestor lo reordena solo. |
| Q3 | las **dos ⨝** sobre la tabla de hechos, y luego **γ** | La tabla de hechos es la más grande (196 576 hechos); σ `magnitud ≥ 7` debajo de las reuniones la reduce a 51 hechos antes de agrupar. γ al final solo resume 7 grupos: es el operador principal (raíz) pero no el costoso. |

> **Aviso.** Los resultados de Q1–Q3 salieron de ejecutar el SQL en una copia del almacén; la sintaxis de RelaX no se pudo ejecutar desde aquí (igual que arriba).
