-- Formulación alternativa de la consulta 12-reunion-externa-sin-solicitudes: debe devolver exactamente las mismas filas.
SELECT e.boleta, e.nombre, e.apellido_paterno, e.id_seleccion
FROM estudiante e
WHERE NOT EXISTS (SELECT 1 FROM solicitud_justificante s WHERE s.boleta = e.boleta)
ORDER BY e.id_seleccion, e.boleta;
