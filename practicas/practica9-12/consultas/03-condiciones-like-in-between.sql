-- PREGUNTA: ¿Qué estudiantes de ISC o IIA, con apellido paterno que empieza con M, tienen promedio entre 8.0 y 9.5 (ambos incluidos)?
-- TEMA: Condiciones: LIKE, IN y BETWEEN
-- COMPRUEBA: BETWEEN incluye los dos extremos y LIKE 'M%' distingue mayúsculas; se reescribió cada condición con operadores básicos (left(), OR, >= y <=) y devolvió las mismas filas.
SELECT boleta, nombre, apellido_paterno, carrera, promedio
FROM estudiante
WHERE apellido_paterno LIKE 'M%'
  AND carrera IN ('ISC', 'IIA')
  AND promedio BETWEEN 8.0 AND 9.5
ORDER BY promedio DESC, boleta;
