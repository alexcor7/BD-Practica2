# Ejercicio 1.7 — Proyecto Asignado: Sus Datos y Sus Dominios

**Sistema:** *Seismic-Data-Visualization-System* (Almacén de datos sísmicos, PostgreSQL 17)  
**Contenedor / Base de datos:** `seismic-data-visualization-system-db-1` / `datawarehouse`

---

## 1. Fuente de Datos Oficial (APA 7.ª Edición)

* Servicio Sismológico Nacional (SSN). (2026). *Catálogo de sismos de la República Mexicana* [Conjunto de datos]. Instituto de Geofísica, Universidad Nacional Autónoma de México (UNAM). http://www2.ssn.unam.mx:8080/catalogo/
  * **Condiciones de uso:** Datos públicos de consulta abierta con atribución obligatoria (*"Información proporcionada por el Servicio Sismológico Nacional (UNAM)"*).
  * **Corte descargado:** Filtro "todas", periodo 1900-01-01 al 2024-12-31 (**327 353 eventos**).

---

## 2. Carga de Datos (Cumplimiento Ejercicio 1.4)

| Requisito | Cómo se cumple |
| :--- | :--- |
| **Repetible** | `ssn_catalogo` define la llave natural `(fecha_utc, hora_utc, latitud, longitud)` y utiliza `ON CONFLICT DO NOTHING`. Comprobado con el catálogo completo: la 1.ª carga insertó **309 703** registros (con 1 duplicado interno) y la 2.ª carga insertó **0** sin errores. |
| **Todo o nada** | Ejecución en una sola transacción con `ON_ERROR_STOP`. En modo estricto (por defecto), un renglón inválido cancela y revierte toda la operación (0 filas cargadas). Con `tolerar`, se cargan los válidos y los inválidos se registran en `ssn_rechazo` con su motivo (**17 649** renglones con magnitud no numérica). |
| **Rol de aplicación** | Se conecta como `app_sismos`, que solo posee permisos `SELECT` e `INSERT` sobre las tablas destino (comprobado mediante intento de `DELETE` → *permission denied*). |
| **Sin credenciales** | Las claves y parámetros de conexión se pasan mediante variables de entorno (`SSN_APP_PASSWORD`, `SSN_CONTENEDOR`, `SSN_DB`). |

El proceso ignora sin error las 12 líneas de metadatos, encabezado y pie del archivo del SSN.

```bash
# Desde practicas/practica4/proyecto-asignado/ssn en Git Bash (con el contenedor activo)
export SSN_APP_PASSWORD='una-clave-tuya'
MSYS_NO_PATHCONV=1 ./preparar.sh
MSYS_NO_PATHCONV=1 ./cargar_ssn.sh muestra/catalogo_real.csv tolerar
MSYS_NO_PATHCONV=1 ./probar_restricciones.sh
MSYS_NO_PATHCONV=1 ./comparar.sh
```

**Nota sobre autenticación en Docker Compose:** El `docker-compose.yml` original define `POSTGRES_HOST_AUTH_METHOD=trust` para conexiones locales; sin embargo, los privilegios a nivel de objeto (`SELECT`/`INSERT` únicamente para `app_sismos`) sí son aplicados por el motor, como se verificó al rechazar sentencias `DELETE`.

## 3. Comparación con el Artículo Base

Al contrastar lo reportado en el artículo (*"más de 300 000 sismos desde 1900"*), el almacén precargado del *fork* (**319 592 eventos**, del `1900-01-20` al `2025-04-03`, de los cuales `196 576` tienen hechos de impacto y `123 016` no) y la descarga completa del SSN (**327 353 eventos**, 1900–2024), se observa el siguiente comportamiento:

| **Causa analizada** | **Resultado verificado en ssn/sql/03_comparacion.sql** |
| ----------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Periodo de corte** | El almacén llega a abril de 2025 (`319 592` eventos); nuestra descarga cierra en `2025-01-01` UTC (`309 703` eventos válidos cargados); el artículo es anterior (de ahí *"más de 300 000"*). |
| **Corte y limpieza del ETL** | Del catálogo crudo del SSN, **17 649** registros tienen magnitud no numérica (`"no calculable"`) y fueron separados en `ssn_rechazo`. Entre los `309 703` válidos hay **0** sin magnitud, **0** sin profundidad y **0** fuera de región (`309 700` revisados y `3` verificados). |
| **Actualización histórica del SSN** | Existen **74 407** eventos en `ssn_catalogo` sin coincidencia exacta `(fecha_utc, hora_utc)` en el almacén, lo que demuestra que el SSN recalcula parámetros de origen y añade sismos tras revisiones posteriores. |

> **Resultados obtenidos del catálogo real (`ssn/salida_comparacion.txt`):**
>
> Cargados: **309 703** · Rechazados: **17 649** (magnitud no numérica) · Sin magnitud (en cargados): **0** · Fuera de región: **0** · SSN sin par en almacén: **74 407**
>
> **Causa principal:** **Filtrado de eventos sin magnitud calculable (`17 649`) en el ETL, diferencia en la fecha de corte (`2024` vs `abril 2025`) y recalibración continua de tiempos/epicentros por parte del SSN (`74 407` eventos sin par exacto).**

## 4. Auditoría y Prueba de Restricciones de Dominio

El almacén original cuenta únicamente con 4 llaves primarias y 4 foráneas, careciendo de restricciones `CHECK` de dominio. Sobre una copia aislada (`dw_restricciones`), se probaron tres nuevas reglas (`ssn/sql/02_restricciones_propuestas.sql`, salida en `ssn/salida_restricciones.txt`) contra los **319 592 sismos reales** del almacén:

| **#** | **Restricción propuesta** | **Tabla** | **Renglones reales que la violan** |
| ----- | -------------------------------------------------------------------------------------------------------------------- | ------------ | ---------------------------------- |
| **1** | `CHECK (magnitud BETWEEN 0 AND 10)` *(rango real: 0.3 – 8.2)* | `dim_sismos` | **0** |
| **2** | `CHECK (profundidad >= 0)` *(máx. real: 338 km)* | `dim_sismos` | **0** |
| **3** | `CHECK (latitud BETWEEN 5 AND 40 AND longitud BETWEEN -125 AND -80)` *(real: lat 10.27–38.09, lon −120.60 – −85.55)* | `dim_sismos` | **0** |
| **+** | `NOT NULL` en `magnitud`, `latitud`, `longitud` y `profundidad` | `dim_sismos` | **0** |

Las restricciones se aplicaron sin error sobre el almacén y todas las pruebas negativas (`magnitud = 11.5`, `profundidad = -3`, coordenadas `60, 100` y `magnitud = NULL`) fueron rechazadas por PostgreSQL (`ERROR: new row for relation "dim_sismos" violates check constraint` / `null value in column "magnitud"`).

### Propuestas descartadas por los datos reales

- **Caja geográfica estricta de México (`latitud BETWEEN 14 AND 33 AND longitud BETWEEN -119 AND -86`):** **4 089 sismos reales violan esta regla** (sismos en zonas fronterizas con EE. UU., Centroamérica y mar patrimonial), por lo que se adoptó el rango ampliado.
- **Unicidad temporal (`UNIQUE (fecha, hora_utc)` en `dim_tiempo`):** Se encontraron **142 pares de sismos distintos ocurridos en el mismo segundo**, demostrando que la marca de tiempo no puede ser llave única sin incluir las coordenadas del epicentro.
- **Reglas adicionales cumplidas al 100% (candidatas válidas):** `pobtot = pobfem + pobmas` en `dim_zonas`; coherencia de `trimestre`, `anio`, `mes` y `dia` respecto a `fecha` en `dim_tiempo`; y `poblacion_afectada >= 0` e `impacto_economico >= 0` en la tabla de hechos.