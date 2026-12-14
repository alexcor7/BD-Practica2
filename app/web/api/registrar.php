<?php
// POST /api/registrar.php -> el estudiante se registra: crea su ficha, su teléfono de emergencia y su cuenta (usuario = boleta) en UN solo paso atómico
// (procedimiento sp_registrar_estudiante_con_cuenta). No requiere sesión; es el alta pública.
require __DIR__ . '/comun.php';
$d = exigir_post(false);                       // sin sesión no hay token; el alta es pública y la base valida todo
$c = fn(string $k): string => trim((string)($d[$k] ?? ''));
$obligatorios = ['boleta', 'nombre', 'apellido_paterno', 'telefono', 'correo', 'nss', 'carrera', 'promedio', 'id_seleccion', 'telefono_emergencia', 'clave'];
$faltan = array_values(array_filter($obligatorios, fn($k) => ($k === 'clave' ? (string)($d['clave'] ?? '') : $c($k)) === ''));
if ($faltan) responder(422, ['ok' => false, 'error' => 'Faltan campos: ' . implode(', ', $faltan)]);
if (!is_numeric($c('promedio')) || !ctype_digit($c('id_seleccion'))) responder(422, ['ok' => false, 'error' => 'Promedio o selección con formato inválido']);
try {
    conectar()->prepare('CALL sp_registrar_estudiante_con_cuenta(:b, :n, :ap, :am, :t, :co, :nss, :ca, CAST(:p AS NUMERIC), CAST(:s AS INTEGER), :te, :cl)')->execute([
        ':b' => $c('boleta'), ':n' => $c('nombre'), ':ap' => $c('apellido_paterno'), ':am' => $c('apellido_materno') ?: null, ':t' => $c('telefono'),
        ':co' => $c('correo'), ':nss' => $c('nss'), ':ca' => $c('carrera'), ':p' => $c('promedio'), ':s' => $c('id_seleccion'),
        ':te' => $c('telefono_emergencia'), ':cl' => (string)$d['clave']]);
    responder(201, ['ok' => true, 'boleta' => $c('boleta'), 'mensaje' => 'Registro guardado. Ya puedes iniciar sesión con tu boleta y tu clave.']);
} catch (PDOException $e) { error_bd($e, 'registrar'); }
