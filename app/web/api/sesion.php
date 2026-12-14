<?php
// GET /api/sesion.php -> ¿hay sesión?  Entrega también el token CSRF que deben enviar las peticiones POST.
require __DIR__ . '/comun.php';
$u = usuario_actual();
responder(200, ['ok' => true, 'autenticado' => (bool)$u, 'usuario' => $u ? ['rol' => $u['rol'], 'nombre' => $u['nombre']] : null, 'csrf' => token_csrf()]);
