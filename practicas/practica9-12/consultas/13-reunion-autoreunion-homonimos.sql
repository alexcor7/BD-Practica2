-- PREGUNTA: ¿Qué parejas de estudiantes de la misma selección comparten apellido paterno (posibles homónimos al pasar lista)?
-- TEMA: Reunión de una tabla consigo misma
-- COMPRUEBA: La condición b.boleta > a.boleta evita emparejar a alguien consigo mismo y listar cada pareja dos veces (A–B y B–A). Se comprobó con una forma distinta (CROSS JOIN LATERAL) y con aritmética: un grupo de n estudiantes con el mismo apellido produce n(n−1)/2 parejas.
SELECT a.id_seleccion, a.apellido_paterno,
       a.boleta AS boleta_1, a.nombre AS nombre_1,
       b.boleta AS boleta_2, b.nombre AS nombre_2
FROM estudiante a
JOIN estudiante b ON b.id_seleccion = a.id_seleccion
                 AND b.apellido_paterno = a.apellido_paterno
                 AND b.boleta > a.boleta
ORDER BY a.id_seleccion, a.apellido_paterno, a.boleta, b.boleta;
