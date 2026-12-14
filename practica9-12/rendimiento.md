# Rendimiento (Ejercicio 3.3)

Script: `rendimiento/medir.sh` (salida completa y planes en `evidencias/rendimiento-medir.txt`). PostgreSQL 16.15 en la máquina de pruebas (no es la de Neon: los milisegundos cambian, las proporciones no).

**Datos:** tabla `bench.asistencia` con **300 000 renglones** (≥ 100 000) generados con los estudiantes y actividades reales (274 estudiantes distintos, 2026-08 a 2028-02), `setseed(0.42)` para que sea reproducible. 22 MB.

**Consulta:** asistencias y presentes de un estudiante en un periodo (`boleta = … AND fecha BETWEEN …`, devuelve 200 / 165).

| | Operador del plan | Tiempo (3 ejecuciones) |
|---|---|---|
| Antes (tras `ANALYZE`) | **Parallel Seq Scan** | 11.4 / 11.1 / 11.3 ms |
| Después de `CREATE INDEX ix_asistencia_boleta_fecha (boleta, fecha)` + `ANALYZE` | **Index Scan** | 0.164 / 0.095 / 0.099 ms |

Cambió de recorrer toda la tabla (149 900 renglones descartados por trabajador) a un Index Scan; factor ≈ **117×** (11.1 ms / 0.095 ms, con las ejecuciones calientes). Se corrió `ANALYZE` antes de medir para que el planificador tuviera estadísticas.

## Consultas que NO usan el índice
| Caso | Por qué no | Plan | ms |
|---|---|---|---|
| 4a · rango de `fecha` sin acotar `boleta` | el índice está ordenado primero por boleta | Seq Scan | ≈ 16 |
| 4b · `right(boleta, 4) = …` | función sobre la columna indexada | Seq Scan | ≈ 16.7 |
| 4c · `boleta LIKE '%…'` | comodín al inicio | Seq Scan | ≈ 12.3 |
| 4d · igualdad solo en `fecha` (caso intermedio) | usa el índice completo, recorriéndolo entero | Index Scan | ≈ 2.7 |

## Costo del índice
- Tamaño: tabla 22 MB; índice **6 048 kB = 27 %** de la tabla.
- Inserción de 100 000 renglones: **118 / 107 ms sin índice** vs **227 / 228 ms con índice** → ≈ **2.1×** más lento. Un índice acelera lecturas y encarece escrituras y espacio: conviene si se lee mucho más de lo que se escribe.
- El costo de los disparadores en cargas masivas está en `disparadores.md`.
