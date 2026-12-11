# Practices 6, 7 and 8 — Normalisation and relational algebra (own project: sports management, ESCOM)

## Run it (one command, from this folder)

```bash
docker compose up --build --abort-on-container-exit --exit-code-from consultas
```

No password or input is asked: the test credentials are in `.env.example` (not real). The first start takes about a minute (it builds the database); later starts reuse the volume.

**What you should see, in this order:**
1. `db` logs: `>> schema`, `>> migration 001, 002`, `>> data (practice 4 CSV files)`, `>> migration 003-…`, `>> migration 004-…`, `>> migration 005-…`, `>> database ready`.
2. `consultas` prints **1. Database state** (320 students; 600 requests in the table `solicitud_justificante_dato` and in the compatibility view; 534 evaluations in the table and in the view; 600 rows in the flat table and in the normalised one).
3. **2. Functional dependencies** checked against the data: a table of 22 rows, all `0` counterexamples, plus one contrast row (`telefono -> boleta (NO es regla)`), also `0` on purpose: the data do not contradict it, but the business allows shared phones, so it is not in F).
4. **3. RelaX group regenerated**: `huerfanos …: 0` for the 14 foreign keys, row counts per table (10–30; `gestor_deportivo` has 4 because the whole table has only 4), and `grupo.txt: 13 tablas`.
5. **4. Queries**: for each of the 13 team queries and the 3 individual ones: the question, the relational-algebra expression and the result (on the sample, i.e. what RelaX must return, and the row count on the full database).
6. Last line: `ALL DONE: group regenerated and every query ran without errors.`; the `consultas` container exits with code 0.

Reset everything (new empty database): `docker compose down -v`. Open a SQL prompt: `docker compose exec db psql -U postgres -d deportes`.

## What is here

| Path | What |
|---|---|
| `normalizacion.md` | Exercises 1.1–1.3: table sentences and design guidelines, functional dependencies from business rules, closures, minimal cover, normal forms, lossless join and dependency preservation |
| `almacen-y-formas-normales.md` | Exercise 1.4: the assigned data warehouse against the normal forms |
| `algebra.md` | Exercises 2.1–2.3: how the sample/group works, the 13 team queries (question, algebra, RelaX expression, SQL, result), and 3 queries of the assigned project |
| `migraciones/` | `003` brings `evaluacion_beca` to 3NF and `004` removes the redundant `id_seleccion` from `solicitud_justificante` (2NF), both keeping the data and a compatibility view; `005` normalises a deliberately denormalised table, moving its rows |
| `relax/exportar-grupo.sh` | Regenerates `relax/muestra.sql` → schema `muestra` → `relax/grupo.txt` (RelaX group). Same command if the database changes |
| `consultas/` | `01-…` to `13-….sql`: each file carries its question and algebra as comments and is run by the container |
| `integrantes/` | Individual work (Alexis: 3 queries + one decomposition explained) |
| `scripts/` | `dependencias.py` (closures, keys, minimal cover, normal forms, lossless/preserving tests), `verificar-algebra.py` (independent evaluator of the algebra over `grupo.txt`), `ejecutar-consultas.sh`, `correr-todo.sh` |
| `initdb/10-inicializar.sh` | Runs by itself on an empty volume: P3 schema → P4 migrations 001–002 → P4 CSV data → migrations 003–005 |
| `evidencias/` | Saved outputs (dependency closures, anomaly demos, algebra check, query results) |

Migrations are numbered and applied on top of the populated databases of practices 4–5; nothing is reloaded by hand.

## Known limits / to do before handing in

* **RelaX captures are missing.** The `RelaX` expressions in `algebra.md` are written from its documentation and were not run in RelaX (it could not be opened where this was prepared); the 16 queries were instead checked with `scripts/verificar-algebra.py` (evaluates the algebra over `grupo.txt` and compares with the SQL: all match). Load `relax/grupo.txt`, run each expression and save the screenshots in `evidencias/relax/`.
* **Exercise 1.2.4** (exchange F with another team) needs the other team's set of dependencies; the comparison command is in `normalizacion.md`.
* **Luis's individual file** (`integrantes/`) is still to be written by him.
* The `docker compose` flow was exercised here step by step with the same scripts on a local PostgreSQL 16 (no Docker available), so the compose file itself has not been run on a clean machine yet — that is exactly the test below.

## Clean-clone test (to be filled in by a team member who did not write this)

| Who | Date | Commit | Command | Result |
|---|---|---|---|---|
| Luis | 11/12/2026 | 5ba467b | `docker compose up --build --abort-on-container-exit --exit-code-from consultas` | worked |

## Use of generative AI

Claude (Anthropic) was used to help draft the scripts, the migrations and the Markdown documents. The team has to read, run and be able to explain all of it; every number in the documents comes from the output saved in `evidencias/` or printed by the container.
