# Usuarios y permisos — proyecto propio (Práctica 4, ejercicio 1.6)

Script: `permisos/roles.sql` (se aplica con `permisos/aplicar-roles.sh`). Pruebas: `permisos/pruebas-permisos.sh` → `evidencias/05-pruebas-permisos.txt`.

## Roles y para qué existen

Cada rol tiene dos niveles: un **rol de grupo** sin login que lleva los permisos, y un **usuario** con login que es miembro del rol. Así, cambiar permisos es tocar un solo lugar.

| Rol de grupo   | Usuario             | Para qué existe                                                                                                                          |
| -------------- | ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| `rol_app`      | `app_deportes`      | La aplicación de gestión deportiva y el script de carga. Lee todo, inserta, actualiza lo que cambia a diario y borra solo lo transitorio |
| `rol_consulta` | `consulta_deportes` | Reportes y tableros: solo lectura                                                                                                        |
| `rol_admin`    | `admin_deportes`    | Administración: DDL, migraciones y mantenimiento                                                                                         |

**Contraseñas.** Llegan por variables de entorno (`APP_PW`, `CONSULTA_PW`, `ADMIN_PW`) y `roles.sql` las recibe como variables de psql; no están en el repositorio.

## Mínimo privilegio, decisión por decisión

- **`rol_app` no borra estudiantes ni catálogos.** Un estudiante no se borra: se da de baja con `UPDATE ... SET fecha_baja` (esa columna sí se le permite actualizar). Borrar al estudiante arrastraría con CASCADE sus documentos, evaluaciones, teléfonos de emergencia y solicitudes (con sus firmas).
- **Las firmas (`autorizacion`) se insertan y se actualizan, no se borran** desde la aplicación: desaparecen solo con su solicitud (CASCADE). `estudiante_telefono_emergencia` sí admite DELETE porque el estudiante puede cambiar de contacto.
- **`rol_app` solo actualiza columnas concretas** de `estudiante` (teléfonos, correo, promedio, adeudos, selección, baja) y de `seleccion` (estado). La clave `boleta` no se puede modificar desde la aplicación.
- **`rol_app` puede insertar en los catálogos** (deporte, personal, entrenador…) porque el script de carga —que debe conectarse con este rol— los llena; no puede actualizarlos ni borrarlos.
- **`rol_app` y `rol_admin` tienen TEMPORARY** en la base (el script usa tablas temporales de paso); `rol_consulta` no. Se quitó todo a PUBLIC (`REVOKE ALL ON DATABASE ... FROM PUBLIC`).
- **Nadie salvo `rol_admin` tiene CREATE** en el esquema.

## Pruebas (una permitida y una negada por rol)

Salida completa en `evidencias/pruebas-permisos.jpg`.

| Rol               | Operación                                                  | Resultado                                                    |
| ----------------- | ---------------------------------------------------------- | ------------------------------------------------------------ |
| app_deportes      | INSERT en `documento_medico` (en transacción con ROLLBACK) | **Permitida** · `INSERT 0 1`                                 |
| app_deportes      | UPDATE de `adeudos` en estudiante                          | **Permitida** · `UPDATE 1`                                   |
| app_deportes      | `DELETE FROM estudiante`                                   | **Negada** · `ERROR: permission denied for table estudiante` |
| app_deportes      | `UPDATE estudiante SET boleta = ...`                       | **Negada** · `permission denied for table estudiante`        |
| app_deportes      | `CREATE TABLE intruso (id int)`                            | **Negada** · `permission denied for schema public`           |
| consulta_deportes | `SELECT count(*) FROM estudiante`                          | **Permitida** · 320                                          |
| consulta_deportes | `INSERT INTO deporte ...`                                  | **Negada** · `permission denied for table deporte`           |
| consulta_deportes | `UPDATE estudiante SET promedio = 10`                      | **Negada** · `permission denied for table estudiante`        |
| admin_deportes    | `CREATE TABLE` + `DROP TABLE`                              | **Permitida**                                                |
| admin_deportes    | `DELETE FROM justificante WHERE ...` (con ROLLBACK)        | **Permitida** · `DELETE 1`                                   |

La carga completa con el rol de la aplicación está en `evidencias/04-carga-con-rol-app.txt`.

### REVOKE

1. `REVOKE INSERT ON documento_medico FROM rol_app;` → `REVOKE`
2. `app_deportes` intenta el mismo INSERT → **`ERROR: permission denied for table documento_medico`**
3. `GRANT INSERT ON documento_medico TO rol_app;` → el INSERT vuelve a funcionar (`INSERT 0 1`).

## Matriz de permisos (generada del catálogo con `has_table_privilege`)

| Tabla                          | rol_consulta | rol_app                          | rol_admin                      |
| ------------------------------ | ------------ | -------------------------------- | ------------------------------ |
| autorizacion                   | SELECT       | SELECT, INSERT, UPDATE           | SELECT, INSERT, UPDATE, DELETE |
| actividad_deportiva            | SELECT       | SELECT, INSERT, UPDATE           | SELECT, INSERT, UPDATE, DELETE |
| deporte                        | SELECT       | SELECT, INSERT                   | SELECT, INSERT, UPDATE, DELETE |
| documento_medico               | SELECT       | SELECT, INSERT, UPDATE, DELETE   | SELECT, INSERT, UPDATE, DELETE |
| entrenador                     | SELECT       | SELECT, INSERT                   | SELECT, INSERT, UPDATE, DELETE |
| estudiante                     | SELECT       | SELECT, INSERT, UPDATE(columnas) | SELECT, INSERT, UPDATE, DELETE |
| estudiante_telefono_emergencia | SELECT       | SELECT, INSERT, DELETE           | SELECT, INSERT, UPDATE, DELETE |
| evaluacion_beca                | SELECT       | SELECT, INSERT, UPDATE           | SELECT, INSERT, UPDATE, DELETE |
| gestor_deportivo               | SELECT       | SELECT, INSERT                   | SELECT, INSERT, UPDATE, DELETE |
| justificante                   | SELECT       | SELECT, INSERT, UPDATE, DELETE   | SELECT, INSERT, UPDATE, DELETE |
| personal_deportivo             | SELECT       | SELECT, INSERT                   | SELECT, INSERT, UPDATE, DELETE |
| seleccion                      | SELECT       | SELECT, INSERT, UPDATE(columnas) | SELECT, INSERT, UPDATE, DELETE |
| solicitud_justificante         | SELECT       | SELECT, INSERT, UPDATE, DELETE   | SELECT, INSERT, UPDATE, DELETE |

`UPDATE(columnas)`: solo `estudiante (telefono, correo, promedio, adeudos, id_seleccion, fecha_baja)` y `seleccion (estado)`. Las vistas `v_documento_estado` y `v_estudiante_activo` entran en la concesión sobre todas las tablas del esquema (`rol_consulta` solo las lee).
