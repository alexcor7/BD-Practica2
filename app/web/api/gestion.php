<?php
// GET /api/gestion.php -> vista administrativa del gestor (y del administrador): totales, solicitudes por validar y justificantes emitidos.
require __DIR__ . '/comun.php';
exigir(['gestor', 'admin']);
try {
    $pdo = conectar();
    $tot = $pdo->query("SELECT (SELECT count(*) FROM estudiante WHERE fecha_baja IS NULL) AS estudiantes,
                               (SELECT count(*) FROM seleccion WHERE estado = 'activa') AS selecciones,
                               (SELECT count(*) FROM solicitud_justificante WHERE estado = 'pendiente') AS solicitudes_pendientes,
                               (SELECT count(*) FROM justificante WHERE estado = 'vigente' AND fecha_caducidad >= CURRENT_DATE) AS justificantes_vigentes,
                               (SELECT count(*) FROM documento_medico WHERE fecha_vencimiento < CURRENT_DATE + 30) AS documentos_por_vencer")->fetch(PDO::FETCH_ASSOC);
    $por = $pdo->query("SELECT s.id_seleccion, s.nombre, s.rama, d.nombre AS deporte, count(e.boleta) AS estudiantes, round(avg(e.promedio), 2) AS promedio,
                               (SELECT count(*) FROM solicitud_justificante sj WHERE sj.id_seleccion = s.id_seleccion AND sj.estado = 'pendiente') AS pendientes
                          FROM seleccion s JOIN deporte d USING (id_deporte) LEFT JOIN estudiante e ON e.id_seleccion = s.id_seleccion AND e.fecha_baja IS NULL
                         GROUP BY s.id_seleccion, s.nombre, s.rama, d.nombre ORDER BY s.id_seleccion")->fetchAll(PDO::FETCH_ASSOC);
    $val = $pdo->query("SELECT sj.id_solicitud, sj.boleta, e.nombre || ' ' || e.apellido_paterno AS estudiante, a.tipo_actividad, a.fecha, sj.motivo, au.observacion AS obs_entrenador
                          FROM solicitud_justificante sj JOIN estudiante e ON e.boleta = sj.boleta
                          JOIN actividad_deportiva a ON a.id_seleccion = sj.id_seleccion AND a.num_actividad = sj.num_actividad
                          JOIN autorizacion au ON au.id_solicitud = sj.id_solicitud AND au.tipo_revisor = 'ENTRENADOR' AND au.resultado = 'autorizada'
                         WHERE sj.estado = 'pendiente' AND NOT EXISTS (SELECT 1 FROM autorizacion g WHERE g.id_solicitud = sj.id_solicitud AND g.tipo_revisor = 'GESTOR')
                         ORDER BY sj.id_solicitud")->fetchAll(PDO::FETCH_ASSOC);
    $emi = $pdo->query("SELECT j.id_justificante, sj.id_solicitud, sj.boleta, a.tipo_actividad, a.fecha, j.fecha_emision, j.fecha_caducidad, j.estado
                          FROM justificante j JOIN solicitud_justificante sj ON sj.id_solicitud = j.id_solicitud
                          JOIN actividad_deportiva a ON a.id_seleccion = sj.id_seleccion AND a.num_actividad = sj.num_actividad
                         ORDER BY j.id_justificante DESC LIMIT 15")->fetchAll(PDO::FETCH_ASSOC);
    responder(200, ['ok' => true, 'totales' => $tot, 'selecciones' => $por, 'por_validar' => $val, 'emitidos' => $emi]);
} catch (PDOException $e) { falla_bd($e, 'gestion'); }
