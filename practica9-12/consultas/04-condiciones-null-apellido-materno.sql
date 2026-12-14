-- PREGUNTA: ¿Qué estudiantes activos no tienen apellido materno registrado?
-- TEMA: Condiciones: manejo de NULL
-- COMPRUEBA: Se restó del conjunto de activos a los que SÍ tienen apellido materno (EXCEPT) y quedaron las mismas filas. Con NULL no sirve la igualdad: la «trampa» de abajo usa = NULL y no devuelve nada porque NULL = NULL no es verdadero sino desconocido.
-- CONTRASTE-TXT: La misma pregunta escrita con = NULL (incorrecta)
-- CONTRASTE: SELECT count(*) AS filas_con_igual_null FROM estudiante WHERE apellido_materno = NULL AND fecha_baja IS NULL;
SELECT boleta, nombre, apellido_paterno
FROM estudiante
WHERE apellido_materno IS NULL
  AND fecha_baja IS NULL
ORDER BY boleta;
