-- Consulta 03 (LIKE, IN, BETWEEN). Cambio respecto de PostgreSQL: NINGUNO en la sintaxis.
-- Diferencias de comportamiento: LIKE en SQLite ignora mayúsculas/minúsculas (solo ASCII); en PostgreSQL distingue. promedio es REAL, no NUMERIC.
SELECT boleta, nombre, apellido_paterno, carrera, promedio
FROM estudiante
WHERE apellido_paterno LIKE 'M%'
  AND carrera IN ('ISC', 'IIA')
  AND promedio BETWEEN 8.0 AND 9.5
ORDER BY promedio DESC, boleta;
