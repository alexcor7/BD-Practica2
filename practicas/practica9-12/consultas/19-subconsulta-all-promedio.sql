-- PREGUNTA: ¿Qué estudiantes de otras selecciones tienen un promedio mayor que el de todos los de Basquetbol varonil?
-- TEMA: Subconsultas en WHERE: ALL
-- COMPRUEBA: > ALL (conjunto) equivale a > MAX(conjunto) cuando el conjunto no es vacío (con el conjunto vacío ALL es verdadero para todos y el máximo es NULL). Se comprobó con MAX y con el valor a mano: el mejor promedio de la selección 3 es 9.04 y todos los resultados lo superan.
SELECT boleta, nombre, apellido_paterno, id_seleccion, promedio
FROM estudiante
WHERE id_seleccion <> (SELECT id_seleccion FROM seleccion WHERE nombre = 'Basquetbol varonil')
  AND promedio > ALL (SELECT promedio FROM estudiante
                      WHERE id_seleccion = (SELECT id_seleccion FROM seleccion WHERE nombre = 'Basquetbol varonil'))
ORDER BY promedio DESC, boleta;
