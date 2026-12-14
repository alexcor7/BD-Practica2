-- PREGUNTA: ¿Qué actividades deportivas no tienen ninguna solicitud de justificante?
-- TEMA: Correlacionadas: NOT EXISTS
-- COMPRUEBA: Es el complemento exacto de «actividades con solicitudes»: las que salen aquí más las que tienen alguna suman las 252 actividades de la tabla. Se comprobó con LEFT JOIN ... IS NULL. NOT EXISTS es más seguro que NOT IN: si la subconsulta devolviera un NULL, NOT IN no devolvería ninguna fila.
SELECT a.id_seleccion, a.num_actividad, a.tipo_actividad, a.fecha
FROM actividad_deportiva a
WHERE NOT EXISTS (SELECT 1 FROM solicitud_justificante s
                  WHERE s.id_seleccion = a.id_seleccion AND s.num_actividad = a.num_actividad)
ORDER BY a.id_seleccion, a.num_actividad;
