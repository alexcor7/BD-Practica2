-- PREGUNTA: ¿En qué lugares se realiza cada tipo de actividad deportiva?
-- TEMA: Proyección, duplicados y orden
-- COMPRUEBA: Orden por dos columnas con sentidos distintos (tipo de Z a A, lugar de A a Z). Se comprobó con GROUP BY y contando a mano los tipos distintos (4: competencia, entrenamiento, otro y partido), que deben aparecer como grupos consecutivos.
SELECT DISTINCT tipo_actividad, lugar
FROM actividad_deportiva
ORDER BY tipo_actividad DESC, lugar;
