<?php
// GET /api/perfil.php?boleta=...  -> datos del estudiante (sin NSS, telefono enmascarado), seleccion, documentos y solicitudes.
require __DIR__ . '/db.php';
cors();
$boleta = trim($_GET['boleta'] ?? '');
if (!preg_match('/^[0-9]{10}$/', $boleta)) { responder(422, ['ok' => false, 'error' => 'La boleta debe tener 10 digitos']); }
try {
    $pdo = conectar();
    $st = $pdo->prepare(
        "SELECT e.boleta, e.nombre, e.apellido_paterno, e.apellido_materno, e.carrera, e.promedio, e.adeudos,
                e.telefono, e.fecha_registro, s.id_seleccion, s.nombre AS seleccion, s.rama, d.nombre AS deporte,
                p.nombre AS entrenador,
                (SELECT count(*) FROM estudiante_telefono_emergencia t WHERE t.boleta = e.boleta) AS contactos
           FROM estudiante e
           JOIN seleccion s ON s.id_seleccion = e.id_seleccion
           JOIN deporte d ON d.id_deporte = s.id_deporte
           JOIN personal_deportivo p ON p.id_personal = s.id_entrenador
          WHERE e.boleta = :b AND e.fecha_baja IS NULL");
    $st->execute([':b' => $boleta]);
    $e = $st->fetch(PDO::FETCH_ASSOC);
    if (!$e) { responder(404, ['ok' => false, 'error' => 'No hay un estudiante activo con esa boleta']); }
    $e['telefono'] = substr($e['telefono'], 0, 2) . ' •••• ' . substr($e['telefono'], -4);   // dato personal: solo se muestra enmascarado
    $e['elegible_beca'] = ((float)$e['promedio'] >= 6.0 && (int)$e['adeudos'] <= 1);

    $docs = $pdo->prepare("SELECT tipo_documento, fecha_emision, fecha_vencimiento,
                                  CASE WHEN fecha_vencimiento < CURRENT_DATE THEN 'vencido'
                                       WHEN fecha_vencimiento < CURRENT_DATE + 30 THEN 'por vencer' ELSE 'vigente' END AS estado
                             FROM documento_medico WHERE boleta = :b ORDER BY fecha_vencimiento DESC");
    $docs->execute([':b' => $boleta]);
    $sol = $pdo->prepare("SELECT sj.id_solicitud, a.tipo_actividad, a.fecha, sj.estado, sj.motivo
                            FROM solicitud_justificante sj
                            JOIN actividad_deportiva a ON a.id_seleccion = sj.id_seleccion AND a.num_actividad = sj.num_actividad
                           WHERE sj.boleta = :b ORDER BY sj.id_solicitud DESC");
    $sol->execute([':b' => $boleta]);
    $act = $pdo->prepare("SELECT num_actividad, tipo_actividad, fecha, hora_inicio, hora_fin, lugar
                            FROM actividad_deportiva WHERE id_seleccion = :s AND fecha >= CURRENT_DATE ORDER BY fecha, hora_inicio LIMIT 10");
    $act->execute([':s' => $e['id_seleccion']]);
    responder(200, ['ok' => true, 'estudiante' => $e, 'documentos' => $docs->fetchAll(PDO::FETCH_ASSOC),
                    'solicitudes' => $sol->fetchAll(PDO::FETCH_ASSOC), 'actividades' => $act->fetchAll(PDO::FETCH_ASSOC)]);
} catch (PDOException $e) { falla_bd($e, 'perfil'); }
