-- PREGUNTA: ¿Qué estudiantes tienen una solicitud rechazada o un documento médico de tipo certificado?
-- OPERADORES: ∪. Compatibilidad de unión: las dos relaciones son π boleta, o sea, un atributo del mismo dominio (VARCHAR(10)) y el mismo nombre.
--             Unir π boleta con π id_solicitud sería inválido: distinto nombre y distinto dominio.
-- ALGEBRA:
--   A = π boleta ( σ estado = 'rechazada' ( solicitud_justificante ) )
--   B = π boleta ( σ tipo_documento = 'certificado' ( documento_medico ) )
--   A ∪ B
-- RELAX:
--   (pi boleta (sigma estado = 'rechazada' (solicitud_justificante))) union (pi boleta (sigma tipo_documento = 'certificado' (documento_medico)))
SELECT boleta FROM solicitud_justificante WHERE estado = 'rechazada'
UNION
SELECT boleta FROM documento_medico WHERE tipo_documento = 'certificado';
