SELECT e.boleta, e.nombre, e.carrera
FROM estudiante e
WHERE EXISTS     (SELECT 1 FROM solicitud_justificante s WHERE s.boleta = e.boleta AND s.estado = 'autorizada')
  AND NOT EXISTS (SELECT 1 FROM solicitud_justificante s WHERE s.boleta = e.boleta AND s.estado = 'rechazada')
ORDER BY e.boleta;
