<?php
// Utilidades comunes de la API: sesión, control de acceso por rol, CSRF y traducción de errores de la base.
require_once __DIR__ . '/db.php';

function iniciar_sesion(): void {
    if (session_status() === PHP_SESSION_ACTIVE) return;
    $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') || (($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https');
    ini_set('session.use_strict_mode', '1'); ini_set('session.use_only_cookies', '1'); ini_set('session.gc_maxlifetime', '7200');
    session_name('escom_sid');
    session_set_cookie_params(['lifetime' => 0, 'path' => '/', 'secure' => $https, 'httponly' => true, 'samesite' => 'Lax']);
    session_start();
    if (isset($_SESSION['u']) && (time() - ($_SESSION['t'] ?? 0)) > 7200) { $_SESSION = []; session_regenerate_id(true); }   // 2 h sin actividad
    if (isset($_SESSION['u'])) $_SESSION['t'] = time();
}
function usuario_actual(): ?array { iniciar_sesion(); return $_SESSION['u'] ?? null; }
function token_csrf(): string { iniciar_sesion(); return $_SESSION['csrf'] ??= bin2hex(random_bytes(24)); }
/** Exige sesión (y uno de los roles dados). 401 si no hay sesión, 403 si el rol no corresponde. */
function exigir(array $roles = []): array {
    $u = usuario_actual();
    if (!$u) responder(401, ['ok' => false, 'error' => 'Inicia sesión para continuar']);
    if ($roles && !in_array($u['rol'], $roles, true)) responder(403, ['ok' => false, 'error' => 'Tu perfil no tiene acceso a esta función']);
    return $u;
}
/** Las peticiones que cambian datos llevan el token CSRF en la cabecera X-CSRF (lo entrega sesion.php). */
function exigir_post(bool $csrf = true): array {
    if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') responder(405, ['ok' => false, 'error' => 'Use POST']);
    if ($csrf) {
        $t = $_SERVER['HTTP_X_CSRF'] ?? '';
        iniciar_sesion();
        if ($t === '' || !hash_equals($_SESSION['csrf'] ?? '', $t)) responder(403, ['ok' => false, 'error' => 'Solicitud no autorizada. Recarga la página e inténtalo de nuevo']);
    }
    $d = json_decode(file_get_contents('php://input'), true);
    return is_array($d) ? $d : $_POST;
}
const MENSAJES_RESTRICCION = [
    'pk_estudiante' => 'Ya hay un estudiante con esa boleta', 'uq_estudiante_correo' => 'Ya hay un estudiante con ese correo',
    'uq_estudiante_nss' => 'Ya hay un estudiante con ese NSS', 'ck_estudiante_boleta' => 'La boleta debe tener 10 dígitos',
    'ck_estudiante_nss' => 'El NSS debe tener 11 dígitos', 'ck_estudiante_carrera' => 'La carrera debe ser ISC, IIA o LCD',
    'ck_d_telefono' => 'Los teléfonos son solo dígitos (10 a 15)', 'ck_d_correo' => 'El correo no tiene un formato válido',
    'ck_d_calificacion' => 'El promedio debe estar entre 0 y 10', 'ck_estudiante_nombre' => 'El nombre y el primer apellido no pueden estar en blanco',
    'fk_estudiante_seleccion' => 'La selección elegida no existe', 'pk_estudiante_telefono_emergencia' => 'Ese teléfono de emergencia ya estaba registrado',
    'uq_usuario_nombre' => 'Ese nombre de usuario ya existe', 'uq_usuario_boleta' => 'Ese estudiante ya tiene cuenta', 'uq_usuario_personal' => 'Esa persona ya tiene cuenta',
    'ck_usuario_nombre' => 'El correo tiene caracteres que no se admiten como usuario (usa letras, números, punto, guion, + o @)',
    'uq_personal_correo' => 'Ya hay una persona del personal con ese correo', 'ck_personal_correo' => 'El correo no tiene un formato válido',
    'ck_personal_telefono' => 'El teléfono son solo dígitos (10 a 15)', 'uq_deporte_nombre' => 'Ya existe un deporte con ese nombre',
    'uq_seleccion_nombre' => 'Ya existe una selección con ese nombre y rama', 'uq_seleccion_entrenador' => 'Ese entrenador ya dirige otra selección',
    'ck_seleccion_rama' => 'La rama debe ser varonil o femenil', 'fk_seleccion_deporte' => 'El deporte elegido no existe', 'fk_seleccion_entrenador' => 'El entrenador elegido no existe',
    'ck_actividad_horas' => 'La hora de fin debe ser posterior a la de inicio', 'ck_actividad_tipo' => 'El tipo de actividad no es válido',
    'pk_actividad_deportiva' => 'Esa actividad ya existe, intenta de nuevo', 'uq_actividad_horario' => 'Esa selección ya tiene una actividad a esa fecha y hora',
];
/** Traduce un error de la base a (código HTTP, mensaje para el usuario). Los mensajes de nuestras reglas (RAISE) se muestran; el detalle técnico no. */
function error_bd(PDOException $e, string $donde): void {
    $estado = $e->errorInfo[0] ?? '';
    $texto = (string)($e->errorInfo[2] ?? $e->getMessage());
    $propio = !preg_match('/violates|constraint|duplicate key|invalid input|value too long|out of range/i', $texto);
    $linea = trim(preg_replace('/^ERROR:\s*/', '', strtok($texto, "\n")));
    preg_match('/constraint "([^"]+)"/', $texto, $m); $restriccion = $m[1] ?? '';
    $msg = $propio ? $linea : (MENSAJES_RESTRICCION[$restriccion] ?? null);
    switch ($estado) {
        case '23505': responder(409, ['ok' => false, 'error' => $msg ?? 'Registro duplicado']);
        case 'P0002': responder(404, ['ok' => false, 'error' => $msg ?? 'No se encontró lo solicitado']);
        case '42501': responder(403, ['ok' => false, 'error' => $msg ?? 'No tienes permiso para esa operación']);
        case '23514': case '23503': case '23502': case '22001': case '22P02': case '22003':
            responder(422, ['ok' => false, 'error' => $msg ?? 'Hay un dato inválido']);
    }
    falla_bd($e, $donde);
}
