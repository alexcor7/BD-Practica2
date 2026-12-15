-- 017b · SOLO si ya ejecutaste una versión anterior de la 017 que aceptaba también JPG y PNG.
-- Deja la regla en «solo PDF». No toca los archivos ya subidos (si hubiera imágenes, siguen ahí; el constraint no las revisa).
-- Si ejecutaste la 017 NUEVA (la que dice «solo PDF»), no necesitas este archivo.
BEGIN;
ALTER TABLE documento_medico DROP CONSTRAINT ck_documento_contenido;
ALTER TABLE documento_medico ADD CONSTRAINT ck_documento_contenido CHECK (
    contenido IS NULL OR (mime_type = 'application/pdf'
        AND tamano_bytes = octet_length(contenido) AND tamano_bytes BETWEEN 1 AND 3145728)) NOT VALID;
CREATE OR REPLACE FUNCTION fn_subir_documento(p_boleta VARCHAR, p_tipo VARCHAR, p_emision DATE, p_descripcion VARCHAR,
                                   p_nombre VARCHAR, p_mime VARCHAR, p_contenido BYTEA)
RETURNS VARCHAR LANGUAGE plpgsql AS $$
DECLARE v_num VARCHAR; v_vigencia INT;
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
    IF p_mime IS DISTINCT FROM 'application/pdf' OR substring(p_contenido FROM 1 FOR 5) <> '\x255044462d'::bytea THEN
        RAISE EXCEPTION 'Solo se aceptan archivos PDF' USING ERRCODE = '23514';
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
            'docs/' || p_boleta || '_' || v_num || '.pdf',
            p_contenido, p_mime, octet_length(p_contenido), left(p_nombre, 120), left(nullif(btrim(p_descripcion), ''), 120), now());
    RETURN v_num;
END $$;
COMMIT;
