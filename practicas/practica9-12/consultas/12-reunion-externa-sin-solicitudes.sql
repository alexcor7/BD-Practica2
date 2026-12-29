-- PREGUNTA: ¿Qué estudiantes nunca han pedido un justificante?
-- TEMA: Reunión externa (LEFT JOIN)
-- COMPRUEBA: Aquí una reunión interna perdería justo las filas que se buscan: un estudiante sin solicitudes no tiene pareja y desaparece. El LEFT JOIN los conserva con NULL en las columnas de la solicitud y el WHERE ... IS NULL deja solo a esos. Se comprobó con NOT EXISTS y contando: 320 estudiantes − 283 con alguna solicitud = 37.
-- CONTRASTE-TXT: Contraste: cuántos estudiantes distintos alcanza a ver una reunión INTERNA (los demás se pierden)
-- CONTRASTE: SELECT count(DISTINCT e.boleta) AS estudiantes_que_ve_la_reunion_interna FROM estudiante e JOIN solicitud_justificante s ON s.boleta = e.boleta;
SELECT e.boleta, e.nombre, e.apellido_paterno, e.id_seleccion
FROM estudiante e
LEFT JOIN solicitud_justificante s ON s.boleta = e.boleta
WHERE s.id_solicitud IS NULL
ORDER BY e.id_seleccion, e.boleta;
