# Alexis Cortés Rios · trabajo individual (Prácticas 9-12, ISC)

Tres consultas propias, distintas de las del equipo (`consultas/`), con su archivo en `integrantes/alexis-cortes/`. Resultados reales de la base reconstruida (PostgreSQL).

## 1 · Correlacionada (EXISTS) — `b1-adeudo-con-competencia-autorizada.sql`
**Pregunta:** ¿Qué estudiantes con adeudos tienen un justificante autorizado para una actividad de tipo competencia?
**Cálculo de tuplas:**
```
{ e.boleta, e.nombre, e.adeudos | estudiante(e) and e.adeudos > 0 and exists s (solicitud_justificante(s) and s.boleta = e.boleta and s.estado = 'autorizada' and exists a (actividad_deportiva(a) and a.id_seleccion = s.id_seleccion and a.num_actividad = s.num_actividad and a.tipo_actividad = 'competencia')) }
```
**Resultado:** 19 filas; las primeras: 2022630087 Omar (4), 2022630756 Itzel (4), 2023630671 Fernanda (4), 2024630080 Itzel (4)… (ordenadas por adeudos desc). Es correlacionada porque la subconsulta usa `e.boleta` de la consulta externa.

## 2 · ∃ y ¬∃ juntos — `b2-estudiantes-sin-rechazos.sql`
**Pregunta:** ¿Qué estudiantes tienen alguna solicitud autorizada y ninguna rechazada?
**Cálculo de tuplas:**
```
{ e.boleta, e.nombre, e.carrera | estudiante(e) and exists s (solicitud_justificante(s) and s.boleta = e.boleta and s.estado = 'autorizada') and not exists r (solicitud_justificante(r) and r.boleta = e.boleta and r.estado = 'rechazada') }
```
**Resultado:** 155 filas (p. ej. 2025630973 Diego ISC, 2025630999 Renata IIA).

## 3 · Agrupación — `b3-documentos-por-carrera-y-tipo.sql`
**Pregunta:** ¿Cuántos documentos médicos de cada tipo tiene cada carrera?
**Álgebra:** `γ carrera, tipo_documento ; count(*) → documentos ( documento_medico ⨝ estudiante )`
**Resultado:** 9 filas: IIA 38/44/89 · ISC 72/68/164 · LCD 18/16/29 (certificado/constancia/examen). Suma 538 = total de `documento_medico`.



## Un disparador del equipo, en mis palabras

`trg_bitacora` anota en una tabla aparte quién cambió qué en estudiante y en las solicitudes. Corre *después* de que el cambio ya se aceptó, una vez por cada fila. Guarda solo lo que cambió y esconde nss, teléfono y correo con `***`. No lo podría hacer un CHECK porque tiene que escribir en otra tabla.
