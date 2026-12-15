<?php
// Documentos médicos del ESTUDIANTE EN SESIÓN (la boleta sale de la sesión, nunca del navegador).
//   GET  documentos.php?id=DOC-12   -> descarga/visualiza su archivo
//   POST documentos.php             -> multipart: tipo (examen|receta|consulta), fecha_emision, descripcion, archivo
//   POST documentos.php?eliminar=1  -> JSON {num_oficio}
// Reglas: un solo examen médico; varias recetas/consultas; PDF, JPG o PNG de hasta 3 MB (las valida también la base).
require __DIR__ . '/comun.php';
$u = exigir(['estudiante']); $boleta = $u['boleta'];
const MAX_BYTES = 3145728;

try {
    $pdo = conectar();
    $metodo = $_SERVER['REQUEST_METHOD'] ?? 'GET';

    if ($metodo === 'GET') {
        $id = (string)($_GET['id'] ?? '');
        if (!preg_match('/^[A-Za-z0-9-]{1,20}$/', $id)) responder(400, ['ok' => false, 'error' => 'Documento no válido']);
        $s = $pdo->prepare('SELECT contenido, mime_type, nombre_original FROM documento_medico WHERE boleta = :b AND num_oficio = :n AND contenido IS NOT NULL');
        $s->execute([':b' => $boleta, ':n' => $id]);
        $s->bindColumn(1, $bin, PDO::PARAM_LOB); $s->bindColumn(2, $mime); $s->bindColumn(3, $nombre);
        if (!$s->fetch(PDO::FETCH_BOUND)) responder(404, ['ok' => false, 'error' => 'No se encontró el archivo']);
        if (is_resource($bin)) $bin = stream_get_contents($bin);
        $seguro = preg_replace('/[^A-Za-z0-9._-]+/', '_', (string)$nombre) ?: 'documento';
        header('Content-Type: ' . $mime); header('Content-Length: ' . strlen($bin));
        header('Content-Disposition: inline; filename="' . $seguro . '"');
        header('X-Content-Type-Options: nosniff'); header('Content-Security-Policy: sandbox'); header('Cache-Control: private, no-store');
        echo $bin; exit;
    }

    if (isset($_GET['eliminar'])) {
        $d = exigir_post();
        $n = (string)($d['num_oficio'] ?? '');
        if (!preg_match('/^[A-Za-z0-9-]{1,20}$/', $n)) responder(400, ['ok' => false, 'error' => 'Documento no válido']);
        $s = $pdo->prepare('DELETE FROM documento_medico WHERE boleta = :b AND num_oficio = :n');
        $s->execute([':b' => $boleta, ':n' => $n]);
        if (!$s->rowCount()) responder(404, ['ok' => false, 'error' => 'No se encontró el documento']);
        responder(200, ['ok' => true]);
    }

    // ---- subida ----
    exigir_post();                                                   // método POST + token CSRF
    $tipo = (string)($_POST['tipo'] ?? '');
    $emision = (string)($_POST['fecha_emision'] ?? '');
    if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $emision)) responder(422, ['ok' => false, 'error' => 'Indica la fecha del documento']);
    $f = $_FILES['archivo'] ?? null;
    if (!$f || ($f['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_NO_FILE) responder(422, ['ok' => false, 'error' => 'Selecciona un archivo']);
    if (in_array($f['error'], [UPLOAD_ERR_INI_SIZE, UPLOAD_ERR_FORM_SIZE], true)) responder(422, ['ok' => false, 'error' => 'El archivo pesa más de 3 MB']);
    if ($f['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($f['tmp_name'])) responder(422, ['ok' => false, 'error' => 'No se pudo recibir el archivo, inténtalo de nuevo']);
    if ($f['size'] > MAX_BYTES) responder(422, ['ok' => false, 'error' => 'El archivo pesa más de 3 MB']);
    // el tipo se decide por el CONTENIDO (no por la extensión ni por lo que declare el navegador)
    $mime = (new finfo(FILEINFO_MIME_TYPE))->file($f['tmp_name']);
    if (!in_array($mime, ['application/pdf', 'image/jpeg', 'image/png'], true)) responder(422, ['ok' => false, 'error' => 'Solo se aceptan archivos PDF, JPG o PNG']);
    $flujo = fopen($f['tmp_name'], 'rb');
    $nombre = preg_replace('/[^\p{L}\p{N}._ -]+/u', '_', basename((string)$f['name']));

    $s = $pdo->prepare('SELECT fn_subir_documento(:b, :t, :f, :d, :n, :m, :c)');
    $s->bindValue(':b', $boleta); $s->bindValue(':t', $tipo); $s->bindValue(':f', $emision);
    $s->bindValue(':d', (string)($_POST['descripcion'] ?? '')); $s->bindValue(':n', $nombre); $s->bindValue(':m', $mime);
    $s->bindParam(':c', $flujo, PDO::PARAM_LOB);
    $s->execute();
    responder(201, ['ok' => true, 'num_oficio' => $s->fetchColumn()]);
} catch (PDOException $e) { error_bd($e, 'documentos'); }
