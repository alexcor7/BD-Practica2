#!/usr/bin/env bash
# Funciones comunes de las pruebas que se hacen con los roles de la práctica 4 (app_deportes, consulta_deportes, admin_deportes).
# Conexión: PGHOST, PGPORT, PGDATABASE (por omisión, deportes). Contraseñas de prueba: APP_PW, CONSULTA_PW, ADMIN_PW (por omisión, las de .env.example).
DB="${PGDATABASE:-deportes}"
APP_PW="${APP_PW:-prueba_no_real}"; CONSULTA_PW="${CONSULTA_PW:-prueba_no_real}"; ADMIN_PW="${ADMIN_PW:-prueba_no_real}"
FALLAS=0

# como USUARIO [opciones de psql]: ejecuta psql con ese usuario y devuelve salida y errores juntos
como() {
    local u="$1" pw; shift
    case "$u" in app_deportes) pw="$APP_PW";; consulta_deportes) pw="$CONSULTA_PW";; admin_deportes) pw="$ADMIN_PW";; *) pw="${PGPASSWORD:-}";; esac
    PGPASSWORD="$pw" PGUSER="$u" psql -X -q -d "$DB" "$@" 2>&1
}
# permitida "descripción" usuario "SQL" : debe ejecutarse sin ERROR
permitida() {
    local d="$1" u="$2" sql="$3" out
    out="$(como "$u" -At -c "$sql")"
    if grep -q '^ERROR\|ERROR:' <<<"$out"; then echo "  ✘ $d"; echo "      [$u] $sql"; echo "      $out" | head -3; FALLAS=$((FALLAS+1)); else echo "  ✔ PERMITIDA · $d"; echo "      [$u] $sql"; echo "$out" | head -4 | sed 's/^/      → /'; fi
}
# negada "descripción" usuario "SQL" "patrón del error esperado" : debe fallar con ese error
negada() {
    local d="$1" u="$2" sql="$3" pat="$4" out
    out="$(como "$u" -At -c "$sql")"
    if grep -q "ERROR" <<<"$out" && grep -q -E "$pat" <<<"$out"; then echo "  ✔ NEGADA · $d"; echo "      [$u] $sql"; echo "      → $(grep -m1 ERROR <<<"$out")"
    else echo "  ✘ $d: se esperaba un error que contuviera «$pat»"; echo "      [$u] $sql"; echo "      $out" | head -3; FALLAS=$((FALLAS+1)); fi
}
# verificar "descripción" usuario "SQL que devuelve un valor" "valor esperado"
verificar() {
    local d="$1" u="$2" sql="$3" esperado="$4" out
    out="$(como "$u" -At -c "$sql")"
    if [ "$out" = "$esperado" ]; then echo "  ✔ $d → $out"; else echo "  ✘ $d: se esperaba «$esperado» y se obtuvo «$out»"; FALLAS=$((FALLAS+1)); fi
}
terminar() { if [ "$FALLAS" -ne 0 ]; then echo; echo "FALLARON $FALLAS comprobación(es)"; exit 1; fi; echo; echo "Todas las comprobaciones pasaron."; }
