<?php
// POST /api/solicitar.php {boleta, num_actividad, motivo} -> solicitud de justificante para una actividad de SU seleccion.
require __DIR__ . '/db.php';
cors();
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') { responder(405, ['ok' => false, 'error' => 'Use POST']); }
$d = json_decode(file_get_contents('php://input'), true) ?: $_POST;
$boleta = trim((string)($d['boleta'] ?? '')); $num = trim((string)($d['num_actividad'] ?? '')); $motivo = trim((string)($d['motivo'] ?? ''));
if (!preg_match('/^[0-9]{10}$/', $boleta) || !ctype_digit($num) || $motivo === '' || mb_strlen($motivo) > 250) {
    responder(422, ['ok' => false, 'error' => 'Boleta, actividad y motivo (maximo 250 caracteres) son obligatorios']);
}
try {
    $pdo = conectar();
    // La seleccion sale de la base (la del estudiante), no del navegador: no se puede pedir justificante de otra seleccion.
    $ins = $pdo->prepare(
        "INSERT INTO solicitud_justificante (boleta, id_seleccion, num_actividad, motivo)
         SELECT e.boleta, e.id_seleccion, :n, :m FROM estudiante e WHERE e.boleta = :b AND e.fecha_baja IS NULL
         RETURNING id_solicitud, estado");
    $ins->execute([':b' => $boleta, ':n' => (int)$num, ':m' => $motivo]);
    $fila = $ins->fetch(PDO::FETCH_ASSOC);
    if (!$fila) { responder(404, ['ok' => false, 'error' => 'No hay un estudiante activo con esa boleta']); }
    responder(201, ['ok' => true, 'folio' => $fila['id_solicitud'], 'estado' => $fila['estado']]);
} catch (PDOException $e) {
    $estado = $e->errorInfo[0] ?? '';
    if ($estado === '23505') { responder(409, ['ok' => false, 'error' => 'Ya solicitaste justificante para esa actividad']); }
    if ($estado === '23503') { responder(422, ['ok' => false, 'error' => 'Esa actividad no existe en tu seleccion']); }
    if ($estado === '23514' || $estado === '22001') { responder(422, ['ok' => false, 'error' => 'Dato invalido']); }
    falla_bd($e, 'solicitar');
}
