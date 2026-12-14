<?php
// Actividades deportivas (entrenamientos, partidos…): las crea el entrenador de ESA selección, el gestor o el administrador.
//   GET  /api/actividades.php?id_seleccion=N      -> próximas actividades
//   POST /api/actividades.php {id_seleccion, tipo_actividad, fecha, hora_inicio, hora_fin, lugar}
require __DIR__ . '/comun.php';
$u = exigir(['entrenador', 'gestor', 'admin']);
function puede(array $u, PDO $pdo, int $id): bool {
    if ($u['rol'] !== 'entrenador') return true;
    $t = $pdo->prepare('SELECT 1 FROM seleccion WHERE id_seleccion = :s AND id_entrenador = :p'); $t->execute([':s' => $id, ':p' => $u['id_personal']]); return (bool)$t->fetchColumn();
}
try {
    $pdo = conectar();
    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'GET') {
        $id = $_GET['id_seleccion'] ?? ''; if (!ctype_digit((string)$id)) responder(422, ['ok' => false, 'error' => 'Selección inválida']);
        if (!puede($u, $pdo, (int)$id)) responder(403, ['ok' => false, 'error' => 'Esa selección no es tuya']);
        $t = $pdo->prepare('SELECT num_actividad, tipo_actividad, fecha, hora_inicio, hora_fin, lugar FROM actividad_deportiva WHERE id_seleccion = :s AND fecha >= CURRENT_DATE ORDER BY fecha, hora_inicio LIMIT 50');
        $t->execute([':s' => (int)$id]); responder(200, ['ok' => true, 'actividades' => $t->fetchAll(PDO::FETCH_ASSOC)]);
    }
    $d = exigir_post(); $c = fn(string $k): string => trim((string)($d[$k] ?? ''));
    if (!ctype_digit($c('id_seleccion'))) responder(422, ['ok' => false, 'error' => 'Elige la selección']);
    if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $c('fecha')) || !preg_match('/^\d{2}:\d{2}$/', $c('hora_inicio')) || !preg_match('/^\d{2}:\d{2}$/', $c('hora_fin'))) responder(422, ['ok' => false, 'error' => 'Escribe fecha y horas válidas']);
    if ($c('lugar') === '' || strlen($c('lugar')) > 100) responder(422, ['ok' => false, 'error' => 'Escribe el lugar (máximo 100 caracteres)']);
    if ($c('fecha') < date('Y-m-d', time() - 86400 * 1)) responder(422, ['ok' => false, 'error' => 'La fecha no puede ser pasada']);
    if (!puede($u, $pdo, (int)$c('id_seleccion'))) responder(403, ['ok' => false, 'error' => 'Esa selección no es tuya']);
    $t = $pdo->prepare('INSERT INTO actividad_deportiva (id_seleccion, num_actividad, tipo_actividad, fecha, hora_inicio, hora_fin, lugar)
                        SELECT :s, COALESCE(max(num_actividad), 0) + 1, :t, CAST(:f AS DATE), CAST(:hi AS TIME), CAST(:hf AS TIME), :l FROM actividad_deportiva WHERE id_seleccion = :s2 RETURNING num_actividad');
    $t->execute([':s' => (int)$c('id_seleccion'), ':s2' => (int)$c('id_seleccion'), ':t' => $c('tipo_actividad'), ':f' => $c('fecha'), ':hi' => $c('hora_inicio'), ':hf' => $c('hora_fin'), ':l' => $c('lugar')]);
    responder(201, ['ok' => true, 'num_actividad' => (int)$t->fetchColumn()]);
} catch (PDOException $e) { error_bd($e, 'actividades'); }
