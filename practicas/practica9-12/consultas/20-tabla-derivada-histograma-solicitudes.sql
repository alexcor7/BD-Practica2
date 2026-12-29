-- PREGUNTA: ¿Cuántos estudiantes han hecho 1, 2, 3… solicitudes de justificante?
-- TEMA: Subconsultas en FROM
-- COMPRUEBA: Es un agregado de un agregado: primero se cuenta por estudiante y luego se cuenta cuántos estudiantes tienen cada cantidad. Una consulta simple no lo resuelve (no se puede anidar COUNT dentro de COUNT). Control: la suma de la columna «estudiantes» debe dar 283 (los que alguna vez pidieron) y la suma de n×estudiantes debe dar 600 solicitudes.
SELECT n_solicitudes, count(*) AS estudiantes
FROM (SELECT boleta, count(*) AS n_solicitudes
      FROM solicitud_justificante
      GROUP BY boleta) AS por_estudiante
GROUP BY n_solicitudes
ORDER BY n_solicitudes;
