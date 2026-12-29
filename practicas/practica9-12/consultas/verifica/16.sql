-- Formulación alternativa de la consulta 16-conjuntos-except-sin-documento: debe devolver exactamente las mismas filas.
SELECT DISTINCT s.boleta
FROM solicitud_justificante s
WHERE s.estado = 'autorizada'
  AND NOT EXISTS (SELECT 1 FROM documento_medico d
                  WHERE d.boleta = s.boleta AND d.fecha_emision <= DATE '2026-12-01' AND d.fecha_vencimiento >= DATE '2026-12-01')
ORDER BY s.boleta;
