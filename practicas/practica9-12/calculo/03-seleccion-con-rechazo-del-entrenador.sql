-- PREGUNTA: ¿Qué selecciones tienen un entrenador que haya firmado al menos un rechazo?
-- CALCULO:  ∃ con una condición que ata la variable de autorizacion con la de seleccion (au.id_personal = sel.id_entrenador)
SELECT sel.nombre, sel.rama
FROM seleccion sel
WHERE EXISTS (SELECT 1 FROM autorizacion au WHERE au.id_personal = sel.id_entrenador AND au.resultado = 'rechazada');
