-- Formulación alternativa de la consulta 07-agregadas-justificantes: debe devolver exactamente las mismas filas.
SELECT (SELECT count(*) FROM justificante),
       (SELECT fecha_emision FROM justificante ORDER BY fecha_emision ASC  LIMIT 1),
       (SELECT fecha_emision FROM justificante ORDER BY fecha_emision DESC LIMIT 1),
       (SELECT round(sum(fecha_caducidad - fecha_emision)::numeric / count(*), 1) FROM justificante),
       (SELECT sum(fecha_caducidad - fecha_emision) FROM justificante),
       (SELECT count(*) FROM (SELECT estado FROM justificante GROUP BY estado) e);
