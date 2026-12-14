# Portabilidad (Ejercicio 2.3) · segundo gestor: SQLite

**Gestor elegido: SQLite 3.53.1** (módulo `sqlite3` de Python). No pude probar MySQL/MariaDB (no hay uno disponible en mi entorno); lo que digo de ellos abajo viene de conocimiento general y **no lo ejecuté**.

Archivos: `portabilidad/sqlite/esquema-sqlite.sql` (8 tablas traducidas a mano, con comentarios de cada cambio), `portabilidad/sqlite/consultas/*.sql` (6 consultas), `portabilidad/sqlite/probar.py` → salida real en `evidencias/portabilidad-sqlite.txt`.

## Resultado
- Esquema creado sin errores y datos cargados desde PostgreSQL: deporte 12, personal_deportivo 20, seleccion 14, estudiante 320, actividad_deportiva 252, solicitud_justificante 600, justificante 326, documento_medico 538 (iguales en ambos).
- Restricciones: la clave foránea inválida se rechaza (`FOREIGN KEY constraint failed`, requiere `PRAGMA foreign_keys=ON`) y el `CHECK` de la boleta con `GLOB` también.
- **Seis consultas** (03, 11, 16, 21, 24, 26 del equipo): mismas filas **y mismo orden** en ambos gestores (21, 161, 39, 14, 12 y 6 filas… véase evidencia).

## Qué hubo que cambiar
| PostgreSQL | SQLite |
|---|---|
| `DATE '2026-12-01'`, `CURRENT_DATE`, `date_trunc('month', f)`, `f::date` | fechas como texto ISO; `strftime('%Y-%m', f)`; sin `::` |
| `VARCHAR(10)` impone longitud | se ignora |
| tipos `DATE`, `NUMERIC(4,2)`, dominios | afinidad de tipos; el dominio se reemplaza por `CHECK` en cada tabla |
| `CREATE DOMAIN`, esquemas, `SERIAL/IDENTITY` | no existen / `INTEGER PRIMARY KEY` |
| `EXCEPT ALL`, `LATERAL` | no existen en SQLite (probado solo `EXCEPT ALL`) |

## Mismo SQL, comportamiento distinto (probado)
- `LIKE` distingue mayúsculas en PostgreSQL (`f`) y no en SQLite (`1`).
- `ORDER BY` con NULL: PostgreSQL los pone al final en ASC, SQLite al principio (el primer apellido materno fue `Aguilar` vs `NULL`).
- Insertar 30 caracteres en `VARCHAR(10)`: error `22001` en PostgreSQL, **se acepta** en SQLite.
- `DATE '…' + 1` y `::` y `EXCEPT ALL`: error de sintaxis en SQLite. `7/2` y `||` dan lo mismo.

## Qué no se puede llevar tal cual
Los **disparadores y procedimientos en PL/pgSQL** (migraciones 008-011): SQLite solo tiene triggers con SQL simple y **no tiene procedimientos almacenados ni `GRANT`/roles**, así que `SECURITY DEFINER` y la matriz de permisos no tienen equivalente (el control se movería a la aplicación). Las vistas con `INSTEAD OF` sí existen en SQLite. En MySQL/MariaDB (sin probar) habría que reescribir PL/pgSQL como `CREATE PROCEDURE … BEGIN … END` y los `ON CONFLICT` como `ON DUPLICATE KEY UPDATE`.
