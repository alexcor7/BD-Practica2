-- Formulación alternativa de la consulta 10-agrupacion-entrenador-autorizadas: debe devolver exactamente las mismas filas.
SELECT p.nombre AS entrenador, count(*) FILTER (WHERE s.estado = 'autorizada') AS autorizadas
FROM solicitud_justificante s
JOIN seleccion sel          ON sel.id_seleccion = s.id_seleccion
JOIN personal_deportivo p   ON p.id_personal    = sel.id_entrenador
GROUP BY p.id_personal, p.nombre
HAVING count(*) FILTER (WHERE s.estado = 'autorizada') >= 28
ORDER BY autorizadas DESC, entrenador;
