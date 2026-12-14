-- Formulación alternativa de la consulta 02-proyeccion-tipo-lugar: debe devolver exactamente las mismas filas.
SELECT tipo_actividad, lugar FROM actividad_deportiva GROUP BY tipo_actividad, lugar ORDER BY tipo_actividad DESC, lugar;
