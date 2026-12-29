-- PREGUNTA: ¿Qué estudiantes activos están por encima del promedio general de los activos?
-- TEMA: Subconsultas en WHERE: una sola fila
-- COMPRUEBA: La subconsulta es escalar: una agregación sin GROUP BY devuelve exactamente una fila y una columna, y por eso se puede comparar con >. Se comprobó con una función de ventana (AVG OVER ()) que calcula la misma media. Si la subconsulta devolviera varias filas el gestor lo rechaza (ver el contraste).
-- CONTRASTE-TXT: Contraste: la misma comparación con una subconsulta que devuelve VARIAS filas (error esperado)
-- CONTRASTE: SELECT boleta FROM estudiante WHERE promedio > (SELECT avg(promedio) FROM estudiante GROUP BY carrera);
SELECT boleta, nombre, apellido_paterno, promedio
FROM estudiante
WHERE fecha_baja IS NULL
  AND promedio > (SELECT avg(promedio) FROM estudiante WHERE fecha_baja IS NULL)
ORDER BY promedio DESC, boleta;
