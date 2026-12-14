# Permisos (Ejercicio 4.4) · matriz actualizada de la Práctica 4

Roles de la P4: `rol_app` (usuario `app_deportes`), `rol_consulta` (`consulta_deportes`), `rol_admin` (`admin_deportes`). Migración: `migraciones/013-permisos.sql`. Pruebas: `pruebas/40-permisos.sh` (salida real en `evidencias/permisos.txt`).

## Qué cambió respecto a la Práctica 4

1. **`rol_app` ya no escribe directamente en las solicitudes.** Se le retiró INSERT/UPDATE/DELETE sobre `solicitud_justificante` y `solicitud_justificante_dato`. Ahora solo puede hacerlo **llamando** a los procedimientos (`EXECUTE`), que validan y son atómicos. Ahí la política de seguridad es "nadie escribe por fuera de las reglas".
2. **`SECURITY DEFINER`**: los procedimientos corren con los permisos de su dueño (quien migró), no con los de quien llama, así que `rol_app` no necesita permisos sobre las tablas. Todos fijan `SET search_path = public, pg_temp` para que nadie pueda suplantar una tabla con un esquema propio. Prueba: el mismo procedimiento *sin* `SECURITY DEFINER` falla con `permission denied for table solicitud_justificante_dato` cuando lo llama `app_deportes`.
3. **`REVOKE EXECUTE … FROM PUBLIC`** en cada procedimiento (por omisión PostgreSQL permite ejecutar a todos) y GRANT explícito. `sp_abrir_evaluacion_beca` (cierre de semestre) solo lo ejecuta `rol_admin`.
4. **`rol_consulta` ya no lee `estudiante`** (tiene nss, teléfono y correo); lee `v_estudiante_publico` (sin esas columnas) y `v_solicitud_detalle`. Prueba: `consulta_deportes` no puede `SELECT nss FROM estudiante` ni leer la vista original.
5. **Bitácora**: `bitacora_cambio` solo la lee `rol_admin`; nadie la escribe a mano (solo el disparador `SECURITY DEFINER`).

## Matriz resultante (sacada de `has_table_privilege` sobre la base reconstruida)

| Objeto | Tipo | rol_consulta | rol_app | rol_admin |
|---|---|---|---|---|
| `evaluacion_beca` | vista | SELECT | SELECT, INSERT, UPDATE | SELECT, INSERT, UPDATE, DELETE |
| `solicitud_justificante` | vista | SELECT | SELECT | SELECT, INSERT, UPDATE, DELETE |
| `v_documento_estado` | vista | SELECT | SELECT, INSERT | SELECT, INSERT, UPDATE, DELETE |
| `v_estudiante_activo` | vista | — | SELECT, INSERT | SELECT, INSERT, UPDATE, DELETE |
| `v_estudiante_contacto` | vista | — | SELECT | SELECT |
| `v_estudiante_publico` | vista | SELECT | SELECT | SELECT |
| `v_solicitud_detalle` | vista | SELECT | SELECT | SELECT |
| `actividad_deportiva` | tabla | SELECT | SELECT, INSERT, UPDATE | SELECT, INSERT, UPDATE, DELETE |
| `autorizacion` | tabla | SELECT | SELECT, INSERT, UPDATE | SELECT, INSERT, UPDATE, DELETE |
| `autorizacion_archivada` | tabla | — | — | SELECT, INSERT, UPDATE, DELETE |
| `bitacora_cambio` | tabla | — | — | SELECT |
| `deporte` | tabla | SELECT | SELECT, INSERT | SELECT, INSERT, UPDATE, DELETE |
| `documento_medico` | tabla | SELECT | SELECT, INSERT, UPDATE, DELETE | SELECT, INSERT, UPDATE, DELETE |
| `entrenador` | tabla | SELECT | SELECT, INSERT | SELECT, INSERT, UPDATE, DELETE |
| `estudiante` | tabla | — | SELECT, INSERT | SELECT, INSERT, UPDATE, DELETE |
| `estudiante_telefono_emergencia` | tabla | SELECT | SELECT, INSERT, DELETE | SELECT, INSERT, UPDATE, DELETE |
| `evaluacion_beca_dato` | tabla | SELECT | SELECT, INSERT, UPDATE | SELECT, INSERT, UPDATE, DELETE |
| `gestor_deportivo` | tabla | SELECT | SELECT, INSERT | SELECT, INSERT, UPDATE, DELETE |
| `justificante` | tabla | SELECT | SELECT, INSERT, UPDATE, DELETE | SELECT, INSERT, UPDATE, DELETE |
| `justificante_archivado` | tabla | — | — | SELECT, INSERT, UPDATE, DELETE |
| `lote_archivo` | tabla | — | — | SELECT, INSERT, UPDATE, DELETE |
| `personal_deportivo` | tabla | SELECT | SELECT, INSERT | SELECT, INSERT, UPDATE, DELETE |
| `seleccion` | tabla | SELECT | SELECT, INSERT | SELECT, INSERT, UPDATE, DELETE |
| `seleccion_resumen` | tabla | SELECT | SELECT | SELECT |
| `solicitud_archivada` | tabla | — | — | SELECT, INSERT, UPDATE, DELETE |
| `solicitud_justificante_dato` | tabla | SELECT | SELECT | SELECT, INSERT, UPDATE, DELETE |

| Procedimiento | Pueden ejecutarlo | SECURITY DEFINER |
|---|---|---|
| `sp_abrir_evaluacion_beca` | rol_admin | sí |
| `sp_cancelar_solicitud` | rol_app, rol_admin | sí |
| `sp_registrar_solicitud` | rol_app, rol_admin | sí |
| `sp_resolver_solicitud` | rol_app, rol_admin | sí |

Límite honesto: `personal_deportivo` (teléfono, correo), `estudiante_telefono_emergencia` y `documento_medico` siguen siendo legibles por `rol_consulta` como en la P4; proteger esas columnas con otras vistas queda fuera de esta práctica.

## ⚠ Antes de aplicar la migración 013 en Neon / Render
La aplicación PHP de la práctica 5 (`app/web/api/solicitar.php`) hace un `INSERT` directo como `rol_app`; con la 013 eso se **niega**. Hay que cambiarla por la llamada al procedimiento:
```php
$st = $pdo->prepare('CALL sp_registrar_solicitud(:boleta, :actividad::smallint, :motivo, NULL)');
$st->execute([':boleta' => $boleta, ':actividad' => $numActividad, ':motivo' => $motivo]);
$idSolicitud = $st->fetch(PDO::FETCH_ASSOC)['p_id_solicitud'];
```
Los errores del procedimiento usan los mismos SQLSTATE que ya manejaba la app (23505, 23503, 23514, P0002). Esto no se probó contra la app desplegada.
