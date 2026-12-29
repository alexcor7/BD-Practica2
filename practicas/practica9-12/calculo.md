# Parte 1 · Cálculo relacional (Prácticas 9-12)

Base: el esquema normalizado de las prácticas 6-8 (tablas `estudiante`, `seleccion`, `solicitud_justificante`, `autorizacion`, `justificante`, `actividad_deportiva`…).
Cada expresión vive en `calculo/NN-*.trc` y su SQL en `calculo/NN-*.sql`.

**Cómo se comprobó** (`python3 practicas/practica9-12/scripts/verificar-calculo.py`): un intérprete de cálculo de tuplas escrito para esta práctica evalúa cada `.trc` sobre los datos de `relax/grupo.txt`  y el resultado se compara con el SQL ejecutado en PostgreSQL sobre la misma muestra (esquema `muestra`). Salida real:

```
  ✔ 01-existe-solicitud-autorizada      cálculo:  10 filas · SQL (muestra):  10 filas · base completa: 210 filas
  ✔ 02-todos-competencias               cálculo:   1 filas · SQL (muestra):   1 filas · base completa:  13 filas
  ✔ 03-seleccion-con-rechazo-del-entrenador cálculo: 0 filas · SQL (muestra):   0 filas · base completa:  14 filas
  ✔ 04-estudiantes-sin-solicitud        cálculo:  16 filas · SQL (muestra):  16 filas · base completa:  37 filas
  ✔ 05-justificantes-vigentes-con-estudiante cálculo: 7 filas · SQL (muestra): 7 filas · base completa: 302 filas
  ✔ 06-division-selecciones-todos-los-tipos  cálculo: 5 filas · SQL (muestra): 5 filas · base completa:  14 filas
  ✔ expresión insegura { t.nombre | t.carrera = 'ISC' } rechazada: expresión NO segura
```


## Ejercicio 1.1 · Cinco consultas en cálculo de tuplas

Variables seguras: toda variable libre o cuantificada está atada a una relación (`estudiante(e)`), así que el resultado es finito. El intérprete rechaza una expresión como `{ t.nombre | t.carrera = 'ISC' }`.

### C1 · ∃ → EXISTS
**Pregunta:** ¿Qué estudiantes tienen al menos una solicitud autorizada?
```
{ e.boleta, e.nombre | estudiante(e) and exists s (solicitud_justificante(s) and s.boleta = e.boleta and s.estado = 'autorizada') }
```
```sql
SELECT e.boleta, e.nombre FROM estudiante e
WHERE EXISTS (SELECT 1 FROM solicitud_justificante s WHERE s.boleta = e.boleta AND s.estado = 'autorizada');
```
Mismas filas: 10 en la muestra / 210 en la base completa. Captura RelaX: `evidencias/relax/c1.png` .

### C2 · ∀ escrito como ¬∃¬ → NOT EXISTS
**Pregunta:** ¿Qué estudiantes han pedido justificante para **todas** las competencias de su selección?
"Para toda actividad a de tipo competencia de su selección, existe una solicitud suya para a" se escribe como "no existe una competencia para la que no exista solicitud suya".
```
{ e.boleta, e.nombre | estudiante(e) and not exists a (actividad_deportiva(a) and a.id_seleccion = e.id_seleccion and a.tipo_actividad = 'competencia' and not exists s (solicitud_justificante(s) and s.boleta = e.boleta and s.id_seleccion = a.id_seleccion and s.num_actividad = a.num_actividad)) }
```
SQL: `NOT EXISTS (… NOT EXISTS (…))` en `calculo/02-todos-competencias.sql`. 1 fila en la muestra / 13 en la completa. Captura RelaX: `evidencias/relax/c2.png`<br>
*Importante:* un estudiante cuya selección no tiene competencias cumple la condición "por vacuidad" (∀ sobre el conjunto vacío es verdadero); es el comportamiento correcto del ∀ y también el de `NOT EXISTS`, y por eso ambas coinciden. 

### C3 · ∃ que ata dos relaciones
**Pregunta:** ¿Qué selecciones tienen un entrenador que firmó al menos un rechazo?
```
{ sel.nombre, sel.rama | seleccion(sel) and exists au (autorizacion(au) and au.id_personal = sel.id_entrenador and au.resultado = 'rechazada') }
```
0 filas en la muestra / 14 en la completa. Captura RelaX: `evidencias/relax/c3.png

### C4 · ¬∃ → NOT EXISTS
**Pregunta:** ¿Qué estudiantes nunca han pedido justificante?
```
{ e.boleta, e.nombre, e.carrera | estudiante(e) and not exists s (solicitud_justificante(s) and s.boleta = e.boleta) }
```
16 en la muestra / 37 en la completa (37 estudiantes sin solicitudes, dato ya conocido de las prácticas anteriores). Captura RelaX: `evidencias/relax/c4.png

### C5 · Reunión expresada con ∃
**Pregunta:** ¿De qué estudiante es cada justificante vigente y cuándo caduca?
```
{ e.boleta, j.id_justificante, j.fecha_caducidad | estudiante(e) and justificante(j) and j.estado = 'vigente' and exists s (solicitud_justificante(s) and s.id_solicitud = j.id_solicitud and s.boleta = e.boleta) }
```
7 en la muestra / 302 en la completa (coincide con los 302 justificantes vigentes). Captura RelaX: `evidencias/relax/c5.png

## Ejercicio 1.2 · Cálculo relacional de dominios (C1)

En dominios las variables recorren **valores**, no tuplas, y cada relación se escribe con todos sus atributos en orden:

```
{ b, n | ∃ ap, am, c, p, ad, sel ( estudiante(b, n, ap, am, c, p, ad, sel) )
       ∧ ∃ ids, sl, na, f, m, fr ( solicitud_justificante(ids, b, sl, na, f, m, 'autorizada', fr) ) }
```
**Comparación con la versión de tuplas:**
- En tuplas, `s.boleta = e.boleta` conecta las relaciones; en dominios la conexión es **usar la misma variable `b`** en ambos átomos (equivalente a una reunión natural).
- En dominios hay que nombrar **todas** las columnas, incluidas las que no importan (`ap, am, c, p, ad, sel`…), cada una con su ∃; en tuplas basta `e.nombre`. Es más verboso y frágil: agregar una columna a la tabla obliga a reescribir la expresión.
- La constante se escribe directamente en la posición del atributo (`'autorizada'`) en vez de `s.estado = 'autorizada'`.
- Ambas devuelven el mismo conjunto de pares (boleta, nombre); el SQL es el mismo (`calculo/01-…sql`), lo que muestra que SQL se parece más al cálculo de tuplas (variables de fila) que al de dominios.

## Ejercicio 1.3 · La división de las prácticas 6-8 en tres lenguajes

**Pregunta:** ¿Qué selecciones han tenido actividades de **todos** los tipos (entrenamiento, partido, competencia)? (Consulta 13 de P6-8.)

**Álgebra relacional** (procedimental: dice *cómo* obtener el resultado, paso a paso):
```
π id_seleccion, tipo_actividad (σ tipo_actividad ≠ 'otro' (actividad_deportiva))  ÷  π tipo_actividad (σ tipo_actividad ≠ 'otro' (actividad_deportiva))
```


**Cálculo de tuplas** : `calculo/06-division-selecciones-todos-los-tipos.trc`
```
{ s.id_seleccion | seleccion(s) and exists x (actividad_deportiva(x) and x.id_seleccion = s.id_seleccion and (x.tipo_actividad = 'entrenamiento' or x.tipo_actividad = 'partido' or x.tipo_actividad = 'competencia'))
   and not exists t (actividad_deportiva(t) and (t.tipo_actividad = 'entrenamiento' or t.tipo_actividad = 'partido' or t.tipo_actividad = 'competencia')
        and not exists a (actividad_deportiva(a) and a.id_seleccion = s.id_seleccion and a.tipo_actividad = t.tipo_actividad)) }
```
**SQL:** `calculo/06-division-selecciones-todos-los-tipos.sql` .

**Declarativo vs procedimental.** El álgebra es una receta (proyecta, divide); el cálculo y el SQL declaran la propiedad ("no existe un tipo que la selección no tenga") y el motor decide cómo calcularla. La división es justo el caso donde el álgebra es más corta y el cálculo/SQL necesitan la doble negación, porque no existe un "para todo" directo.

**Comprobación:** cálculo y SQL devuelven el mismo conjunto: 5 selecciones en la muestra, 14 en la base completa (`verificar-calculo.py`, línea 06). La versión en álgebra es la de P6-8, cuya igualdad con el SQL ya estaba comprobada allí; la captura de RelaX: `evidencias/relax/division.png`.

