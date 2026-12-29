# Consultas del proyecto propio (ejercicio 3.1)

Cada consulta responde una pregunta del dominio (justificantes de actividades deportivas del IPN/ESCOM). Cada una está también como archivo en
[`consultas/`](consultas/) para que el contenedor la ejecute, y trae su **formulación alternativa** en [`consultas/verifica/`](consultas/verifica/):
[`pruebas/60-consultas-verificacion.sh`](pruebas/60-consultas-verificacion.sh) compara las dos (EXCEPT ALL en ambos sentidos debe dar 0 filas) y falla si alguna difiere.



## Cobertura de lo pedido

| Tema | Pedido | Consultas |
|---|---|---|
| Proyección, duplicados y orden | 2 | 2 (01, 02) |
| Condiciones | 3 | 3 (03, 04, 05) |
| Funciones agregadas | 2 | 2 (06, 07) |
| Agrupación | 3 | 3 (08, 09, 10) |
| Reunión | 4 | 4 (11, 12, 13, 14) |
| Operaciones de conjuntos | 2 | 2 (15, 16) |
| Subconsultas en WHERE | 3 | 3 (17, 18, 19) |
| Subconsultas en FROM | 2 | 2 (20, 21) |
| Correlacionadas | 3 | 3 (22, 23, 24) |
| Analítica | 3 | 3 (25, 26, 27) |

Total: **27 consultas**. Con los datos actuales, una reunión interna perdería filas que la externa conserva en la **12** (37 estudiantes sin solicitudes desaparecerían) y en la **23** (26 actividades sin solicitudes, escrita con NOT EXISTS; con una reunión interna también desaparecerían). La **21** usa LEFT JOIN de forma preventiva: hoy interna y externa dan lo mismo.

## 01 · proyeccion carrera seleccion

**Tema:** Proyección, duplicados y orden  
**Pregunta:** ¿Qué combinaciones de carrera y selección tienen al menos un estudiante?  
**Archivo:** [`consultas/01-proyeccion-carrera-seleccion.sql`](consultas/01-proyeccion-carrera-seleccion.sql)

```sql
SELECT DISTINCT carrera, id_seleccion
FROM estudiante
ORDER BY carrera, id_seleccion;
```

**Resultado (40 filas):**

| carrera | id_seleccion |
|---|---|
| IIA | 1 |
| IIA | 2 |
| IIA | 3 |
| IIA | 4 |
| IIA | 5 |
| IIA | 6 |
| IIA | 7 |
| IIA | 8 |
| IIA | 9 |
| IIA | 10 |
| IIA | 11 |
| IIA | 12 |

_(se muestran las primeras 12 de 40 filas)_

**Por qué es correcto / con qué se comprobó:** DISTINCT elimina los duplicados de la pareja completa (carrera, selección), no de cada columna por separado. Se comprobó con GROUP BY sobre las mismas columnas (EXCEPT en ambos sentidos = 0) y con el tope teórico: 3 carreras × 14 selecciones = 42 combinaciones como máximo.

## 02 · proyeccion tipo lugar

**Tema:** Proyección, duplicados y orden  
**Pregunta:** ¿En qué lugares se realiza cada tipo de actividad deportiva?  
**Archivo:** [`consultas/02-proyeccion-tipo-lugar.sql`](consultas/02-proyeccion-tipo-lugar.sql)

```sql
SELECT DISTINCT tipo_actividad, lugar
FROM actividad_deportiva
ORDER BY tipo_actividad DESC, lugar;
```

**Resultado (25 filas):**

| tipo_actividad | lugar |
|---|---|
| partido | Alberca Olimpica IPN |
| partido | Auditorio deportivo |
| partido | Cancha 1 ESCOM |
| partido | Cancha 2 ESCOM |
| partido | Estadio Wilfrido Massieu |
| partido | Gimnasio ESCOM |
| partido | Pista de atletismo Zacatenco |
| otro | Alberca Olimpica IPN |
| otro | Cancha 1 ESCOM |
| otro | Gimnasio ESCOM |
| otro | Pista de atletismo Zacatenco |
| entrenamiento | Alberca Olimpica IPN |

_(se muestran las primeras 12 de 25 filas)_

**Por qué es correcto / con qué se comprobó:** Orden por dos columnas con sentidos distintos (tipo de Z a A, lugar de A a Z). Se comprobó con GROUP BY y contando a mano los tipos distintos (4: competencia, entrenamiento, otro y partido), que deben aparecer como grupos consecutivos.

## 03 · condiciones like in between

**Tema:** Condiciones: LIKE, IN y BETWEEN  
**Pregunta:** ¿Qué estudiantes de ISC o IIA, con apellido paterno que empieza con M, tienen promedio entre 8.0 y 9.5 (ambos incluidos)?  
**Archivo:** [`consultas/03-condiciones-like-in-between.sql`](consultas/03-condiciones-like-in-between.sql)

```sql
SELECT boleta, nombre, apellido_paterno, carrera, promedio
FROM estudiante
WHERE apellido_paterno LIKE 'M%'
  AND carrera IN ('ISC', 'IIA')
  AND promedio BETWEEN 8.0 AND 9.5
ORDER BY promedio DESC, boleta;
```

**Resultado (21 filas):**

| boleta | nombre | apellido_paterno | carrera | promedio |
|---|---|---|---|---|
| 2024630365 | Jorge | Moreno | IIA | 9.46 |
| 2025630369 | Bruno | Martínez | ISC | 9.21 |
| 2025630651 | Natalia | Martínez | ISC | 9.17 |
| 2023630671 | Fernanda | Moreno | ISC | 9.07 |
| 2022630946 | Mariana | Mendoza | ISC | 8.94 |
| 2022630719 | Daniela | Medina | ISC | 8.87 |
| 2022630995 | Jimena | Mendoza | ISC | 8.70 |
| 2022630395 | Gael | Medina | ISC | 8.47 |
| 2025630970 | Alejandra | Medina | ISC | 8.32 |
| 2025630093 | Camila | Morales | ISC | 8.31 |
| 2024630251 | Karla | Mendoza | IIA | 8.29 |
| 2024630786 | Ana | Medina | IIA | 8.28 |

_(se muestran las primeras 12 de 21 filas)_

**Por qué es correcto / con qué se comprobó:** BETWEEN incluye los dos extremos y LIKE 'M%' distingue mayúsculas; se reescribió cada condición con operadores básicos (left(), OR, >= y <=) y devolvió las mismas filas.

## 04 · condiciones null apellido materno

**Tema:** Condiciones: manejo de NULL  
**Pregunta:** ¿Qué estudiantes activos no tienen apellido materno registrado?  
**Archivo:** [`consultas/04-condiciones-null-apellido-materno.sql`](consultas/04-condiciones-null-apellido-materno.sql)

```sql
SELECT boleta, nombre, apellido_paterno
FROM estudiante
WHERE apellido_materno IS NULL
  AND fecha_baja IS NULL
ORDER BY boleta;
```

**Resultado (27 filas):**

| boleta | nombre | apellido_paterno |
|---|---|---|
| 2022630189 | Ricardo | Estrada |
| 2022630374 | José | Rodríguez |
| 2022630446 | Andrés | Salazar |
| 2022630520 | Ximena | Pérez |
| 2022630644 | Camila | García |
| 2022630884 | Emiliano | Guerrero |
| 2022630936 | Emiliano | Salazar |
| 2022630940 | Natalia | Cruz |
| 2023630040 | Karla | Torres |
| 2023630120 | Bruno | Medina |
| 2023630506 | Pablo | Cortés |
| 2023630561 | Paola | Cruz |

_(se muestran las primeras 12 de 27 filas)_

**Por qué es correcto / con qué se comprobó:** Se restó del conjunto de activos a los que SÍ tienen apellido materno (EXCEPT) y quedaron las mismas filas. Con NULL no sirve la igualdad: la «trampa» de abajo usa = NULL y no devuelve nada porque NULL = NULL no es verdadero sino desconocido.

**La misma pregunta escrita con = NULL (incorrecta):**

```sql
SELECT count(*) AS filas_con_igual_null FROM estudiante WHERE apellido_materno = NULL AND fecha_baja IS NULL;
```

| filas_con_igual_null |
|---|
| 0 |

## 05 · condiciones fechas pendientes

**Tema:** Condiciones: BETWEEN de fechas, IN y NULL  
**Pregunta:** ¿Qué solicitudes siguen sin respuesta para partidos o competencias de noviembre de 2026?  
**Archivo:** [`consultas/05-condiciones-fechas-pendientes.sql`](consultas/05-condiciones-fechas-pendientes.sql)

```sql
SELECT s.id_solicitud, s.boleta, a.tipo_actividad, a.fecha
FROM solicitud_justificante s
JOIN actividad_deportiva a ON a.id_seleccion = s.id_seleccion AND a.num_actividad = s.num_actividad
WHERE a.fecha BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
  AND a.tipo_actividad IN ('partido', 'competencia')
  AND s.fecha_respuesta IS NULL
ORDER BY a.fecha, s.id_solicitud;
```

**Resultado (7 filas):**

| id_solicitud | boleta | tipo_actividad | fecha |
|---|---|---|---|
| 239 | 2023630801 | partido | 2026-11-02 |
| 211 | 2023630175 | partido | 2026-11-13 |
| 428 | 2024630974 | competencia | 2026-11-13 |
| 82 | 2023630629 | partido | 2026-11-20 |
| 241 | 2025630177 | partido | 2026-11-23 |
| 394 | 2023630790 | partido | 2026-11-24 |
| 366 | 2023630835 | competencia | 2026-11-30 |

**Por qué es correcto / con qué se comprobó:** «Sin respuesta» se puede decir de dos maneras: fecha_respuesta IS NULL o estado = 'pendiente'. La restricción ck_solicitud_respuesta de la práctica 3 obliga a que ambas coincidan, y la reescritura con estado devolvió las mismas filas: el resultado confirma esa regla.

## 06 · agregadas estudiantes

**Tema:** Funciones agregadas  
**Pregunta:** ¿Cuántos estudiantes activos hay, cuántos tienen apellido materno, y cuáles son su promedio medio, mínimo y máximo y el total de adeudos?  
**Archivo:** [`consultas/06-agregadas-estudiantes.sql`](consultas/06-agregadas-estudiantes.sql)

```sql
SELECT count(*)                  AS estudiantes,
       count(apellido_materno)    AS con_apellido_materno,
       count(DISTINCT carrera)    AS carreras,
       round(avg(promedio), 2)    AS promedio_medio,
       min(promedio)              AS promedio_min,
       max(promedio)              AS promedio_max,
       sum(adeudos)               AS adeudos_total
FROM estudiante
WHERE fecha_baja IS NULL;
```

**Resultado (1 fila):**

| estudiantes | con_apellido_materno | carreras | promedio_medio | promedio_min | promedio_max | adeudos_total |
|---|---|---|---|---|---|---|
| 320 | 293 | 3 | 8.08 | 5.41 | 10.00 | 292 |

**Por qué es correcto / con qué se comprobó:** COUNT(*) cuenta renglones y COUNT(columna) solo los no nulos: por eso las dos primeras cifras difieren en los 27 estudiantes sin apellido materno. AVG ignora nulos (aquí no hay promedios nulos). Se recalculó cada cifra por separado con subconsultas (el promedio como SUM/COUNT, el mínimo y el máximo con ORDER BY ... LIMIT 1).

## 07 · agregadas justificantes

**Tema:** Funciones agregadas  
**Pregunta:** ¿Cuántos justificantes se han emitido, de cuándo a cuándo, y cuántos días de vigencia tienen en promedio y en total?  
**Archivo:** [`consultas/07-agregadas-justificantes.sql`](consultas/07-agregadas-justificantes.sql)

```sql
SELECT count(*)                                         AS justificantes,
       min(fecha_emision)                                AS primera_emision,
       max(fecha_emision)                                AS ultima_emision,
       round(avg(fecha_caducidad - fecha_emision), 1)    AS vigencia_media_dias,
       sum(fecha_caducidad - fecha_emision)              AS dias_vigencia_total,
       count(DISTINCT estado)                            AS estados
FROM justificante;
```

**Resultado (1 fila):**

| justificantes | primera_emision | ultima_emision | vigencia_media_dias | dias_vigencia_total | estados |
|---|---|---|---|---|---|
| 326 | 2026-07-26 | 2026-12-27 | 65.2 | 21261 | 2 |

**Por qué es correcto / con qué se comprobó:** La resta de dos fechas es un número de días; el promedio redondeado se comprobó con SUM/COUNT y el total de días coincide. El conteo total debe ser el de la tabla: 326 justificantes = 326 solicitudes autorizadas (regla de la práctica 3).

## 08 · agrupacion seleccion cupo

**Tema:** Agrupación: GROUP BY y HAVING  
**Pregunta:** ¿Qué selecciones tienen más de 25 estudiantes activos?  
**Archivo:** [`consultas/08-agrupacion-seleccion-cupo.sql`](consultas/08-agrupacion-seleccion-cupo.sql)

```sql
SELECT id_seleccion, count(*) AS activos
FROM estudiante
WHERE fecha_baja IS NULL
GROUP BY id_seleccion
HAVING count(*) > 25
ORDER BY activos DESC, id_seleccion;
```

**Resultado (4 filas):**

| id_seleccion | activos |
|---|---|
| 14 | 30 |
| 8 | 29 |
| 2 | 27 |
| 11 | 26 |

**Por qué es correcto / con qué se comprobó:** WHERE (fecha_baja IS NULL) filtra renglones ANTES de agrupar; HAVING filtra grupos DESPUÉS de contar. Se comprobó contra la tabla seleccion_resumen, que mantiene el disparador de la migración 010: el conteo hecho con GROUP BY y el dato derivado coinciden.

## 09 · agrupacion carrera promedio

**Tema:** Agrupación: GROUP BY y HAVING  
**Pregunta:** ¿Qué carreras tienen más de 50 estudiantes activos y un promedio medio de al menos 8.0?  
**Archivo:** [`consultas/09-agrupacion-carrera-promedio.sql`](consultas/09-agrupacion-carrera-promedio.sql)

```sql
SELECT carrera, count(*) AS estudiantes, round(avg(promedio), 2) AS promedio_medio
FROM estudiante
WHERE fecha_baja IS NULL
GROUP BY carrera
HAVING count(*) > 50 AND avg(promedio) >= 8.0
ORDER BY promedio_medio DESC;
```

**Resultado (2 filas):**

| carrera | estudiantes | promedio_medio |
|---|---|---|
| ISC | 183 | 8.11 |
| IIA | 101 | 8.06 |

**Por qué es correcto / con qué se comprobó:** Dos condiciones sobre agregados en el mismo HAVING. LCD queda fuera por dos razones (36 estudiantes y promedio 7.96), ISC e IIA pasan. Se comprobó con una tabla derivada que calcula primero los agregados y filtra después con WHERE.

## 10 · agrupacion entrenador autorizadas

**Tema:** Agrupación: WHERE contra HAVING  
**Pregunta:** ¿Qué entrenadores acumulan 28 o más solicitudes autorizadas entre sus estudiantes?  
**Archivo:** [`consultas/10-agrupacion-entrenador-autorizadas.sql`](consultas/10-agrupacion-entrenador-autorizadas.sql)

```sql
SELECT p.nombre AS entrenador, count(*) AS autorizadas
FROM solicitud_justificante s
JOIN seleccion sel          ON sel.id_seleccion = s.id_seleccion
JOIN personal_deportivo p   ON p.id_personal    = sel.id_entrenador
WHERE s.estado = 'autorizada'
GROUP BY p.id_personal, p.nombre
HAVING count(*) >= 28
ORDER BY autorizadas DESC, entrenador;
```

**Resultado (4 filas):**

| entrenador | autorizadas |
|---|---|
| Andrés Gutiérrez García | 37 |
| Gael Jiménez Martínez | 29 |
| Héctor Cruz Morales | 29 |
| Eduardo García Herrera | 28 |

**Por qué es correcto / con qué se comprobó:** El estado se filtra en WHERE (antes de agrupar: solo se cuentan las autorizadas) y el umbral en HAVING (después). La versión alternativa mueve la condición de estado dentro de un agregado con FILTER, sin WHERE, y obtiene lo mismo.

## 11 · reunion interna justificantes

**Tema:** Reunión interna  
**Pregunta:** ¿Qué estudiantes tienen justificantes vigentes y cuándo caducan?  
**Archivo:** [`consultas/11-reunion-interna-justificantes.sql`](consultas/11-reunion-interna-justificantes.sql)

```sql
SELECT j.id_justificante, e.boleta, e.nombre || ' ' || e.apellido_paterno AS estudiante, j.fecha_caducidad
FROM justificante j
JOIN solicitud_justificante s ON s.id_solicitud = j.id_solicitud
JOIN estudiante e             ON e.boleta       = s.boleta
WHERE j.estado = 'vigente'
ORDER BY j.fecha_caducidad DESC, j.id_justificante;
```

**Resultado (302 filas):**

| id_justificante | boleta | estudiante | fecha_caducidad |
|---|---|---|---|
| 171 | 2025630095 | Valeria Vargas | 2027-04-20 |
| 111 | 2024630039 | Regina Rodríguez | 2027-04-10 |
| 154 | 2025630369 | Bruno Martínez | 2027-04-10 |
| 261 | 2025630796 | Ximena Díaz | 2027-04-10 |
| 186 | 2024630567 | Pablo Cruz | 2027-04-05 |
| 253 | 2022630884 | Emiliano Guerrero | 2027-04-04 |
| 202 | 2024630248 | Itzel Torres | 2027-04-02 |
| 191 | 2023630952 | Ximena Cortés | 2027-04-01 |
| 158 | 2023630771 | Gael Flores | 2027-03-27 |
| 212 | 2023630621 | Mariana Martínez | 2027-03-26 |
| 184 | 2024630652 | Carlos Ruiz | 2027-03-25 |
| 252 | 2024630518 | Omar Guerrero | 2027-03-25 |

_(se muestran las primeras 12 de 302 filas)_

**Por qué es correcto / con qué se comprobó:** Cada justificante tiene exactamente una solicitud y cada solicitud un estudiante (claves foráneas NOT NULL), así que la reunión interna no pierde ni multiplica renglones: el resultado tiene tantas filas como justificantes vigentes (302 en la tabla). Se comprobó con la sintaxis antigua (FROM con comas y condiciones en WHERE).

## 12 · reunion externa sin solicitudes

**Tema:** Reunión externa (LEFT JOIN)  
**Pregunta:** ¿Qué estudiantes nunca han pedido un justificante?  
**Archivo:** [`consultas/12-reunion-externa-sin-solicitudes.sql`](consultas/12-reunion-externa-sin-solicitudes.sql)

```sql
SELECT e.boleta, e.nombre, e.apellido_paterno, e.id_seleccion
FROM estudiante e
LEFT JOIN solicitud_justificante s ON s.boleta = e.boleta
WHERE s.id_solicitud IS NULL
ORDER BY e.id_seleccion, e.boleta;
```

**Resultado (37 filas):**

| boleta | nombre | apellido_paterno | id_seleccion |
|---|---|---|---|
| 2024630759 | Abril | Álvarez | 1 |
| 2024630914 | Natalia | Cortés | 1 |
| 2025630514 | Renata | Morales | 1 |
| 2022630308 | Alejandra | Vargas | 2 |
| 2022630995 | Jimena | Mendoza | 2 |
| 2023630186 | Jimena | Vargas | 2 |
| 2023630561 | Paola | Cruz | 2 |
| 2023630898 | Adrián | Pérez | 2 |
| 2024630874 | Paola | Estrada | 2 |
| 2025630174 | Diego | Mendoza | 2 |
| 2022630342 | José | Soto | 3 |
| 2024630104 | Iván | Salazar | 4 |

_(se muestran las primeras 12 de 37 filas)_

**Por qué es correcto / con qué se comprobó:** Aquí una reunión interna perdería justo las filas que se buscan: un estudiante sin solicitudes no tiene pareja y desaparece. El LEFT JOIN los conserva con NULL en las columnas de la solicitud y el WHERE ... IS NULL deja solo a esos. Se comprobó con NOT EXISTS y contando: 320 estudiantes − 283 con alguna solicitud = 37.

**Contraste: cuántos estudiantes distintos alcanza a ver una reunión INTERNA (los demás se pierden):**

```sql
SELECT count(DISTINCT e.boleta) AS estudiantes_que_ve_la_reunion_interna FROM estudiante e JOIN solicitud_justificante s ON s.boleta = e.boleta;
```

| estudiantes_que_ve_la_reunion_interna |
|---|
| 283 |

**A mano: el primer estudiante de la lista, 2024630759, ¿cuántas solicitudes tiene?**

```sql
SELECT count(*) AS solicitudes FROM solicitud_justificante WHERE boleta = '2024630759'
```

| solicitudes |
|---|
| 0 |

## 13 · reunion autoreunion homonimos

**Tema:** Reunión de una tabla consigo misma  
**Pregunta:** ¿Qué parejas de estudiantes de la misma selección comparten apellido paterno (posibles homónimos al pasar lista)?  
**Archivo:** [`consultas/13-reunion-autoreunion-homonimos.sql`](consultas/13-reunion-autoreunion-homonimos.sql)

```sql
SELECT a.id_seleccion, a.apellido_paterno,
       a.boleta AS boleta_1, a.nombre AS nombre_1,
       b.boleta AS boleta_2, b.nombre AS nombre_2
FROM estudiante a
JOIN estudiante b ON b.id_seleccion = a.id_seleccion
                 AND b.apellido_paterno = a.apellido_paterno
                 AND b.boleta > a.boleta
ORDER BY a.id_seleccion, a.apellido_paterno, a.boleta, b.boleta;
```

**Resultado (85 filas):**

| id_seleccion | apellido_paterno | boleta_1 | nombre_1 | boleta_2 | nombre_2 |
|---|---|---|---|---|---|
| 1 | Cortés | 2023630506 | Pablo | 2024630914 | Natalia |
| 1 | Díaz | 2024630291 | Alejandra | 2024630890 | Ana |
| 1 | Díaz | 2024630291 | Alejandra | 2025630159 | Bruno |
| 1 | Díaz | 2024630890 | Ana | 2025630159 | Bruno |
| 1 | González | 2024630322 | Ana | 2024630859 | Daniela |
| 1 | Morales | 2024630080 | Itzel | 2025630514 | Renata |
| 1 | Reyes | 2023630629 | Mariana | 2025630055 | Ricardo |
| 1 | Soto | 2023630090 | Daniel | 2024630273 | Alejandra |
| 1 | Torres | 2023630040 | Karla | 2025630999 | Renata |
| 2 | Estrada | 2022630912 | Mariana | 2024630874 | Paola |
| 2 | Estrada | 2022630912 | Mariana | 2025630485 | Valeria |
| 2 | Estrada | 2024630874 | Paola | 2025630485 | Valeria |

_(se muestran las primeras 12 de 85 filas)_

**Por qué es correcto / con qué se comprobó:** La condición b.boleta > a.boleta evita emparejar a alguien consigo mismo y listar cada pareja dos veces (A–B y B–A). Se comprobó con una forma distinta (CROSS JOIN LATERAL) y con aritmética: un grupo de n estudiantes con el mismo apellido produce n(n−1)/2 parejas.

## 14 · reunion cinco tablas rechazos

**Tema:** Reunión de cuatro o más tablas  
**Pregunta:** ¿Cuántas solicitudes rechazadas acumula cada deporte, con el entrenador de su selección?  
**Archivo:** [`consultas/14-reunion-cinco-tablas-rechazos.sql`](consultas/14-reunion-cinco-tablas-rechazos.sql)

```sql
SELECT d.nombre AS deporte, p.nombre AS entrenador, count(*) AS rechazadas
FROM solicitud_justificante s
JOIN seleccion sel         ON sel.id_seleccion = s.id_seleccion
JOIN deporte d             ON d.id_deporte     = sel.id_deporte
JOIN personal_deportivo p  ON p.id_personal    = sel.id_entrenador
WHERE s.estado = 'rechazada'
GROUP BY d.nombre, p.nombre
ORDER BY rechazadas DESC, d.nombre, p.nombre;
```

**Resultado (14 filas):**

| deporte | entrenador | rechazadas |
|---|---|---|
| Atletismo | Eduardo Gómez | 10 |
| Natacion | Karla Ríos Guerrero | 10 |
| Beisbol | Pablo Torres Fuentes | 9 |
| Tae kwon do | Héctor Cruz Morales | 9 |
| Basquetbol | Mariana Díaz Ortiz | 7 |
| Beisbol | Eduardo García Herrera | 7 |
| Natacion | Andrés Gutiérrez García | 7 |
| Tae kwon do | Omar Soto Campos | 7 |
| Futbol soccer | Valeria Mendoza Vargas | 6 |
| Atletismo | Natalia Medina Salazar | 5 |
| Basquetbol | Karla Cruz Navarro | 5 |
| Futbol soccer | Frida Herrera Cortés | 5 |

_(se muestran las primeras 12 de 14 filas)_

**Por qué es correcto / con qué se comprobó:** Se comprobó contra la vista de reporte v_solicitud_detalle (migración 006), que llega al mismo resultado por otro camino (por el estudiante en lugar de por s.id_seleccion). Además, las cantidades deben sumar las 97 solicitudes rechazadas de la base.

## 15 · conjuntos union revision

**Tema:** Operaciones de conjuntos: UNION  
**Pregunta:** ¿Qué estudiantes requieren revisión por tener un documento médico vencido al 1 de diciembre de 2026 o más de un adeudo, y por cuál motivo?  
**Archivo:** [`consultas/15-conjuntos-union-revision.sql`](consultas/15-conjuntos-union-revision.sql)

```sql
SELECT boleta, 'documento médico vencido' AS motivo
FROM documento_medico
WHERE fecha_vencimiento < DATE '2026-12-01'
UNION
SELECT boleta, 'más de un adeudo'
FROM estudiante
WHERE adeudos > 1 AND fecha_baja IS NULL
ORDER BY boleta, motivo;
```

**Resultado (279 filas):**

| boleta | motivo |
|---|---|
| 2022630020 | documento médico vencido |
| 2022630020 | más de un adeudo |
| 2022630023 | documento médico vencido |
| 2022630061 | documento médico vencido |
| 2022630062 | documento médico vencido |
| 2022630062 | más de un adeudo |
| 2022630087 | documento médico vencido |
| 2022630087 | más de un adeudo |
| 2022630096 | documento médico vencido |
| 2022630126 | más de un adeudo |
| 2022630151 | documento médico vencido |
| 2022630151 | más de un adeudo |

_(se muestran las primeras 12 de 279 filas)_

**Por qué es correcto / con qué se comprobó:** UNION elimina duplicados: un estudiante con dos documentos vencidos aparece una sola vez por motivo, pero uno con documento vencido Y adeudos aparece dos veces (motivos distintos). Se comprobó con UNION ALL más DISTINCT, que es lo que UNION hace por dentro.

## 16 · conjuntos except sin documento

**Tema:** Operaciones de conjuntos: EXCEPT  
**Pregunta:** ¿Qué estudiantes con solicitud autorizada no tenían ningún documento médico vigente al 1 de diciembre de 2026?  
**Archivo:** [`consultas/16-conjuntos-except-sin-documento.sql`](consultas/16-conjuntos-except-sin-documento.sql)

```sql
SELECT boleta FROM solicitud_justificante WHERE estado = 'autorizada'
EXCEPT
SELECT boleta FROM documento_medico
WHERE fecha_emision <= DATE '2026-12-01' AND fecha_vencimiento >= DATE '2026-12-01'
ORDER BY boleta;
```

**Resultado (54 filas):**

| boleta |
|---|
| 2022630023 |
| 2022630087 |
| 2022630096 |
| 2022630239 |
| 2022630358 |
| 2022630391 |
| 2022630483 |
| 2022630581 |
| 2022630592 |
| 2022630676 |
| 2022630825 |
| 2022630878 |

_(se muestran las primeras 12 de 54 filas)_

**Por qué es correcto / con qué se comprobó:** A EXCEPT B deja lo de A que no está en B, sin duplicados. Se comprobó con NOT EXISTS (la misma idea escrita como subconsulta) y verificando a mano en un caso que el estudiante devuelto no tiene ningún documento cuyo periodo cubra esa fecha.

**A mano: ¿qué documentos médicos tiene el primer estudiante de la lista, 2022630023? Ninguno debe cubrir el 2026-12-01.**

```sql
SELECT tipo_documento, fecha_emision, fecha_vencimiento, (fecha_emision <= DATE '2026-12-01' AND fecha_vencimiento >= DATE '2026-12-01') AS cubre_el_1_dic FROM documento_medico WHERE boleta = '2022630023' ORDER BY fecha_emision
```

| tipo_documento | fecha_emision | fecha_vencimiento | cubre_el_1_dic |
|---|---|---|---|
| certificado | 2025-04-07 | 2026-04-07 | f |
| examen | 2025-04-17 | 2026-04-17 | f |

## 17 · subconsulta in rechazos

**Tema:** Subconsultas en WHERE: IN / ANY (varias filas)  
**Pregunta:** ¿Qué estudiantes han tenido al menos una solicitud rechazada?  
**Archivo:** [`consultas/17-subconsulta-in-rechazos.sql`](consultas/17-subconsulta-in-rechazos.sql)

```sql
SELECT boleta, nombre, apellido_paterno
FROM estudiante
WHERE boleta IN (SELECT boleta FROM solicitud_justificante WHERE estado = 'rechazada')
ORDER BY boleta;
```

**Resultado (88 filas):**

| boleta | nombre | apellido_paterno |
|---|---|---|
| 2022630020 | Miguel | Ramírez |
| 2022630023 | Daniel | Estrada |
| 2022630151 | Jimena | Ortiz |
| 2022630173 | Gael | Gutiérrez |
| 2022630204 | María | Ruiz |
| 2022630219 | Gael | Campos |
| 2022630240 | Diego | Hernández |
| 2022630245 | Abril | Pérez |
| 2022630253 | Emiliano | Romero |
| 2022630270 | Carlos | Soto |
| 2022630290 | Frida | Chávez |
| 2022630395 | Gael | Medina |

_(se muestran las primeras 12 de 88 filas)_

**Por qué es correcto / con qué se comprobó:** La subconsulta devuelve VARIAS filas (una boleta por solicitud rechazada, con repeticiones) y IN pregunta si la boleta está en ese conjunto. IN es lo mismo que = ANY; se comprobó con ANY y, en la prueba de las 27, con un DISTINCT sobre la reunión.

## 18 · subconsulta escalar sobre promedio

**Tema:** Subconsultas en WHERE: una sola fila  
**Pregunta:** ¿Qué estudiantes activos están por encima del promedio general de los activos?  
**Archivo:** [`consultas/18-subconsulta-escalar-sobre-promedio.sql`](consultas/18-subconsulta-escalar-sobre-promedio.sql)

```sql
SELECT boleta, nombre, apellido_paterno, promedio
FROM estudiante
WHERE fecha_baja IS NULL
  AND promedio > (SELECT avg(promedio) FROM estudiante WHERE fecha_baja IS NULL)
ORDER BY promedio DESC, boleta;
```

**Resultado (175 filas):**

| boleta | nombre | apellido_paterno | promedio |
|---|---|---|---|
| 2023630790 | Jimena | Álvarez | 10.00 |
| 2023630835 | Ricardo | Vargas | 10.00 |
| 2024630290 | Natalia | Torres | 10.00 |
| 2024630293 | Iván | Fuentes | 10.00 |
| 2025630401 | Alejandra | Cortés | 10.00 |
| 2025630699 | Renata | Guerrero | 9.95 |
| 2025630033 | Jorge | Romero | 9.92 |
| 2024630037 | Sofía | Salazar | 9.84 |
| 2022630239 | Bruno | Guerrero | 9.77 |
| 2024630561 | Sofía | Ramírez | 9.77 |
| 2025630177 | Luis | Díaz | 9.74 |
| 2023630120 | Bruno | Medina | 9.71 |

_(se muestran las primeras 12 de 175 filas)_

**Por qué es correcto / con qué se comprobó:** La subconsulta es escalar: una agregación sin GROUP BY devuelve exactamente una fila y una columna, y por eso se puede comparar con >. Se comprobó con una función de ventana (AVG OVER ()) que calcula la misma media. Si la subconsulta devolviera varias filas el gestor lo rechaza (ver el contraste).

**Contraste: la misma comparación con una subconsulta que devuelve VARIAS filas (error esperado):**

```sql
SELECT boleta FROM estudiante WHERE promedio > (SELECT avg(promedio) FROM estudiante GROUP BY carrera);
```

Error devuelto por el gestor: `ERROR:  more than one row returned by a subquery used as an expression`

## 19 · subconsulta all promedio

**Tema:** Subconsultas en WHERE: ALL  
**Pregunta:** ¿Qué estudiantes de otras selecciones tienen un promedio mayor que el de todos los de Basquetbol varonil?  
**Archivo:** [`consultas/19-subconsulta-all-promedio.sql`](consultas/19-subconsulta-all-promedio.sql)

```sql
SELECT boleta, nombre, apellido_paterno, id_seleccion, promedio
FROM estudiante
WHERE id_seleccion <> (SELECT id_seleccion FROM seleccion WHERE nombre = 'Basquetbol varonil')
  AND promedio > ALL (SELECT promedio FROM estudiante
                      WHERE id_seleccion = (SELECT id_seleccion FROM seleccion WHERE nombre = 'Basquetbol varonil'))
ORDER BY promedio DESC, boleta;
```

**Resultado (46 filas):**

| boleta | nombre | apellido_paterno | id_seleccion | promedio |
|---|---|---|---|---|
| 2023630790 | Jimena | Álvarez | 9 | 10.00 |
| 2023630835 | Ricardo | Vargas | 11 | 10.00 |
| 2024630290 | Natalia | Torres | 8 | 10.00 |
| 2024630293 | Iván | Fuentes | 10 | 10.00 |
| 2025630401 | Alejandra | Cortés | 10 | 10.00 |
| 2025630699 | Renata | Guerrero | 11 | 9.95 |
| 2025630033 | Jorge | Romero | 4 | 9.92 |
| 2024630037 | Sofía | Salazar | 5 | 9.84 |
| 2022630239 | Bruno | Guerrero | 8 | 9.77 |
| 2024630561 | Sofía | Ramírez | 1 | 9.77 |
| 2025630177 | Luis | Díaz | 2 | 9.74 |
| 2023630120 | Bruno | Medina | 8 | 9.71 |

_(se muestran las primeras 12 de 46 filas)_

**Por qué es correcto / con qué se comprobó:** > ALL (conjunto) equivale a > MAX(conjunto) cuando el conjunto no es vacío (con el conjunto vacío ALL es verdadero para todos y el máximo es NULL). Se comprobó con MAX y con el valor a mano: el mejor promedio de la selección 3 es 9.04 y todos los resultados lo superan.

## 20 · tabla derivada histograma solicitudes

**Tema:** Subconsultas en FROM  
**Pregunta:** ¿Cuántos estudiantes han hecho 1, 2, 3… solicitudes de justificante?  
**Archivo:** [`consultas/20-tabla-derivada-histograma-solicitudes.sql`](consultas/20-tabla-derivada-histograma-solicitudes.sql)

```sql
SELECT n_solicitudes, count(*) AS estudiantes
FROM (SELECT boleta, count(*) AS n_solicitudes
      FROM solicitud_justificante
      GROUP BY boleta) AS por_estudiante
GROUP BY n_solicitudes
ORDER BY n_solicitudes;
```

**Resultado (7 filas):**

| n_solicitudes | estudiantes |
|---|---|
| 1 | 110 |
| 2 | 84 |
| 3 | 51 |
| 4 | 27 |
| 5 | 7 |
| 6 | 3 |
| 8 | 1 |

**Por qué es correcto / con qué se comprobó:** Es un agregado de un agregado: primero se cuenta por estudiante y luego se cuenta cuántos estudiantes tienen cada cantidad. Una consulta simple no lo resuelve (no se puede anidar COUNT dentro de COUNT). Control: la suma de la columna «estudiantes» debe dar 283 (los que alguna vez pidieron) y la suma de n×estudiantes debe dar 600 solicitudes.

## 21 · tabla derivada tasa autorizacion

**Tema:** Subconsultas en FROM  
**Pregunta:** ¿Qué porcentaje de las solicitudes de cada selección se autoriza?  
**Archivo:** [`consultas/21-tabla-derivada-tasa-autorizacion.sql`](consultas/21-tabla-derivada-tasa-autorizacion.sql)

```sql
SELECT t.id_seleccion, t.solicitudes, coalesce(a.autorizadas, 0) AS autorizadas,
       round(100.0 * coalesce(a.autorizadas, 0) / t.solicitudes, 1) AS pct_autorizadas
FROM (SELECT id_seleccion, count(*) AS solicitudes FROM solicitud_justificante GROUP BY id_seleccion) t
LEFT JOIN (SELECT id_seleccion, count(*) AS autorizadas FROM solicitud_justificante WHERE estado = 'autorizada' GROUP BY id_seleccion) a
       ON a.id_seleccion = t.id_seleccion
ORDER BY pct_autorizadas DESC, t.id_seleccion;
```

**Resultado (14 filas):**

| id_seleccion | solicitudes | autorizadas | pct_autorizadas |
|---|---|---|---|
| 6 | 38 | 29 | 76.3 |
| 13 | 29 | 20 | 69.0 |
| 7 | 41 | 24 | 58.5 |
| 8 | 64 | 37 | 57.8 |
| 4 | 35 | 20 | 57.1 |
| 5 | 47 | 26 | 55.3 |
| 9 | 44 | 24 | 54.5 |
| 1 | 35 | 19 | 54.3 |
| 11 | 52 | 28 | 53.8 |
| 14 | 54 | 29 | 53.7 |
| 3 | 48 | 24 | 50.0 |
| 2 | 36 | 15 | 41.7 |

_(se muestran las primeras 12 de 14 filas)_

**Por qué es correcto / con qué se comprobó:** Dos tablas derivadas (todas y solo las autorizadas) se unen por selección. Es un LEFT JOIN a propósito: con una reunión interna, una selección sin ninguna autorizada desaparecería del reporte en lugar de aparecer con 0 %. Con los datos actuales las 14 selecciones tienen autorizadas, así que interna y externa darían las mismas 14 filas: el LEFT JOIN protege al reporte cuando una selección nueva todavía no tenga ninguna. Se comprobó con una sola pasada usando FILTER; los totales deben sumar 600 y 326.

## 22 · correlacionada exists competencia

**Tema:** Correlacionadas: EXISTS  
**Pregunta:** ¿Qué estudiantes tienen al menos un justificante autorizado para una competencia?  
**Archivo:** [`consultas/22-correlacionada-exists-competencia.sql`](consultas/22-correlacionada-exists-competencia.sql)

```sql
SELECT e.boleta, e.nombre, e.apellido_paterno
FROM estudiante e
WHERE EXISTS (SELECT 1
              FROM solicitud_justificante s
              JOIN actividad_deportiva a ON a.id_seleccion = s.id_seleccion AND a.num_actividad = s.num_actividad
              WHERE s.boleta = e.boleta
                AND s.estado = 'autorizada'
                AND a.tipo_actividad = 'competencia')
ORDER BY e.boleta;
```

**Resultado (40 filas):**

| boleta | nombre | apellido_paterno |
|---|---|---|
| 2022630087 | Omar | Gómez |
| 2022630240 | Diego | Hernández |
| 2022630358 | Karla | Romero |
| 2022630482 | Daniel | González |
| 2022630592 | Camila | Ríos |
| 2022630612 | Luis | Ortiz |
| 2022630643 | Daniel | Jiménez |
| 2022630676 | Renata | Romero |
| 2022630719 | Daniela | Medina |
| 2022630756 | Itzel | García |
| 2022630825 | Ximena | Fuentes |
| 2023630117 | Emiliano | Ríos |

_(se muestran las primeras 12 de 40 filas)_

**Por qué es correcto / con qué se comprobó:** La subconsulta se vuelve a evaluar para cada estudiante (depende de e.boleta) y EXISTS solo pregunta si encuentra alguna fila, sin traerla. Se comprobó con la reunión equivalente más DISTINCT (que necesita el DISTINCT porque un estudiante con varias competencias autorizadas se repetiría).

## 23 · correlacionada not exists actividades

**Tema:** Correlacionadas: NOT EXISTS  
**Pregunta:** ¿Qué actividades deportivas no tienen ninguna solicitud de justificante?  
**Archivo:** [`consultas/23-correlacionada-not-exists-actividades.sql`](consultas/23-correlacionada-not-exists-actividades.sql)

```sql
SELECT a.id_seleccion, a.num_actividad, a.tipo_actividad, a.fecha
FROM actividad_deportiva a
WHERE NOT EXISTS (SELECT 1 FROM solicitud_justificante s
                  WHERE s.id_seleccion = a.id_seleccion AND s.num_actividad = a.num_actividad)
ORDER BY a.id_seleccion, a.num_actividad;
```

**Resultado (26 filas):**

| id_seleccion | num_actividad | tipo_actividad | fecha |
|---|---|---|---|
| 1 | 6 | entrenamiento | 2026-10-01 |
| 1 | 13 | entrenamiento | 2026-11-30 |
| 1 | 14 | entrenamiento | 2026-12-02 |
| 1 | 15 | entrenamiento | 2026-12-04 |
| 2 | 5 | entrenamiento | 2026-10-01 |
| 2 | 6 | entrenamiento | 2026-10-04 |
| 3 | 14 | otro | 2026-11-18 |
| 4 | 4 | partido | 2026-09-05 |
| 5 | 3 | competencia | 2026-08-10 |
| 5 | 5 | partido | 2026-09-01 |
| 5 | 9 | partido | 2026-10-07 |
| 6 | 16 | competencia | 2026-12-12 |

_(se muestran las primeras 12 de 26 filas)_

**Por qué es correcto / con qué se comprobó:** Es el complemento exacto de «actividades con solicitudes»: las que salen aquí más las que tienen alguna suman las 252 actividades de la tabla. Se comprobó con LEFT JOIN ... IS NULL. NOT EXISTS es más seguro que NOT IN: si la subconsulta devolviera un NULL, NOT IN no devolvería ninguna fila.

**A mano: la primera actividad de la lista (selección 1, actividad 6), ¿cuántas solicitudes tiene?**

```sql
SELECT count(*) AS solicitudes FROM solicitud_justificante WHERE id_seleccion = 1 AND num_actividad = 6
```

| solicitudes |
|---|
| 0 |

## 24 · correlacionada todos competencias

**Tema:** Correlacionadas: pregunta con «todos» (división)  
**Pregunta:** ¿Qué estudiantes han pedido justificante para TODAS las competencias de su selección?  
**Archivo:** [`consultas/24-correlacionada-todos-competencias.sql`](consultas/24-correlacionada-todos-competencias.sql)

```sql
SELECT e.boleta, e.nombre, e.apellido_paterno, e.id_seleccion
FROM estudiante e
WHERE NOT EXISTS (SELECT 1
                  FROM actividad_deportiva a
                  WHERE a.id_seleccion = e.id_seleccion
                    AND a.tipo_actividad = 'competencia'
                    AND NOT EXISTS (SELECT 1 FROM solicitud_justificante s
                                    WHERE s.boleta = e.boleta
                                      AND s.id_seleccion = a.id_seleccion
                                      AND s.num_actividad = a.num_actividad))
ORDER BY e.boleta;
```

**Resultado (13 filas):**

| boleta | nombre | apellido_paterno | id_seleccion |
|---|---|---|---|
| 2022630482 | Daniel | González | 2 |
| 2022630592 | Camila | Ríos | 2 |
| 2022630676 | Renata | Romero | 8 |
| 2022630836 | Camila | López | 4 |
| 2023630139 | Ximena | Ortiz | 3 |
| 2023630475 | Jimena | Castillo | 13 |
| 2023630621 | Mariana | Martínez | 8 |
| 2023630831 | Renata | Mendoza | 13 |
| 2024630347 | Sofía | Gómez | 3 |
| 2024630652 | Carlos | Ruiz | 13 |
| 2024630974 | Miguel | García | 9 |
| 2025630284 | Diego | Aguilar | 8 |

_(se muestran las primeras 12 de 13 filas)_

**Por qué es correcto / con qué se comprobó:** «Todos» se escribe como «no existe una competencia para la que NO exista su solicitud» (doble NOT EXISTS), la misma estructura que ∀ = ¬∃¬ del cálculo. Se comprobó con una forma distinta: contar las competencias que pidió y compararlas con las que tiene su selección (válido porque (boleta, actividad) no se repite). Se verificó a mano con el primer estudiante de la lista (abajo). Ojo: en las selecciones que tienen una sola competencia basta con haberla solicitado, por eso hay selecciones con varios estudiantes en la lista.

**A mano: las competencias de la selección de 2022630482, y si las pidió**

```sql
SELECT a.num_actividad, a.fecha, EXISTS (SELECT 1 FROM solicitud_justificante s WHERE s.boleta = '2022630482' AND s.id_seleccion = a.id_seleccion AND s.num_actividad = a.num_actividad) AS la_pidio FROM actividad_deportiva a WHERE a.id_seleccion = (SELECT id_seleccion FROM estudiante WHERE boleta = '2022630482') AND a.tipo_actividad = 'competencia' ORDER BY 1
```

| num_actividad | fecha | la_pidio |
|---|---|---|
| 7 | 2026-10-11 | t |

## 25 · analitica with ranking

**Tema:** Analítica: WITH y RANK()  
**Pregunta:** ¿Quiénes son los tres mejores promedios de cada selección (con empates)?  
**Archivo:** [`consultas/25-analitica-with-ranking.sql`](consultas/25-analitica-with-ranking.sql)

```sql
WITH activos AS (
    SELECT boleta, nombre, apellido_paterno, id_seleccion, promedio
    FROM estudiante
    WHERE fecha_baja IS NULL
), clasificados AS (
    SELECT *, rank() OVER (PARTITION BY id_seleccion ORDER BY promedio DESC) AS lugar
    FROM activos
)
SELECT id_seleccion, lugar, boleta, nombre, apellido_paterno, promedio
FROM clasificados
WHERE lugar <= 3
ORDER BY id_seleccion, lugar, boleta;
```

**Resultado (42 filas):**

| id_seleccion | lugar | boleta | nombre | apellido_paterno | promedio |
|---|---|---|---|---|---|
| 1 | 1 | 2024630561 | Sofía | Ramírez | 9.77 |
| 1 | 2 | 2025630159 | Bruno | Díaz | 9.64 |
| 1 | 3 | 2023630824 | Ana | Gutiérrez | 9.36 |
| 2 | 1 | 2025630177 | Luis | Díaz | 9.74 |
| 2 | 2 | 2024630874 | Paola | Estrada | 9.41 |
| 2 | 3 | 2024630496 | Daniel | Salazar | 9.32 |
| 3 | 1 | 2024630118 | Adrián | Vázquez | 9.04 |
| 3 | 2 | 2024630467 | Renata | López | 8.95 |
| 3 | 3 | 2023630139 | Ximena | Ortiz | 8.86 |
| 4 | 1 | 2025630033 | Jorge | Romero | 9.92 |
| 4 | 2 | 2024630365 | Jorge | Moreno | 9.46 |
| 4 | 3 | 2022630259 | Mariana | Herrera | 9.42 |

_(se muestran las primeras 12 de 42 filas)_

**Por qué es correcto / con qué se comprobó:** RANK() deja empates con el mismo lugar y salta el siguiente (1, 2, 2, 4), por eso puede haber más de tres por selección. Se comprobó con una subconsulta correlacionada que calcula el lugar como «1 + cuántos tienen mejor promedio», que es la definición de RANK.

## 26 · analitica acumulado mensual

**Tema:** Analítica: SUM() OVER (acumulado)  
**Pregunta:** ¿Cuántas solicitudes se hicieron cada mes y cuántas van acumuladas?  
**Archivo:** [`consultas/26-analitica-acumulado-mensual.sql`](consultas/26-analitica-acumulado-mensual.sql)

```sql
WITH por_mes AS (
    SELECT date_trunc('month', fecha_solicitud)::date AS mes, count(*) AS solicitudes
    FROM solicitud_justificante
    GROUP BY 1
)
SELECT mes, solicitudes,
       sum(solicitudes) OVER (ORDER BY mes) AS acumuladas,
       round(100.0 * solicitudes / sum(solicitudes) OVER (), 1) AS pct_del_total
FROM por_mes
ORDER BY mes;
```

**Resultado (6 filas):**

| mes | solicitudes | acumuladas | pct_del_total |
|---|---|---|---|
| 2026-07-01 | 16 | 16 | 2.7 |
| 2026-08-01 | 145 | 161 | 24.2 |
| 2026-09-01 | 126 | 287 | 21.0 |
| 2026-10-01 | 121 | 408 | 20.2 |
| 2026-11-01 | 99 | 507 | 16.5 |
| 2026-12-01 | 93 | 600 | 15.5 |

**Por qué es correcto / con qué se comprobó:** Con ORDER BY dentro de OVER la suma es acumulada hasta el renglón actual; con OVER () vacío es el total de todos. Se comprobó con subconsultas escalares que recalculan cada acumulado, y el último acumulado debe ser 600 (el total de solicitudes).

## 27 · analitica lag evaluaciones

**Tema:** Analítica: LAG()  
**Pregunta:** ¿A qué estudiantes les bajó el promedio entre su evaluación de beca anterior y la siguiente?  
**Archivo:** [`consultas/27-analitica-lag-evaluaciones.sql`](consultas/27-analitica-lag-evaluaciones.sql)

```sql
WITH con_anterior AS (
    SELECT boleta, num_evaluacion, fecha_evaluacion, promedio,
           lag(promedio) OVER (PARTITION BY boleta ORDER BY fecha_evaluacion) AS promedio_anterior
    FROM evaluacion_beca
)
SELECT boleta, num_evaluacion, fecha_evaluacion, promedio_anterior, promedio,
       round(promedio - promedio_anterior, 2) AS cambio
FROM con_anterior
WHERE promedio < promedio_anterior
ORDER BY cambio, boleta;
```

**Resultado (108 filas):**

| boleta | num_evaluacion | fecha_evaluacion | promedio_anterior | promedio | cambio |
|---|---|---|---|---|---|
| 2022630446 | 2 | 2026-07-12 | 7.74 | 7.14 | -0.60 |
| 2024630141 | 2 | 2026-06-09 | 8.66 | 8.06 | -0.60 |
| 2025630196 | 2 | 2026-07-12 | 5.62 | 5.02 | -0.60 |
| 2024630262 | 2 | 2026-06-24 | 8.08 | 7.49 | -0.59 |
| 2025630097 | 2 | 2026-07-08 | 8.79 | 8.20 | -0.59 |
| 2025630871 | 2 | 2026-07-07 | 7.67 | 7.09 | -0.58 |
| 2023630123 | 2 | 2026-07-04 | 8.99 | 8.42 | -0.57 |
| 2024630148 | 2 | 2026-06-28 | 8.25 | 7.68 | -0.57 |
| 2024630193 | 2 | 2026-06-09 | 8.25 | 7.68 | -0.57 |
| 2025630066 | 2 | 2026-06-08 | 8.17 | 7.60 | -0.57 |
| 2022630988 | 2 | 2026-06-21 | 7.09 | 6.53 | -0.56 |
| 2024630874 | 2 | 2026-06-04 | 9.41 | 8.85 | -0.56 |

_(se muestran las primeras 12 de 108 filas)_

**Por qué es correcto / con qué se comprobó:** LAG mira el renglón anterior dentro de cada estudiante (PARTITION BY boleta) ordenado por fecha; la primera evaluación de cada estudiante no tiene anterior (NULL) y la comparación con NULL nunca es verdadera, así que no aparece. Se comprobó con una autorreunión contra la fecha anterior máxima de cada estudiante.

