-- Consulta 24 (división con doble NOT EXISTS). Cambio respecto de PostgreSQL: NINGUNO. Es SQL estándar puro.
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
