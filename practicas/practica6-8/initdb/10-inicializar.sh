#!/usr/bin/env bash
# Runs once, on an empty data volume: schema (P3) -> migrations 001-002 (P4) -> CSV data (P4) -> migrations 003-005 (P6-8).
set -euo pipefail
P="psql -v ON_ERROR_STOP=1 -q -U $POSTGRES_USER -d $POSTGRES_DB"
echo ">> schema (practice 3)";        $P -f /sql/p3/esquema.sql
echo ">> migration 001, 002 (practice 4)"; $P -f /sql/p4/migraciones/001-dominios.sql -f /sql/p4/migraciones/002-referencias.sql
echo ">> data (practice 4 CSV files)"; (cd /sql/p4 && $P -1 -f poblar/carga.sql)
for m in /sql/p6/*.sql; do echo ">> migration $(basename "$m")"; $P -f "$m"; done
echo ">> database ready"
