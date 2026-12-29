-- PREGUNTA: ¿Qué estudiantes tienen al menos un justificante autorizado para una competencia?
-- TEMA: Correlacionadas: EXISTS
-- COMPRUEBA: La subconsulta se vuelve a evaluar para cada estudiante (depende de e.boleta) y EXISTS solo pregunta si encuentra alguna fila, sin traerla. Se comprobó con la reunión equivalente más DISTINCT (que necesita el DISTINCT porque un estudiante con varias competencias autorizadas se repetiría).
SELECT e.boleta, e.nombre, e.apellido_paterno
FROM estudiante e
WHERE EXISTS (SELECT 1
              FROM solicitud_justificante s
              JOIN actividad_deportiva a ON a.id_seleccion = s.id_seleccion AND a.num_actividad = s.num_actividad
              WHERE s.boleta = e.boleta
                AND s.estado = 'autorizada'
                AND a.tipo_actividad = 'competencia')
ORDER BY e.boleta;
