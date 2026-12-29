-- PREGUNTA: ¿A qué estudiantes les bajó el promedio entre su evaluación de beca anterior y la siguiente?
-- TEMA: Analítica: LAG()
-- COMPRUEBA: LAG mira el renglón anterior dentro de cada estudiante (PARTITION BY boleta) ordenado por fecha; la primera evaluación de cada estudiante no tiene anterior (NULL) y la comparación con NULL nunca es verdadera, así que no aparece. Se comprobó con una autorreunión contra la fecha anterior máxima de cada estudiante.
WITH con_anterior AS (
    SELECT boleta, num_evaluacion, fecha_evaluacion, promedio,
           lag(promedio) OVER (PARTITION BY boleta ORDER BY fecha_evaluacion) AS promedio_anterior
    FROM evaluacion_beca
)
SELECT boleta, num_evaluacion, fecha_evaluacion, promedio_anterior, promedio,
       round(promedio - promedio_anterior, 2) AS cambio
FROM con_anterior
WHERE promedio < promedio_anterior
ORDER BY cambio, boleta;
