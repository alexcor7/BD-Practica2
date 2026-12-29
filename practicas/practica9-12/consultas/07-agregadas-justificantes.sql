-- PREGUNTA: ¿Cuántos justificantes se han emitido, de cuándo a cuándo, y cuántos días de vigencia tienen en promedio y en total?
-- TEMA: Funciones agregadas
-- COMPRUEBA: La resta de dos fechas es un número de días; el promedio redondeado se comprobó con SUM/COUNT y el total de días coincide. El conteo total debe ser el de la tabla: 326 justificantes = 326 solicitudes autorizadas (regla de la práctica 3).
SELECT count(*)                                         AS justificantes,
       min(fecha_emision)                                AS primera_emision,
       max(fecha_emision)                                AS ultima_emision,
       round(avg(fecha_caducidad - fecha_emision), 1)    AS vigencia_media_dias,
       sum(fecha_caducidad - fecha_emision)              AS dias_vigencia_total,
       count(DISTINCT estado)                            AS estados
FROM justificante;
