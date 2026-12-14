#!/usr/bin/env bash
# Ejecuta todas las pruebas de la Parte 4 (y las de vistas y lote). Termina con código distinto de cero si CUALQUIERA falla.
set -uo pipefail
cd "$(dirname "$0")"
DB="${PGDATABASE:-deportes}"
fallos=0
for t in 10-vistas.sh 20-disparadores.sql 30-procedimientos.sql 40-permisos.sh 50-lote-archivado.sql 60-consultas-verificacion.sh; do
  [ -e "$t" ] || continue
  echo; echo "████████ $t"
  case "$t" in
    *.sh)  bash "$t" ;;
    *.sql) psql -X -q -v ON_ERROR_STOP=1 -d "$DB" -f "$t" ;;
  esac
  rc=$?
  if [ $rc -ne 0 ]; then echo ">>>>>> FALLÓ $t (código $rc)"; fallos=$((fallos+1)); else echo "<<<<<< OK $t"; fi
done
echo
if [ $fallos -ne 0 ]; then echo "PRUEBAS: $fallos archivo(s) fallaron"; exit 1; fi
echo "PRUEBAS: todas pasaron"
