# Sistema Gestor Deportivo · ESCOM

[![CI](https://github.com/alexcor7/Base-de-datos/actions/workflows/ci.yml/badge.svg)](https://github.com/alexcor7/Base-de-datos/actions/workflows/ci.yml)
[![App tests](https://github.com/alexcor7/Base-de-datos/actions/workflows/app.yml/badge.svg)](https://github.com/alexcor7/Base-de-datos/actions/workflows/app.yml)

Aplicación web para las selecciones deportivas de la ESCOM: el estudiante solicita un justificante, el entrenador lo autoriza, el gestor lo valida y el sistema lo emite. También administra cuentas, deportes, selecciones, actividades y documentos médicos.

Nació en la materia de Bases de Datos. Este repositorio reúne la aplicación y las prácticas con las que se construyó su base de datos.

**Mantenido por:** Alexis Cortés Rios (`alexcor7`)

## Estructura

| Carpeta o archivo | Contenido |
|---|---|
| [`app/`](app/) | Aplicación: interfaz, API en PHP, migraciones 014 a 017, pruebas y [guía de despliegue](app/desplegar.md) |
| [`practicas/`](practicas/) | Prácticas de la materia. La aplicación usa su esquema, sus permisos y sus migraciones 001 a 013 |
| [`entorno/`](entorno/) | PostgreSQL local en Docker que se usó durante las prácticas |
| `compose.yaml`, `.env.example` | Crean la base, muestran las consultas y corren las pruebas de las prácticas 9 a 12 |
| `render.yaml` | Publicación en Render. Debe quedarse en la raíz |
| `.github/workflows/` | Pruebas automáticas |

## Prácticas

| Práctica | Tema |
|---|---|
| [1](practicas/practica1/) | Git y GitHub, Docker con PostgreSQL, investigación, estado del arte y primer modelo entidad-relación |
| [2](practicas/practica2/) | Modelo entidad-relación extendido, artículos, exposición y propuestas |
| [3](practicas/practica3/) | Transformación al modelo relacional y esquema SQL |
| [4](practicas/practica4/) | Dominios, carga de datos, roles y permisos |
| [5](practicas/practica5/) | Integridad referencial y edición de valores |
| [6 a 8](practicas/practica6-8/) | Álgebra relacional, consultas y normalización |
| [9 a 12](practicas/practica9-12/) | Cálculo relacional, SQL avanzado, disparadores, procedimientos y permisos |

Las carpetas `integrantes/` guardan el trabajo individual; los archivos `integrante-2` no son de Alexis.

En cada práctica, *proyecto propio* es el sistema deportivo y *proyecto asignado* es el sistema de visualización de sismos.

## Cómo ejecutarlo

Aplicación, en http://localhost:8080:

```bash
cd app
docker compose up --build
```

Base de datos, consultas y pruebas de las prácticas, desde la raíz:

```bash
docker compose up --build --abort-on-container-exit --exit-code-from consultas
```

## Uso de inteligencia artificial

Se usaron Claude (Anthropic) y Gemini (Google) como apoyo con Docker, SQL y las pruebas automáticas.
