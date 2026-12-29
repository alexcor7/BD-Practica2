SELECT e.boleta, e.nombre, e.adeudos
FROM estudiante e
WHERE e.adeudos > 0
  AND EXISTS (SELECT 1
              FROM solicitud_justificante s
              JOIN actividad_deportiva a ON a.id_seleccion = s.id_seleccion AND a.num_actividad = s.num_actividad
              WHERE s.boleta = e.boleta AND s.estado = 'autorizada' AND a.tipo_actividad = 'competencia')
ORDER BY e.adeudos DESC, e.boleta;
