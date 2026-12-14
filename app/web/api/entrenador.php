<?php
// GET /api/entrenador.php -> la selección que dirige el entrenador EN SESIÓN: plantilla, próximas actividades y solicitudes por revisar.
require __DIR__ . '/comun.php';
$u = exigir(['entrenador']);
try {
    $pdo = conectar();
    $q = function (string $sql, array $p) use ($pdo) { $t = $pdo->prepare($sql); $t->execute($p); return $t->fetchAll(PDO::FETCH_ASSOC); };
    $sel = $q("SELECT s.id_seleccion, s.nombre, s.rama, d.nombre AS deporte FROM seleccion s JOIN deporte d USING (id_deporte) WHERE s.id_entrenador = :p ORDER BY s.id_seleccion", [':p' => $u['id_personal']]);
    $ids = array_column($sel, 'id_seleccion');
    if (!$ids) responder(200, ['ok' => true, 'selecciones' => [], 'plantilla' => [], 'actividades' => [], 'por_revisar' => [], 'resueltas' => []]);
    $in = implode(',', array_map('intval', $ids));        // enteros ya validados: salen de la base, no del navegador
    responder(200, ['ok' => true, 'selecciones' => $sel,
        'plantilla' => $q("SELECT boleta, nombre || ' ' || apellido_paterno AS nombre, carrera, promedio, adeudos, id_seleccion FROM estudiante WHERE id_seleccion IN ($in) AND fecha_baja IS NULL ORDER BY apellido_paterno, nombre", []),
        'actividades' => $q("SELECT id_seleccion, num_actividad, tipo_actividad, fecha, hora_inicio, lugar FROM actividad_deportiva WHERE id_seleccion IN ($in) AND fecha >= CURRENT_DATE ORDER BY fecha, hora_inicio LIMIT 20", []),
        'por_revisar' => $q("SELECT sj.id_solicitud, sj.boleta, e.nombre || ' ' || e.apellido_paterno AS estudiante, a.tipo_actividad, a.fecha, sj.motivo, sj.fecha_solicitud
                               FROM solicitud_justificante sj JOIN estudiante e ON e.boleta = sj.boleta
                               JOIN actividad_deportiva a ON a.id_seleccion = sj.id_seleccion AND a.num_actividad = sj.num_actividad
                              WHERE sj.id_seleccion IN ($in) AND sj.estado = 'pendiente'
                                AND NOT EXISTS (SELECT 1 FROM autorizacion au WHERE au.id_solicitud = sj.id_solicitud AND au.tipo_revisor = 'ENTRENADOR')
                              ORDER BY sj.id_solicitud", []),
        'resueltas' => $q("SELECT sj.id_solicitud, sj.boleta, a.tipo_actividad, a.fecha, sj.estado, au.resultado AS mi_firma
                             FROM solicitud_justificante sj JOIN autorizacion au ON au.id_solicitud = sj.id_solicitud AND au.tipo_revisor = 'ENTRENADOR'
                             JOIN actividad_deportiva a ON a.id_seleccion = sj.id_seleccion AND a.num_actividad = sj.num_actividad
                            WHERE sj.id_seleccion IN ($in) ORDER BY sj.id_solicitud DESC LIMIT 15", [])]);
} catch (PDOException $e) { falla_bd($e, 'entrenador'); }
