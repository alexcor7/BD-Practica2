# Disparadores (Ejercicio 4.2) · proyecto propio (deportes)

Tres disparadores sobre el proyecto propio. Pruebas: `pruebas/20-disparadores.sql` (todo dentro de `BEGIN … ROLLBACK`; salida en `evidencias/disparadores.txt`).
Por qué no bastan `CHECK`/`UNIQUE`/`FK`: un `CHECK` solo ve **la fila que se inserta**; las tres reglas necesitan consultar **otras filas/tablas** (si el estudiante está de baja, quién hace el cambio, cuántos activos hay) o **escribir en otra tabla**, y eso solo lo hace un disparador. Un `FK` comprueba que el estudiante *exista*, no que esté *activo*.

## T1 · `trg_solicitud_estudiante_activo` (BEFORE INSERT, por fila) — migración 008
- **Regla:** un estudiante dado de baja (`fecha_baja` no nula) no puede abrir solicitudes; se rechaza con `check_violation` y un mensaje que dice la boleta y la fecha de baja.
- **Prueba positiva:** estudiante activo 2022630019 → la solicitud se registra. **Negativa:** estudiante dado de baja → `El estudiante 2022630019 está dado de baja desde 2026-11-01…`. Solo revisa INSERT (la solicitud anterior a la baja se puede seguir actualizando; también probado).
- **Nivel:** por fila, porque la regla depende de la boleta de cada fila. Es BEFORE porque debe impedir la escritura.
- **Qué pasaría con 100 000 activaciones:** una consulta por fila a `estudiante` por clave primaria (índice) → costo lineal y bajo.

## T2 · `trg_bitacora` (AFTER INSERT/UPDATE/DELETE, por fila) — migración 009
- **Regla:** cada cambio en `estudiante` y en `solicitud_justificante_dato` deja un renglón en `bitacora_cambio` (usuario, tabla, operación, clave, valores antes/después **solo de las columnas que cambiaron**). `nss`, `telefono` y `correo` se guardan como `***` para que la bitácora no filtre datos personales. Un UPDATE que no cambia nada no deja renglón.
- **Prueba:** 2 UPDATE con cambio → 2 renglones; el UPDATE sin cambio → ninguno; el usuario registrado es `app_deportes` (por `session_user`, no el dueño de la función `SECURITY DEFINER`).
- **Nivel:** por fila (cada fila tiene su "antes" y "después"). AFTER porque ya sabemos que el cambio se aceptó (si falla un CHECK, no queda bitácora).

## T3 · `trg_total_activos` (dato derivado) — migración 010
- **Regla:** `seleccion_resumen.total_activos` = número de estudiantes con `fecha_baja IS NULL` por selección, mantenido en alta, baja/reingreso, cambio de selección y borrado. Es una tabla aparte para no cambiar la forma de `seleccion` (que usa el grupo de RelaX).
- **Prueba:** descuadres al inicio 0; tras alta, cambio de selección (la de origen baja, la de destino sube), baja, reingreso y borrado: **0 descuadres** contra un `count(*)` real. Un UPDATE de `promedio` **no** activa el trigger. `fn_recalcular_total_activos()` detecta y corrige un renglón descuadrado a propósito.

## 100 000 activaciones (medido: `rendimiento/disparador-carga-masiva.sql`)
| Caso | 100 000 renglones | Factor |
|---|---|---|
| A · sin disparador | 112 ms | 1× |
| B · disparador por fila (bitácora) | 2 384 ms | 21× |
| B2 · mismo, con UPDATE | 3 908 ms | 35× |
| C · por sentencia con tabla de transición (`REFERENCING NEW TABLE`) | 512 ms | 4.6× |

Conclusión: el disparador por fila escala linealmente pero cuesta ~20× en cargas masivas; si la regla se puede expresar sobre el conjunto, uno **por sentencia** con tabla de transición hace una sola operación y cuesta ~5×. (Mediciones en PostgreSQL 16 de la máquina de pruebas; los números absolutos cambian en otra máquina, la proporción es lo que importa.)
