# Dominios y restricciones — Gestión Deportiva Escolar (Práctica 4)

Base: PostgreSQL · esquema de la Práctica 3 + `migraciones/001-dominios.sql` y `002-referencias.sql`.

## 1. Tipos de dato

`Seleccion`
| Columna | Tipo | Por qué |
|---|---|---|
| id_seleccion | INTEGER | INTEGER identidad. |
| nombre | VARCHAR(80) | VARCHAR(80): nombre + rama. |
| rama | VARCHAR(10) | VARCHAR(10) con lista (varonil/femenil). |
| estado | VARCHAR(20) | VARCHAR(20) con lista (activa/inactiva). |
| id_deporte | INTEGER | INTEGER: mismo tipo que la PK referenciada. |
| id_entrenador | INTEGER | INTEGER: mismo tipo que entrenador.id_personal. |

`Deporte`
| Columna | Tipo | Por qué |
|---|---|---|
| id_deporte | INTEGER | INTEGER identidad: clave sustituta, ~12 deportes; no necesita BIGINT. |
| nombre | VARCHAR(60) | VARCHAR(60): nombres cortos de deporte; texto de longitud variable. |
| descripcion | VARCHAR(250) | VARCHAR(250): frase breve, opcional. |
| estado | VARCHAR(10) | VARCHAR(10) con lista (activo/inactivo): valores cortos y fijos. |

`Actividad_deportiva`

| Columna | Tipo | Por qué |
|---|---|---|
| id_seleccion | INTEGER | INTEGER. |
| num_actividad | SMALLINT | SMALLINT: discriminador. |
| tipo_actividad | VARCHAR(20) | VARCHAR(20) con lista y DEFAULT entrenamiento. |
| fecha | DATE | DATE. |
| hora_inicio | TIME | TIME: la hora va separada de la fecha porque se repite semanalmente. |
| hora_fin | TIME | TIME. |
| lugar | VARCHAR(100) | VARCHAR(100). |

`Personal_deportivo`
| Columna | Tipo | Por qué |
|---|---|---|
| id_personal | INTEGER | INTEGER identidad: clave sustituta. |
| nombre | VARCHAR(120) | VARCHAR(120): nombre completo (atributo simple en el EER revisado). |
| telefono | d_telefono | d_telefono (VARCHAR(15)): obligatorio; se guarda como texto, no número: no se suma y puede empezar con 0. |
| correo | d_correo | d_correo (VARCHAR(100)): dominio compartido con estudiante. |
| tipo | VARCHAR(10) | VARCHAR(10) discriminador de la jerarquía (ENTRENADOR/GESTOR). |

`Gestor_deportivo`
| Columna | Tipo | Por qué |
|---|---|---|
| id_personal | INTEGER | INTEGER: PK y FK al supertipo. |
| tipo | VARCHAR(10) | VARCHAR(10): fijo en GESTOR. |
| cargo | VARCHAR(80) | VARCHAR(80). |
| nivel_acceso | SMALLINT | SMALLINT: solo toma 1, 2 o 3. |

`Entrenador`
| Columna | Tipo | Por qué |
|---|---|---|
| id_personal | INTEGER | INTEGER: es la PK y FK al supertipo. |
| tipo | VARCHAR(10) | VARCHAR(10): fijo en ENTRENADOR; sirve a la FK compuesta. |
| certificacion | VARCHAR(100) | VARCHAR(100): texto libre corto. |

`Autorizacion`
| Columna | Tipo | Por qué |
|---|---|---|
| id_solicitud | INTEGER | INTEGER: FK a la solicitud. |
| id_personal | INTEGER | INTEGER: FK a quien firma. |
| tipo_revisor | VARCHAR(10) | VARCHAR(10): ENTRENADOR o GESTOR; apoya la FK compuesta y el UNIQUE por tipo. |
| fecha_autorizacion | DATE | DATE con DEFAULT CURRENT_DATE. |
| resultado | VARCHAR(10) | VARCHAR(10) con lista (autorizada/rechazada). |
| observacion | VARCHAR(250) | VARCHAR(250), opcional. |

`Estudiante`
| Columna | Tipo | Por qué |
|---|---|---|
| boleta | VARCHAR(10) | VARCHAR(10), no INTEGER: es un identificador, no una cantidad; CHECK de 10 dígitos conserva ceros iniciales. |
| nombre | VARCHAR(60) | VARCHAR(60). |
| apellido_paterno | VARCHAR(60) | VARCHAR(60). |
| apellido_materno | VARCHAR(60) | VARCHAR(60); opcional. |
| telefono | d_telefono | d_telefono: obligatorio, es el contacto del estudiante. |
| correo | d_correo | d_correo. |
| nss | VARCHAR(11) | VARCHAR(11): texto de longitud fija de 11 dígitos (CHECK); obligatorio y único; puede empezar con 0. |
| carrera | VARCHAR(100) | VARCHAR(100) con lista (ISC/IIA/LCD); una lista cerrada pequeña. |
| promedio | d_calificacion | d_calificacion = NUMERIC(4,2): exacto (nunca FLOAT) y con 2 decimales, 0 a 10. |
| adeudos | d_conteo | d_conteo = SMALLINT >= 0: un conteo pequeño. |
| id_seleccion | INTEGER | INTEGER: FK obligatoria: todo estudiante pertenece a una selección. |
| fecha_registro | TIMESTAMPTZ | TIMESTAMPTZ: instante de alta con zona horaria; DEFAULT now(). |
| fecha_baja | DATE | DATE: solo importa el día; NULL = activo (borrado lógico). |

`Estudiante_telefono_emergencia`
| Columna | Tipo | Por qué |
|---|---|---|
| boleta | VARCHAR(10) | VARCHAR(10): mismo tipo que estudiante.boleta. |
| telefono | d_telefono | d_telefono: un valor del multivaluado; PK junto con la boleta. |

`Evaluacion_beca`
| Columna | Tipo | Por qué |
|---|---|---|
| boleta | VARCHAR(10) | VARCHAR(10). |
| num_evaluacion | SMALLINT | SMALLINT: discriminador. |
| fecha_evaluacion | DATE | DATE con DEFAULT CURRENT_DATE. |
| promedio | d_calificacion | d_calificacion: se copia el valor usado en la evaluación. |
| adeudos | d_conteo | d_conteo. |
| resultado | VARCHAR(12) | VARCHAR(12) con lista (acreedor/no_acreedor). |

`Documento_medico`
| Columna | Tipo | Por qué |
|---|---|---|
| boleta | VARCHAR(10) | VARCHAR(10): igual que estudiante.boleta. |
| num_oficio | VARCHAR(20) | VARCHAR(20): el número de oficio es texto (lleva letras y guiones), no una cantidad. |
| tipo_documento | VARCHAR(20) | VARCHAR(20) con lista. |
| fecha_emision | DATE | DATE: el documento no tiene hora. |
| fecha_vencimiento | DATE | DATE. |
| archivo | VARCHAR(255) | VARCHAR(255): ruta/nombre de archivo; UNIQUE. |

`Solicitud_justificante`
| Columna | Tipo | Por qué |
|---|---|---|
| id_solicitud | INTEGER | INTEGER identidad: se esperan cientos o miles de solicitudes. |
| boleta | VARCHAR(10) | VARCHAR(10). |
| id_seleccion | INTEGER | INTEGER. |
| num_actividad | SMALLINT | SMALLINT. |
| fecha_solicitud | DATE | DATE con DEFAULT CURRENT_DATE. |
| motivo | VARCHAR(250) | VARCHAR(250): frase corta; mínimo 5 caracteres. |
| estado | VARCHAR(10) | VARCHAR(10) con lista (pendiente/autorizada/rechazada), DEFAULT pendiente. |
| fecha_respuesta | DATE | DATE; NULL mientras esté pendiente; es la fecha de la última firma. |

`Justificante`
| Columna | Tipo | Por qué |
|---|---|---|
| id_justificante | INTEGER | INTEGER identidad. |
| id_solicitud | INTEGER | INTEGER: FK UNIQUE (1:1). |
| estado_solicitud | VARCHAR(10) | VARCHAR(10): fijo en autorizada (apoya la FK compuesta). |
| fecha_emision | DATE | DATE con DEFAULT CURRENT_DATE. |
| fecha_caducidad | DATE | DATE: solo importa el día; no menor que la emisión. |
| estado | VARCHAR(10) | VARCHAR(10) con lista, DEFAULT vigente. |
| archivo | VARCHAR(255) | VARCHAR(255): ruta del archivo digital; UNIQUE y con formato admitido. |

## 2. Dominios compartidos

| Dominio | Base | Regla | Dónde se usa |
|---|---|---|---|
| `d_correo` | VARCHAR(100) | forma usuario@dominio.tld | estudiante.correo, personal_deportivo.correo |
| `d_telefono` | VARCHAR(15) | solo 10 a 15 dígitos | estudiante.telefono, estudiante_telefono_emergencia.telefono, personal_deportivo.telefono |
| `d_calificacion` | NUMERIC(4,2) | entre 0 y 10 | estudiante.promedio, evaluacion_beca.promedio |
| `d_conteo` | SMALLINT | mayor o igual a 0 | estudiante.adeudos, evaluacion_beca.adeudos |

**Qué se gana.** (1) La regla se escribe una vez: antes el CHECK de teléfono estaba copiado en tres columnas y el de promedio en dos; si la regla cambia (por ejemplo, otro formato de correo) se corrige con un solo `ALTER DOMAIN`. (2) Las columnas que representan lo mismo no pueden quedar con tipos distintos. (3) El esquema se lee mejor: `promedio d_calificacion` dice lo que es. **Qué se pierde:** el mensaje de error nombra el dominio (`d_calificacion`) y no la columna, y el `DETAIL` no muestra el renglón; hay que saber qué columnas usan el dominio. No se usaron tipos `ENUM`: las listas (estado, rama, tipo) cambian con el negocio y modificar un ENUM es más rígido que reemplazar un CHECK.

## 3. Restricciones y la regla que protegen (ejercicio 1.2)

Total declarado tras las migraciones: **40 CHECK** (4 de dominio + 36 de tabla) y **15 UNIQUE**, además de las PK y FK. Las nuevas de la migración 001 se marcan con ★.

### NOT NULL

Toda columna sin la que el renglón no tiene sentido es NOT NULL (ver columna `restricciones` del diccionario de la Práctica 3). Las FK de cardinalidad mínima 1 son NOT NULL: `seleccion.id_deporte`, `seleccion.id_entrenador`, `documento_medico.boleta`, `actividad_deportiva.id_seleccion`, `evaluacion_beca.boleta`, `solicitud_justificante.boleta`, `solicitud_justificante (id_seleccion, num_actividad)`, `justificante.id_solicitud` y `estudiante.id_seleccion` (todo estudiante pertenece a una selección). También son NOT NULL `estudiante.telefono`, `estudiante.nss` y `personal_deportivo.telefono`. Ninguna FK admite NULL. (La firma de cada revisor ya no es una columna de la solicitud: vive en `autorizacion`, `id_solicitud`, `id_personal` y `tipo_revisor` son NOT NULL.)

### DEFAULT

| Columna | Valor | Regla |
|---|---|---|
| estudiante.adeudos | 0 | Un alumno nuevo no debe materias hasta que se registre lo contrario |
| estudiante.fecha_registro ★ | now() | La fecha de registro es el momento del alta |
| actividad_deportiva.tipo_actividad ★ | 'entrenamiento' | Lo más común en una selección |
| documento_medico.fecha_emision ★ | CURRENT_DATE | Se captura el día de emisión |
| evaluacion_beca.fecha_evaluacion, solicitud_justificante.fecha_solicitud, justificante.fecha_emision, autorizacion.fecha_autorizacion | CURRENT_DATE | El trámite se registra el día que ocurre |
| solicitud_justificante.estado | 'pendiente' | Toda solicitud nace sin resolver |
| justificante.estado | 'vigente' | Un justificante nuevo es válido |
| seleccion.estado | 'activa' | Una selección nueva se registra activa |
| gestor_deportivo.nivel_acceso | 1 | Mínimo privilegio: el nivel más bajo por omisión |

### UNIQUE

| Restricción | Columnas | Regla |
|---|---|---|
| uq_estudiante_correo | correo | Un correo identifica a una sola persona |
| uq_estudiante_nss | nss | Un NSS pertenece a un solo estudiante |
| uq_personal_correo | correo | ídem para el personal |
| uq_deporte_nombre | nombre | No hay dos deportes con el mismo nombre |
| uq_seleccion_nombre | nombre, rama | Una selección se distingue por nombre y rama |
| uq_seleccion_entrenador | id_entrenador | Un entrenador dirige como máximo una selección |
| uq_justificante_solicitud | id_solicitud | Una solicitud genera como máximo un justificante |
| uq_solicitud_natural | boleta, id_seleccion, num_actividad | Un estudiante solicita una sola vez justificante por actividad |
| uq_documento_archivo ★ | archivo | Un archivo digital corresponde a un solo documento |
| uq_justificante_archivo ★ | archivo | Un archivo digital corresponde a un solo justificante |
| uq_autorizacion_tipo | id_solicitud, tipo_revisor | Una solicitud tiene a lo más una firma de entrenador y una de gestor |
| uq_actividad_horario ★ | id_seleccion, fecha, hora_inicio | Una selección no empieza dos actividades a la misma hora |
| uq_evaluacion_fecha ★ | boleta, fecha_evaluacion | Un estudiante se evalúa como máximo una vez al día |

(`uq_personal_id_tipo` y `uq_solicitud_id_estado` son técnicas: sostienen las FK compuestas de la jerarquía y del justificante.)

### CHECK

| CHECK | Tipo | Regla del dominio |
|---|---|---|
| d_calificacion ★ (promedio) | rango | La escala va de 0 a 10 |
| d_conteo ★ (adeudos) | rango | No hay materias adeudadas negativas |
| d_correo ★ | formato | Un correo tiene arroba y dominio |
| d_telefono ★ | formato | Un teléfono son 10 a 15 dígitos |
| ck_estudiante_boleta | formato | La boleta tiene 10 dígitos |
| ck_estudiante_nss | formato | El NSS tiene 11 dígitos |
| ck_estudiante_carrera ★ | lista | Solo ISC, IIA o LCD |
| ck_estudiante_nombre ★, ck_personal_nombre ★ | formato | El nombre (y el primer apellido del estudiante) no van en blanco |
| ck_documento_archivo ★, ck_justificante_archivo ★ | formato | Solo .pdf, .jpg, .jpeg o .png |
| ck_documento_fechas | entre columnas | El vencimiento es posterior a la emisión |
| ck_documento_emision_minima ★ | rango | No hay documentos anteriores a 2000 |
| ck_actividad_horas | entre columnas | La hora de fin es posterior a la de inicio |
| ck_actividad_lugar ★ | formato | El lugar no va vacío |
| ck_solicitud_motivo ★ | formato | El motivo se explica (≥ 5 caracteres) |
| ck_solicitud_fecha_minima ★ | rango | No hay solicitudes anteriores a 2020 |
| ck_solicitud_fechas | entre columnas | La respuesta no precede a la solicitud |
| ck_solicitud_respuesta | entre columnas | Pendiente ⇔ sin fecha de respuesta |
| ck_evaluacion_regla | entre columnas | Acreedor ⇔ promedio ≥ 6.0 y adeudos ≤ 1 |
| ck_justificante_fechas | entre columnas | La caducidad no es anterior a la emisión |
| ck_*_estado, ck_*_tipo, ck_seleccion_rama | lista | Valores permitidos de cada estado/tipo |

**Regla entre tablas con disparador.** "El teléfono de emergencia no puede ser el propio del estudiante" ya no cabe en un CHECK porque el teléfono de emergencia es multivaluado y vive en `estudiante_telefono_emergencia`; compara dos tablas. Se implementa con el disparador `trg_telemerg_distinto` (BEFORE INSERT OR UPDATE; caso 10 de las pruebas). Limitación: si después se cambia el teléfono propio del estudiante a uno que ya figura como de emergencia, el disparador de esa tabla no se entera.

**Reglas del negocio sin restricción (huecos conocidos).** "Un estudiante necesita documento médico vigente para participar" y "el justificante toma el horario de la actividad" involucran varias tablas o la fecha actual; no caben en un CHECK. Quedan a cargo de la aplicación o de un disparador.

## 4. Migraciones aplicadas

| Archivo | Contenido |
|---|---|
| `migraciones/001-dominios.sql` | 4 dominios (ALTER COLUMN TYPE), 9 CHECK nuevos, 4 UNIQUE nuevos (uno en justificante), 1 disparador, 3 DEFAULT nuevos y la columna `fecha_registro` |
| `migraciones/002-referencias.sql` | Borrado lógico (`fecha_baja`, vista `v_estudiante_activo`) e índices sobre claves foráneas |
