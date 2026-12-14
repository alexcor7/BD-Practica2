-- Formulación alternativa de la consulta 18-subconsulta-escalar-sobre-promedio: debe devolver exactamente las mismas filas.
SELECT boleta, nombre, apellido_paterno, promedio
FROM (SELECT boleta, nombre, apellido_paterno, promedio, avg(promedio) OVER () AS media
      FROM estudiante WHERE fecha_baja IS NULL) t
WHERE promedio > media
ORDER BY promedio DESC, boleta;
