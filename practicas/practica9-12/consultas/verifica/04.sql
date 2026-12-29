-- Formulación alternativa de la consulta 04-condiciones-null-apellido-materno: debe devolver exactamente las mismas filas.
SELECT boleta, nombre, apellido_paterno FROM estudiante WHERE fecha_baja IS NULL
EXCEPT
SELECT boleta, nombre, apellido_paterno FROM estudiante WHERE fecha_baja IS NULL AND apellido_materno IS NOT NULL
ORDER BY boleta;
