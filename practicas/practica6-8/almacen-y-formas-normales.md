# El almacén asignado frente a las formas normales (ejercicio 1.4)

Sistema asignado: fork `alexcor7/Seismic-Data-Visualization-System`, base `datawarehouse`.
Las dependencias se deducen de **qué significa cada columna** (regla del dominio), no de los datos; las que dependen de cómo está cargado el almacén se comprueban con
`asignado/verificar-formas-normales.sql`.

> **Resultado de la comprobación.** `verificar-formas-normales.sql` se corrió en el contenedor del almacén. Todas las filas dieron **0 contraejemplos**, salvo dos que se explican a continuación y cambian o confirman una conclusión:
>
> | Fila | Resultado | Qué significa |
> |---|---:|---|
> | `dim_economia: valor_agregado = produccion_bruta_total − consumo_intermedio` (\|dif\| > 1) | **32** | Falla en las 32 filas: en **estos datos** esa identidad contable **no se cumple** (otra definición o unidades distintas). No se puede afirmarla como dependencia del almacén, así que **se retiró** de F (primera versión de este documento la incluía). |
> | `dim_tiempo: fecha NO es clave (fechas repetidas)` | **11 832** | Es el resultado **esperado** (>0): hay 11 832 fechas con más de un sismo, así que `fecha` no es clave y `fecha → anio, mes, dia, trimestre` es transitiva. Confirma la clasificación. |
>
> Las filas que dependían de que `entidad` fuera clave de `dim_zonas` y `dim_economia` dieron 0: hay **una fila por entidad** en ambas.

## Forma normal de cada dimensión

| Relación                      | Clave                                                                 | Dependencias (regla)                                                               | Forma normal                                | Dependencia transitiva que conserva                                                                                                                                                                                                       |
| ----------------------------- | --------------------------------------------------------------------- | ---------------------------------------------------------------------------------- | ------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `dim_zonas`                   | `id_zonas` (y `entidad`, porque hay una zona por entidad federativa)  | `entidad → nom_ent`; `{pobfem, pobmas} → pobtot` (la población total es la suma)   | **2FN** (viola 3FN)                         | `id_zonas → {pobfem, pobmas} → pobtot`: `pobtot` es un dato derivado. (`entidad → nom_ent` **no** es transitiva aquí: `entidad` es clave candidata.)                                                                                      |
| `dim_economia`                | `id_economia` y `entidad` (una fila por entidad: 0 repetidas)         | `entidad → nombre_entidad`                                                         | **BCNF**                                    | Ninguna: `entidad` es clave candidata, así que `entidad → nombre_entidad` no es transitiva. (`valor_agregado = produccion_bruta_total − consumo_intermedio` **no** se cumple en los datos: 32 de 32 filas, ver arriba; no es dependencia) |
| `dim_sismos`                  | `id_sismo`                                                            | `estado → nombre_estado`                                                           | **2FN** (viola 3FN)                         | `id_sismo → estado → nombre_estado`: el nombre del estado se repite en cada sismo de ese estado                                                                                                                                           |
| `dim_tiempo`                  | `id_tiempo`                                                           | `fecha → anio, mes, dia, trimestre`; `mes → trimestre`; `{anio, mes, dia} → fecha` | **2FN** (viola 3FN)                         | `id_tiempo → fecha → {anio, mes, dia, trimestre}` y `mes → trimestre`: `fecha` no es clave porque varios sismos ocurren el mismo día (**11 832** fechas repetidas en los datos)                                                           |
| `fact_impacto_sismos_imputed` | sin llave primaria declarada; grano = un renglón por (sismo, entidad) | `{id_sismo, id_zonas} → medidas`; `id_sismo → id_tiempo`; `id_zonas → id_economia` | **1FN** (viola 2FN) si la clave es el grano | `id_tiempo` depende solo de `id_sismo` y `id_economia` solo de `id_zonas`: dependencias **parciales** de una clave compuesta                                                                                                              |

Todas están en **1FN** (valores atómicos). Ninguna dimensión tiene dependencias parciales (su clave es un solo atributo, así que 2FN se cumple por construcción);
lo que saca de 3FN a `dim_zonas`, `dim_sismos` y `dim_tiempo` son las dependencias de la última columna de la tabla (`dim_economia` está en BCNF). La tabla de hechos es distinta: sus llaves foráneas a las dimensiones
dependen de una parte de la clave, y esa «violación» es la forma de un esquema en estrella.

## Qué gana el almacén al conservar esas dependencias

* **Lecturas sin reuniones.** Con `anio`, `mes` y `trimestre` ya en `dim_tiempo`, filtrar «sismos de 2017» no calcula nada por renglón (`EXTRACT(YEAR FROM fecha)`) y puede usar un índice; con `nom_ent` o `nombre_estado` ya dentro de la dimensión, las consultas del panel (agrupar por entidad o estado) evitan una reunión con una tabla de catálogo. El álgebra de Q2 y Q3 del ejercicio 2.3 usa justo esas columnas.
* **Simplicidad para el consumidor.** Una consulta típica une el hecho con dos o tres dimensiones y listo (estrella); normalizar a 3FN convertiría cada dimensión en una cadena de catálogos (zona → entidad, sismo → estado, tiempo → mes → trimestre) y multiplicaría las reuniones.
* **Sin costo de actualización.** El almacén se carga por lotes (ETL) y casi no se modifica: las anomalías de actualización, que son el motivo de normalizar, casi no ocurren, mientras que las lecturas son el uso principal.

## Cuándo conviene desnormalizar y qué vigilar en el proyecto propio

**Conviene** cuando la carga es de lectura masiva y analítica, los datos casi no cambian, las reuniones dominan el costo de las consultas, y existe una fuente normalizada de la que se pueda reconstruir todo. **No conviene** en una base transaccional con escrituras frecuentes, como el registro de estudiantes y solicitudes del proyecto propio.

Si el proyecto propio desnormalizara (por ejemplo, la tabla plana `norm_demo.solicitud_plana` de la migración 004 para un reporte administrativo), tendría que vigilar:

1. **Anomalías de actualización**: cambiar el nombre de una selección en un renglón y no en los otros 34 deja datos contradictorios (se demuestra en `evidencias/anomalias.txt`). La solución es no editar la copia plana a mano.
2. **Una sola fuente de verdad**: las tablas normalizadas siguen siendo las que se escriben; la plana se recalcula (vista materializada o carga programada).
3. **Datos derivados que pueden quedar viejos** (como `pobtot` en el almacén o `resultado` de la beca en el proyecto propio): o se calculan con una función/columna generada, o una regla (`CHECK`, disparador) debe impedir que difieran. Es lo que se hizo con `resultado` en la migración 003.
4. **Más espacio y escrituras más lentas** por la redundancia, y **pruebas de consistencia** después de cada carga (las consultas de `scripts/verificar-dependencias.sql` sirven para eso).
