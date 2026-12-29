-- Consulta 16 (EXCEPT con fechas). Cambio respecto de PostgreSQL: el literal DATE '2026-12-01' no existe en SQLite → se escribe '2026-12-01' (texto ISO, que ordena igual que la fecha).
-- DATE 'literal' es SQL estándar y PostgreSQL lo acepta; SQLite no.
SELECT boleta FROM solicitud_justificante WHERE estado = 'autorizada'
EXCEPT
SELECT boleta FROM documento_medico
WHERE fecha_emision <= '2026-12-01' AND fecha_vencimiento >= '2026-12-01'
ORDER BY boleta;
