<?php
// GET /api/roster.php?id_seleccion=N  -> vista del entrenador: plantilla, actividades proximas y solicitudes pendientes.
require __DIR__ . '/db.php';
cors();
$id = $_GET['id_seleccion'] ?? '';
if (!ctype_digit($id)) { responder(422, ['ok' => false, 'error' => 'Seleccion invalida']); }
try {
    $pdo = conectar();
    $s = $pdo->prepare("SELECT s.id_seleccion, s.nombre, s.rama, d.nombre AS deporte, p.nombre AS entrenador
                          FROM seleccion s JOIN deporte d USING (id_deporte) JOIN personal_deportivo p ON p.id_personal = s.id_entrenador
                         WHERE s.id_seleccion = :s");
    $s->execute([':s' => (int)$id]);
    $sel = $s->fetch(PDO::FETCH_ASSOC);
    if (!$sel) { responder(404, ['ok' => false, 'error' => 'La seleccion no existe']); }
    $q = fn(string $sql) => (function () use ($pdo, $sql, $id) { $t = $pdo->prepare($sql); $t->execute([':s' => (int)$id]); return $t->fetchAll(PDO::FETCH_ASSOC); })();
    responder(200, ['ok' => true, 'seleccion' => $sel,
        'plantilla' => $q("SELECT boleta, nombre || ' ' || apellido_paterno AS nombre, carrera, promedio, adeudos FROM estudiante WHERE id_seleccion = :s AND fecha_baja IS NULL ORDER BY apellido_paterno, nombre"),
        'actividades' => $q("SELECT num_actividad, tipo_actividad, fecha, hora_inicio, lugar FROM actividad_deportiva WHERE id_seleccion = :s AND fecha >= CURRENT_DATE ORDER BY fecha, hora_inicio LIMIT 10"),
        'pendientes' => $q("SELECT sj.id_solicitud, sj.boleta, a.tipo_actividad, a.fecha, sj.motivo FROM solicitud_justificante sj
                              JOIN actividad_deportiva a ON a.id_seleccion = sj.id_seleccion AND a.num_actividad = sj.num_actividad
                             WHERE sj.id_seleccion = :s AND sj.estado = 'pendiente' ORDER BY sj.id_solicitud")]);
} catch (PDOException $e) { falla_bd($e, 'roster'); }
