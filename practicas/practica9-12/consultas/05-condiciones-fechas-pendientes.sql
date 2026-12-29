-- PREGUNTA: ¿Qué solicitudes siguen sin respuesta para partidos o competencias de noviembre de 2026?
-- TEMA: Condiciones: BETWEEN de fechas, IN y NULL
-- COMPRUEBA: «Sin respuesta» se puede decir de dos maneras: fecha_respuesta IS NULL o estado = 'pendiente'. La restricción ck_solicitud_respuesta de la práctica 3 obliga a que ambas coincidan, y la reescritura con estado devolvió las mismas filas: el resultado confirma esa regla.
SELECT s.id_solicitud, s.boleta, a.tipo_actividad, a.fecha
FROM solicitud_justificante s
JOIN actividad_deportiva a ON a.id_seleccion = s.id_seleccion AND a.num_actividad = s.num_actividad
WHERE a.fecha BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
  AND a.tipo_actividad IN ('partido', 'competencia')
  AND s.fecha_respuesta IS NULL
ORDER BY a.fecha, s.id_solicitud;
