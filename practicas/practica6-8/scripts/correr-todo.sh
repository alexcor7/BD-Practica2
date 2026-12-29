#!/usr/bin/env bash
# Service `consultas`: shows what was migrated, regenerates the RelaX group and runs every query in order.
set -euo pipefail
cd "$(dirname "$0")/.."
echo "################ 1. Database state (after migrations 001-005) ################"
psql -X -q -v ON_ERROR_STOP=1 <<'SQL'
SELECT 'estudiante' AS tabla, count(*) AS renglones FROM estudiante
UNION ALL SELECT 'solicitud_justificante_dato (R2, migration 004)', count(*) FROM solicitud_justificante_dato
UNION ALL SELECT 'solicitud_justificante (vista R1 ⨝ R2)', count(*) FROM solicitud_justificante
UNION ALL SELECT 'evaluacion_beca_dato (R1, migration 003)', count(*) FROM evaluacion_beca_dato
UNION ALL SELECT 'evaluacion_beca (vista R1 ⨝ R2)', count(*) FROM evaluacion_beca
UNION ALL SELECT 'norm_demo.solicitud_plana (migration 005)', count(*) FROM norm_demo.solicitud_plana
UNION ALL SELECT 'norm_demo.solicitud (normalizada)', count(*) FROM norm_demo.solicitud;
SQL
echo; echo "################ 2. Functional dependencies of F against the data (0 = no counterexample) ################"
psql -X -q -v ON_ERROR_STOP=1 -f scripts/verificar-dependencias.sql
echo; echo "################ 3. RelaX group regenerated from the database ################"
bash relax/exportar-grupo.sh
echo; echo "################ 4. Queries: question, relational algebra, result ################"
bash scripts/ejecutar-consultas.sh
echo; echo "ALL DONE: group regenerated and every query ran without errors."
