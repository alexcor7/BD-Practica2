# Despliegue público: Neon (base de datos) + Render (web service)

Resultado: una URL `https://escom-deportes.onrender.com` (el nombre puede variar) que abre desde cualquier dispositivo.

```
Navegador (celular/laptop) ──HTTPS──► Render (Docker: Apache + PHP) ──SSL──► Neon (PostgreSQL)
        index.html, app.js              /api/*.php  (PDO, rol app_deportes)      esquema + reglas
```

El navegador **nunca** habla con la base de datos: solo con `/api/*.php`. Las credenciales viven en variables de entorno de Render, no en el repositorio.

## 1. Neon: crear la base

1. Entra a https://neon.tech → **New Project** (nombre `escom-deportes`, Postgres 16 o 17, región cercana).
2. En **Connection Details** elige el rol dueño (`neondb_owner`) y copia la cadena. Desactiva **Connection pooling** para copiar la cadena *directa* (el host no lleva `-pooler`). Esa cadena es `NEON_ADMIN_URL`; úsala solo desde tu computadora, nunca en Render.

## 2. Cargar esquema, reglas, roles y catálogos (una sola vez)

**Opción A, sin instalar nada (recomendada):** genera un solo archivo SQL y pégalo en Neon.

```bash
cd proyecto-propio/app
python3 generar-sql-neon.py CLAVE_APP CLAVE_CONSULTA CLAVE_ADMIN neondb
```

(`neondb` es el nombre de la base que muestra Neon; las tres claves son nuevas, inventa claves largas sin comillas ni `\`.) Se crea `neon-init.sql`; ábrelo, copia todo y pégalo en **Neon → SQL Editor → Run**. No se sube a git (contiene claves).

**Opción B, con Docker:** `NEON_ADMIN_URL=... APP_PW=... CONSULTA_PW=... ADMIN_PW=... ./init-neon.sh` (misma carga en una sola sesión de psql).

Ambas ejecutan `esquema.sql` (práctica 3), `001-dominios.sql`, `002-referencias.sql` (práctica 4), `roles.sql` (permisos) y `db/04-catalogos.sql` (3 deportes, 4 selecciones, entrenadores y actividades de ejemplo). Si algo falla a la mitad, corre en el SQL Editor `DROP SCHEMA public CASCADE; CREATE SCHEMA public;` y repite.

## 3. Render: publicar el web service

1. Sube (push) tu repositorio a GitHub. El `render.yaml` ya está en la **raíz** del repositorio (Render lo busca ahí); también puedes crear el servicio a mano con los mismos datos.
2. https://render.com → **New → Blueprint** (usa `render.yaml`) **o** **New → Web Service**:
   - Runtime: **Docker**
   - Dockerfile Path: `./proyecto-propio/app/Dockerfile`
   - Docker Build Context: `./proyecto-propio/app`
   - Health Check Path: `/api/salud.php`
   - Plan: Free
3. En **Environment** agrega:

   | Variable | Valor |
   |---|---|
   | `DATABASE_URL` | `postgresql://app_deportes:<APP_PW>@ep-xxxx.region.aws.neon.tech/neondb?sslmode=require` |
   | `ALLOWED_ORIGIN` | opcional; solo si el frontend se aloja en otro dominio (p. ej. GitHub Pages) |

   Usa el **mismo host** de Neon, el rol `app_deportes` y la clave `APP_PW` del paso 2 (no la del dueño). Si pegas la cadena *pooled* (`-pooler`), el código ya lo detecta y desactiva las sentencias preparadas nativas.
4. **Create / Deploy**. Cuando termine, abre `https://<tu-servicio>.onrender.com/api/salud.php`: debe responder `{"ok":true,...}`. Después abre la raíz `/` y verás el portal con el distintivo "Conectado a la base de datos".

## 4. Verificar que quedó bien

**Prueba rápida sin Docker:** abre la URL desde tu celular, registra a alguien y comprueba en Neon → SQL Editor con `SELECT * FROM estudiante;` (o `verificar.sql`). **Prueba completa con Docker**, contra la URL pública y la base de Neon:

```bash
cat > /tmp/psql_neon.sh <<'EOF'
#!/usr/bin/env bash
docker run --rm -i postgres:17 psql "$NEON_ADMIN_URL" "$@"
EOF
chmod +x /tmp/psql_neon.sh
BASE=https://<tu-servicio>.onrender.com PSQL=/tmp/psql_neon.sh ./probar-registro.sh | tee ../evidencias/registro-web.txt
```

Este script registra un estudiante por la API, lo localiza con un `SELECT`, prueba 6 rechazos (boleta/correo/NSS duplicados, formato, rango, teléfono de emergencia igual) y confirma el *todo o nada* de la transacción. Para la exposición, abre desde tu celular la URL, registra a alguien y muestra el `SELECT` en el SQL Editor de Neon (`verificar.sql`, cambia `:'boleta'`).

> Las pruebas borran/crean boletas de prueba (2024630001…); si quieres dejar la base limpia para la demostración, ejecuta antes de exponer: `TRUNCATE estudiante RESTART IDENTITY CASCADE;` como dueño.

## 5. Cosas a considerar

- **Arranque en frío**: en el plan gratuito Render duerme el servicio tras ~15 min sin tráfico y la primera visita tarda ~30–60 s. Abre la URL 2–3 minutos antes de exponer. Neon también suspende el cómputo; la primera consulta puede tardar un segundo.
- **HTTPS** lo da Render; la conexión a Neon va cifrada (`sslmode=require`).
- **Secretos**: `.env` está en `.gitignore`; si alguna clave se pegó en un chat o commit, cámbiala en Neon (`ALTER ROLE app_deportes PASSWORD '...'`) y en Render.
- **Local**: `cp .env.example .env && docker compose up --build` levanta lo mismo en `http://localhost:8080` con una base local (no usa Neon).
- **Respaldo/rollback**: Neon permite ramas; crea una antes de la exposición (`Branches → Create branch`) para volver al estado limpio.
