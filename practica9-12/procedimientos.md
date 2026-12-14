# Procedimientos almacenados (Ejercicio 4.3) · migración 011

Cuatro procedimientos `SECURITY DEFINER` (con `SET search_path = public, pg_temp`). Pruebas: `pruebas/30-procedimientos.sql` → `evidencias/procedimientos.txt`. Cada llamada va dentro de una transacción (un `CALL` es atómico: si algo falla, no queda nada a medias).

| Procedimiento | Tablas que toca | Validaciones |
|---|---|---|
| `sp_registrar_solicitud(boleta, num_actividad, motivo, INOUT id)` | estudiante, actividad_deportiva, solicitud_justificante_dato | estudiante existe y activo (P0002), actividad existe en su selección (23503), no repetida (23505), motivo ≥ 5 caracteres (23514) |
| `sp_resolver_solicitud(id, entrenador, res_ent, gestor, res_gestor, obs, fecha, vigencia_dias, INOUT estado_final)` | autorizacion (2 firmas), solicitud_justificante_dato, justificante | solicitud pendiente, la persona es del tipo correcto, resultados válidos; si ambos autorizan, emite el justificante |
| `sp_abrir_evaluacion_beca(fecha, INOUT evaluadas)` | estudiante → evaluacion_beca_dato | idempotente (`ON CONFLICT ON CONSTRAINT`) |
| `sp_cancelar_solicitud(id, boleta)` | solicitud (solo si pendiente y es suya) | |

## Llamadas reales (salida de la prueba)
**Exitosa** `sp_registrar_solicitud('2022630019', 1, …)` → id 609. Antes/después: `solicitudes=600 … → 601` (las demás tablas igual).
**Exitosa** `sp_resolver_solicitud` con dos firmas "autorizada": `autorizaciones 883 → 885`, `justificantes 326 → 327`, estado `autorizada`, justificante vigente 30 días. Con rechazo del gestor: `autorizaciones +2`, `justificantes` sin cambio, estado `rechazada`.
**Rechazadas** (cada una con conteos antes = después, "idénticos"): actividad inexistente `[23503]`, solicitud repetida `[23505]`, estudiante inexistente `[P0002]`, motivo corto `[23514]`, estudiante de baja `[P0002]`, solicitud ya resuelta `[23514]`, "entrenador" que es gestor `[23514]`, resultado inválido `[23514]`.
**Atomicidad:** una resolución con vigencia negativa falla en el **último** paso (`ck_justificante_fechas`) después de haber insertado las firmas; el `CALL` completo se deshace y no queda ninguna firma (prueba en `30-procedimientos.sql`).
