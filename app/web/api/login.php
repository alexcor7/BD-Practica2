<?php
// POST /api/login.php {usuario, clave}. La verificación y el bloqueo (5 fallos → 15 min) los hace la base (fn_autenticar).
require __DIR__ . '/comun.php';
$d = exigir_post();
$usuario = trim((string)($d['usuario'] ?? '')); $clave = (string)($d['clave'] ?? '');
if ($usuario === '' || $clave === '' || strlen($usuario) > 100 || strlen($clave) > 200) responder(422, ['ok' => false, 'error' => 'Escribe tu usuario y tu clave']);
try {
    $st = conectar()->prepare('SELECT * FROM fn_autenticar(:u, :c)');
    $st->execute([':u' => $usuario, ':c' => $clave]);
    $r = $st->fetch(PDO::FETCH_ASSOC);
} catch (PDOException $e) { falla_bd($e, 'login'); }
if (($r['resultado'] ?? '') === 'bloqueado') responder(429, ['ok' => false, 'error' => 'Demasiados intentos fallidos. Espera 15 minutos o pide al administrador que desbloquee tu cuenta']);
if (($r['resultado'] ?? '') === 'pendiente') responder(403, ['ok' => false, 'pendiente' => true, 'error' => 'Tu cuenta de entrenador está pendiente de aprobación. El administrador debe aprobarla antes de que puedas entrar']);
if (($r['resultado'] ?? '') !== 'ok') responder(401, ['ok' => false, 'error' => 'Usuario o clave incorrectos']);
iniciar_sesion(); session_regenerate_id(true);                     // evita la fijación de sesión
$_SESSION['u'] = ['id' => (int)$r['id_usuario'], 'rol' => $r['rol'], 'boleta' => $r['boleta'], 'id_personal' => $r['id_personal'] !== null ? (int)$r['id_personal'] : null, 'nombre' => $r['nombre_mostrar']];
$_SESSION['t'] = time(); $_SESSION['csrf'] = bin2hex(random_bytes(24));
responder(200, ['ok' => true, 'usuario' => ['rol' => $r['rol'], 'nombre' => $r['nombre_mostrar']], 'csrf' => $_SESSION['csrf']]);
