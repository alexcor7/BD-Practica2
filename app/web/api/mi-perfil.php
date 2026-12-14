<?php
// GET /api/mi-perfil.php -> datos del estudiante EN SESIÓN (la boleta sale de la sesión, no del navegador), documentos, solicitudes con sus firmas y actividades.
require __DIR__ . '/comun.php';
$u = exigir(['estudiante']); $boleta = $u['boleta'];
try {
    $pdo = conectar();
    $q = function (string $sql, array $p) use ($pdo) { $t = $pdo->prepare($sql); $t->execute($p); return $t->fetchAll(PDO::FETCH_ASSOC); };
    $e = $q("SELECT e.boleta, e.nombre, e.apellido_paterno, e.apellido_materno, e.carrera, e.promedio, e.adeudos, e.telefono, e.fecha_registro,
                    s.id_seleccion, s.nombre AS seleccion, s.rama, d.nombre AS deporte, p.nombre AS entrenador,
                    (SELECT count(*) FROM estudiante_telefono_emergencia t WHERE t.boleta = e.boleta) AS contactos
               FROM estudiante e JOIN seleccion s ON s.id_seleccion = e.id_seleccion JOIN deporte d ON d.id_deporte = s.id_deporte
               JOIN personal_deportivo p ON p.id_personal = s.id_entrenador WHERE e.boleta = :b AND e.fecha_baja IS NULL", [':b' => $boleta])[0] ?? null;
    if (!$e) responder(404, ['ok' => false, 'error' => 'Tu ficha de estudiante no está activa']);
    $e['telefono'] = substr($e['telefono'], 0, 2) . ' •••• ' . substr($e['telefono'], -4);       // dato personal: solo enmascarado
    $e['elegible_beca'] = ((float)$e['promedio'] >= 6.0 && (int)$e['adeudos'] <= 1);
    $docs = $q("SELECT tipo_documento, fecha_emision, fecha_vencimiento,
                       CASE WHEN fecha_vencimiento < CURRENT_DATE THEN 'vencido' WHEN fecha_vencimiento < CURRENT_DATE + 30 THEN 'por vencer' ELSE 'vigente' END AS estado
                  FROM documento_medico WHERE boleta = :b ORDER BY fecha_vencimiento DESC", [':b' => $boleta]);
    $sol = $q("SELECT sj.id_solicitud, a.tipo_actividad, a.fecha, sj.estado, sj.motivo,
                      (SELECT au.resultado FROM autorizacion au WHERE au.id_solicitud = sj.id_solicitud AND au.tipo_revisor = 'ENTRENADOR') AS firma_entrenador,
                      (SELECT au.resultado FROM autorizacion au WHERE au.id_solicitud = sj.id_solicitud AND au.tipo_revisor = 'GESTOR') AS firma_gestor,
                      (SELECT au.observacion FROM autorizacion au WHERE au.id_solicitud = sj.id_solicitud AND au.resultado = 'rechazada' LIMIT 1) AS motivo_rechazo,
                      j.id_justificante, j.fecha_caducidad, j.estado AS estado_justificante
                 FROM solicitud_justificante sj JOIN actividad_deportiva a ON a.id_seleccion = sj.id_seleccion AND a.num_actividad = sj.num_actividad
                 LEFT JOIN justificante j ON j.id_solicitud = sj.id_solicitud
                WHERE sj.boleta = :b ORDER BY sj.id_solicitud DESC", [':b' => $boleta]);
    $act = $q("SELECT a.num_actividad, a.tipo_actividad, a.fecha, a.hora_inicio, a.hora_fin, a.lugar,
                      EXISTS (SELECT 1 FROM solicitud_justificante sj WHERE sj.boleta = :b AND sj.num_actividad = a.num_actividad) AS ya_solicitada
                 FROM actividad_deportiva a WHERE a.id_seleccion = :s AND a.fecha >= CURRENT_DATE ORDER BY a.fecha, a.hora_inicio LIMIT 15",
              [':b' => $boleta, ':s' => $e['id_seleccion']]);
    responder(200, ['ok' => true, 'estudiante' => $e, 'documentos' => $docs, 'solicitudes' => $sol, 'actividades' => $act]);
} catch (PDOException $e) { falla_bd($e, 'mi-perfil'); }
