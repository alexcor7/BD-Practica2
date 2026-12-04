# Integridad referencial en el almacén asignado — Sismos (Práctica 5, ejercicio 2.5)


> **Alcance.** Este documento cubre el 2.5 sobre los datos que trae el propio fork.

## 1. Tabla de hechos, dimensiones y granularidad

| Tabla | Papel | Renglones |
|---|---|---|
| `fact_impacto_sismos_imputed` | **Hechos** | 196 576 |
| `dim_sismos` | Dimensión: el evento | 319 592 |
| `dim_tiempo` | Dimensión: fecha y hora | 319 592 |
| `dim_zonas` | Dimensión: entidad federativa y su población | 32 |
| `dim_economia` | Dimensión: perfil económico de la entidad | 32 |

**Granularidad.** Un renglón de hechos es **el impacto de un sismo en una entidad federativa**, con su perfil económico y su instante. La consulta lo confirma: cada `id_sismo` aparece **exactamente una vez** (196 576 sismos con un renglón, ninguno con más). Hay además **123 016 sismos sin renglón de hechos** (38.5 %): son los sismos sin estado asignado (en `dim_sismos`, 115 897 tienen `estado` vacío), de los que no se calculó impacto.

## 2. ¿Declara el esquema las claves foráneas?

Sí, **las cuatro** entre hechos y dimensiones: `id_sismo → dim_sismos`, `id_zonas → dim_zonas`, `id_economia → dim_economia`, `id_tiempo → dim_tiempo`; cada dimensión tiene su PK. **No tiene** PK en la tabla de hechos.

**Hechos que apuntan a dimensiones inexistentes** (consulta con `NOT EXISTS`):

| sin_sismo | sin_zona | sin_economia | sin_tiempo |
|---|---|---|---|
| 0 | 0 | 0 | 0 |

(Es lo esperado: las FK declaradas hacen imposible el huérfano; la consulta lo confirma.)

## 3. Lo que falta declarar, probado en una copia

Las relaciones *ocurre en* (SISMO–TIEMPO) y *posee* (ENTIDAD–PERFIL) del EER de la Práctica 2 no están como FK. Se probaron en una transacción que se revierte:

| Propuesta | ¿Los datos la cumplen? | Hallazgo |
|---|---|---|
| `PRIMARY KEY (id_sismo, id_zonas, id_economia, id_tiempo)` en hechos | **Sí**: 0 grupos repetidos | Es la clave que la Regla 7 exigía; se puede declarar sin limpiar nada |
| `UNIQUE (id_sismo)` en hechos | Sí: 0 sismos con más de un hecho | Confirma la granularidad |
| `FOREIGN KEY dim_sismos (id_sismo) → dim_tiempo (id_tiempo)` (*ocurre en*) | **Sí**, se agregó sin error | En los 196 576 hechos `id_sismo = id_tiempo`: el vínculo existe por convención de identificadores |
| `UNIQUE (entidad)` en `dim_zonas` | Sí: 0 repetidos | La clave natural de la entidad no estaba protegida |
| `CHECK (poblacion_afectada >= 0)` | Sí | |
| *posee* (ENTIDAD–PERFIL) como FK | **No se puede declarar**: `dim_economia` no tiene columna con la clave de entidad (su `entidad` no es el código INEGI) | Se comprobó que los hechos son coherentes: en los 196 576 renglones, `dim_zonas.nom_ent = dim_economia.nombre_entidad`. Pero los `id` de ambas dimensiones no coinciden por posición (p. ej. `id = 6` es Chiapas en zonas y Ciudad de México en economía), por lo que unir por `id_zonas = id_economia` daría entidades equivocadas |

Además, 115 897 de 319 592 sismos (36.3 %) no tienen `estado`: una FK `NOT NULL` de sismo a entidad no se podría declarar con estos datos sin limpiarlos primero.

## 4. Por qué un almacén omite a veces las claves foráneas, y el riesgo

**Por qué se omiten a propósito:**

- *Carga masiva más rápida.* Cada FK obliga a verificar el padre por cada renglón insertado; en cargas de cientos de miles de renglones (aquí 196 576 hechos y 319 592 sismos) se nota.
- *Orden de carga libre.* Sin FK los archivos se cargan en cualquier orden y en paralelo; con FK, las dimensiones deben ir primero (ver `pruebas-referenciales.md`, sección 3).
- *Los datos de origen son sucios.* Un catálogo de sismos real trae renglones sin estado o con claves que no existen en la dimensión; con FK la carga completa falla por un renglón.
- *El almacén es de solo lectura* después de cargar: se supone que el proceso de carga (ETL) ya garantizó la integridad.

**El riesgo.**<br> Si el proceso de carga falla en silencio, nadie lo detecta: aparecen hechos huérfanos que desaparecen de los JOIN internos y **subestiman las sumas** sin error alguno; hechos duplicados (sin PK) que las **duplican**; y claves que "parecen" iguales pero apuntan a otra entidad (como `id_zonas` frente a `id_economia`). La mitigación es la que se hizo aquí: comprobaciones periódicas con consultas (`checks-integridad.sql`) y declarar las claves en cuanto los datos lo permiten. En este almacén **sí se pueden declarar** casi todas las que faltan y los datos ya las cumplen, así que omitirlas ya no se justifica por el volumen.
