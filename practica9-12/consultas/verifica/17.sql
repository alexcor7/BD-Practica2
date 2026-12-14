-- Formulación alternativa de la consulta 17-subconsulta-in-rechazos: debe devolver exactamente las mismas filas.
SELECT boleta, nombre, apellido_paterno
FROM estudiante
WHERE boleta = ANY (SELECT s.boleta FROM solicitud_justificante s WHERE s.estado = 'rechazada')
ORDER BY boleta;
