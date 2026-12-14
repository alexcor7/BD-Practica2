<?php
// Administración (solo rol admin). Usa la conexión de administración (ADMIN_DATABASE_URL → rol admin_deportes), no la de la aplicación.
//   GET  /api/admin.php?accion=usuarios|bitacora|personal
//   POST /api/admin.php {accion: crear_usuario|activar|desbloquear|evaluacion_beca, ...}
require __DIR__ . '/comun.php';
$u = exigir(['admin']);
try {
    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'GET') {
        $pdo = conectar('admin'); $a = $_GET['accion'] ?? 'usuarios';
        if ($a === 'usuarios') responder(200, ['ok' => true, 'usuarios' => $pdo->query('SELECT id_usuario, nombre_usuario, rol, nombre, activo, intentos_fallidos, bloqueado_hasta, ultimo_acceso FROM v_usuario_lista ORDER BY rol, nombre_usuario')->fetchAll(PDO::FETCH_ASSOC)]);
        if ($a === 'bitacora') responder(200, ['ok' => true, 'bitacora' => $pdo->query('SELECT fecha, nombre_usuario, evento FROM acceso_bitacora ORDER BY id_acceso DESC LIMIT 50')->fetchAll(PDO::FETCH_ASSOC)]);
        if ($a === 'personal') responder(200, ['ok' => true, 'personal' => $pdo->query("SELECT p.id_personal, p.nombre, p.tipo FROM personal_deportivo p WHERE NOT EXISTS (SELECT 1 FROM v_usuario_lista v WHERE v.id_personal = p.id_personal) ORDER BY p.tipo, p.nombre")->fetchAll(PDO::FETCH_ASSOC)]);
        responder(422, ['ok' => false, 'error' => 'Acción desconocida']);
    }
    $d = exigir_post(); $pdo = conectar('admin'); $a = (string)($d['accion'] ?? '');
    if ($a === 'crear_usuario') {
        $rol = (string)($d['rol'] ?? '');
        if (!in_array($rol, ['entrenador', 'gestor'], true)) responder(422, ['ok' => false, 'error' => 'Desde aquí solo se crean cuentas de entrenador o gestor']);
        $id = (string)($d['id_personal'] ?? ''); if (!ctype_digit($id)) responder(422, ['ok' => false, 'error' => 'Elige a la persona']);
        $st = $pdo->prepare('SELECT fn_crear_usuario(:n, :c, :r, NULL, CAST(:p AS INTEGER))');
        $st->execute([':n' => trim((string)($d['usuario'] ?? '')), ':c' => (string)($d['clave'] ?? ''), ':r' => $rol, ':p' => $id]);
        responder(201, ['ok' => true, 'id_usuario' => $st->fetchColumn()]);
    }
    if ($a === 'activar' || $a === 'desbloquear') {
        $id = (string)($d['id_usuario'] ?? ''); if (!ctype_digit($id)) responder(422, ['ok' => false, 'error' => 'Usuario inválido']);
        if ($a === 'activar') $pdo->prepare('SELECT fn_establecer_activo(CAST(:i AS INTEGER), :a)')->execute([':i' => $id, ':a' => !empty($d['activo']) ? 't' : 'f']);
        else $pdo->prepare('SELECT fn_desbloquear_usuario(CAST(:i AS INTEGER))')->execute([':i' => $id]);
        responder(200, ['ok' => true]);
    }
    if ($a === 'evaluacion_beca') {
        $st = $pdo->prepare('CALL sp_abrir_evaluacion_beca(CURRENT_DATE, NULL)'); $st->execute();
        responder(200, ['ok' => true, 'evaluadas' => (int)$st->fetch(PDO::FETCH_ASSOC)['p_evaluadas']]);
    }
    responder(422, ['ok' => false, 'error' => 'Acción desconocida']);
} catch (PDOException $e) { error_bd($e, 'admin'); }
