-- Verificacion en el gestor: la fila guardada por el formulario, por su clave.
-- Uso: docker exec -i deportes-db psql -U postgres -d deportes -v boleta=2024630001 < verificar.sql
SELECT e.boleta, e.nombre, e.apellido_paterno, e.apellido_materno, e.telefono, e.correo, e.nss, e.carrera, e.promedio,
       s.nombre AS seleccion, s.rama, e.fecha_registro
FROM estudiante e JOIN seleccion s ON s.id_seleccion = e.id_seleccion
WHERE e.boleta = :'boleta';
SELECT boleta, telefono AS telefono_emergencia FROM estudiante_telefono_emergencia WHERE boleta = :'boleta';
