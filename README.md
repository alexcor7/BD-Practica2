
# Practices 9–12 · Sports justification system (Bases de Datos, ISC/IIA)

[![CI](https://github.com/alexcor7/BD-Practica2/actions/workflows/ci.yml/badge.svg)](https://github.com/alexcor7/BD-Practica2/actions/workflows/ci.yml)

## Run everything with ONE command (from the repository root)

```bash
docker compose up --build --abort-on-container-exit --exit-code-from consultas
```

It creates the database from scratch from the versioned scripts (schema, data, roles, migrations 003–013 with views, indexes, triggers and procedures), shows every query with its question and result, runs every test and **exits with an error if any test fails**. No prompts; the passwords are test values in `.env.example`.

Without Docker (PostgreSQL ≥ 16 running, `PGHOST/PGUSER/PGPASSWORD` set):

```bash
bash practica9-12/scripts/correr-todo.sh
```

## Where things are

| **Part**                                    | **Files**                                                                                                                                                                                     |
| ------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 · Relational calculus                     | `practica9-12/calculo.md`, `practica9-12/calculo/`, `practica9-12/relax/grupo.txt`, `practica9-12/scripts/verificar-calculo.py`                                                               |
| 2 · Views, rebuild, portability, batch edit | `practica9-12/migraciones/006-007`, `practica9-12/scripts/recrear-base.sh`, `practica9-12/portabilidad.md`, `practica9-12/pruebas/10-vistas.sh`, `practica9-12/pruebas/50-lote-archivado.sql` |
| 3 · Queries and performance                 | `practica9-12/consultas.md`, `practica9-12/consultas/` (27 queries, `consultas/verifica/` alternative formulations), `practica9-12/rendimiento.md`, `practica9-12/rendimiento/`               |
| 4 · Triggers, procedures, permissions       | `practica9-12/disparadores.md`, `practica9-12/procedimientos.md`, `practica9-12/permisos.md`, `practica9-12/migraciones/008-013`, `practica9-12/pruebas/`                                     |
| 5 · Container and CI                        | `compose.yaml`, `practica9-12/scripts/correr-todo.sh`, `.github/workflows/ci.yml`                                                                                                             |
| Individual work                             | `practica9-12/integrantes/`                                                                                                                                                                   |
| Real outputs                                | `practica9-12/evidencias/`                                                                                                                                                                    |

All schema changes are numbered migrations (`practica9-12/migraciones/006…013`) applied after the P6–8 ones (`003–005`). Every result shown in the `.md` files was returned by the database; nothing was typed by hand.

## CI & Clean-clone verification

- **CI failed PR:** https://github.com/alexcor7/BD-Practica2/pull/9
- **CI passed PR:** https://github.com/alexcor7/BD-Practica2/pull/10

## Use of AI

Claude (Anthropic) and Gemini (Google) were used to help troubleshoot Docker, SQL syntax, and CI workflows during the construction of this practice.

