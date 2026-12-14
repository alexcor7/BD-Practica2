<?php
// POST /api/cambiar-clave.php {actual, nueva}
require __DIR__ . '/comun.php';
$u = exigir(); $d = exigir_post();
try {
    $st = conectar()->prepare('SELECT fn_cambiar_clave(:i, :a, :n)');
    $st->execute([':i' => $u['id'], ':a' => (string)($d['actual'] ?? ''), ':n' => (string)($d['nueva'] ?? '')]);
    if (!$st->fetchColumn()) responder(403, ['ok' => false, 'error' => 'La clave actual no es correcta']);
    responder(200, ['ok' => true]);
} catch (PDOException $e) { error_bd($e, 'cambiar-clave'); }
