# Practices 9–12 · Sports justification system (Bases de Datos, ISC/IIA)

[![CI](https://github.com/alexcor7/bd-practica2/actions/workflows/ci.yml/badge.svg)](https://github.com/alexcor7/bd-practica2/actions/workflows/ci.yml)

## Run everything with ONE command (from the repository root)

```bash
docker compose up --build --abort-on-container-exit --exit-code-from consultas
```

It creates the database from scratch from the versioned scripts (schema, data, roles, migrations 003–013 with views, indexes, triggers and procedures), shows every query with its question and result, runs every test and **exits with an error if any test fails**. No prompts; the passwords are test values in `.env.example`.
Without Docker (PostgreSQL ≥ 16 running, `PGHOST/PGUSER/PGPASSWORD` set): `bash practica9-12/scripts/correr-todo.sh`.

## Where things are
| Part | Files |
|---|---|
| 1 · Relational calculus | `calculo.md`, `calculo/`, `relax/grupo.txt`, `scripts/verificar-calculo.py` |
| 2 · Views, rebuild, portability, batch edit | `migraciones/006-007`, `scripts/recrear-base.sh`, `portabilidad.md`, `pruebas/10-vistas.sh`, `pruebas/50-lote-archivado.sql` |
| 3 · Queries and performance | `consultas.md`, `consultas/` (27 queries, `consultas/verifica/` alternative formulations), `rendimiento.md`, `rendimiento/` |
| 4 · Triggers, procedures, permissions | `disparadores.md`, `procedimientos.md`, `permisos.md`, `migraciones/008-013`, `pruebas/` |
| 5 · Container and CI | `../compose.yaml`, `scripts/correr-todo.sh`, `../.github/workflows/ci.yml` |
| Individual work | `integrantes/` |
| Real outputs | `evidencias/` |

All schema changes are numbered migrations (`migraciones/006…013`) applied after the P6–8 ones (003–005). Every result shown in the `.md` files was returned by the database; nothing was typed by hand.

## Use of AI
Claude (Anthropic) was used to help explaining about the multiple issues during the creation and constructions of this practice.

