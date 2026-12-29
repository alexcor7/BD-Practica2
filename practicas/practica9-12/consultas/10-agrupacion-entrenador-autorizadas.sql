-- PREGUNTA: ¿Qué entrenadores acumulan 28 o más solicitudes autorizadas entre sus estudiantes?
-- TEMA: Agrupación: WHERE contra HAVING
-- COMPRUEBA: El estado se filtra en WHERE (antes de agrupar: solo se cuentan las autorizadas) y el umbral en HAVING (después). La versión alternativa mueve la condición de estado dentro de un agregado con FILTER, sin WHERE, y obtiene lo mismo.
SELECT p.nombre AS entrenador, count(*) AS autorizadas
FROM solicitud_justificante s
JOIN seleccion sel          ON sel.id_seleccion = s.id_seleccion
JOIN personal_deportivo p   ON p.id_personal    = sel.id_entrenador
WHERE s.estado = 'autorizada'
GROUP BY p.id_personal, p.nombre
HAVING count(*) >= 28
ORDER BY autorizadas DESC, entrenador;
