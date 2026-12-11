-- Contraejemplos de cada dependencia de F en los datos. 0 = ningún renglón la contradice.
-- (F sale de las reglas del negocio; esto solo comprueba que los datos cargados no las violen.)
\pset format aligned
SELECT 'deporte: nombre -> id_deporte' AS dependencia, count(*) AS contraejemplos FROM (SELECT nombre FROM deporte GROUP BY 1 HAVING count(DISTINCT id_deporte) > 1) x
UNION ALL SELECT 'personal: correo -> id_personal', count(*) FROM (SELECT correo FROM personal_deportivo GROUP BY 1 HAVING count(DISTINCT id_personal) > 1) x
UNION ALL SELECT 'seleccion: (nombre,rama) -> id_seleccion', count(*) FROM (SELECT nombre, rama FROM seleccion GROUP BY 1,2 HAVING count(DISTINCT id_seleccion) > 1) x
UNION ALL SELECT 'seleccion: id_entrenador -> id_seleccion', count(*) FROM (SELECT id_entrenador FROM seleccion GROUP BY 1 HAVING count(DISTINCT id_seleccion) > 1) x
UNION ALL SELECT 'estudiante: correo -> boleta', count(*) FROM (SELECT correo FROM estudiante GROUP BY 1 HAVING count(DISTINCT boleta) > 1) x
UNION ALL SELECT 'estudiante: nss -> boleta', count(*) FROM (SELECT nss FROM estudiante GROUP BY 1 HAVING count(DISTINCT boleta) > 1) x
UNION ALL SELECT 'evaluacion: (boleta,fecha_evaluacion) -> num_evaluacion', count(*) FROM (SELECT boleta, fecha_evaluacion FROM evaluacion_beca GROUP BY 1,2 HAVING count(DISTINCT num_evaluacion) > 1) x
UNION ALL SELECT 'evaluacion: (promedio,adeudos) -> resultado', count(*) FROM (SELECT promedio, adeudos FROM evaluacion_beca GROUP BY 1,2 HAVING count(DISTINCT resultado) > 1) x
UNION ALL SELECT 'solicitud: (boleta,num_actividad) -> id_solicitud', count(*) FROM (SELECT boleta, num_actividad FROM solicitud_justificante GROUP BY 1,2 HAVING count(DISTINCT id_solicitud) > 1) x
UNION ALL SELECT 'solicitud: boleta -> id_seleccion (regla: una selección por estudiante)', count(*) FROM (SELECT boleta FROM solicitud_justificante GROUP BY 1 HAVING count(DISTINCT id_seleccion) > 1) x
UNION ALL SELECT 'solicitud: id_seleccion = selección actual del estudiante (solicitudes que no cumplen)', count(*) FROM solicitud_justificante s JOIN estudiante e USING (boleta) WHERE e.id_seleccion <> s.id_seleccion
UNION ALL SELECT 'autorizacion: (id_solicitud,tipo_revisor) -> id_personal', count(*) FROM (SELECT id_solicitud, tipo_revisor FROM autorizacion GROUP BY 1,2 HAVING count(DISTINCT id_personal) > 1) x
UNION ALL SELECT 'autorizacion: id_personal -> tipo_revisor', count(*) FROM (SELECT id_personal FROM autorizacion GROUP BY 1 HAVING count(DISTINCT tipo_revisor) > 1) x
UNION ALL SELECT 'justificante: id_solicitud -> id_justificante', count(*) FROM (SELECT id_solicitud FROM justificante GROUP BY 1 HAVING count(DISTINCT id_justificante) > 1) x
UNION ALL SELECT 'documento: archivo -> (boleta,num_oficio)', count(*) FROM (SELECT archivo FROM documento_medico GROUP BY 1 HAVING count(DISTINCT (boleta, num_oficio)) > 1) x
UNION ALL SELECT 'actividad: (id_seleccion,fecha,hora_inicio) -> num_actividad', count(*) FROM (SELECT id_seleccion, fecha, hora_inicio FROM actividad_deportiva GROUP BY 1,2,3 HAVING count(DISTINCT num_actividad) > 1) x
UNION ALL SELECT 'justificante: archivo -> id_justificante', count(*) FROM (SELECT archivo FROM justificante GROUP BY 1 HAVING count(DISTINCT id_justificante) > 1) x
UNION ALL SELECT 'plana: boleta -> nombre_estudiante, carrera, id_seleccion', count(*) FROM (SELECT boleta FROM norm_demo.solicitud_plana GROUP BY 1 HAVING count(DISTINCT (nombre_estudiante, carrera, id_seleccion)) > 1) x
UNION ALL SELECT 'plana: id_seleccion -> nombre, rama, deporte, entrenador', count(*) FROM (SELECT id_seleccion FROM norm_demo.solicitud_plana GROUP BY 1 HAVING count(DISTINCT (nombre_seleccion, rama, id_deporte, id_entrenador)) > 1) x
UNION ALL SELECT 'plana: id_deporte -> nombre_deporte', count(*) FROM (SELECT id_deporte FROM norm_demo.solicitud_plana GROUP BY 1 HAVING count(DISTINCT nombre_deporte) > 1) x
UNION ALL SELECT 'plana: id_entrenador -> nombre_entrenador', count(*) FROM (SELECT id_entrenador FROM norm_demo.solicitud_plana GROUP BY 1 HAVING count(DISTINCT nombre_entrenador) > 1) x
UNION ALL SELECT 'plana: (id_seleccion,num_actividad) -> tipo, fecha', count(*) FROM (SELECT id_seleccion, num_actividad FROM norm_demo.solicitud_plana GROUP BY 1,2 HAVING count(DISTINCT (tipo_actividad, fecha_actividad)) > 1) x;
-- Contraste: en estos datos nadie comparte teléfono (0 contraejemplos), pero el negocio SÍ lo permite,
-- así que `telefono -> boleta` NO está en F. Es el error que advierte el enunciado: deducir F mirando los datos.
SELECT 'estudiante: telefono -> boleta (NO es regla)' AS dependencia, count(*) AS contraejemplos FROM (SELECT telefono FROM estudiante GROUP BY 1 HAVING count(DISTINCT boleta) > 1) x;
