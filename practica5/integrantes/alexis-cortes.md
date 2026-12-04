# Ejercicio 2.6 — Cambio de acción referencial (trabajo individual)

**Integrante:** Alexis Cortés (`alexcor7`)
**Relación elegida:** R3 ESTUDIANTE *pertenece* SELECCIÓN — `fk_estudiante_seleccion` (`estudiante.id_seleccion → seleccion.id_seleccion`)
**Diseño actual (Práctica 3):** `id_seleccion` NOT NULL y `ON DELETE RESTRICT`: todo estudiante pertenece a una selección (1,1).
**Cambio probado:** `ON DELETE RESTRICT` → `ON DELETE CASCADE`, en una copia (`createdb -T practica4 practica5_alexis`).
**Archivos:** `integrantes/sql/alexis-estudiante-seleccion.sql` · salida: `evidencias/07-alexis-cascade.txt`

## Qué se hizo

Se creó una selección nueva ("Selección que se disuelve"), se le asignaron los cinco estudiantes con más solicitudes de justificante (los de mayor historial) y se intentó borrarla en cuatro situaciones. Cada bloque se revirtió con `ROLLBACK`; la copia terminó con la acción original (`confdeltype = r`).

```sql
ALTER TABLE estudiante DROP CONSTRAINT fk_estudiante_seleccion;
ALTER TABLE estudiante ADD CONSTRAINT fk_estudiante_seleccion
  FOREIGN KEY (id_seleccion) REFERENCES seleccion (id_seleccion) ON DELETE CASCADE ON UPDATE CASCADE;
DELETE FROM seleccion WHERE nombre = 'Selección que se disuelve';
```

## Resultado con datos

| Tabla | Antes de borrar | A. `RESTRICT` (actual) | B. `CASCADE` (cambio) | D. `RESTRICT` y reasignar antes |
|---|---|---|---|---|
| selecciones | 15 | 15 (el borrado falla) | 14 | 14 |
| estudiantes | 320 | 320 | **315** | **320** |
| documentos médicos | 538 | 538 | 529 | 538 |
| evaluaciones de beca | 534 | 534 | 525 | 534 |
| solicitudes | 600 | 600 | 569 | 600 |
| firmas (autorizacion) | 883 | 883 | 834 | 883 |
| justificantes | 326 | 326 | 306 | 326 |

- **A. `RESTRICT` (diseño actual):** el `DELETE` falla con `violates foreign key constraint "fk_estudiante_seleccion"`; no se pierde nada.
- **B. `CASCADE`:** el borrado procede y arrastra a los 5 estudiantes y todo su historial: 9 documentos, 9 evaluaciones, 31 solicitudes (con 49 firmas) y 20 justificantes. No es un error de la base: es lo que el cambio pide al disolver una selección.
- **C. `SET NULL`:** no es una alternativa en este diseño. Como `id_seleccion` es NOT NULL, el borrado falla con `null value in column "id_seleccion" ... violates not-null constraint`.
- **D. Reasignar y borrar (con `RESTRICT`):** se pasan los 5 integrantes a otra selección (`UPDATE estudiante SET id_seleccion = 2 ...`) y luego se borra la selección vacía: se conserva todo.

## Cuál es la correcta para el dominio

**`RESTRICT`, o sea, no hacer el cambio.** La pertenencia a una selección es **obligatoria** (cardinalidad (1,1) del lado del estudiante), y el estudiante, con sus documentos médicos, evaluaciones de beca y justificantes, es historial académico que no debe depender de que una selección exista. `CASCADE` convertiría disolver una selección en borrar personas y su historial en silencio; `SET NULL` contradice la regla de que todo estudiante tiene selección. Con `RESTRICT` el gestor obliga a decidir antes qué pasa con los integrantes (opción D), que es lo que el negocio necesita. Por eso la prueba concluye con el diseño tal como está y la copia se deja con la acción original.
