#!/usr/bin/env bash
# Single entry point (service `consultas`): build DB from scratch, show every query, run every test. Exits non-zero if anything fails.
set -euo pipefail
cd "$(dirname "$0")/../.."
echo "################ 1. Build the database from scratch (schema, data, roles, migrations 003-013) ################"
bash practica9-12/scripts/recrear-base.sh
echo; echo "################ 2. Every query of Part 3: question + result, in order ################"
bash practica9-12/scripts/mostrar-consultas.sh
echo; echo "################ 3. Tests (views, triggers, procedures, permissions, batch edit, query cross-checks) ################"
bash practica9-12/pruebas/correr.sh
if command -v python3 >/dev/null; then
  echo; echo "################ 4. Relational calculus expressions vs SQL ################"
  python3 practica9-12/scripts/verificar-calculo.py
else
  echo; echo "(step 4 skipped: python3 is not installed in this image; GitHub Actions runs it)"
fi
echo; echo "ALL DONE: database rebuilt, queries shown and every test passed."
