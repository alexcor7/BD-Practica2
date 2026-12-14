<?php
// POST /api/cancelar.php {id_solicitud} -> el estudiante retira una solicitud suya que sigue pendiente.
require __DIR__ . '/comun.php';
$u = exigir(['estudiante']); $d = exigir_post();
$id = (string)($d['id_solicitud'] ?? ''); if (!ctype_digit($id)) responder(422, ['ok' => false, 'error' => 'Solicitud inválida']);
try { conectar()->prepare('CALL sp_cancelar_solicitud(CAST(:i AS INTEGER), :b)')->execute([':i' => $id, ':b' => $u['boleta']]); responder(200, ['ok' => true]); }
catch (PDOException $e) { error_bd($e, 'cancelar'); }
