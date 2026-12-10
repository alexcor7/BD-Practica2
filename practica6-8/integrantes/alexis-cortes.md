# Alexis Cortés Rios · trabajo individual (Prácticas 6–8, ISC)

Tres consultas propias, distintas de las del equipo . Las tres están también en `integrantes/alexis-cortes/*.sql`, y el contenedor las ejecuta junto con las del equipo.

## Consulta 1 · `a1-selecciones-con-estudiantes.sql`

**Pregunta:** Para cada selección, ¿cuántos estudiantes tiene?, incluidas las selecciones que todavía no tienen ninguno

**Qué demuestra:** ⟕ (reunión externa) sobre el resultado de γ; la reunión natural perdería las selecciones sin estudiantes, la externa las deja con n_estudiantes = null

**Álgebra:**

```text
S = π id_seleccion, nombre ( seleccion )
C = γ id_seleccion ; count(boleta) → n_estudiantes ( estudiante )
S ⟕ C        (natural, por id_seleccion)
```

**Para RelaX:**

```text
(pi id_seleccion, nombre (seleccion)) left outer join (gamma id_seleccion; count(boleta) -> n_estudiantes (estudiante))
```

**SQL:**

```sql
SELECT DISTINCT s.id_seleccion, s.nombre, c.n_estudiantes
FROM (SELECT DISTINCT id_seleccion, nombre FROM seleccion) s
LEFT JOIN (SELECT id_seleccion, count(boleta) AS n_estudiantes FROM estudiante GROUP BY id_seleccion) c USING (id_seleccion);
```

**Resultado sobre la muestra** (10 renglones; 14 en la base completa):

```text
 id_seleccion |        nombre         | n_estudiantes 
--------------+-----------------------+---------------
            1 | Futbol soccer varonil |             6
           10 | Atletismo femenil     |              
            2 | Futbol soccer femenil |             6
            3 | Basquetbol varonil    |             6
            4 | Basquetbol femenil    |             6
            5 | Voleibol varonil      |             6
            6 | Voleibol femenil      |              
            7 | Natacion varonil      |              
            8 | Natacion femenil      |              
            9 | Atletismo varonil     |              
(10 rows)
```

## Consulta 2 · `a2-selecciones-con-todas-las-carreras.sql`

**Pregunta:** ¿Qué selecciones tienen estudiantes de TODAS las carreras que hay en la base?

**Qué demuestra:** ÷  (el divisor son las carreras que existen; el dividendo, los pares selección–carrera que se dan)

**Álgebra:**

```text
C = π carrera ( estudiante )
π id_seleccion, carrera ( estudiante ) ÷ C
```

**Para RelaX:**

```text
(pi id_seleccion, carrera (estudiante)) / (pi carrera (estudiante))
```

**SQL:**

```sql
SELECT DISTINCT s.id_seleccion
FROM (SELECT DISTINCT id_seleccion FROM estudiante) s
WHERE NOT EXISTS (
        SELECT c.carrera FROM (SELECT DISTINCT carrera FROM estudiante) c
        WHERE NOT EXISTS (SELECT 1 FROM estudiante e WHERE e.id_seleccion = s.id_seleccion AND e.carrera = c.carrera));
```

**Resultado sobre la muestra** (2 renglones; 12 en la base completa):

```text
 id_seleccion 
--------------
            3
            5
(2 rows)
```

## Consulta 3 · `a3-entrenadores-con-rechazos.sql`

**Pregunta:** ¿Qué entrenadores dirigen una selección en la que hubo solicitudes rechazadas?

**Qué demuestra:** σ, π y dos ⨝ naturales encadenadas; antes de unir con la persona se renombra id_personal → id_entrenador para que la reunión natural use esa columna

**Álgebra:**

```text
R = π id_seleccion ( σ estado = 'rechazada' ( solicitud_justificante ) )
P = ρ id_entrenador ← id_personal ( π id_personal, nombre ( personal_deportivo ) )
π id_entrenador, nombre ( ( R ⨝ π id_seleccion, id_entrenador ( seleccion ) ) ⨝ P )
```

**Para RelaX:**

```text
pi id_entrenador, nombre (((pi id_seleccion (sigma estado = 'rechazada' (solicitud_justificante))) natural join (pi id_seleccion, id_entrenador (seleccion))) natural join (rho id_entrenador <- id_personal (pi id_personal, nombre (personal_deportivo))))
```

**SQL:**

```sql
SELECT DISTINCT s.id_entrenador, p.nombre
FROM (SELECT DISTINCT id_seleccion FROM solicitud_justificante WHERE estado = 'rechazada') r
JOIN (SELECT DISTINCT id_seleccion, id_entrenador FROM seleccion) s USING (id_seleccion)
JOIN (SELECT DISTINCT id_personal AS id_entrenador, nombre FROM personal_deportivo) p USING (id_entrenador);
```

**Resultado sobre la muestra** (2 renglones; 14 en la base completa):

```text
 id_entrenador |        nombre         
---------------+-----------------------
             4 | Karla Cruz Navarro
             3 | Mariana Díaz Ortiz
(2 rows)
```

## Explicación de descomposición

La tabla `evaluacion_beca` guardaba, en el mismo renglón, el promedio, los adeudos y el resultado. Pero el resultado no es un dato nuevo: sale de una regla (acreedor si el promedio es 6 o más y debe a lo más una materia), así que
**con el promedio y los adeudos ya se sabe el resultado**. Eso es una dependencia funcional entre columnas que no son la clave, y por eso la tabla estaba en 2FN pero no en 3FN. El problema práctico es la anomalía de actualización:
si alguien corrige el promedio de 5.9 a 6.5 y se olvida de cambiar `resultado`, la base se contradice sola.

Separé la tabla en dos partes: una con lo que se registra (boleta, número de evaluación, fecha, promedio, adeudos) y otra con la regla (promedio y adeudos → resultado). La regla no se guarda como tabla porque tendría
una fila por cada combinación posible de promedio y adeudos; la dejé como función que la base evalúa cuando hace falta. Para que nada de lo anterior se rompiera, la vista `evaluacion_beca` vuelve a juntar las dos partes con el mismo nombre y columnas de antes.

¿Se pierde información? No: la reunión de las dos partes devuelve exactamente los mismos 534 renglones (la migración lo comprueba) porque lo que comparten, promedio y adeudos, es la clave de la regla. ¿Se pierde alguna dependencia? Tampoco:
las tres siguen cumpliéndose. En la clase me pueden pedir que modifique una consulta: por ejemplo, cambiar la consulta 3 para que en vez de «rechazadas» pida «pendientes», o la consulta 2 para que use dos carreras en lugar de todas.
