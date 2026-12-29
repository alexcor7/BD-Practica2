-- Huérfanos por cada llave foránea de la muestra: debe dar 0 en todas y 10..30 renglones por tabla (salvo gestor_deportivo: la base solo tiene 4)
SELECT 'huerfanos ' || ref || ': ' || n FROM (
  SELECT 'seleccion->deporte' AS ref, count(*) AS n FROM muestra.seleccion s WHERE NOT EXISTS (SELECT 1 FROM muestra.deporte d WHERE d.id_deporte = s.id_deporte)
  UNION ALL SELECT 'seleccion->entrenador', count(*) FROM muestra.seleccion s WHERE NOT EXISTS (SELECT 1 FROM muestra.entrenador e WHERE e.id_personal = s.id_entrenador)
  UNION ALL SELECT 'entrenador->personal', count(*) FROM muestra.entrenador e WHERE NOT EXISTS (SELECT 1 FROM muestra.personal_deportivo p WHERE p.id_personal = e.id_personal)
  UNION ALL SELECT 'gestor->personal', count(*) FROM muestra.gestor_deportivo e WHERE NOT EXISTS (SELECT 1 FROM muestra.personal_deportivo p WHERE p.id_personal = e.id_personal)
  UNION ALL SELECT 'estudiante->seleccion', count(*) FROM muestra.estudiante e WHERE NOT EXISTS (SELECT 1 FROM muestra.seleccion s WHERE s.id_seleccion = e.id_seleccion)
  UNION ALL SELECT 'telefono->estudiante', count(*) FROM muestra.estudiante_telefono_emergencia t WHERE NOT EXISTS (SELECT 1 FROM muestra.estudiante e WHERE e.boleta = t.boleta)
  UNION ALL SELECT 'documento->estudiante', count(*) FROM muestra.documento_medico t WHERE NOT EXISTS (SELECT 1 FROM muestra.estudiante e WHERE e.boleta = t.boleta)
  UNION ALL SELECT 'actividad->seleccion', count(*) FROM muestra.actividad_deportiva a WHERE NOT EXISTS (SELECT 1 FROM muestra.seleccion s WHERE s.id_seleccion = a.id_seleccion)
  UNION ALL SELECT 'evaluacion->estudiante', count(*) FROM muestra.evaluacion_beca t WHERE NOT EXISTS (SELECT 1 FROM muestra.estudiante e WHERE e.boleta = t.boleta)
  UNION ALL SELECT 'solicitud->estudiante', count(*) FROM muestra.solicitud_justificante t WHERE NOT EXISTS (SELECT 1 FROM muestra.estudiante e WHERE e.boleta = t.boleta)
  UNION ALL SELECT 'solicitud->actividad', count(*) FROM muestra.solicitud_justificante t WHERE NOT EXISTS (SELECT 1 FROM muestra.actividad_deportiva a WHERE a.id_seleccion = t.id_seleccion AND a.num_actividad = t.num_actividad)
  UNION ALL SELECT 'autorizacion->solicitud', count(*) FROM muestra.autorizacion t WHERE NOT EXISTS (SELECT 1 FROM muestra.solicitud_justificante s WHERE s.id_solicitud = t.id_solicitud)
  UNION ALL SELECT 'autorizacion->personal', count(*) FROM muestra.autorizacion t WHERE NOT EXISTS (SELECT 1 FROM muestra.personal_deportivo p WHERE p.id_personal = t.id_personal AND p.tipo = t.tipo_revisor)
  UNION ALL SELECT 'justificante->solicitud', count(*) FROM muestra.justificante t WHERE NOT EXISTS (SELECT 1 FROM muestra.solicitud_justificante s WHERE s.id_solicitud = t.id_solicitud AND s.estado = 'autorizada')
) x;
SELECT 'renglones ' || t || ': ' || n FROM (
  SELECT 'deporte' t, count(*) n FROM muestra.deporte UNION ALL SELECT 'personal_deportivo', count(*) FROM muestra.personal_deportivo
  UNION ALL SELECT 'entrenador', count(*) FROM muestra.entrenador UNION ALL SELECT 'gestor_deportivo', count(*) FROM muestra.gestor_deportivo
  UNION ALL SELECT 'seleccion', count(*) FROM muestra.seleccion UNION ALL SELECT 'estudiante', count(*) FROM muestra.estudiante
  UNION ALL SELECT 'estudiante_telefono_emergencia', count(*) FROM muestra.estudiante_telefono_emergencia UNION ALL SELECT 'documento_medico', count(*) FROM muestra.documento_medico
  UNION ALL SELECT 'actividad_deportiva', count(*) FROM muestra.actividad_deportiva UNION ALL SELECT 'evaluacion_beca', count(*) FROM muestra.evaluacion_beca
  UNION ALL SELECT 'solicitud_justificante', count(*) FROM muestra.solicitud_justificante UNION ALL SELECT 'autorizacion', count(*) FROM muestra.autorizacion
  UNION ALL SELECT 'justificante', count(*) FROM muestra.justificante) y;
