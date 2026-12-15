-- 017 · Documentos médicos subidos por el estudiante.
-- Reglas: solo el estudiante sube sus documentos; MÁXIMO UN examen médico por estudiante; VARIAS recetas o consultas.
-- El archivo (PDF, JPG o PNG, hasta 3 MB) se guarda en la base (BYTEA): en Render el disco es efímero, la base no.
-- Se ejecuta UNA vez sobre una base que ya tiene 001-016 (la transacción deshace todo si algo falla).
BEGIN;

-- 1) Columnas nuevas (los registros históricos quedan sin archivo: contenido NULL)
ALTER TABLE documento_medico
    ADD COLUMN contenido       BYTEA,
    ADD COLUMN mime_type       VARCHAR(20),
    ADD COLUMN tamano_bytes    INTEGER,
    ADD COLUMN nombre_original VARCHAR(120),
    ADD COLUMN descripcion     VARCHAR(120),
    ADD COLUMN subido_en       TIMESTAMPTZ;

-- 2) Tipos admitidos: se añaden receta y consulta
ALTER TABLE documento_medico DROP CONSTRAINT ck_documento_tipo;
ALTER TABLE documento_medico ADD CONSTRAINT ck_documento_tipo
    CHECK (tipo_documento IN ('constancia', 'examen', 'certificado', 'otro', 'receta', 'consulta'));

-- 3) Coherencia del archivo subido
ALTER TABLE documento_medico ADD CONSTRAINT ck_documento_contenido CHECK (
    contenido IS NULL OR (
        mime_type IN ('application/pdf', 'image/jpeg', 'image/png')
        AND tamano_bytes = octet_length(contenido) AND tamano_bytes BETWEEN 1 AND 3145728));

-- 4) Datos históricos: la regla "un solo examen" exige que no haya duplicados previos.
--    Se conserva el examen más reciente de cada estudiante y los anteriores pasan a tipo 'otro' (no se borra nada).
UPDATE documento_medico d SET tipo_documento = 'otro'
 WHERE d.tipo_documento = 'examen'
   AND EXISTS (SELECT 1 FROM documento_medico n
                WHERE n.boleta = d.boleta AND n.tipo_documento = 'examen'
                  AND (n.fecha_emision, n.num_oficio) > (d.fecha_emision, d.num_oficio));

-- 5) La regla de negocio en la base: un examen médico por estudiante
CREATE UNIQUE INDEX uq_un_examen_por_estudiante ON documento_medico (boleta) WHERE tipo_documento = 'examen';

-- 6) Folio de los documentos subidos
CREATE SEQUENCE seq_documento_subido;
GRANT USAGE, SELECT ON SEQUENCE seq_documento_subido TO rol_app;

-- 7) Subida: valida y guarda. La llama la aplicación con la boleta de la SESIÓN (nunca la que mande el navegador).
CREATE FUNCTION fn_subir_documento(p_boleta VARCHAR, p_tipo VARCHAR, p_emision DATE, p_descripcion VARCHAR,
                                   p_nombre VARCHAR, p_mime VARCHAR, p_contenido BYTEA)
RETURNS VARCHAR LANGUAGE plpgsql AS $$
DECLARE v_num VARCHAR; v_ext VARCHAR; v_vigencia INT;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM estudiante WHERE boleta = p_boleta AND fecha_baja IS NULL) THEN
        RAISE EXCEPTION 'Tu ficha de estudiante no está activa' USING ERRCODE = 'P0002';
    END IF;
    IF p_tipo NOT IN ('examen', 'receta', 'consulta') THEN
        RAISE EXCEPTION 'Elige un tipo de documento válido: examen médico, receta o consulta' USING ERRCODE = '23514';
    END IF;
    IF p_emision IS NULL OR p_emision > CURRENT_DATE OR p_emision < DATE '2000-01-01' THEN
        RAISE EXCEPTION 'La fecha del documento no puede ser futura ni anterior al año 2000' USING ERRCODE = '23514';
    END IF;
    IF p_contenido IS NULL OR octet_length(p_contenido) = 0 THEN
        RAISE EXCEPTION 'Selecciona un archivo' USING ERRCODE = '23514';
    END IF;
    IF octet_length(p_contenido) > 3145728 THEN
        RAISE EXCEPTION 'El archivo pesa más de 3 MB' USING ERRCODE = '23514';
    END IF;
    v_ext := CASE p_mime WHEN 'application/pdf' THEN 'pdf' WHEN 'image/jpeg' THEN 'jpg' WHEN 'image/png' THEN 'png'
                         ELSE NULL END;
    IF v_ext IS NULL THEN
        RAISE EXCEPTION 'Solo se aceptan archivos PDF, JPG o PNG' USING ERRCODE = '23514';
    END IF;
    IF p_tipo = 'examen' AND EXISTS (SELECT 1 FROM documento_medico WHERE boleta = p_boleta AND tipo_documento = 'examen') THEN
        RAISE EXCEPTION 'Ya tienes un examen médico. Solo se permite uno: elimínalo si quieres subir otro' USING ERRCODE = '23505';
    END IF;
    IF p_tipo <> 'examen' AND (SELECT count(*) FROM documento_medico WHERE boleta = p_boleta AND contenido IS NOT NULL AND tipo_documento <> 'examen') >= 30 THEN
        RAISE EXCEPTION 'Llegaste al máximo de 30 recetas y consultas. Elimina alguna para subir otra' USING ERRCODE = '23514';
    END IF;
    v_vigencia := CASE p_tipo WHEN 'examen' THEN 365 ELSE 180 END;      -- vigencia asignada por el sistema
    v_num := 'DOC-' || nextval('seq_documento_subido')::text;
    INSERT INTO documento_medico (boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, archivo,
                                  contenido, mime_type, tamano_bytes, nombre_original, descripcion, subido_en)
    VALUES (p_boleta, v_num, p_tipo, p_emision, p_emision + v_vigencia,
            'docs/' || p_boleta || '_' || v_num || '.' || v_ext,
            p_contenido, p_mime, octet_length(p_contenido), left(p_nombre, 120), left(nullif(btrim(p_descripcion), ''), 120), now());
    RETURN v_num;
END $$;
GRANT EXECUTE ON FUNCTION fn_subir_documento(VARCHAR, VARCHAR, DATE, VARCHAR, VARCHAR, VARCHAR, BYTEA) TO rol_app;

-- 8) Vista SIN el contenido (listados y reportes no deben arrastrar los archivos)
CREATE VIEW v_documento_estudiante AS
SELECT boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, descripcion, nombre_original,
       mime_type, tamano_bytes, subido_en, (contenido IS NOT NULL) AS tiene_archivo,
       CASE WHEN fecha_vencimiento < CURRENT_DATE THEN 'vencido'
            WHEN fecha_vencimiento < CURRENT_DATE + 30 THEN 'por vencer' ELSE 'vigente' END AS estado
FROM documento_medico;
GRANT SELECT ON v_documento_estudiante TO rol_app, rol_consulta;

COMMIT;
