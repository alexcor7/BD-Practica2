-- =====================================================================
-- Migración 010 · Disparador que mantiene un dato derivado (ejercicio 4.2, disparador 3)
--
-- DATO DERIVADO: seleccion_resumen.total_activos = número de estudiantes de la selección con fecha_baja IS NULL.
-- REGLA: el cupo de una selección se consulta en la pantalla de reclutamiento y en el tablero del entrenador cada vez que
-- se abre la lista de selecciones; hoy solo hay 14, pero el propósito de guardarlo es que la lista NO haga un
-- GROUP BY sobre estudiante en cada visita (y que una selección sin estudiantes aparezca con 0 sin LEFT JOIN).
-- ¿Por qué se guarda en lugar de calcularlo? Porque se lee muchísimo más de lo que cambia: el cambio de selección y la baja
-- ocurren pocas veces por semestre; la lista se abre todos los días. El costo es que el dato puede descuadrarse si alguien
-- escribe en estudiante sin disparador: por eso la función fn_recalcular_total_activos() repara y la prueba lo verifica.
-- ¿Por qué una tabla aparte y no una columna de seleccion? Para no cambiar la forma de seleccion (las consultas y los grupos
-- de RelaX de las prácticas 6-8 la leen con SELECT *) y porque el dato se deriva de estudiante, no de seleccion.
-- ¿Por qué no basta CHECK? Un CHECK no puede contar renglones de otra tabla.
-- Nivel: por FILA, AFTER INSERT OR DELETE OR UPDATE OF id_seleccion, fecha_baja ON estudiante. Un UPDATE de otras columnas
-- (promedio, teléfono...) no lo activa.
-- =====================================================================
BEGIN;

CREATE TABLE seleccion_resumen (
    id_seleccion  INTEGER NOT NULL,
    total_activos INTEGER NOT NULL DEFAULT 0,
    CONSTRAINT pk_seleccion_resumen PRIMARY KEY (id_seleccion),
    CONSTRAINT ck_seleccion_resumen_total CHECK (total_activos >= 0),
    CONSTRAINT fk_seleccion_resumen_seleccion FOREIGN KEY (id_seleccion)
        REFERENCES seleccion (id_seleccion) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Punto de partida coherente: se calcula UNA vez con el conteo real
INSERT INTO seleccion_resumen (id_seleccion, total_activos)
SELECT s.id_seleccion, count(e.boleta) FILTER (WHERE e.fecha_baja IS NULL)
FROM seleccion s LEFT JOIN estudiante e ON e.id_seleccion = s.id_seleccion
GROUP BY s.id_seleccion;

-- Una selección nueva nace con su renglón en 0
CREATE FUNCTION fn_seleccion_nueva_resumen() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    INSERT INTO seleccion_resumen (id_seleccion, total_activos) VALUES (NEW.id_seleccion, 0);
    RETURN NULL;
END $$;
CREATE TRIGGER trg_seleccion_nueva_resumen AFTER INSERT ON seleccion
    FOR EACH ROW EXECUTE FUNCTION fn_seleccion_nueva_resumen();

CREATE FUNCTION fn_total_activos() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    activo_antes  BOOLEAN := (TG_OP <> 'INSERT') AND OLD.fecha_baja IS NULL;
    activo_ahora  BOOLEAN := (TG_OP <> 'DELETE') AND NEW.fecha_baja IS NULL;
BEGIN
    IF TG_OP = 'UPDATE' AND activo_antes = activo_ahora AND OLD.id_seleccion = NEW.id_seleccion THEN
        RETURN NULL;                                       -- ni cambió de selección ni de estatus: nada que ajustar
    END IF;
    IF activo_antes THEN
        UPDATE seleccion_resumen SET total_activos = total_activos - 1 WHERE id_seleccion = OLD.id_seleccion;
    END IF;
    IF activo_ahora THEN
        UPDATE seleccion_resumen SET total_activos = total_activos + 1 WHERE id_seleccion = NEW.id_seleccion;
    END IF;
    RETURN NULL;
END $$;

CREATE TRIGGER trg_total_activos
    AFTER INSERT OR DELETE OR UPDATE OF id_seleccion, fecha_baja ON estudiante
    FOR EACH ROW EXECUTE FUNCTION fn_total_activos();

-- Reparación y verificación: devuelve cuántos renglones estaban descuadrados (y los corrige)
CREATE FUNCTION fn_recalcular_total_activos() RETURNS INTEGER LANGUAGE sql AS $$
    WITH real AS (
        SELECT s.id_seleccion, count(e.boleta) FILTER (WHERE e.fecha_baja IS NULL)::int AS n
        FROM seleccion s LEFT JOIN estudiante e ON e.id_seleccion = s.id_seleccion GROUP BY s.id_seleccion),
    fix AS (
        UPDATE seleccion_resumen r SET total_activos = real.n FROM real
        WHERE r.id_seleccion = real.id_seleccion AND r.total_activos <> real.n RETURNING 1)
    SELECT count(*)::int FROM fix
$$;

COMMIT;
