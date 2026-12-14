<?php
// Administración (solo rol admin). Usa la conexión de administración (ADMIN_DATABASE_URL → rol admin_deportes), no la de la aplicación.
//   GET  /api/admin.php?accion=usuarios|bitacora|catalogos
//   POST /api/admin.php {accion: crear_personal|resolver_cuenta|restablecer_clave|activar|desbloquear|crear_deporte|crear_seleccion|asignar_entrenador|estado_seleccion|evaluacion_beca, ...}
require __DIR__ . '/comun.php';
$u = exigir(['admin']);
try {
    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'GET') {
        $pdo = conectar('admin'); $a = $_GET['accion'] ?? 'usuarios';
        if ($a === 'usuarios') responder(200, ['ok' => true, 'usuarios' => $pdo->query('SELECT id_usuario, nombre_usuario, rol, nombre, activo, estado, telefono, certificacion, intentos_fallidos, bloqueado_hasta, ultimo_acceso FROM v_usuario_lista ORDER BY (estado = \'pendiente\') DESC, rol, nombre')->fetchAll(PDO::FETCH_ASSOC)]);
        if ($a === 'bitacora') responder(200, ['ok' => true, 'bitacora' => $pdo->query('SELECT fecha, nombre_usuario, evento FROM acceso_bitacora ORDER BY id_acceso DESC LIMIT 60')->fetchAll(PDO::FETCH_ASSOC)]);
        if ($a === 'catalogos') responder(200, ['ok' => true,
            'deportes' => $pdo->query('SELECT id_deporte, nombre FROM deporte ORDER BY nombre')->fetchAll(PDO::FETCH_ASSOC),
            'selecciones' => $pdo->query('SELECT id_seleccion, nombre, rama, estado, deporte, id_entrenador, entrenador, correo_entrenador, estudiantes FROM v_seleccion_admin ORDER BY deporte, rama')->fetchAll(PDO::FETCH_ASSOC),
            'entrenadores' => $pdo->query("SELECT id_personal, nombre, correo, id_seleccion FROM v_entrenador_lista WHERE estado_cuenta = 'activa' ORDER BY nombre")->fetchAll(PDO::FETCH_ASSOC)]);
        responder(422, ['ok' => false, 'error' => 'Acción desconocida']);
    }
    $d = exigir_post(); $pdo = conectar('admin'); $a = (string)($d['accion'] ?? '');
    $c = fn(string $k): string => trim((string)($d[$k] ?? ''));
    $ent = function (string $k) use ($d): int { $v = (string)($d[$k] ?? ''); if (!ctype_digit($v)) responder(422, ['ok' => false, 'error' => 'Falta elegir un valor (' . $k . ')']); return (int)$v; };
    if ($a === 'crear_personal') {
        $tipo = strtoupper($c('tipo')); if (!in_array($tipo, ['ENTRENADOR', 'GESTOR'], true)) responder(422, ['ok' => false, 'error' => 'Elige si es entrenador o gestor']);
        if ($c('nombre') === '' || $c('telefono') === '' || $c('correo') === '' || (string)($d['clave'] ?? '') === '') responder(422, ['ok' => false, 'error' => 'Faltan datos: nombre, teléfono, correo y clave']);
        $st = $pdo->prepare('SELECT fn_crear_personal(:n, :t, :c, :tipo, :det, :cl)');
        $st->execute([':n' => $c('nombre'), ':t' => $c('telefono'), ':c' => $c('correo'), ':tipo' => $tipo, ':det' => $c('detalle'), ':cl' => (string)$d['clave']]);
        responder(201, ['ok' => true, 'id_usuario' => $st->fetchColumn()]);
    }
    if ($a === 'resolver_cuenta') { $pdo->prepare('SELECT fn_resolver_cuenta(CAST(:i AS INTEGER), :a)')->execute([':i' => $ent('id_usuario'), ':a' => !empty($d['aprobar']) ? 't' : 'f']); responder(200, ['ok' => true]); }
    if ($a === 'restablecer_clave') { $pdo->prepare('SELECT fn_restablecer_clave(CAST(:i AS INTEGER), :c)')->execute([':i' => $ent('id_usuario'), ':c' => (string)($d['clave'] ?? '')]); responder(200, ['ok' => true]); }
    if ($a === 'activar') { $pdo->prepare('SELECT fn_establecer_activo(CAST(:i AS INTEGER), :a)')->execute([':i' => $ent('id_usuario'), ':a' => !empty($d['activo']) ? 't' : 'f']); responder(200, ['ok' => true]); }
    if ($a === 'desbloquear') { $pdo->prepare('SELECT fn_desbloquear_usuario(CAST(:i AS INTEGER))')->execute([':i' => $ent('id_usuario')]); responder(200, ['ok' => true]); }
    if ($a === 'crear_deporte') {
        if ($c('nombre') === '') responder(422, ['ok' => false, 'error' => 'Escribe el nombre del deporte']);
        $st = $pdo->prepare('SELECT fn_crear_deporte(:n, :d)'); $st->execute([':n' => $c('nombre'), ':d' => $c('descripcion')]); responder(201, ['ok' => true, 'id_deporte' => $st->fetchColumn()]);
    }
    if ($a === 'crear_seleccion') {
        if ($c('nombre') === '') responder(422, ['ok' => false, 'error' => 'Escribe el nombre de la selección']);
        $st = $pdo->prepare('SELECT fn_crear_seleccion(:n, :r, CAST(:d AS INTEGER), CAST(:e AS INTEGER))');
        $st->execute([':n' => $c('nombre'), ':r' => $c('rama'), ':d' => $ent('id_deporte'), ':e' => $ent('id_entrenador')]); responder(201, ['ok' => true, 'id_seleccion' => $st->fetchColumn()]);
    }
    if ($a === 'asignar_entrenador') { $pdo->prepare('SELECT fn_asignar_entrenador(CAST(:s AS INTEGER), CAST(:e AS INTEGER))')->execute([':s' => $ent('id_seleccion'), ':e' => $ent('id_entrenador')]); responder(200, ['ok' => true]); }
    if ($a === 'estado_seleccion') {
        if (!in_array($c('estado'), ['activa', 'inactiva'], true)) responder(422, ['ok' => false, 'error' => 'Estado inválido']);
        $pdo->prepare('SELECT fn_estado_seleccion(CAST(:s AS INTEGER), :e)')->execute([':s' => $ent('id_seleccion'), ':e' => $c('estado')]); responder(200, ['ok' => true]);
    }
    if ($a === 'evaluacion_beca') {
        $st = $pdo->prepare('CALL sp_abrir_evaluacion_beca(CURRENT_DATE, NULL)'); $st->execute();
        responder(200, ['ok' => true, 'evaluadas' => (int)$st->fetch(PDO::FETCH_ASSOC)['p_evaluadas']]);
    }
    responder(422, ['ok' => false, 'error' => 'Acción desconocida']);
} catch (PDOException $e) { error_bd($e, 'admin'); }
