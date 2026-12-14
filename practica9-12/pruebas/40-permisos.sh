#!/usr/bin/env bash
# Ejercicio 4.4 · rol_app ya no escribe solicitudes directamente: solo puede llamar a los procedimientos.
cd "$(dirname "$0")" && . ./lib.sh
read -r B N < <(como postgres -At -F' ' -c "SELECT e.boleta, a.num_actividad FROM estudiante e JOIN actividad_deportiva a ON a.id_seleccion = e.id_seleccion
   WHERE e.fecha_baja IS NULL AND NOT EXISTS (SELECT 1 FROM solicitud_justificante_dato s WHERE s.boleta = e.boleta AND s.num_actividad = a.num_actividad)
   ORDER BY e.boleta, a.num_actividad LIMIT 1")
echo "══ Escritura directa: retirada a rol_app (app_deportes)"
negada "INSERT en la vista solicitud_justificante" app_deportes \
  "INSERT INTO solicitud_justificante (boleta, num_actividad, motivo) VALUES ('$B', $N, 'Entrenamiento de prueba')" 'permission denied for view solicitud_justificante'
negada "INSERT en la tabla base solicitud_justificante_dato" app_deportes \
  "INSERT INTO solicitud_justificante_dato (boleta, num_actividad, motivo) VALUES ('$B', $N, 'Entrenamiento de prueba')" 'permission denied for table solicitud_justificante_dato'
negada "UPDATE de una solicitud" app_deportes "UPDATE solicitud_justificante_dato SET motivo = 'cambiado' WHERE id_solicitud = 1" 'permission denied for table solicitud_justificante_dato'
negada "DELETE de una solicitud" app_deportes "DELETE FROM solicitud_justificante_dato WHERE id_solicitud = 1" 'permission denied for table solicitud_justificante_dato'
permitida "lo que sí conserva: leer las solicitudes" app_deportes "SELECT count(*) FROM solicitud_justificante"

echo; echo "══ El procedimiento sí puede (EXECUTE + SECURITY DEFINER)"
permitida "CALL sp_registrar_solicitud como app_deportes (se deshace con ROLLBACK)" app_deportes \
  "BEGIN; CALL sp_registrar_solicitud('$B', $N::smallint, 'Entrenamiento de prueba', NULL); SELECT 'solicitudes tras la llamada: ' || count(*) FROM solicitud_justificante; ROLLBACK;"
verificar "tras el ROLLBACK la base sigue con las solicitudes de antes" postgres \
  "SELECT count(*) FROM solicitud_justificante_dato WHERE boleta = '$B' AND num_actividad = $N" "0"

echo; echo "══ Por qué SECURITY DEFINER: el mismo procedimiento SIN esa opción se ejecuta con los permisos de quien llama"
como postgres -c "CREATE PROCEDURE sp_prueba_sin_definer(p_boleta VARCHAR, p_num SMALLINT) LANGUAGE sql AS \$\$ INSERT INTO solicitud_justificante_dato (boleta, num_actividad, motivo) VALUES (p_boleta, p_num, 'prueba sin definer') \$\$; GRANT EXECUTE ON PROCEDURE sp_prueba_sin_definer(VARCHAR, SMALLINT) TO rol_app" >/dev/null
negada "app_deportes llama al procedimiento SIN SECURITY DEFINER: falla en el INSERT interno" app_deportes "CALL sp_prueba_sin_definer('$B', $N::smallint)" 'permission denied for table solicitud_justificante_dato'
como postgres -c "DROP PROCEDURE sp_prueba_sin_definer(VARCHAR, SMALLINT)" >/dev/null

echo; echo "══ Quién puede llamar a qué"
negada "consulta_deportes no puede ejecutar procedimientos" consulta_deportes "CALL sp_registrar_solicitud('$B', $N::smallint, 'Entrenamiento de prueba', NULL)" 'permission denied for procedure sp_registrar_solicitud'
negada "app_deportes no abre el cierre de semestre (solo rol_admin)" app_deportes "CALL sp_abrir_evaluacion_beca(CURRENT_DATE, NULL)" 'permission denied for procedure sp_abrir_evaluacion_beca'
permitida "admin_deportes sí (BEGIN … ROLLBACK)" admin_deportes "BEGIN; CALL sp_abrir_evaluacion_beca(CURRENT_DATE, NULL); ROLLBACK;"

echo; echo "══ Bitácora: nadie la escribe directamente, solo el disparador"
negada "app_deportes no puede insertar en bitacora_cambio" app_deportes "INSERT INTO bitacora_cambio (usuario, tabla, operacion, clave, despues) VALUES ('x','estudiante','I','1','{}')" 'permission denied for table bitacora_cambio'
negada "app_deportes no puede ni leerla" app_deportes "SELECT * FROM bitacora_cambio" 'permission denied for table bitacora_cambio'
negada "admin_deportes la lee pero no la modifica" admin_deportes "UPDATE bitacora_cambio SET usuario = 'otro'" 'permission denied for table bitacora_cambio'
permitida "admin_deportes lee la bitácora" admin_deportes "SELECT count(*) >= 0 FROM bitacora_cambio"

echo; echo "══ Datos personales: rol_consulta no llega a ellos"
negada "consulta_deportes sobre la tabla estudiante" consulta_deportes "SELECT telefono FROM estudiante" 'permission denied for table estudiante'
terminar
