<?php
// Para el "health check" de Render y para despertar el servicio antes de exponer.
require __DIR__ . '/db.php';
try { conectar()->query('SELECT 1'); responder(200, ['ok' => true, 'base' => 'conectada']); }
catch (PDOException $e) { error_log('salud: ' . $e->getMessage()); responder(503, ['ok' => false, 'base' => 'sin conexion']); }
