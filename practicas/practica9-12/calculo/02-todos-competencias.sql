-- PREGUNTA: ¿Qué estudiantes han pedido justificante para TODAS las competencias de su selección?
-- CALCULO:  ∀ escrito como ¬∃¬ → NOT EXISTS ... NOT EXISTS
SELECT e.boleta, e.nombre
FROM estudiante e
WHERE NOT EXISTS (SELECT 1 FROM actividad_deportiva a
                  WHERE a.id_seleccion = e.id_seleccion AND a.tipo_actividad = 'competencia'
                    AND NOT EXISTS (SELECT 1 FROM solicitud_justificante s
                                    WHERE s.boleta = e.boleta AND s.id_seleccion = a.id_seleccion AND s.num_actividad = a.num_actividad));
