-- Cuentas iniciales del personal y del administrador. Las claves NO están en el repositorio: construir-base.sh y generar-sql-neon.py
-- sustituyen __CLAVE_PERSONAL__ y __CLAVE_ADMIN__ al generar el SQL (el resultado, neon-init.sql, está en .gitignore).
-- Los estudiantes crean su propia cuenta desde la aplicación (se registran con boleta y clave).
BEGIN;
INSERT INTO personal_deportivo (nombre, telefono, correo, tipo) VALUES ('Rosa Elena Vargas Ibarra', '5512345610', 'rosa.vargas@ipn.mx', 'GESTOR');
INSERT INTO gestor_deportivo (id_personal, cargo, nivel_acceso)
  SELECT id_personal, 'Gestión deportiva ESCOM', 2 FROM personal_deportivo WHERE correo = 'rosa.vargas@ipn.mx';

SELECT fn_crear_usuario('admin', '__CLAVE_ADMIN__', 'admin');
SELECT fn_crear_usuario('gestor.rvargas', '__CLAVE_PERSONAL__', 'gestor', NULL, id_personal) FROM personal_deportivo WHERE correo = 'rosa.vargas@ipn.mx';
SELECT fn_crear_usuario(v.usuario, '__CLAVE_PERSONAL__', 'entrenador', NULL, p.id_personal)
  FROM (VALUES ('entrenador.cmendoza', 'carlos.mendoza@ipn.mx'), ('entrenador.lortega', 'laura.ortega@ipn.mx'),
               ('entrenador.mtorres',  'miguel.torres@ipn.mx'),  ('entrenador.areyes',  'ana.reyes@ipn.mx')) AS v(usuario, correo)
  JOIN personal_deportivo p ON p.correo = v.correo;
COMMIT;
