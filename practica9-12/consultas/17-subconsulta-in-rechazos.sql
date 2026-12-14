-- PREGUNTA: ¿Qué estudiantes han tenido al menos una solicitud rechazada?
-- TEMA: Subconsultas en WHERE: IN / ANY (varias filas)
-- COMPRUEBA: La subconsulta devuelve VARIAS filas (una boleta por solicitud rechazada, con repeticiones) y IN pregunta si la boleta está en ese conjunto. IN es lo mismo que = ANY; se comprobó con ANY y, en la prueba de las 27, con un DISTINCT sobre la reunión.
SELECT boleta, nombre, apellido_paterno
FROM estudiante
WHERE boleta IN (SELECT boleta FROM solicitud_justificante WHERE estado = 'rechazada')
ORDER BY boleta;
