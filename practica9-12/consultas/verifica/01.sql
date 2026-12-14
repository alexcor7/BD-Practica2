-- Formulación alternativa de la consulta 01-proyeccion-carrera-seleccion: debe devolver exactamente las mismas filas.
SELECT carrera, id_seleccion FROM estudiante GROUP BY carrera, id_seleccion ORDER BY carrera, id_seleccion;
