#!/usr/bin/env python3
"""Genera UN solo archivo SQL para pegar en el SQL Editor de Neon (no requiere Docker ni psql).

Uso:  python3 app/generar-sql-neon.py CLAVE_APP CLAVE_CONSULTA CLAVE_ADMIN_BD CLAVE_ADMIN_APP CLAVE_PERSONAL [nombre_bd]
  CLAVE_APP / CLAVE_CONSULTA / CLAVE_ADMIN_BD : claves de los 3 roles de la base (app_deportes, consulta_deportes, admin_deportes)
  CLAVE_ADMIN_APP : clave del usuario 'admin' de la aplicacion web
  CLAVE_PERSONAL  : clave inicial de las cuentas del gestor y de los 4 entrenadores (cambiarlas despues desde la app)
  nombre_bd       : por omision neondb
Salida: app/neon-init.sql (contiene claves: NO se sube a git, esta en .gitignore).
Las claves: >= 10 caracteres para las de la aplicacion (letras y numeros), sin comillas simples, sin \\ y sin '/'."""
import re, sys, pathlib

if len(sys.argv) < 6:
    sys.exit(__doc__)
app, cons, adm, clave_admin, clave_personal = sys.argv[1:6]
bd = sys.argv[6] if len(sys.argv) > 6 else "neondb"
for p in (app, cons, adm, clave_admin, clave_personal):
    if "'" in p or "\\" in p or "/" in p:
        sys.exit("Las claves no pueden llevar ' \\ ni /")
for p in (clave_admin, clave_personal):
    if len(p) < 10 or not re.search(r"[A-Za-z]", p) or not re.search(r"\d", p):
        sys.exit("Las claves de la aplicacion: minimo 10 caracteres, con letras y numeros")

raiz = pathlib.Path(__file__).resolve().parents[1]
rd = lambda r: (raiz / r).read_text(encoding="utf-8")
sorted_sql = lambda d: [rd(str(f.relative_to(raiz))) for f in sorted((raiz / d).glob("*.sql"))]

# roles.sql usa variables y \gexec de psql; en el editor de Neon se reemplazan por SQL equivalente
roles = rd("practicas/practica4/permisos/roles.sql").replace("\\set ON_ERROR_STOP on", "")
roles = re.sub(r"SELECT format\('CREATE ROLE.*?\\gexec",
 "DO $r$ DECLARE v record; BEGIN\n FOR v IN SELECT * FROM (VALUES ('app_deportes','%s','rol_app'),('consulta_deportes','%s','rol_consulta'),('admin_deportes','%s','rol_admin')) AS t(u,p,r) LOOP\n  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname=v.u) THEN EXECUTE format('CREATE ROLE %%I LOGIN PASSWORD %%L IN ROLE %%I', v.u, v.p, v.r); END IF;\n END LOOP;\nEND $r$;" % (app, cons, adm), roles, flags=re.S)
roles = roles.replace(':"bd"', f'"{bd}"')
if re.search(r"^\\", roles, re.M) or ":'" in roles:
    sys.exit("quedaron meta-comandos o variables de psql en roles.sql")

cuentas = rd("app/db/05-personal-y-cuentas.sql").replace("__CLAVE_ADMIN__", clave_admin).replace("__CLAVE_PERSONAL__", clave_personal)

partes = [rd("practicas/practica3/proyecto-propio/sql/esquema.sql"), rd("practicas/practica4/migraciones/001-dominios.sql"),
          rd("practicas/practica4/migraciones/002-referencias.sql"), roles, rd("app/db/04-catalogos.sql"),
          *sorted_sql("practicas/practica6-8/migraciones"), *sorted_sql("practicas/practica9-12/migraciones"), *sorted_sql("app/migraciones"), cuentas]
for t in partes:
    if re.search(r"^\\[a-zA-Z]", t, re.M):
        sys.exit("Hay meta-comandos de psql (\\...) que el SQL Editor de Neon no entiende")
out = pathlib.Path(__file__).with_name("neon-init.sql")
out.write_text("\n\n".join(partes), encoding="utf-8")
print("Escrito", out, f"({out.stat().st_size // 1024} KB) -> pegue su contenido en Neon > SQL Editor y pulse Run")
