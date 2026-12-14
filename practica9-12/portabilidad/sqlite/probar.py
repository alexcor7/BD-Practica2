#!/usr/bin/env python3
"""Ejercicio 2.3 · Lleva los datos de PostgreSQL a SQLite, ejecuta seis consultas del equipo en los dos gestores y compara las filas.
Uso (desde la raíz del repositorio, con PGHOST/PGUSER/PGDATABASE definidos):  python3 practica9-12/portabilidad/sqlite/probar.py
Solo usa la biblioteca estándar de Python (sqlite3, csv, subprocess) y el cliente psql."""
import csv, glob, io, os, re, sqlite3, subprocess, sys
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
DB = os.environ.get("PGDATABASE", "deportes")

def pg(sql):
    r = subprocess.run(["psql", "-X", "--csv", "-v", "ON_ERROR_STOP=1", "-d", DB, "-P", "null=<NULL>", "-c", sql], capture_output=True, text=True)
    if r.returncode: sys.exit("psql falló: " + r.stderr)
    f = list(csv.reader(io.StringIO(r.stdout)))
    return f[0], f[1:]

def sin_comentarios(path):
    t = "".join(l for l in open(path, encoding="utf-8") if not l.lstrip().startswith("--")).strip()
    return re.sub(r";\s*$", "", t)

def norm(v):
    if v is None or v == "<NULL>": return None
    if isinstance(v, (int, float)): return round(float(v), 4)
    try: return round(float(v), 4)
    except ValueError: return str(v)

lite = sqlite3.connect(":memory:")
print(f"SQLite {sqlite3.sqlite_version} (módulo sqlite3 de Python {sys.version.split()[0]})")
lite.executescript(open(os.path.join(AQUI, "esquema-sqlite.sql"), encoding="utf-8").read())
print("Esquema creado en SQLite sin errores (claves foráneas activadas).\n")

# (tabla de SQLite, consulta en PostgreSQL que la alimenta)
orden = [("deporte", "SELECT id_deporte, nombre, descripcion, estado FROM deporte"),
         ("personal_deportivo", "SELECT id_personal, nombre, telefono, correo, tipo FROM personal_deportivo"),
         ("seleccion", "SELECT id_seleccion, nombre, rama, estado, id_deporte, id_entrenador FROM seleccion"),
         ("estudiante", "SELECT boleta, nombre, apellido_paterno, apellido_materno, telefono, correo, nss, carrera, promedio, adeudos, id_seleccion, fecha_registro, fecha_baja FROM estudiante"),
         ("actividad_deportiva", "SELECT id_seleccion, num_actividad, tipo_actividad, fecha, hora_inicio, hora_fin, lugar FROM actividad_deportiva"),
         ("solicitud_justificante", "SELECT id_solicitud, boleta, id_seleccion, num_actividad, fecha_solicitud, motivo, estado, fecha_respuesta FROM solicitud_justificante"),
         ("justificante", "SELECT id_justificante, id_solicitud, estado_solicitud, fecha_emision, fecha_caducidad, estado, archivo FROM justificante"),
         ("documento_medico", "SELECT boleta, num_oficio, tipo_documento, fecha_emision, fecha_vencimiento, archivo FROM documento_medico")]
print("Carga de datos (renglones en PostgreSQL → renglones en SQLite):")
for t, q in orden:
    cols, filas = pg(q)
    filas = [[None if c == "<NULL>" else c for c in f] for f in filas]
    lite.executemany(f"INSERT INTO {t} ({','.join(cols)}) VALUES ({','.join('?' * len(cols))})", filas)
    n = lite.execute(f"SELECT count(*) FROM {t}").fetchone()[0]
    print(f"  {t:24s} {len(filas):5d} → {n:5d} {'✔' if n == len(filas) else '✘'}")
lite.commit()

print("\nPrueba de las claves foráneas (deben rechazar):")
try:
    lite.execute("INSERT INTO justificante (id_solicitud, estado_solicitud, fecha_emision, fecha_caducidad, estado, archivo) VALUES (999999,'autorizada','2026-01-01','2026-02-01','vigente','x.pdf')")
    print("  ✘ SQLite aceptó un justificante de una solicitud que no existe")
except sqlite3.IntegrityError as e:
    print(f"  ✔ rechazado: {e}")
try:
    lite.execute("INSERT INTO estudiante (boleta,nombre,apellido_paterno,telefono,correo,carrera,promedio,fecha_registro) VALUES ('ABC','x','y','1','z@z','ISC',8,'2026-01-01')")
    print("  ✘ SQLite aceptó una boleta que no tiene 10 dígitos")
except sqlite3.IntegrityError as e:
    print(f"  ✔ rechazado: {e}")
lite.rollback()

print("\nConsultas (PostgreSQL contra SQLite):")
malas = 0
for sq in sorted(glob.glob(os.path.join(AQUI, "consultas", "*.sql"))):
    n = os.path.basename(sq)[:2]
    origen = glob.glob(os.path.join(RAIZ, "practica9-12", "consultas", f"{n}-*.sql"))[0]
    c1, f1 = pg(sin_comentarios(origen))
    cur = lite.execute(sin_comentarios(sq))
    f2 = cur.fetchall()
    a = [tuple(norm(x) for x in f) for f in f1]
    b = [tuple(norm(x) for x in f) for f in f2]
    igual_orden = a == b
    igual_conj = sorted(map(repr, a)) == sorted(map(repr, b))
    estado = "✔ mismas filas y mismo orden" if igual_orden else ("~ mismas filas, DISTINTO orden" if igual_conj else "✘ DIFIEREN")
    if not igual_conj: malas += 1
    print(f"  {n} {os.path.basename(origen)[3:-4]:42s} PostgreSQL {len(a):4d} filas · SQLite {len(b):4d} filas · {estado}")
    if not igual_conj:
        for x, y in list(zip(a, b))[:3]: print("      PG:", x, "\n      SQ:", y)

print("\nDiferencias que NO dan error o sí lo dan (misma idea escrita igual en los dos gestores):")
casos = [
 ("LIKE y mayúsculas", "SELECT 'Martínez' LIKE 'm%'", "SELECT 'Martínez' LIKE 'm%'"),
 ("primer valor de apellido_materno con ORDER BY ... (¿dónde van los NULL?)",
  "SELECT coalesce(apellido_materno, '<NULL>') FROM estudiante ORDER BY apellido_materno LIMIT 1",
  "SELECT coalesce(apellido_materno, '<NULL>') FROM estudiante ORDER BY apellido_materno LIMIT 1"),
 ("INSERT de 30 caracteres en una columna VARCHAR(10)",
  "CREATE TEMP TABLE t10 (x VARCHAR(10)); INSERT INTO t10 VALUES (repeat('9', 30)); SELECT length(x) FROM t10",
  "CREATE TEMP TABLE t10 (x VARCHAR(10)); INSERT INTO t10 VALUES ('999999999999999999999999999999'); SELECT length(x) FROM t10"),
 ("literal DATE '2026-12-01'", "SELECT DATE '2026-12-01' + 1", "SELECT DATE '2026-12-01' + 1"),
 ("conversión con ::", "SELECT '2026-12-01'::date", "SELECT '2026-12-01'::date"),
 ("EXCEPT ALL", "SELECT 1 EXCEPT ALL SELECT 2", "SELECT 1 EXCEPT ALL SELECT 2"),
 ("división entera 7/2", "SELECT 7/2", "SELECT 7/2"),
 ("|| entre texto y número", "SELECT 'a' || 1", "SELECT 'a' || 1"),
]
for nombre, qpg, qsl in casos:
    r = subprocess.run(["psql", "-X", "-At", "-d", DB, "-c", qpg], capture_output=True, text=True)
    pgres = r.stdout.strip().splitlines()[-1] if r.returncode == 0 else "ERROR: " + (r.stderr.strip().splitlines()[0] if r.stderr else "")
    try:
        for parte in [x for x in qsl.split(";") if x.strip()]: cur = lite.execute(parte)
        slres = str(cur.fetchall()[0][0])
    except Exception as e: slres = "ERROR: " + str(e)
    print(f"  {nombre}\n      PostgreSQL → {pgres}\n      SQLite     → {slres}")

sys.exit(1 if malas else 0)
