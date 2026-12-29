#!/usr/bin/env bash
# Ejercicio 2.2 · Pruebas de las tres vistas y del rol de consulta de la práctica 4.
cd "$(dirname "$0")" && . ./lib.sh
echo "══ Vista 1 · REPORTE (v_solicitud_detalle): siete tablas en una sola consulta"
verificar "la vista devuelve una fila por solicitud (las mismas que solicitud_justificante_dato)" postgres \
   "SELECT (SELECT count(*) FROM v_solicitud_detalle) = (SELECT count(*) FROM solicitud_justificante_dato)" "t"
permitida "consulta_deportes puede leer el reporte" consulta_deportes \
   "SELECT estado_solicitud, count(*) FROM v_solicitud_detalle GROUP BY 1 ORDER BY 1"

echo; echo "══ Vista 2 · SEGURIDAD (v_estudiante_publico): rol_consulta lee la vista pero NO la tabla original"
permitida "consulta_deportes lee la vista de seguridad" consulta_deportes "SELECT count(*) FROM v_estudiante_publico"
verificar "las columnas de la vista no incluyen datos personales" postgres \
   "SELECT count(*) FROM information_schema.columns WHERE table_name = 'v_estudiante_publico' AND column_name IN ('nss','telefono','correo')" "0"
negada "la vista no tiene la columna nss" consulta_deportes "SELECT nss FROM v_estudiante_publico" 'column "nss" does not exist'
negada "consulta_deportes NO puede leer la tabla original" consulta_deportes "SELECT * FROM estudiante" 'permission denied for table estudiante'
negada "tampoco el nss por la tabla" consulta_deportes "SELECT nss FROM estudiante" 'permission denied for table estudiante'
negada "ni por la vista v_estudiante_activo (SELECT * FROM estudiante), que se le retiró" consulta_deportes "SELECT nss FROM v_estudiante_activo" 'permission denied for view v_estudiante_activo'

echo; echo "══ Vista 3 · ¿actualizable? (v_estudiante_contacto)"
echo "  El catálogo dice qué vistas acepta el gestor como actualizables:"
como postgres -c "SELECT table_name AS vista, is_updatable AS actualizable, is_insertable_into AS admite_insert FROM information_schema.views WHERE table_name IN ('v_solicitud_detalle','v_estudiante_publico','v_estudiante_contacto','v_estudiante_activo') ORDER BY 1" | sed 's/^/    /'
verificar "v_estudiante_contacto es actualizable" postgres "SELECT is_updatable FROM information_schema.views WHERE table_name = 'v_estudiante_contacto'" "YES"
verificar "v_solicitud_detalle (7 tablas) NO es actualizable" postgres "SELECT is_updatable FROM information_schema.views WHERE table_name = 'v_solicitud_detalle'" "NO"
B="$(como postgres -At -c "SELECT min(boleta) FROM estudiante WHERE fecha_baja IS NULL")"
permitida "UPDATE del teléfono a través de la vista, como app_deportes (BEGIN … ROLLBACK)" app_deportes \
   "BEGIN; UPDATE v_estudiante_contacto SET telefono = '5511112222' WHERE boleta = '$B'; SELECT 'se actualizó el teléfono de ' || boleta || ' en la tabla estudiante: ' || (SELECT telefono FROM estudiante e WHERE e.boleta = v.boleta) FROM v_estudiante_contacto v WHERE boleta = '$B'; ROLLBACK;"
negada "WITH CHECK OPTION: no deja darle de baja a través de la vista (el renglón dejaría de verse en ella)" postgres \
   "UPDATE v_estudiante_contacto SET fecha_baja = DATE '2026-11-01' WHERE boleta = '$B'" 'violates check option'
negada "v_solicitud_detalle: el gestor no sabe a qué tabla escribir" postgres \
   "UPDATE v_solicitud_detalle SET estado_solicitud = 'rechazada' WHERE id_solicitud = 1" 'cannot update view|Views that do not select from a single table'
verificar "la fila no cambió tras los intentos" postgres "SELECT fecha_baja IS NULL FROM estudiante WHERE boleta = '$B'" "t"
terminar
