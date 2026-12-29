-- PREGUNTA: ¿Qué selecciones han tenido actividades de TODOS los tipos (entrenamiento, partido y competencia)?
-- Es la consulta 13 de las prácticas 6-8, con el mismo resultado (ver practica6-8/consultas/13-division.sql).
SELECT DISTINCT s.id_seleccion
FROM (SELECT DISTINCT id_seleccion FROM actividad_deportiva WHERE tipo_actividad <> 'otro') s
WHERE NOT EXISTS (
        SELECT t.tipo_actividad FROM (SELECT DISTINCT tipo_actividad FROM actividad_deportiva WHERE tipo_actividad <> 'otro') t
        WHERE NOT EXISTS (
                SELECT 1 FROM actividad_deportiva a
                WHERE a.id_seleccion = s.id_seleccion AND a.tipo_actividad = t.tipo_actividad));
