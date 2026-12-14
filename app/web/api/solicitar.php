<?php
// POST /api/solicitar.php {num_actividad, motivo} -> solicitud del estudiante EN SESIÓN. Pasa por sp_registrar_solicitud (valida y es atómico).
require __DIR__ . '/comun.php';
$u = exigir(['estudiante']); $d = exigir_post();
$num = trim((string)($d['num_actividad'] ?? '')); $motivo = trim((string)($d['motivo'] ?? ''));
if (!ctype_digit($num) || $motivo === '' || mb_strlen($motivo) > 250) responder(422, ['ok' => false, 'error' => 'Elige una actividad y escribe el motivo (máximo 250 caracteres)']);
try {
    $st = conectar()->prepare('CALL sp_registrar_solicitud(:b, CAST(:n AS SMALLINT), :m, NULL)');
    $st->execute([':b' => $u['boleta'], ':n' => $num, ':m' => $motivo]);
    $r = $st->fetch(PDO::FETCH_ASSOC);
    responder(201, ['ok' => true, 'folio' => $r['p_id_solicitud'], 'estado' => 'pendiente']);
} catch (PDOException $e) { error_bd($e, 'solicitar'); }
