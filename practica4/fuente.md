# Fuente de los datos — proyecto propio (Práctica 4, ejercicio 1.3)

## Conclusión

**No se encontró un conjunto de datos publicado** para este dominio, por lo que los datos son **sintéticos**, generados con `poblar/generar_datos.py`. Los CSV de `datos/` son sintéticos y ningún renglón corresponde a una persona real.

## Dónde se buscó y con qué términos

Búsquedas web realizadas el 16 de noviembre de 2026:

| # | Términos | Qué apareció | Por qué no sirve |
|---|---|---|---|
| 1 | "datos abiertos justificantes deportivos selecciones deportivas estudiantes IPN base de datos conjunto de datos" | Informes de labores y transparencia del IPN, convocatorias de eventos deportivos interpolitécnicos y gacetas (PDF en ipn.mx), documentos de la Dirección de Actividades Deportivas | Son documentos con cifras agregadas y reglas de participación; ninguno es una tabla con renglones de estudiantes, solicitudes o justificantes |
| 2 | "datos abiertos México deporte escolar estudiantes becas deportivas dataset datos.gob.mx" | Convocatorias de becas deportivas (IPN, UNAM, gobiernos estatales), matrices de indicadores de la SEP, reglas de operación de programas | Convocatorias y reglas, no conjuntos de datos descargables a nivel de registro |

Las coincidencias se juzgaron por título, tipo de documento y descripción del resultado; no se abrieron todos los PDF. Los portales de datos abiertos (datos.gob.mx, datos.cdmx.gob.mx, INEGI) no pudieron consultarse directamente desde el entorno de trabajo del asistente (el acceso HTTP desde la terminal está restringido), por lo que **esta búsqueda queda pendiente de que el equipo repita la consulta en esos portales antes de entregar**.

**Por qué es razonable concluir que no hay datos publicados.** Los datos del dominio (qué estudiante pidió justificante para qué actividad, su promedio, su NSS, sus documentos médicos) son datos personales y académicos de un plantel; una institución no los publica a nivel de renglón. Lo que se publica es agregado (número de deportistas, medallas, becas otorgadas).

## Cómo se generaron

- Semilla fija (`random.seed(2026)`): la misma ejecución produce los mismos archivos.
- Biblioteca estándar de Python; sin dependencias.
- Nombres: combinación al azar de 40 nombres y 40 apellidos frecuentes en México. Los correos se derivan de la boleta (`<boleta>@alumno.ipn.mx`) y del nombre (`@ipn.mx`) y son ficticios.
- Los valores respetan las restricciones y varían lo suficiente para que las consultas devuelvan algo interesante.

| Tabla | Renglones | Cómo se generan |
|---|---|---|
| deporte | 12 | Lista fija de 12 deportes |
| personal_deportivo | 20 | 16 entrenadores + 4 gestores; correo único |
| entrenador / gestor_deportivo | 16 / 4 | Subtipos del personal |
| seleccion | 14 | 7 deportes × 2 ramas, un entrenador distinto por selección; 13 activas y 1 inactiva |
| estudiante | 320 | Boletas únicas (año de ingreso 2022–2025); carrera 55 % ISC, 30 % IIA, 15 % LCD; promedio ~ N(8.1; 1.0) acotado a 5.0–10; adeudos 55 % 0, 22 % 1, 12 % 2, 7 % 3, 4 % 4; todos pertenecen a una selección y todos tienen NSS (único) |
| estudiante_telefono_emergencia | 545 | 1 a 3 teléfonos de emergencia por estudiante, distintos entre sí y del propio |
| documento_medico | 538 | 1 o 2 por estudiante; emitido en los últimos 700 días, vigencia de 365 días (algunos ya vencidos, otros por vencer) |
| actividad_deportiva | 252 | 18 por selección entre agosto y diciembre de 2026; 60 % entrenamientos, 22 % partidos, 13 % competencias |
| evaluacion_beca | 534 | 1 o 2 por estudiante; el resultado se calcula con la regla de la beca |
| solicitud_justificante | 600 | Sobre actividades de la selección del estudiante; 326 autorizadas, 97 rechazadas, 177 pendientes |
| autorizacion | 883 | Las firmas: la autorizada lleva las dos (entrenador de la selección y gestor), la rechazada al menos una "rechazada", la pendiente cero o una "autorizada" |
| justificante | 326 | Uno por cada solicitud autorizada; 24 cancelados |

## Tabla de correspondencia

Como los datos se generan para el esquema, la correspondencia es uno a uno: cada columna de cada CSV recibe la columna del mismo nombre en la tabla del mismo nombre (`datos/<tabla>.csv` → `<tabla>`). Dos excepciones:

| Columna | Tratamiento |
|---|---|
| `estudiante.fecha_registro`, `estudiante.fecha_baja` | No vienen en el CSV: toman su DEFAULT (`now()`) y NULL |
| Claves sustitutas (`id_deporte`, `id_personal`, `id_seleccion`, `id_solicitud`, `id_justificante`) | Vienen en el CSV para que las FK entre archivos coincidan; se cargan con `OVERRIDING SYSTEM VALUE` y las secuencias se realinean con `setval` |

## Qué venía mal

No aplica a datos reales. Lo que sí se hizo:

| Problema posible | Decisión |
|---|---|
| NSS repetidos al generar al azar | El generador los detecta y vuelve a sortear (columna UNIQUE y NOT NULL) |
| Contacto de emergencia igual al teléfono propio | El generador vuelve a sortear hasta que sean distintos (disparador `trg_telemerg_distinto`) |
| Firmas inconsistentes con el estado de la solicitud | El generador decide primero el estado y de ahí deriva las firmas y la fecha de respuesta (la de la última firma); el disparador diferido `trg_solicitud_firmas` lo verifica al COMMIT |
| Fecha de respuesta anterior a la de solicitud | Se acota con `max(...)` al generar (regla `ck_solicitud_fechas`) |
| Renglones rechazados por las restricciones | **Ninguno** en la carga final: 0 rechazados en las 13 tablas. Para probar el comportamiento ante un renglón inválido se hizo la prueba de `evidencias/02-carga-todo-o-nada.txt`, con un promedio de 11.50 inyectado a propósito: el gestor lo rechazó y la carga se revirtió completa |

Como los errores en datos reales casi siempre son del dato y no de la restricción, la regla que se siguió es: el dato se corrige antes de cargar; la restricción solo se cambia (con una migración numerada) si la regla del dominio resulta mal planteada.

## Poblado de la base de datos

La base de datos se puebla en un solo paso mediante el script `poblar/poblar.sh`, el cual genera los datos sintéticos (si no existen), los transfiere al contenedor Docker y ejecuta la carga masiva transaccional (`carga.sql`).

### Requisitos
* Contenedor de PostgreSQL en ejecución (por defecto `BD-practica1`).
* Python 3 y terminal Bash (Git Bash en Windows, o terminal nativa en Linux/macOS).

### Comando de ejecución
Desde la carpeta `practica4/`, ejecutar:

```bash
PGDATABASE=practica4_5 PGUSER=postgres ./poblar/poblar.sh