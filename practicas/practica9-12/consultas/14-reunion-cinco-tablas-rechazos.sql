-- PREGUNTA: ¿Cuántas solicitudes rechazadas acumula cada deporte, con el entrenador de su selección?
-- TEMA: Reunión de cuatro o más tablas
-- COMPRUEBA: Se comprobó contra la vista de reporte v_solicitud_detalle (migración 006), que llega al mismo resultado por otro camino (por el estudiante en lugar de por s.id_seleccion). Además, las cantidades deben sumar las 97 solicitudes rechazadas de la base.
SELECT d.nombre AS deporte, p.nombre AS entrenador, count(*) AS rechazadas
FROM solicitud_justificante s
JOIN seleccion sel         ON sel.id_seleccion = s.id_seleccion
JOIN deporte d             ON d.id_deporte     = sel.id_deporte
JOIN personal_deportivo p  ON p.id_personal    = sel.id_entrenador
WHERE s.estado = 'rechazada'
GROUP BY d.nombre, p.nombre
ORDER BY rechazadas DESC, d.nombre, p.nombre;
