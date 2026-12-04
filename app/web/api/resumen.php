<?php
// GET /api/resumen.php -> vista administrativa: totales y una fila por seleccion.
require __DIR__ . '/db.php';
cors();
try {
    $pdo = conectar();
    $tot = $pdo->query("SELECT (SELECT count(*) FROM estudiante WHERE fecha_baja IS NULL) AS estudiantes,
                               (SELECT count(*) FROM seleccion WHERE estado = 'activa') AS selecciones,
                               (SELECT count(*) FROM solicitud_justificante WHERE estado = 'pendiente') AS solicitudes_pendientes,
                               (SELECT count(*) FROM documento_medico WHERE fecha_vencimiento < CURRENT_DATE + 30) AS documentos_por_vencer")->fetch(PDO::FETCH_ASSOC);
    $por = $pdo->query("SELECT s.id_seleccion, s.nombre, s.rama, d.nombre AS deporte,
                               count(e.boleta) AS estudiantes, round(avg(e.promedio), 2) AS promedio,
                               (SELECT count(*) FROM solicitud_justificante sj WHERE sj.id_seleccion = s.id_seleccion AND sj.estado = 'pendiente') AS pendientes
                          FROM seleccion s JOIN deporte d USING (id_deporte)
                          LEFT JOIN estudiante e ON e.id_seleccion = s.id_seleccion AND e.fecha_baja IS NULL
                         GROUP BY s.id_seleccion, s.nombre, s.rama, d.nombre ORDER BY s.id_seleccion")->fetchAll(PDO::FETCH_ASSOC);
    responder(200, ['ok' => true, 'totales' => $tot, 'selecciones' => $por]);
} catch (PDOException $e) { falla_bd($e, 'resumen'); }
