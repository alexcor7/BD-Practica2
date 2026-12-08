# Normalización del proyecto propio (Sistema de Gestión Deportiva)

Todo lo que aquí se afirma se puede volver a producir: las dependencias están en `scripts/dependencias.py`
(`python3 scripts/dependencias.py`) y su salida completa en `evidencias/dependencias.txt`; las migraciones están en
`migraciones/003-…` a `005-…`; las pruebas con datos, en `evidencias/`. **Las dependencias funcionales salen de las reglas
del negocio** (llaves primarias y únicas declaradas, llaves foráneas compuestas, `CHECK` de reglas), no de mirar renglones.
Los datos se usaron después, solo para *comprobar* que no contradicen a F (sección 1.2).

## Ejercicio 1.1 · Pautas de diseño

Pautas: **(S)** semántica clara, **(A)** sin anomalías de inserción/borrado/actualización, **(N)** pocos nulos,
**(T)** sin tuplas espurias al reunir.

| Tabla                            | «Cada fila es…»                                                  |   S   |   A   |   N   |   T   | Observación                                                                                                                                                                                                                                                                                                                                                      |
| -------------------------------- | ---------------------------------------------------------------- | :---: | :---: | :---: | :---: | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `deporte`                        | un deporte que ofrece la escuela                                 |   ✔   |   ✔   |   ✔   |   ✔   | `descripcion` puede ser nula (opcional)                                                                                                                                                                                                                                                                                                                          |
| `personal_deportivo`             | una persona del personal (supertipo)                             |   ✔   |   ✔   |   ✔   |   ✔   | El discriminador `tipo` evita nulos de la otra especialización                                                                                                                                                                                                                                                                                                   |
| `entrenador`                     | un entrenador (subtipo)                                          |   ✔   |   ✔   |   ✔   |   ✔   | `tipo` es constante: copia deliberada para la FK compuesta                                                                                                                                                                                                                                                                                                       |
| `gestor_deportivo`               | un gestor (subtipo)                                              |   ✔   |   ✔   |   ✔   |   ✔   | idem                                                                                                                                                                                                                                                                                                                                                             |
| `seleccion`                      | una selección de un deporte y rama, dirigida por un entrenador   |   ✔   |   ✔   |   ✔   |   ✔   | —                                                                                                                                                                                                                                                                                                                                                                |
| `estudiante`                     | un estudiante inscrito en una selección                          |   ✔   |   ✔   |   ✔   |   ✔   | Nulos solo en `apellido_materno` y `fecha_baja` (significan «no tiene» / «sigue activo»)                                                                                                                                                                                                                                                                         |
| `estudiante_telefono_emergencia` | un teléfono de emergencia de un estudiante                       |   ✔   |   ✔   |   ✔   |   ✔   | Existe por 1FN: el atributo multivaluado salió de `estudiante`                                                                                                                                                                                                                                                                                                   |
| `documento_medico`               | un documento médico de un estudiante                             |   ✔   |   ✔   |   ✔   |   ✔   | —                                                                                                                                                                                                                                                                                                                                                                |
| `actividad_deportiva`            | una actividad (entrenamiento, partido…) de una selección         |   ✔   |   ✔   |   ✔   |   ✔   | —                                                                                                                                                                                                                                                                                                                                                                |
| `evaluacion_beca`                | una evaluación de beca de un estudiante en una fecha             |   ✔   | **✘** |   ✔   |   ✔   | **Falla A:** `resultado` se deduce de `promedio` y `adeudos` (anomalía de actualización). Se corrige en la migración 003                                                                                                                                                                                                                                         |
| `solicitud_justificante`         | una petición de justificante de un estudiante para una actividad |   ✔   | **✘** |   ⚠   |   ✔   | **Falla A:** `id_seleccion` se repite en cada solicitud y ya está en `estudiante` (un estudiante pertenece a una sola selección): si cambia de selección hay que cambiarla en dos lugares. Se corrige en la migración 004. Además, `fecha_respuesta` es nula mientras la solicitud está pendiente (`ck_solicitud_respuesta`): nulo con significado, no se separa |
| `autorizacion`                   | la firma de un revisor sobre una solicitud                       |   ✔   |   ⚠   |   ✔   |   ✔   | `tipo_revisor` repite el tipo que ya tiene la persona: redundancia **controlada** por la FK compuesta (sección 1.3)                                                                                                                                                                                                                                              |
| `justificante`                   | el justificante emitido por una solicitud autorizada             |   ✔   |   ✔   |   ✔   |   ✔   | `estado_solicitud` es constante `'autorizada'`: copia deliberada para la FK compuesta                                                                                                                                                                                                                                                                            |

Resumen: dos tablas fallan una pauta de verdad (`evaluacion_beca` y `solicitud_justificante`, anomalías de actualización), dos tienen redundancia deliberada y controlada
(`autorizacion`, y las columnas constantes de `entrenador`/`gestor_deportivo`/`justificante`) y una tiene un nulo con significado.

Anomalías de la tabla plana que se construye en la migración 005 (para ver qué pasaría sin normalizar), con salida real en
`evidencias/anomalias.txt`: el nombre de la selección 1 se repite en 35 renglones; cambiarlo en uno deja **2 nombres** para la misma
selección; en la versión normalizada el mismo `UPDATE` deja 1; no se puede dar de alta una selección sin inventar una solicitud
(la clave queda nula); borrar las solicitudes de la selección 1 borra todo lo que se sabía de ella; y una descomposición mala
({id_solicitud, rama} y {rama, id_deporte}) devuelve 4 200 renglones al reunir en vez de 600 (tuplas espurias).

## Ejercicio 1.2 · Las dependencias funcionales

### 1.2.1 El conjunto F y la regla que justifica cada dependencia

| Tabla                            | Dependencias                                                                                                                                                     | Regla del negocio que las justifica                                                                                                                                                                                                                                                               |
| -------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `deporte`                        | `id_deporte → nombre, descripcion, estado`; `nombre → id_deporte`                                                                                                | La clave sustituta identifica el deporte; dos deportes no comparten nombre (`UNIQUE`)                                                                                                                                                                                                             |
| `personal_deportivo`             | `id_personal → nombre, telefono, correo, tipo`; `correo → id_personal`                                                                                           | El correo identifica a una persona                                                                                                                                                                                                                                                                |
| `entrenador`                     | `id_personal → tipo, certificacion`                                                                                                                              | Subtipo identificado por la persona; `tipo` siempre es `ENTRENADOR`                                                                                                                                                                                                                               |
| `gestor_deportivo`               | `id_personal → tipo, cargo, nivel_acceso`                                                                                                                        | Idem                                                                                                                                                                                                                                                                                              |
| `seleccion`                      | `id_seleccion → nombre, rama, estado, id_deporte, id_entrenador`; `nombre, rama → id_seleccion`; `id_entrenador → id_seleccion`                                  | Una selección se identifica por nombre y rama; **un entrenador dirige a lo más una selección** (Regla 6 del EER)                                                                                                                                                                                  |
| `estudiante`                     | `boleta → (todos)`; `correo → boleta`; `nss → boleta`                                                                                                            | La boleta identifica al estudiante; correo y NSS no se repiten. El **teléfono no** es único: dos alumnos pueden compartir línea, por eso no determina nada                                                                                                                                        |
| `estudiante_telefono_emergencia` | (ninguna no trivial)                                                                                                                                             | Todo el renglón es la clave                                                                                                                                                                                                                                                                       |
| `documento_medico`               | `boleta, num_oficio → tipo_documento, fecha_emision, fecha_vencimiento, archivo`; `archivo → boleta, num_oficio`                                                 | El número de oficio identifica el documento dentro del estudiante (entidad débil); cada archivo es de un solo documento (`uq_documento_archivo`)                                                                                                                                                  |
| `actividad_deportiva`            | `id_seleccion, num_actividad → tipo_actividad, fecha, hora_inicio, hora_fin, lugar`; `id_seleccion, fecha, hora_inicio → num_actividad`                          | Entidad débil: se numera dentro de su selección; una selección no tiene dos actividades que empiecen a la misma hora (`uq_actividad_horario`)                                                                                                                                                     |
| `evaluacion_beca`                | `boleta, num_evaluacion → fecha_evaluacion, promedio, adeudos, resultado`; `boleta, fecha_evaluacion → num_evaluacion`; `promedio, adeudos → resultado`          | Se numeran las evaluaciones del estudiante; no hay dos el mismo día (`UNIQUE`); **regla de beca:** acreedor ⇔ promedio ≥ 6 y adeudos ≤ 1                                                                                                                                                          |
| `solicitud_justificante`         | `id_solicitud → (todos)`; `boleta, num_actividad → id_solicitud`; `boleta → id_seleccion`                                                                        | Un estudiante pide a lo más un justificante por actividad (`UNIQUE`); **un estudiante pertenece a una sola selección a la vez**: puede cambiarse, pero la pertenencia anterior no se conserva (regla confirmada por el equipo), así que la selección de la solicitud siempre es la del estudiante |
| `autorizacion`                   | `id_solicitud, id_personal → tipo_revisor, fecha_autorizacion, resultado, observacion`; `id_solicitud, tipo_revisor → id_personal`; `id_personal → tipo_revisor` | Una persona firma una vez por solicitud; **firman un entrenador y un gestor** (a lo más una firma por tipo y solicitud); el tipo del revisor es el de la persona (FK compuesta)                                                                                                                   |
| `justificante`                   | `id_justificante → (todos)`; `id_solicitud → id_justificante`; `archivo → id_justificante`                                                                       | Una solicitud autorizada genera a lo más un justificante (`uq_justificante_solicitud`); cada archivo es de un solo justificante (`uq_justificante_archivo`)                                                                                                                                       |

**Una dependencia que sí entra en F por una regla de dominio confirmada.** `boleta → id_seleccion` dentro de `solicitud_justificante`. En una primera versión
se dejó fuera porque se pensó que, al cambiar un estudiante de selección, sus solicitudes viejas conservarían la selección anterior. El equipo aclaró que **no es así**:
los estudiantes pueden cambiarse de selección pero son exclusivos de una sola, y la pertenencia anterior no se conserva. Entonces la selección de una solicitud es, siempre,
la selección actual del estudiante, y la dependencia se cumple. Consecuencia: la clave candidata mínima ya no es `{boleta, id_seleccion, num_actividad}` sino
`{boleta, num_actividad}`, e `id_seleccion` pasa a ser un atributo no primo que depende de una **parte** de la clave: la tabla viola 2FN (se corrige en la migración 004).

### 1.2.2 Cierres de atributos y claves candidatas

Para cada tabla, `scripts/dependencias.py <tabla>` imprime el cierre de cada clave paso a paso (todas están en
`evidencias/dependencias.txt`). A mano, para las tres tablas que importan:

**`autorizacion`** — R = {id_solicitud, id_personal, tipo_revisor, fecha_autorizacion, resultado, observacion}.
Los atributos que nunca están a la derecha son `id_solicitud` (no lo determina nadie) → toda clave lo contiene.

* `{id_solicitud, id_personal}⁺`: arranca con {id_solicitud, id_personal}; con la 1.ª dependencia agrega tipo_revisor, fecha_autorizacion,
  resultado, observacion → **= R**. Es clave.
* `{id_solicitud, tipo_revisor}⁺`: arranca con {id_solicitud, tipo_revisor}; con la 2.ª agrega id_personal; ahora con la 1.ª agrega fecha_autorizacion,
  resultado, observacion → **= R**. Es clave.
* `{id_solicitud}⁺ = {id_solicitud}` y `{id_solicitud, fecha_autorizacion}⁺`… no llegan a R: no hay más claves.
* **Claves candidatas:** {id_solicitud, id_personal} y {id_solicitud, tipo_revisor}. Atributos primos: id_solicitud, id_personal, tipo_revisor.

**`evaluacion_beca`** (antes de 003) — R = {boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos, resultado}.

* `{boleta, num_evaluacion}⁺`: la 1.ª dependencia agrega fecha_evaluacion, promedio, adeudos, resultado → **= R**.
* `{boleta, fecha_evaluacion}⁺`: la 2.ª agrega num_evaluacion; luego la 1.ª completa R → **= R**.
* `{promedio, adeudos}⁺ = {promedio, adeudos, resultado} ≠ R` → **no** es superclave (será el problema).
* **Claves candidatas:** {boleta, num_evaluacion} y {boleta, fecha_evaluacion}. `resultado` es no primo.

**`solicitud_justificante`** (antes de 004) — R = {id_solicitud, boleta, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta} más `id_seleccion`.
F = {`id_solicitud → todo`, `{boleta, num_actividad} → id_solicitud`, `boleta → id_seleccion`}.

* `{id_solicitud}⁺` = R (la 1.ª dependencia agrega todo). Es clave.
* `{boleta, num_actividad}⁺`: arranca con {boleta, num_actividad}; con la 2.ª agrega id_solicitud; con la 3.ª agrega id_seleccion; con la 1.ª agrega estado, fecha_respuesta, fecha_solicitud y motivo → **= R**. Es clave.
* `{boleta}⁺ = {boleta, id_seleccion}` ≠ R: no es clave, y es **parte propia** de la clave {boleta, num_actividad}.
* **Claves candidatas:** {id_solicitud} y {boleta, num_actividad}. `id_seleccion` es no primo y depende de `boleta`, una parte de la clave: dependencia parcial.

Claves de todas las tablas (salida del script): `deporte` {id_deporte},{nombre}; `personal_deportivo` {id_personal},{correo};
`seleccion` {id_seleccion},{nombre, rama},{id_entrenador}; `estudiante` {boleta},{correo},{nss}; `solicitud_justificante`
{id_solicitud},{boleta, num_actividad}; `justificante` {id_justificante},{id_solicitud},{archivo}; `documento_medico` {boleta, num_oficio},{archivo}; `actividad_deportiva` {id_seleccion, num_actividad},{id_seleccion, fecha, hora_inicio}; las demás, su llave primaria.

### 1.2.3 Conjunto mínimo 

Tres pasos: (1) lados derechos simples; (2) sin atributos sobrantes a la izquierda; (3) sin dependencias redundantes. Se muestran las tres tablas
donde ocurre algo; en las demás ya está en forma mínima (solo se parten los lados derechos).

**`autorizacion`**
1. Se parte el lado derecho: `{id_solicitud,id_personal}→tipo_revisor`, `→fecha_autorizacion`, `→resultado`, `→observacion`; `{id_solicitud,tipo_revisor}→id_personal`; `id_personal→tipo_revisor`.
2. **Sobrante:** `id_solicitud` en `{id_solicitud,id_personal}→tipo_revisor`, porque `id_personal⁺` ya contiene `tipo_revisor` (por `id_personal→tipo_revisor`). Queda `id_personal→tipo_revisor`, que ya existe: se funde con ella.
3. Redundantes: ninguna de las que quedan se obtiene con las otras (se comprobó quitando cada una y calculando el cierre).
4. **Fc:** `{id_solicitud,id_personal}→fecha_autorizacion | resultado | observacion`; `id_personal→tipo_revisor`; `{id_solicitud,tipo_revisor}→id_personal`.

**`evaluacion_beca`**
1. Lados derechos simples (5 dependencias de la 1.ª, 1 de la 2.ª, 1 de la 3.ª).
2. Sobrantes: ninguno (cada lado izquierdo compuesto ya es mínimo).
3. **Redundante:** `{boleta,num_evaluacion}→resultado`, porque se obtiene con `{boleta,num_evaluacion}→promedio`, `→adeudos` y `{promedio,adeudos}→resultado`:
   el cierre de `{boleta,num_evaluacion}` sin esa dependencia ya contiene `resultado`. Esa es precisamente la dependencia transitiva que se elimina en 1.3.
4. **Fc:** `{boleta,num_evaluacion}→fecha_evaluacion | promedio | adeudos`; `{boleta,fecha_evaluacion}→num_evaluacion`; `{promedio,adeudos}→resultado`.

**`solicitud_justificante`**
1. Lados derechos simples: `id_solicitud → boleta | id_seleccion | num_actividad | fecha_solicitud | motivo | estado | fecha_respuesta`; `{boleta, num_actividad} → id_solicitud`; `boleta → id_seleccion`.
2. **Sobrante** (en la versión anterior de la clave, `{boleta, id_seleccion, num_actividad} → id_solicitud`): `id_seleccion`, porque `{boleta, num_actividad}⁺` ya contiene `id_seleccion` (por `boleta → id_seleccion`). Queda `{boleta, num_actividad} → id_solicitud`.
3. **Redundante:** `id_solicitud → id_seleccion`, porque se obtiene con `id_solicitud → boleta` y `boleta → id_seleccion` (el cierre de `id_solicitud` sin ella ya contiene `id_seleccion`). Es la prueba de que la selección guardada en la solicitud estorba: se deduce a través del estudiante.
4. **Fc:** `id_solicitud → boleta | num_actividad | fecha_solicitud | motivo | estado | fecha_respuesta`; `{boleta, num_actividad} → id_solicitud`; `boleta → id_seleccion`.

### Comprobación contra los datos (después de haber escrito F)

`scripts/verificar-dependencias.sql` cuenta contraejemplos de cada dependencia de F en los datos de las prácticas 4–5. Una dependencia que
el negocio exige y los datos violan indicaría un dato malo; aquí todas dan 0 (salida: `evidencias/verificar-dependencias.txt`); en particular, ninguna solicitud tiene una selección distinta de la de su estudiante.
El contraste útil: en estos datos nadie comparte teléfono, así que `telefono → boleta` también da 0 contraejemplos, y **aun así no está en F**
porque el negocio permite que dos alumnos compartan línea. Que los datos no contradigan una dependencia no la convierte en regla.

### 1.2.4 Intercambio con otro equipo

Pendiente: se necesita el F de otro equipo que conozca el dominio. Procedimiento: dos conjuntos F y G son equivalentes si **cada dependencia de G
está en el cierre de F y viceversa** (`F⁺ = G⁺`), es decir, para cada `X→Y` de G se comprueba `Y ⊆ X⁺` calculado con F, y al revés.
Con un archivo por equipo (una dependencia por línea, `A,B -> C,D`):

```bash
python3 scripts/dependencias.py equiv nuestro_F.txt F_del_otro_equipo.txt
# F cubre a G: True; G cubre a F: True; equivalentes: True
```

Si no son equivalentes, el script dice en qué sentido falla; la diferencia suele ser una regla de negocio que un equipo no escribió (por ejemplo, la unicidad del correo).
**Falta:** el F del otro equipo y el resultado de esta comparación.

## Ejercicio 1.3 · Las formas normales

### 1.3.1 Forma normal de cada tabla (esquema actual)

Todas están en **1FN** (atributos atómicos; el atributo multivaluado «teléfono de emergencia» ya vive en su propia tabla). Resultado del script:

| Tabla                                                                                                                                                                                     | Forma normal         | Por qué                                                                                                                                                                    |
| ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `deporte`, `personal_deportivo`, `entrenador`, `gestor_deportivo`, `seleccion`, `estudiante`, `estudiante_telefono_emergencia`, `documento_medico`, `actividad_deportiva`, `justificante` | **BCNF**             | Todo determinante es superclave                                                                                                                                            |
| `solicitud_justificante`                                                                                                                                                                  | **1FN** (viola 2FN)  | `boleta → id_seleccion`: `id_seleccion` es no primo y depende de una **parte** de la clave {boleta, num_actividad} (dependencia parcial)                                   |
| `evaluacion_beca`                                                                                                                                                                         | **2FN** (viola 3FN)  | `{promedio, adeudos} → resultado`: determinante no superclave y `resultado` es no primo (dependencia transitiva)                                                           |
| `autorizacion`                                                                                                                                                                            | **3FN** (viola BCNF) | `id_personal → tipo_revisor`: `id_personal` no es superclave, pero `tipo_revisor` **es primo** (pertenece a la clave {id_solicitud, tipo_revisor}), por eso sí está en 3FN |

2FN se cumple en todas **menos** `solicitud_justificante` (en `evaluacion_beca` los no primos dependen de la clave completa; allí el problema es transitivo).

### 1.3.2 Llevar a 3FN y comprobar BCNF

**`evaluacion_beca` → 3FN (migración 003).** Se elimina `{promedio, adeudos} → resultado`:

* R1 `evaluacion_beca_dato(boleta, num_evaluacion, fecha_evaluacion, promedio, adeudos)` — claves {boleta, num_evaluacion} y {boleta, fecha_evaluacion}: **BCNF**.
* R2 `regla_beca(promedio, adeudos, resultado)` — clave {promedio, adeudos}: **BCNF**. R2 se implementa como la función `fn_resultado_beca`, porque su extensión
  sería *todas* las parejas posibles de promedio y adeudos (no tiene sentido almacenarla, y la función es la regla misma).
* Para que las prácticas 3–5 y la aplicación sigan funcionando, la vista `evaluacion_beca` reconstruye R1 ⨝ R2 con el nombre y las columnas de siempre,
  y sus disparadores `INSTEAD OF` aceptan `INSERT/UPDATE` con `resultado` y lo **rechazan** (`check_violation`, igual que el `CHECK` anterior) si contradice la regla.

**`solicitud_justificante` → 2FN/3FN (migración 004).** Se elimina `boleta → id_seleccion`:

* R1 `(boleta, id_seleccion)` — **ya existe**: son las columnas correspondientes de `estudiante`; no se crea tabla nueva, la dependencia vive allí (clave {boleta}).
* R2 `solicitud_justificante_dato(id_solicitud, boleta, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta)` — claves {id_solicitud} y {boleta, num_actividad}: **BCNF**.
* Lo común, {boleta}, es clave de R1: la reunión es sin pérdida (`evidencias/solicitud-2fn.txt`), y las tres dependencias de F se preservan.
* **Lo que sí cuesta:** la referencia a la actividad era una llave foránea compuesta `(id_seleccion, num_actividad) → actividad_deportiva`; sin `id_seleccion` en la tabla ya no se puede declarar con `FOREIGN KEY`.
  Esa *restricción de integridad* (no es una dependencia funcional) se conserva con disparadores que reproducen lo que hacía la FK: la actividad debe existir en la selección actual del estudiante (SQLSTATE `23503`, igual que antes); no se puede borrar una actividad con solicitudes (era `ON DELETE RESTRICT`);
  si se renumera una actividad el cambio se propaga a sus solicitudes (era `ON UPDATE CASCADE`); y **no se puede cambiar de selección a un estudiante que tiene solicitudes** (decisión del equipo a confirmar: el enunciado de la regla dice que la pertenencia anterior no se conserva; se eligió rechazar en lugar de borrar en silencio sus solicitudes, y se puede cambiar por un borrado en cascada si se prefiere).
* Compatibilidad: la vista `solicitud_justificante` reconstruye R1 ⨝ R2 con las mismas columnas (incluida `id_seleccion`) y acepta `INSERT/UPDATE/DELETE` como antes, de modo que la aplicación web y las prácticas 3–5 no cambian. Un `INSERT` con una selección distinta de la del estudiante se rechaza.

**`autorizacion` → se queda en 3FN (decisión).** La descomposición a BCNF sería:

* R1 `(id_personal, tipo_revisor)` y R2 `(id_solicitud, id_personal, fecha_autorizacion, resultado, observacion)`.

Es sin pérdida, pero **pierde una dependencia**: `{id_solicitud, tipo_revisor} → id_personal` (`evidencias/autorizacion-bcnf.txt`). Esa dependencia es la regla
del negocio «**a una solicitud la firman un entrenador y un gestor, a lo más uno de cada tipo**»; con las dos tablas, ninguna contiene `id_solicitud` y `tipo_revisor` juntos,
así que la base ya no podría hacerla cumplir con un `UNIQUE`: habría que reunir las tablas en un disparador en cada firma. Se prefiere conservar la dependencia (3FN) y
aceptar la redundancia de `tipo_revisor`, **que no puede causar anomalía**: la FK compuesta `(id_personal, tipo_revisor) → personal_deportivo(id_personal, tipo)` impide
guardar un tipo distinto del real. Es la misma decisión que se documentó en la práctica 3.

**Comprobación de BCNF.** Tras 003 y 004, todas las tablas, salvo `autorizacion`, están en BCNF (`python3 scripts/dependencias.py`), y `autorizacion` es 3FN por decisión justificada.

### 1.3.3 Reunión sin pérdida y preservación de dependencias

| Descomposición                                     | Atributos comunes                                                  | Prueba                         | Dependencias                                                                     |
| -------------------------------------------------- | ------------------------------------------------------------------ | ------------------------------ | -------------------------------------------------------------------------------- |
| `evaluacion_beca` → R1, R2                         | {promedio, adeudos}, que es clave de R2 (su cierre es R2 completa) | tabla (chase): **sin pérdida** | las 3 se preservan                                                               |
| `solicitud_justificante` → R1 (= `estudiante`), R2 | {boleta}, que es clave de R1                                       | tabla (chase): **sin pérdida** | las 3 se preservan (la FK compuesta a `actividad_deportiva` pasa a disparadores) |
| `autorizacion` → R1, R2 (descartada)               | {id_personal}, que es clave de R1                                  | **sin pérdida**                | se pierde `{id_solicitud, tipo_revisor} → id_personal`                           |
| `solicitud_plana` → 6 tablas (005)                 | cada par comparte la clave de una de las dos                       | tabla (chase): **sin pérdida** | las 6 se preservan                                                               |

Las salidas: `evidencias/evaluacion-beca-3fn.txt`, `evidencias/solicitud-2fn.txt`, `evidencias/autorizacion-bcnf.txt`, `evidencias/plana-3fn.txt`. Además, **las migraciones lo comprueban con los datos**:
003 y 004 guardan una instantánea y verifican con `EXCEPT` en ambos sentidos que la vista devuelve exactamente los renglones de antes (534 evaluaciones y 600 solicitudes: 0 perdidos, 0 espurios); 005 verifica
lo mismo entre la reunión de las 6 tablas y la tabla plana (600 = 600).

### 1.3.4 Migraciones sobre la base poblada

| Migración                               | Qué hace                                                                                                                                                                                                                                                            | Datos                                                                                                  |
| --------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `003-evaluacion-beca-3fn.sql`           | Quita `resultado` y sus dos `CHECK`, renombra la tabla a `evaluacion_beca_dato`, crea `fn_resultado_beca` y la vista `evaluacion_beca` con disparadores                                                                                                             | Los mismos 534 renglones, sin recargar                                                                 |
| `004-solicitud-2fn.sql`                 | Quita `id_seleccion` de la solicitud (y con ella `uq_solicitud_natural` y la FK compuesta), renombra la tabla a `solicitud_justificante_dato`, agrega `UNIQUE (boleta, num_actividad)`, los disparadores que sustituyen a la FK y la vista `solicitud_justificante` | Los mismos 600 renglones, sin recargar                                                                 |
| `005-normalizacion-solicitud-plana.sql` | Esquema `norm_demo`: crea la tabla plana desde el dominio y la descompone en 6 tablas **moviendo sus renglones** con `INSERT … SELECT DISTINCT`                                                                                                                     | 600 solicitudes → deporte 7, entrenador 14, seleccion 14, estudiante 283, actividad 226, solicitud 600 |

Las tres son transaccionales (si falla algo se deshace todo) y se aplican con `docker compose up` sobre la base ya poblada de las prácticas 4–5. Antes de actuar, 003 y 004 comprueban que los datos cumplan la regla y se detienen si no.

**Efecto sobre las prácticas anteriores** (`evidencias/regresion-p5.txt`). Los scripts de la práctica 5 se escribieron para el esquema *anterior* a 003/004. Corridos después, dan los mismos resultados salvo donde la regla nueva los contradice:
la prueba 3 de `pruebas-referenciales.sql` inserta una solicitud de un estudiante para una actividad de **otra** selección, y la prueba 4 cambia de selección a estudiantes que ya tenían solicitudes: ahora ambas se rechazan, que es justamente la regla confirmada;
y `edicion-de-valores.sql` intenta quitar `uq_evaluacion_fecha` de `evaluacion_beca`, que ya es una vista (la restricción vive en `evaluacion_beca_dato`). Esos scripts documentan el esquema de la práctica 5: conviene correrlos antes de las migraciones.

### Tabla desnormalizada a propósito (el esquema ya quedó en 3FN)

Como el esquema ya quedó en 3FN con 003 y 004, además se normaliza una tabla de reporte desnormalizada que se construye con datos del dominio:
`norm_demo.solicitud_plana`, un renglón por solicitud con estudiante, selección, deporte, entrenador y actividad (15 columnas).

* **F** (reglas del negocio): `id_solicitud → boleta, num_actividad, estado`; `boleta, num_actividad → id_solicitud`; `boleta → nombre, carrera, id_seleccion`; `id_seleccion, num_actividad → tipo, fecha`;
  `id_seleccion → nombre_seleccion, rama, id_deporte, id_entrenador`; `id_deporte → nombre_deporte`; `id_entrenador → nombre_entrenador`.
* **Claves:** {id_solicitud} y {boleta, num_actividad}. **Forma normal: 1FN**: viola 2FN (`boleta → …` es parcial respecto de {boleta, num_actividad}) y, además, 3FN (11 dependencias en total, `evidencias/dependencias.txt`).
* **Paso 1** (quitar `id_entrenador → nombre_entrenador`, `id_deporte → nombre_deporte`): se sacan `entrenador` y `deporte`.
* **Paso 2** (`id_seleccion → …`): sale `seleccion` con sus dos llaves foráneas.
* **Paso 3** (dependencia parcial `boleta → nombre, carrera, id_seleccion`, y `(id_seleccion, num_actividad) → tipo, fecha`): salen `estudiante` (que se queda con `id_seleccion`) y `actividad`.
* **Resultado:** `solicitud(id_solicitud, boleta, num_actividad, estado)` + las 5 anteriores (la solicitud ya no lleva `id_seleccion`, igual que tras la migración 004). Todas en **BCNF** y con todas las dependencias preservadas (cada determinante es clave de su tabla).
* Es, deliberadamente, el mismo esquema que las tablas del proyecto después de 003 y 004: normalizar el reporte plano devuelve las tablas que ya se tienen, que es una forma de comprobar la descomposición. Como en 004, la referencia de `solicitud` a `actividad` ya no es una FK en `norm_demo` (se omite el disparador en el ejercicio).

## Qué falta o debe revisar el equipo

1. **1.2.4:** obtener el F de otro equipo y correr la equivalencia.
2. El README en inglés registra la prueba de «otro integrante clona y ejecuta»: debe hacerla Luis y anotar fecha y confirmación.
