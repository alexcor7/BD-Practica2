-- PREGUNTA: ¿Qué combinaciones de carrera y selección tienen al menos un estudiante?
-- TEMA: Proyección, duplicados y orden
-- COMPRUEBA: DISTINCT elimina los duplicados de la pareja completa (carrera, selección), no de cada columna por separado. Se comprobó con GROUP BY sobre las mismas columnas (EXCEPT en ambos sentidos = 0) y con el tope teórico: 3 carreras × 14 selecciones = 42 combinaciones como máximo.
SELECT DISTINCT carrera, id_seleccion
FROM deportistas
ORDER BY carrera, id_seleccion;
