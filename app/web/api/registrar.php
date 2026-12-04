<?php
// POST /api/registrar.php  -> registra un estudiante y su telefono de emergencia en UNA transaccion.
require __DIR__ . '/db.php';
cors();
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') { responder(405, ['ok' => false, 'error' => 'Use POST']); }

$entrada = json_decode(file_get_contents('php://input'), true);
if (!is_array($entrada)) { $entrada = $_POST; }
$campo = fn(string $k): string => trim((string)($entrada[$k] ?? ''));

$obligatorios = ['boleta', 'nombre', 'apellido_paterno', 'telefono', 'correo', 'nss', 'carrera', 'promedio', 'id_seleccion', 'telefono_emergencia'];
$faltan = array_values(array_filter($obligatorios, fn($k) => $campo($k) === ''));
if ($faltan) { responder(422, ['ok' => false, 'error' => 'Faltan campos: ' . implode(', ', $faltan)]); }
if (!is_numeric($campo('promedio')) || !ctype_digit($campo('id_seleccion'))) {
    responder(422, ['ok' => false, 'error' => 'promedio o seleccion con formato invalido']);
}

// Mensajes claros para las restricciones de la base (la validacion de verdad vive en la base, no aqui).
$mensajes = [
    'pk_estudiante'              => 'Ya hay un estudiante con esa boleta',
    'uq_estudiante_correo'       => 'Ya hay un estudiante con ese correo',
    'uq_estudiante_nss'          => 'Ya hay un estudiante con ese NSS',
    'ck_estudiante_boleta'       => 'La boleta debe tener 10 digitos',
    'ck_estudiante_nss'          => 'El NSS debe tener 11 digitos',
    'ck_estudiante_carrera'      => 'La carrera debe ser ISC, IIA o LCD',
    'ck_d_telefono'              => 'Los telefonos son solo digitos (10 a 15)',
    'ck_d_correo'                => 'El correo no tiene un formato valido',
    'ck_d_calificacion'          => 'El promedio debe estar entre 0 y 10',
    'ck_estudiante_nombre'       => 'El nombre y el primer apellido no pueden estar en blanco',
    'fk_estudiante_seleccion'    => 'La seleccion elegida no existe',
    'pk_estudiante_telefono_emergencia' => 'Ese telefono de emergencia ya estaba registrado',
];

$pdo = conectar();
try {
    $pdo->beginTransaction();
    $ins = $pdo->prepare(
        'INSERT INTO estudiante (boleta, nombre, apellido_paterno, apellido_materno, telefono, correo, nss, carrera, promedio, id_seleccion)
         VALUES (:boleta, :nombre, :ap, :am, :tel, :correo, :nss, :carrera, :prom, :sel)
         RETURNING boleta, fecha_registro');
    $ins->execute([
        ':boleta' => $campo('boleta'), ':nombre' => $campo('nombre'), ':ap' => $campo('apellido_paterno'),
        ':am' => $campo('apellido_materno') ?: null, ':tel' => $campo('telefono'), ':correo' => $campo('correo'),
        ':nss' => $campo('nss'), ':carrera' => $campo('carrera'), ':prom' => $campo('promedio'), ':sel' => (int)$campo('id_seleccion'),
    ]);
    $fila = $ins->fetch(PDO::FETCH_ASSOC);
    $pdo->prepare('INSERT INTO estudiante_telefono_emergencia (boleta, telefono) VALUES (:b, :t)')
        ->execute([':b' => $campo('boleta'), ':t' => $campo('telefono_emergencia')]);
    $pdo->commit();
    responder(201, ['ok' => true, 'boleta' => $fila['boleta'], 'fecha_registro' => $fila['fecha_registro']]);
} catch (PDOException $e) {
    if ($pdo->inTransaction()) { $pdo->rollBack(); }          // todo o nada: si falla el telefono, tampoco queda el estudiante
    $estado = $e->errorInfo[0] ?? '';
    preg_match('/constraint "([^"]+)"/', $e->getMessage(), $m);
    $restriccion = $m[1] ?? '';
    if ($estado === '23505') { responder(409, ['ok' => false, 'error' => $mensajes[$restriccion] ?? 'Registro duplicado']); }
    if (in_array($estado, ['23514', '23503', '23502', '22001', '22P02', '22003'], true)) {
        // 23514 tambien lo usa el disparador de telefono de emergencia (su mensaje es nuestro, se puede mostrar)
        $texto = $mensajes[$restriccion] ?? (strpos($e->getMessage(), 'teléfono de emergencia') !== false
                 ? 'El telefono de emergencia debe ser distinto del telefono del estudiante' : 'Hay un dato invalido');
        responder(422, ['ok' => false, 'error' => $texto]);
    }
    error_log('registrar: ' . $e->getMessage());                  // el detalle se queda en el log del servidor
    responder(500, ['ok' => false, 'error' => 'Error interno']);
}
