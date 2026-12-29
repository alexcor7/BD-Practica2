-- Formulación alternativa de la consulta 03-condiciones-like-in-between: debe devolver exactamente las mismas filas.
SELECT boleta, nombre, apellido_paterno, carrera, promedio
FROM estudiante
WHERE left(apellido_paterno, 1) = 'M' AND (carrera = 'ISC' OR carrera = 'IIA') AND promedio >= 8.0 AND promedio <= 9.5
ORDER BY promedio DESC, boleta;
