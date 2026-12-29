-- PREGUNTA: ¿Qué estudiantes han pedido justificante para TODAS las competencias de su selección?
-- TEMA: Correlacionadas: pregunta con «todos» (división)
-- COMPRUEBA: «Todos» se escribe como «no existe una competencia para la que NO exista su solicitud» (doble NOT EXISTS), la misma estructura que ∀ = ¬∃¬ del cálculo. Se comprobó con una forma distinta: contar las competencias que pidió y compararlas con las que tiene su selección (válido porque (boleta, actividad) no se repite). Se verificó a mano con el primer estudiante de la lista (abajo). Ojo: en las selecciones que tienen una sola competencia basta con haberla solicitado, por eso hay selecciones con varios estudiantes en la lista.
SELECT e.boleta, e.nombre, e.apellido_paterno, e.id_seleccion
FROM estudiante e
WHERE NOT EXISTS (SELECT 1
                  FROM actividad_deportiva a
                  WHERE a.id_seleccion = e.id_seleccion
                    AND a.tipo_actividad = 'competencia'
                    AND NOT EXISTS (SELECT 1 FROM solicitud_justificante s
                                    WHERE s.boleta = e.boleta
                                      AND s.id_seleccion = a.id_seleccion
                                      AND s.num_actividad = a.num_actividad))
ORDER BY e.boleta;
