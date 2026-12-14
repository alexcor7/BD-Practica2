-- PREGUNTA: ¿Qué carreras tienen más de 50 estudiantes activos y un promedio medio de al menos 8.0?
-- TEMA: Agrupación: GROUP BY y HAVING
-- COMPRUEBA: Dos condiciones sobre agregados en el mismo HAVING. LCD queda fuera por dos razones (36 estudiantes y promedio 7.96), ISC e IIA pasan. Se comprobó con una tabla derivada que calcula primero los agregados y filtra después con WHERE.
SELECT carrera, count(*) AS estudiantes, round(avg(promedio), 2) AS promedio_medio
FROM estudiante
WHERE fecha_baja IS NULL
GROUP BY carrera
HAVING count(*) > 50 AND avg(promedio) >= 8.0
ORDER BY promedio_medio DESC;
