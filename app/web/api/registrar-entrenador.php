<?php
// POST /api/registrar-entrenador.php -> alta pública del entrenador. Crea su ficha y una cuenta PENDIENTE (sp_registrar_entrenador):
// no puede iniciar sesión ni firmar nada hasta que el administrador la apruebe. Su usuario es su correo.
require __DIR__ . '/comun.php';
$d = exigir_post(false);
$c = fn(string $k): string => trim((string)($d[$k] ?? ''));
$faltan = array_values(array_filter(['nombre', 'telefono', 'correo'], fn($k) => $c($k) === ''));
if ((string)($d['clave'] ?? '') === '') $faltan[] = 'clave';
if ($faltan) responder(422, ['ok' => false, 'error' => 'Faltan campos: ' . implode(', ', $faltan)]);
try {
    conectar()->prepare('CALL sp_registrar_entrenador(:n, :t, :c, :cert, :cl)')->execute([':n' => $c('nombre'), ':t' => $c('telefono'), ':c' => $c('correo'), ':cert' => $c('certificacion'), ':cl' => (string)$d['clave']]);
    responder(201, ['ok' => true, 'mensaje' => 'Solicitud enviada. Cuando el administrador apruebe tu cuenta podrás entrar con tu correo y tu clave.']);
} catch (PDOException $e) { error_bd($e, 'registrar-entrenador'); }
