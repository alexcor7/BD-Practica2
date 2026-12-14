<?php
// Conexion y utilidades. Las credenciales vienen del ENTORNO DEL SERVIDOR, nunca del navegador ni del repositorio.
//   DATABASE_URL = postgresql://usuario:clave@host/basededatos?sslmode=require   (Neon la entrega asi)
//   o bien DB_HOST / DB_PORT / DB_NAME / DB_USER / DB_PASSWORD (docker-compose local).
function conectar(string $perfil = 'app'): PDO {
    $url = getenv($perfil === 'admin' ? 'ADMIN_DATABASE_URL' : 'DATABASE_URL');
    if ($perfil === 'admin' && !$url && !getenv('ADMIN_DB_USER')) { responder(503, ['ok' => false, 'error' => 'Las funciones de administración no están configuradas en este servidor']); }
    if ($url) {
        $p = parse_url($url);
        $q = []; parse_str($p['query'] ?? '', $q);
        $host = $q['host'] ?? ($p['host'] ?? '');
        $puerto = $p['port'] ?? 5432;
        $base = ltrim($p['path'] ?? '', '/');
        $usuario = urldecode($p['user'] ?? ''); $clave = urldecode($p['pass'] ?? '');
        $ssl = $q['sslmode'] ?? 'require';
    } else {
        $pre = $perfil === 'admin' ? 'ADMIN_DB_' : 'DB_';
        $host = getenv('DB_HOST') ?: 'db'; $puerto = getenv('DB_PORT') ?: 5432; $base = getenv('DB_NAME') ?: 'deportes';
        $usuario = getenv($pre . 'USER') ?: ''; $clave = getenv($pre . 'PASSWORD') ?: ''; $ssl = getenv('DB_SSLMODE') ?: 'prefer';
    }
    if ($host === '' || $usuario === '' || $clave === '' || $base === '') { responder(500, ['ok' => false, 'error' => 'Servidor sin configurar']); }
    $dsn = "pgsql:host=$host;port=$puerto;dbname=$base;sslmode=$ssl";
    // El "pooler" de Neon (host con -pooler) usa PgBouncer en modo transaccion: ahi se preparan las sentencias en el cliente.
    $emular = strpos($host, '-pooler') !== false;
    return new PDO($dsn, $usuario, $clave, [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_EMULATE_PREPARES => $emular, PDO::ATTR_TIMEOUT => 15]);
}
// CORS: solo si la interfaz se aloja en otro origen (p. ej. GitHub Pages) y ese origen esta permitido por configuracion.
function cors(): void {
    $permitido = getenv('ALLOWED_ORIGIN');
    $origen = $_SERVER['HTTP_ORIGIN'] ?? '';
    if ($permitido && $origen === $permitido) {
        header("Access-Control-Allow-Origin: $permitido");
        header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
        header('Access-Control-Allow-Headers: Content-Type');
        header('Vary: Origin');
    }
    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') { http_response_code(204); exit; }
}
function responder(int $codigo, array $datos): void {
    http_response_code($codigo);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    echo json_encode($datos, JSON_UNESCAPED_UNICODE);
    exit;
}
function falla_bd(PDOException $e, string $donde): void {
    error_log("$donde: " . $e->getMessage());               // el detalle se queda en el log del servidor
    responder(500, ['ok' => false, 'error' => 'No se pudo consultar la base de datos']);
}
