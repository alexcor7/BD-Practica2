<?php
// GET /api/justificante.php?id=N -> datos del justificante para mostrarlo/imprimirlo. El estudiante solo ve los suyos; el personal, los de su ámbito.
require __DIR__ . '/comun.php';
$u = exigir(['estudiante', 'entrenador', 'gestor', 'admin']);
$id = $_GET['id'] ?? ''; if (!ctype_digit($id)) responder(422, ['ok' => false, 'error' => 'Justificante inválido']);
try {
    $t = conectar()->prepare("SELECT j.id_justificante, j.fecha_emision, j.fecha_caducidad, j.estado, sj.id_solicitud, sj.boleta,
            e.nombre || ' ' || e.apellido_paterno || COALESCE(' ' || e.apellido_materno, '') AS estudiante, e.carrera, e.id_seleccion,
            s.nombre || ' (' || s.rama || ')' AS seleccion, a.tipo_actividad, a.fecha AS fecha_actividad, sj.motivo,
            (SELECT p.nombre FROM autorizacion au JOIN personal_deportivo p ON p.id_personal = au.id_personal WHERE au.id_solicitud = sj.id_solicitud AND au.tipo_revisor = 'ENTRENADOR') AS firma_entrenador,
            (SELECT p.nombre FROM autorizacion au JOIN personal_deportivo p ON p.id_personal = au.id_personal WHERE au.id_solicitud = sj.id_solicitud AND au.tipo_revisor = 'GESTOR') AS firma_gestor,
            s.id_entrenador
          FROM justificante j JOIN solicitud_justificante sj ON sj.id_solicitud = j.id_solicitud JOIN estudiante e ON e.boleta = sj.boleta
          JOIN seleccion s ON s.id_seleccion = sj.id_seleccion JOIN actividad_deportiva a ON a.id_seleccion = sj.id_seleccion AND a.num_actividad = sj.num_actividad
         WHERE j.id_justificante = :i");
    $t->execute([':i' => (int)$id]); $j = $t->fetch(PDO::FETCH_ASSOC);
    $permitido = $j && ($u['rol'] === 'admin' || $u['rol'] === 'gestor' || ($u['rol'] === 'estudiante' && $j['boleta'] === $u['boleta']) || ($u['rol'] === 'entrenador' && (int)$j['id_entrenador'] === $u['id_personal']));
    if (!$permitido) responder(404, ['ok' => false, 'error' => 'No se encontró ese justificante']);   // 404 y no 403: no se revela que existe
    unset($j['id_entrenador']); responder(200, ['ok' => true, 'justificante' => $j]);
} catch (PDOException $e) { falla_bd($e, 'justificante'); }
