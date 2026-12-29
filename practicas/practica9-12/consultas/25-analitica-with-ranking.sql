-- PREGUNTA: ¿Quiénes son los tres mejores promedios de cada selección (con empates)?
-- TEMA: Analítica: WITH y RANK()
-- COMPRUEBA: RANK() deja empates con el mismo lugar y salta el siguiente (1, 2, 2, 4), por eso puede haber más de tres por selección. Se comprobó con una subconsulta correlacionada que calcula el lugar como «1 + cuántos tienen mejor promedio», que es la definición de RANK.
WITH activos AS (
    SELECT boleta, nombre, apellido_paterno, id_seleccion, promedio
    FROM estudiante
    WHERE fecha_baja IS NULL
), clasificados AS (
    SELECT *, rank() OVER (PARTITION BY id_seleccion ORDER BY promedio DESC) AS lugar
    FROM activos
)
SELECT id_seleccion, lugar, boleta, nombre, apellido_paterno, promedio
FROM clasificados
WHERE lugar <= 3
ORDER BY id_seleccion, lugar, boleta;
