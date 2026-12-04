-- Catalogos minimos para poder registrar estudiantes (deportes, entrenadores, selecciones).
-- Todo en una transaccion: la especializacion total (personal -> entrenador) se verifica al COMMIT.
BEGIN;
INSERT INTO deporte (nombre, descripcion) VALUES
  ('Futbol soccer', 'Deporte de conjunto'), ('Basquetbol', 'Deporte de conjunto'), ('Natacion', 'Deporte individual');
INSERT INTO personal_deportivo (nombre, telefono, correo, tipo) VALUES
  ('Carlos Mendoza Rivas', '5512345601', 'carlos.mendoza@ipn.mx', 'ENTRENADOR'),
  ('Laura Ortega Sanchez', '5512345602', 'laura.ortega@ipn.mx', 'ENTRENADOR'),
  ('Miguel Torres Luna',   '5512345603', 'miguel.torres@ipn.mx', 'ENTRENADOR'),
  ('Ana Reyes Campos',     '5512345604', 'ana.reyes@ipn.mx',     'ENTRENADOR');
INSERT INTO entrenador (id_personal, certificacion)
  SELECT id_personal, 'Certificacion deportiva IPN' FROM personal_deportivo WHERE tipo = 'ENTRENADOR';
INSERT INTO seleccion (nombre, rama, id_deporte, id_entrenador)
  SELECT v.nombre, v.rama, d.id_deporte, p.id_personal
  FROM (VALUES ('Futbol soccer ESCOM', 'varonil', 'Futbol soccer', 'carlos.mendoza@ipn.mx'),
               ('Futbol soccer ESCOM', 'femenil', 'Futbol soccer', 'laura.ortega@ipn.mx'),
               ('Basquetbol ESCOM',    'varonil', 'Basquetbol',    'miguel.torres@ipn.mx'),
               ('Natacion ESCOM',      'femenil', 'Natacion',      'ana.reyes@ipn.mx')) AS v(nombre, rama, deporte, correo)
  JOIN deporte d ON d.nombre = v.deporte JOIN personal_deportivo p ON p.correo = v.correo;
-- Actividades proximas (fechas relativas al dia de la carga) para que se pueda solicitar justificante.
INSERT INTO actividad_deportiva (id_seleccion, num_actividad, tipo_actividad, fecha, hora_inicio, hora_fin, lugar)
  SELECT s.id_seleccion, v.n, v.tipo, CURRENT_DATE + v.dias, v.ini, v.fin, 'Campo ESCOM'
  FROM seleccion s
  CROSS JOIN (VALUES (1, 'entrenamiento', 3,  TIME '13:30', TIME '15:30'),
                     (2, 'partido',       10, TIME '14:00', TIME '16:00'),
                     (3, 'entrenamiento', 17, TIME '13:30', TIME '15:30')) AS v(n, tipo, dias, ini, fin);
COMMIT;
