-- Formulación alternativa de la consulta 08-agrupacion-seleccion-cupo: debe devolver exactamente las mismas filas.
SELECT id_seleccion, total_activos AS activos
FROM seleccion_resumen
WHERE total_activos > 25
ORDER BY total_activos DESC, id_seleccion;
