<?php
require __DIR__ . '/db.php';
cors();
try {
    $filas = conectar()->query(
        "SELECT s.id_seleccion, s.nombre, s.rama, d.nombre AS deporte
           FROM seleccion s JOIN deporte d ON d.id_deporte = s.id_deporte
          WHERE s.estado = 'activa' ORDER BY d.nombre, s.rama")->fetchAll(PDO::FETCH_ASSOC);
    responder(200, ['ok' => true, 'selecciones' => $filas]);
} catch (PDOException $e) {
    falla_bd($e, 'selecciones');
}
