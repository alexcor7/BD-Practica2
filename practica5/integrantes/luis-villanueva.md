# Ejercicio 2.6 — Cambio de acción referencial (trabajo individual)

**Integrante:** Luis Villanueva (`luisvillamo13`)
**Relación elegida:** `seleccion` (padre) → `estudiante` (hijo) — `estudiante_id_seleccion_fkey` (`estudiante.id_seleccion → seleccion.id_seleccion`)
**Diseño actual:** `id_seleccion` permite nulos y tiene `ON DELETE RESTRICT` por defecto.
**Cambio probado:** `ON DELETE RESTRICT` → `ON DELETE SET NULL` y `ON DELETE CASCADE`, en una base de datos copia (`CREATE DATABASE deportes_copia TEMPLATE deportes;`).
**Archivos:** `integrantes/sql/ejercicio-2-6.sql`

## Qué se hizo

En la base de datos copia (`deportes_copia`), se creó una selección de prueba (`id_seleccion = 4`, `'Voleibol varonil'`) y se le vincularon dos estudiantes: uno existente actualizado (`2025000006`) y uno nuevo insertado (`2025000007`, `'Raul Vega'`). Posteriormente, se probó eliminar dicha selección bajo tres comportamientos referenciales distintos utilizando bloques transaccionales (`BEGIN` ... `ROLLBACK`) para no alterar de forma permanente la estructura ni perder los registros de prueba, dejando finalmente la restricción en su estado original (`RESTRICT`).

```sql
ALTER TABLE estudiante
  DROP CONSTRAINT estudiante_id_seleccion_fkey,
  ADD CONSTRAINT estudiante_id_seleccion_fkey
      FOREIGN KEY (id_seleccion) REFERENCES seleccion(id_seleccion)
      ON DELETE SET NULL; -- Probado también con ON DELETE CASCADE

DELETE FROM seleccion WHERE id_seleccion = 4;
```

## Comportamiento y resultados

A diferencia del esquema anterior donde `id_seleccion` tenía restricción `NOT NULL`, en este modelo la columna acepta valores nulos, lo que permite que la prueba con `SET NULL` se ejecute con éxito:

| Escenario | Acción referencial | ¿Se borra la selección? | ¿Qué ocurre con los estudiantes (`2025000006` y `2025000007`)? | Estudiantes sin selección (`IS NULL`) |
|---|---|---|---|---|
| **1. Diseño original** | `ON DELETE RESTRICT` | **No** (falla por restricción de llave foránea) | Permanecen intactos y asignados a la selección `4`. | Sin cambios |
| **2. Primer cambio** | `ON DELETE SET NULL` | **Sí** | Se conservan en la tabla `estudiante`, pero su columna `id_seleccion` pasa a `NULL`. | Aumenta en **+2** |
| **3. Segundo cambio** | `ON DELETE CASCADE` | **Sí** | Se eliminan en cascada junto con la selección (desaparecen de la tabla). | Sin cambios (se borraron) |

- **1. `RESTRICT` (diseño actual):** Al intentar ejecutar `DELETE FROM seleccion WHERE id_seleccion = 4`, PostgreSQL bloquea la operación porque existen registros hijos apuntando a esa selección. La integridad se protege evitando borrados accidentales.
- **2. `SET NULL`:** El borrado de la selección procede. Los estudiantes no se pierden del sistema, simplemente quedan desvinculados (`id_seleccion = NULL`) a la espera de ser reasignados a otro equipo.
- **3. `CASCADE`:** El borrado de la selección procede y arrastra consigo a los dos estudiantes asociados, eliminando sus registros por completo de la base de datos.

## Cuál es la correcta para el dominio

- **Si el estudiante debe existir independientemente del equipo:** La opción adecuada es **`ON DELETE SET NULL`** (o mantener **`RESTRICT`** para obligar a una reasignación manual previa). Si una selección deportiva desaparece o se disuelve temporalmente, los alumnos siguen inscritos en la institución y no deben ser borrados del sistema.
- **Por qué descartar `CASCADE`:** Aplicar `ON DELETE CASCADE` en esta relación es peligroso para el dominio, ya que dar de baja una categoría o equipo deportivo provocaría la eliminación permanente de los registros de los estudiantes asociados. Al finalizar las pruebas con `ROLLBACK`, la copia conserva la regla `RESTRICT` original.