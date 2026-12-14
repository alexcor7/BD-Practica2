<?php
// POST /api/logout.php -> cierra la sesión en el servidor.
require __DIR__ . '/comun.php';
exigir_post();
$_SESSION = [];
if (ini_get('session.use_cookies')) { $p = session_get_cookie_params(); setcookie(session_name(), '', time() - 3600, $p['path'], '', $p['secure'], true); }
session_destroy();
responder(200, ['ok' => true]);
