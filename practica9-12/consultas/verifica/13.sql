-- Formulación alternativa de la consulta 13-reunion-autoreunion-homonimos: debe devolver exactamente las mismas filas.
SELECT a.id_seleccion, a.apellido_paterno, a.boleta, a.nombre, b.boleta, b.nombre
FROM estudiante a
CROSS JOIN LATERAL (SELECT x.boleta, x.nombre FROM estudiante x
                    WHERE x.id_seleccion = a.id_seleccion AND x.apellido_paterno = a.apellido_paterno AND x.boleta > a.boleta) b
ORDER BY a.id_seleccion, a.apellido_paterno, a.boleta, b.boleta;
