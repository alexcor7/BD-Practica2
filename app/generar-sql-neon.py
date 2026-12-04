#!/usr/bin/env python3
"""Genera UN solo archivo SQL para pegar en el SQL Editor de Neon (no requiere Docker ni psql).
Uso:  python3 generar-sql-neon.py CLAVE_APP CLAVE_CONSULTA CLAVE_ADMIN [nombre_bd]   (nombre_bd por omision: neondb)
Salida: neon-init.sql (contiene claves: NO se sube a git, esta en .gitignore)."""
import re, sys, pathlib
if len(sys.argv) < 4: sys.exit(__doc__)
app, cons, adm = sys.argv[1:4]; bd = sys.argv[4] if len(sys.argv) > 4 else "neondb"
for p in (app, cons, adm):
    if "'" in p or "\\" in p: sys.exit("Las claves no pueden llevar ' ni \\")
raiz = pathlib.Path(__file__).resolve().parents[2]
rd = lambda r: (raiz / r).read_text(encoding="utf-8")
roles = rd("practica4/permisos/roles.sql").replace("\\set ON_ERROR_STOP on", "")
roles = roles.replace(":'app_pw'", f"'{app}'").replace(":'consulta_pw'", f"'{cons}'").replace(":'admin_pw'", f"'{adm}'")
roles = roles.replace(':"bd"', f'"{bd}"')
# \gexec no existe en el editor: se reemplaza por un bloque DO equivalente
roles = re.sub(r"SELECT format\('CREATE ROLE.*?\\gexec",
 "DO $r$ DECLARE v record; BEGIN\n FOR v IN SELECT * FROM (VALUES ('app_deportes','%s','rol_app'),('consulta_deportes','%s','rol_consulta'),('admin_deportes','%s','rol_admin')) AS t(u,p,r) LOOP\n  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname=v.u) THEN EXECUTE format('CREATE ROLE %%I LOGIN PASSWORD %%L IN ROLE %%I', v.u, v.p, v.r); END IF;\n END LOOP;\nEND $r$;" % (app, cons, adm), roles, flags=re.S)
if "\\" in re.sub(r"'[^']*'", "", roles.replace("\\\\","")) and re.search(r"^\\", roles, re.M): sys.exit("quedaron meta-comandos de psql en roles.sql")
partes = [rd("practica3/proyecto-propio/sql/esquema.sql"), rd("practica4/migraciones/001-dominios.sql"),
          rd("practica4/migraciones/002-referencias.sql"), roles, rd("proyecto-propio/app/db/04-catalogos.sql")]
out = pathlib.Path(__file__).with_name("neon-init.sql"); out.write_text("\n\n".join(partes), encoding="utf-8")
print("Escrito", out, "-> pegue su contenido en Neon > SQL Editor y pulse Run")
