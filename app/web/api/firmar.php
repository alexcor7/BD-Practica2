<?php
// POST /api/firmar.php {id_solicitud, resultado: autorizada|rechazada, observacion}
// Firma la persona EN SESIÓN (entrenador o gestor): su id sale de la sesión. La base comprueba que el entrenador dirige esa selección
// y que el gestor firma después del entrenador (sp_firmar_solicitud).
require __DIR__ . '/comun.php';
$u = exigir(['entrenador', 'gestor']); $d = exigir_post();
$id = (string)($d['id_solicitud'] ?? ''); $res = (string)($d['resultado'] ?? ''); $obs = trim((string)($d['observacion'] ?? ''));
if (!ctype_digit($id) || !in_array($res, ['autorizada', 'rechazada'], true) || mb_strlen($obs) > 250) responder(422, ['ok' => false, 'error' => 'Solicitud, resultado u observación inválidos']);
if ($res === 'rechazada' && mb_strlen($obs) < 5) responder(422, ['ok' => false, 'error' => 'Al rechazar, explica el motivo (mínimo 5 caracteres)']);
try {
    $st = conectar()->prepare('CALL sp_firmar_solicitud(CAST(:i AS INTEGER), CAST(:p AS INTEGER), :r, :o, 30, NULL)');
    $st->execute([':i' => $id, ':p' => $u['id_personal'], ':r' => $res, ':o' => $obs !== '' ? $obs : null]);
    $r = $st->fetch(PDO::FETCH_ASSOC);
    responder(200, ['ok' => true, 'estado' => $r['p_estado_final']]);
} catch (PDOException $e) { error_bd($e, 'firmar'); }
