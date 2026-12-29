# Claves foráneas y acciones referenciales — proyecto propio 


## 1. Claves foráneas 

| Clave foránea               | Tabla.columna                                          | Referencia                                          | Relación del EER que implementa                                               | ¿Admite NULL? | Cardinalidad mínima                                    |
| --------------------------- | ------------------------------------------------------ | --------------------------------------------------- | ----------------------------------------------------------------------------- | ------------- | ------------------------------------------------------ |
| `fk_entrenador_personal`    | `entrenador`.(id_personal, tipo)                       | `personal_deportivo`.(id_personal, tipo)            | Jerarquía PERSONAL → ENTRENADOR (es-un)                                       | No (NOT NULL) | subtipo: la identidad es la del supertipo              |
| `fk_gestor_personal`        | `gestor_deportivo`.(id_personal, tipo)                 | `personal_deportivo`.(id_personal, tipo)            | Jerarquía PERSONAL → GESTOR (es-un)                                           | No (NOT NULL) | subtipo: la identidad es la del supertipo              |
| `fk_telemerg_estudiante`    | `estudiante_telefono_emergencia`.(boleta)              | `estudiante`.(boleta)                               | Atributo multivaluado `telefono_emergencia` de ESTUDIANTE                     | No (NOT NULL) | cada teléfono pertenece a un estudiante                |
| `fk_seleccion_deporte`      | `seleccion`.(id_deporte)                               | `deporte`.(id_deporte)                              | R2 DEPORTE *tiene* SELECCION                                                  | No (NOT NULL) | (1,1) en la selección                                  |
| `fk_seleccion_entrenador`   | `seleccion`.(id_entrenador)                            | `entrenador`.(id_personal)                          | R1 ENTRENADOR *dirige* SELECCION                                              | No (NOT NULL) | (1,1) en la selección; UNIQUE por el máximo 1          |
| `fk_estudiante_seleccion`   | `estudiante`.(id_seleccion)                            | `seleccion`.(id_seleccion)                          | R3 ESTUDIANTE *pertenece* SELECCION                                           | No (NOT NULL) | (1,1) en el estudiante                                 |
| `fk_documento_estudiante`   | `documento_medico`.(boleta)                            | `estudiante`.(boleta)                               | R4 ESTUDIANTE *presenta* DOCUMENTO_MEDICO (identificadora)                    | No (NOT NULL) | (1,1) en el documento                                  |
| `fk_actividad_seleccion`    | `actividad_deportiva`.(id_seleccion)                   | `seleccion`.(id_seleccion)                          | R5 SELECCION *realiza* ACTIVIDAD (identificadora)                             | No (NOT NULL) | (1,1) en la actividad                                  |
| `fk_evaluacion_estudiante`  | `evaluacion_beca`.(boleta)                             | `estudiante`.(boleta)                               | R6 ESTUDIANTE *obtiene* EVALUACION_BECA (identificadora)                      | No (NOT NULL) | (1,1) en la evaluación                                 |
| `fk_solicitud_actividad`    | `solicitud_justificante`.(id_seleccion, num_actividad) | `actividad_deportiva`.(id_seleccion, num_actividad) | R8 ACTIVIDAD *justifica* SOLICITUD (FK compuesta)                             | No (NOT NULL) | (1,1) en la solicitud                                  |
| `fk_solicitud_estudiante`   | `solicitud_justificante`.(boleta)                      | `estudiante`.(boleta)                               | R7 ESTUDIANTE *solicita* SOLICITUD                                            | No (NOT NULL) | (1,1) en la solicitud                                  |
| `fk_autorizacion_solicitud` | `autorizacion`.(id_solicitud)                          | `solicitud_justificante`.(id_solicitud)             | R9 PERSONAL *autoriza* SOLICITUD (lado solicitud)                             | No (NOT NULL) | M:N: cada firma pertenece a una solicitud              |
| `fk_autorizacion_personal`  | `autorizacion`.(id_personal, tipo_revisor)             | `personal_deportivo`.(id_personal, tipo)            | R9 PERSONAL *autoriza* SOLICITUD (lado personal; el tipo real debe coincidir) | No (NOT NULL) | M:N: cada firma es de una persona                      |
| `fk_justificante_solicitud` | `justificante`.(id_solicitud, estado_solicitud)        | `solicitud_justificante`.(id_solicitud, estado)     | R10 SOLICITUD *genera* JUSTIFICANTE                                           | No (NOT NULL) | (1,1) en el justificante; solo solicitudes autorizadas |

**¿Alguna relación del EER quedó sin clave foránea?** <br> No. Las 10 relaciones y la jerarquía están implementadas: R1–R3 y R10 como FK en el lado de participación total u opcional, R4–R6 como FK que además es parte de la PK (entidades débiles), R7 y R8 con dos FK (estudiante y actividad) en la tabla `solicitud_justificante`, y R9 (M:N) con dos FK en su propia tabla `autorizacion`. El multivaluado y los dos subtipos también tienen su FK. No hizo falta agregar ninguna con migración. La migración 002 solo agrega índices sobre las FK que no son prefijo de una PK/UNIQUE (PostgreSQL no los crea solo).

**Nulos según la cardinalidad mínima.** <br>Ninguna FK admite NULL: todas corresponden a un mínimo 1, incluida `estudiante.id_seleccion` (todo estudiante pertenece a una selección). Con *autoriza* como M:N, quien no ha firmado simplemente no tiene fila en `autorizacion`.

## 2. Acciones referenciales (2.2)

| Clave foránea               | ON DELETE | ON UPDATE |
| --------------------------- | --------- | --------- |
| `fk_entrenador_personal`    | CASCADE   | CASCADE   |
| `fk_gestor_personal`        | CASCADE   | CASCADE   |
| `fk_telemerg_estudiante`    | CASCADE   | CASCADE   |
| `fk_seleccion_deporte`      | RESTRICT  | CASCADE   |
| `fk_seleccion_entrenador`   | RESTRICT  | CASCADE   |
| `fk_estudiante_seleccion`   | RESTRICT  | CASCADE   |
| `fk_documento_estudiante`   | CASCADE   | CASCADE   |
| `fk_actividad_seleccion`    | CASCADE   | CASCADE   |
| `fk_evaluacion_estudiante`  | CASCADE   | CASCADE   |
| `fk_solicitud_actividad`    | RESTRICT  | CASCADE   |
| `fk_solicitud_estudiante`   | CASCADE   | CASCADE   |
| `fk_autorizacion_solicitud` | CASCADE   | CASCADE   |
| `fk_autorizacion_personal`  | RESTRICT  | CASCADE   |
| `fk_justificante_solicitud` | CASCADE   | RESTRICT  |

| Clave foránea                                         | Acción elegida                   | Regla del dominio que la justifica                                                                                                                                                                                                    |
| ----------------------------------------------------- | -------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `fk_entrenador_personal`, `fk_gestor_personal`        | DELETE CASCADE                   | Un entrenador o gestor *es* una persona del personal: el subtipo no tiene sentido sin su supertipo                                                                                                                                    |
| `fk_telemerg_estudiante`                              | DELETE CASCADE                   | Los teléfonos de emergencia son atributos del estudiante (multivaluado); sin estudiante no tienen sentido                                                                                                                             |
| `fk_seleccion_deporte`                                | DELETE RESTRICT                  | Un deporte no puede desaparecer mientras existan selecciones que lo practican                                                                                                                                                         |
| `fk_seleccion_entrenador`                             | DELETE RESTRICT                  | Toda selección debe tener entrenador (1,1): primero se reasigna la selección, luego se borra a la persona                                                                                                                             |
| `fk_estudiante_seleccion`                             | DELETE RESTRICT                  | Todo estudiante pertenece a una selección (1,1): si una selección se disuelve, primero se reasignan sus integrantes y luego se borra; no se borra a los estudiantes ni se les deja sin selección (ver `integrantes/alexis-cortes.md`) |
| `fk_documento_estudiante`, `fk_evaluacion_estudiante` | DELETE CASCADE                   | Entidades débiles: un documento o una evaluación de beca no existe sin el estudiante                                                                                                                                                  |
| `fk_actividad_seleccion`                              | DELETE CASCADE                   | Entidad débil: la actividad pertenece a una selección (pero ver `fk_solicitud_actividad`: si hay solicitudes, el borrado se bloquea)                                                                                                  |
| `fk_solicitud_estudiante`                             | DELETE CASCADE                   | Una solicitud de justificante no tiene sentido sin el estudiante que la pidió                                                                                                                                                         |
| `fk_solicitud_actividad`                              | DELETE RESTRICT                  | La solicitud es historial: una actividad con solicitudes registradas no se borra en silencio                                                                                                                                          |
| `fk_autorizacion_solicitud`                           | DELETE CASCADE                   | Una firma no existe sin su solicitud                                                                                                                                                                                                  |
| `fk_autorizacion_personal`                            | DELETE RESTRICT                  | Quién autorizó o rechazó es evidencia: no se borra al personal que firmó una solicitud                                                                                                                                                |
| `fk_justificante_solicitud`                           | DELETE CASCADE · UPDATE RESTRICT | El justificante depende 1:1 de su solicitud (CASCADE), y una solicitud con justificante no puede cambiar de estado (RESTRICT)                                                                                                         |
| Todas las demás, ON UPDATE                            | CASCADE                          | Las claves naturales (boleta) pueden corregirse y los hijos deben seguirlas; las claves sustitutas no cambian, así que CASCADE es inocuo                                                                                              |

**SET DEFAULT no se usa.** <br>Ninguna FK tiene un valor por omisión que represente "sin padre" y que además exista en la tabla referenciada (por ejemplo una selección "Sin asignar" sería un renglón artificial). Tampoco hay SET NULL: ninguna FK es opcional, y la columna es NOT NULL.

**Consecuencia a tener presente.** <br>Borrar un estudiante en cascada borra su historial de solicitudes, firmas y justificantes. Por eso la aplicación no tiene permiso de DELETE sobre `estudiante` (Práctica 4, `permisos.md`) y las bajas se hacen con borrado lógico (`fecha_baja`).
