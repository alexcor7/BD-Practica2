# Despliegue público: Neon (base de datos) + Render (servicio web)

Resultado: una URL `https://escom-deportes.onrender.com` (el nombre puede variar) con **inicio de sesión**, que abre desde cualquier dispositivo.

```
Navegador ──HTTPS──► Render (Docker: Apache + PHP, /api/*.php, sesiones) ──SSL──► Neon (PostgreSQL)
  index.html, app.js          DATABASE_URL (rol app_deportes)                      esquema, reglas, cuentas
                              ADMIN_DATABASE_URL (rol admin_deportes, solo admin)
```

El navegador nunca habla con la base: solo con `/api/*.php`. Las credenciales viven en variables de entorno de Render, no en el repositorio.

## 1. Neon: crear el proyecto
1. https://neon.tech → **New Project** (`escom-deportes`, Postgres 16 o 17).
2. En **Connection Details** copia el host (sin `-pooler`) y el nombre de la base (normalmente `neondb`). La URL del dueño (`neondb_owner`) solo la usas tú para cargar el SQL.

## 2. Cargar la base (una vez)
Inventa **cinco claves nuevas** (no las pegues en chats ni en commits): las tres de los roles de base de datos y las de la aplicación (≥ 10 caracteres, letras y números, sin `'`, `\` ni `/`).

```bash
python3 app/generar-sql-neon.py CLAVE_APP CLAVE_CONSULTA CLAVE_ADMIN_BD CLAVE_ADMIN_WEB CLAVE_PERSONAL neondb
```

Se crea `app/neon-init.sql` (ignorado por git, contiene claves). Ábrelo, copia **todo** y pégalo en **Neon → SQL Editor → Run** con el dueño. Incluye: esquema (P3), dominios y referencias (P4), roles, catálogos, normalización (P6–8), reglas y procedimientos, y el inicio de sesión (migraciones 014–015) con las cuentas iniciales:

| Usuario (se escribe en "Boleta o correo") | Clave | Rol |
|---|---|---|
| `admin` | `CLAVE_ADMIN_WEB` | administrador |
| `rosa.vargas@ipn.mx` | `CLAVE_PERSONAL` | gestor deportivo |
| `carlos.mendoza@ipn.mx`, `laura.ortega@ipn.mx`, `miguel.torres@ipn.mx`, `ana.reyes@ipn.mx` | `CLAVE_PERSONAL` | entrenadores de cada selección |

El personal inicia sesión con su **correo**. Después de entrar como `admin` ya **no hace falta usar el SQL Editor**: desde la página el administrador aprueba entrenadores que se registran solos, crea personal, restablece claves, y administra deportes, selecciones y actividades.

Los estudiantes y los entrenadores crean su cuenta desde **Regístrate** (los entrenadores quedan pendientes hasta que el administrador los apruebe). Si algo falla a medias: `DROP SCHEMA public CASCADE; CREATE SCHEMA public;` y repite.

## 3. Render: publicar
1. Sube el repositorio a GitHub (`render.yaml` está en la raíz).
2. https://render.com → **New → Blueprint** (o *Web Service* con Runtime Docker, Dockerfile `./app/Dockerfile`, contexto `./app`, Health Check `/api/salud.php`, plan Free).
3. En **Environment**:

| Variable | Valor |
|---|---|
| `DATABASE_URL` | `postgresql://app_deportes:<CLAVE_APP>@<host-neon>/neondb?sslmode=require` |
| `ADMIN_DATABASE_URL` | `postgresql://admin_deportes:<CLAVE_ADMIN_BD>@<host-neon>/neondb?sslmode=require` |

4. **Deploy**. Abre `https://<servicio>.onrender.com/api/salud.php` → `{"ok":true,"base":"conectada"}`; luego la raíz `/`: pantalla de inicio de sesión.

## 3b. Si tu base de Neon YA estaba cargada con la versión anterior
No la borres: ejecuta **una sola vez**, en el SQL Editor y antes de desplegar el código nuevo, el contenido de `app/migraciones/016-gestion-cuentas.sql`. Cambia los usuarios del personal a su correo y agrega las cuentas pendientes y las funciones de administración. Las claves no cambian. Después despliega en Render.

### 3c · Documentos médicos del estudiante (migración 017)
Si tu base de Neon ya estaba cargada, ejecuta **una sola vez**, en el SQL Editor y **antes** de desplegar el código nuevo, el contenido de `app/migraciones/017-documentos-medicos.sql`. Añade las columnas del archivo (se guarda en la base, porque el disco de Render se borra en cada despliegue), permite los tipos `receta` y `consulta`, crea la regla «un solo examen médico por estudiante» y la función `fn_subir_documento`. Si algún estudiante tenía dos exámenes de datos históricos, se conserva el más reciente y el anterior pasa a tipo `otro` (no se borra nada). Si la ejecutas otra vez, falla y no cambia nada. En una base nueva (`generar-sql-neon.py`) ya va incluida.

## 4. Verificar (capturas para el portafolio)
- Entra como `admin`, abre **Usuarios** y cambia las claves iniciales con **Cambiar clave**.
- Regístrate como estudiante, solicita un justificante; entra como entrenador (autoriza) y como gestor (valida y emite). Descarga/imprime el justificante.
- Comprueba en Neon → SQL Editor: `SELECT nombre_usuario, rol, ultimo_acceso FROM usuario;` y `SELECT evento, count(*) FROM acceso_bitacora GROUP BY 1;`. Las claves se guardan con bcrypt (`hash_clave` empieza con `$2a$`).

## 5. Cosas a considerar
- **Arranque en frío**: Render Free duerme el servicio tras ~15 min; abre la URL 1–2 minutos antes de grabar o exponer. Neon también suspende el cómputo.
- **HTTPS**: lo da Render; la cookie de sesión se marca `Secure` cuando detecta HTTPS (`X-Forwarded-Proto`).
- **Secretos**: si una clave se filtró, `ALTER ROLE app_deportes PASSWORD '...'` en Neon y actualiza Render.
- **Pruebas locales** (sin Docker): `PGHOST=... PGUSER=postgres bash app/pruebas/probar-app.sh` (necesita PostgreSQL, PHP con `pdo_pgsql`, Python 3).
- **Local con Docker**: `cd app && docker compose up --build` → http://localhost:8080 (no probado en este entorno).
