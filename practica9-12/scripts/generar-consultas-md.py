#!/usr/bin/env python3
"""Genera consultas.md ejecutando de verdad cada consultas/NN-*.sql en la base y copiando lo que devolvió (ejercicio 3.1).
Los textos de pregunta, tema y comprobación salen de los comentarios -- PREGUNTA / TEMA / COMPRUEBA del propio archivo.
Uso (desde la raíz del repositorio, con PGHOST/PGUSER/PGDATABASE definidos):  python3 practica9-12/scripts/generar-consultas-md.py > practica9-12/consultas.md
"""
import csv, glob, io, os, re, subprocess, sys

MAX = 12
DB = os.environ.get("PGDATABASE", "deportes")

def psql_csv(sql):
    r = subprocess.run(["psql", "-X", "--csv", "-v", "ON_ERROR_STOP=1", "-d", DB, "-c", sql], capture_output=True, text=True)
    if r.returncode != 0:
        return None, r.stderr.strip().splitlines()[0] if r.stderr else "error"
    rows = list(csv.reader(io.StringIO(r.stdout)))
    return rows, None

def tabla(rows, limite=MAX):
    if not rows: return "_(sin columnas)_"
    enc, datos = rows[0], rows[1:]
    out = ["| " + " | ".join(enc) + " |", "|" + "|".join("---" for _ in enc) + "|"]
    for f in datos[:limite]:
        out.append("| " + " | ".join(c if c != "" else "∅" for c in f) + " |")
    if len(datos) > limite:
        out.append(f"\n_(se muestran las primeras {limite} de {len(datos)} filas)_")
    return "\n".join(out)

def cabecera(path):
    h = {}
    for l in open(path, encoding="utf-8"):
        m = re.match(r"-- ([A-ZÁÉÍÓÚ-]+): (.*)", l)
        if m: h[m.group(1)] = m.group(2)
    cuerpo = "".join(l for l in open(path, encoding="utf-8") if not l.startswith("--")).strip()
    return h, cuerpo

# Comprobaciones a mano: se toma la primera fila del resultado y se mira directamente en las tablas de origen
MANO = {
 "12": ("A mano: el primer estudiante de la lista, {0}, ¿cuántas solicitudes tiene?", "SELECT count(*) AS solicitudes FROM solicitud_justificante WHERE boleta = '{0}'"),
 "16": ("A mano: ¿qué documentos médicos tiene el primer estudiante de la lista, {0}? Ninguno debe cubrir el 2026-12-01.",
        "SELECT tipo_documento, fecha_emision, fecha_vencimiento, (fecha_emision <= DATE '2026-12-01' AND fecha_vencimiento >= DATE '2026-12-01') AS cubre_el_1_dic FROM documento_medico WHERE boleta = '{0}' ORDER BY fecha_emision"),
 "23": ("A mano: la primera actividad de la lista (selección {0}, actividad {1}), ¿cuántas solicitudes tiene?", "SELECT count(*) AS solicitudes FROM solicitud_justificante WHERE id_seleccion = {0} AND num_actividad = {1}"),
 "24": ("A mano: las competencias de la selección de {0}, y si las pidió",
        "SELECT a.num_actividad, a.fecha, EXISTS (SELECT 1 FROM solicitud_justificante s WHERE s.boleta = '{0}' AND s.id_seleccion = a.id_seleccion AND s.num_actividad = a.num_actividad) AS la_pidio "
        "FROM actividad_deportiva a WHERE a.id_seleccion = (SELECT id_seleccion FROM estudiante WHERE boleta = '{0}') AND a.tipo_actividad = 'competencia' ORDER BY 1"),
}

archivos = sorted(glob.glob("practica9-12/consultas/[0-9][0-9]-*.sql"))
print("""# Consultas del proyecto propio (ejercicio 3.1)

Cada consulta responde una pregunta del dominio (justificantes de actividades deportivas del IPN/ESCOM). Cada una está también como archivo en
[`consultas/`](consultas/) para que el contenedor la ejecute, y trae su **formulación alternativa** en [`consultas/verifica/`](consultas/verifica/):
[`pruebas/60-consultas-verificacion.sh`](pruebas/60-consultas-verificacion.sh) compara las dos (EXCEPT ALL en ambos sentidos debe dar 0 filas) y falla si alguna difiere.

> **Los resultados de este documento son los que devolvió la base** al ejecutarlo con `scripts/generar-consultas-md.py` sobre la base reconstruida con
> `scripts/recrear-base.sh`. Para que no cambien de un día a otro, ninguna consulta usa `CURRENT_DATE`: las fechas de referencia están escritas en la sentencia.
> Con la base de datos de prueba (sin datos reales de estudiantes).

## Cobertura de lo pedido

| Tema | Pedido | Consultas |
|---|---|---|""")
temas = {}
for a in archivos:
    h, _ = cabecera(a); temas.setdefault(h["TEMA"].split(":")[0], []).append(os.path.basename(a)[:2])
pedido = [("Proyección, duplicados y orden", 2), ("Condiciones", 3), ("Funciones agregadas", 2), ("Agrupación", 3), ("Reunión", 4),
          ("Operaciones de conjuntos", 2), ("Subconsultas en WHERE", 3), ("Subconsultas en FROM", 2), ("Correlacionadas", 3), ("Analítica", 3)]
for t, n in pedido:
    ids = [i for k, v in temas.items() if k.startswith(t) for i in v]
    print(f"| {t} | {n} | {len(ids)} ({', '.join(ids)}) |")
print(f"\nTotal: **{len(archivos)} consultas**. Con los datos actuales, una reunión interna perdería filas que la externa conserva en la **12** (37 estudiantes sin solicitudes desaparecerían) "
      "y en la **23** (26 actividades sin solicitudes, escrita con NOT EXISTS; con una reunión interna también desaparecerían). "
      "La **21** usa LEFT JOIN de forma preventiva: hoy interna y externa dan lo mismo.\n")

for a in archivos:
    n = os.path.basename(a)[:2]
    h, cuerpo = cabecera(a)
    rows, err = psql_csv(cuerpo)
    print(f"## {n} · {os.path.basename(a)[3:-4].replace('-', ' ')}\n")
    print(f"**Tema:** {h['TEMA']}  \n**Pregunta:** {h['PREGUNTA']}  \n**Archivo:** [`consultas/{os.path.basename(a)}`](consultas/{os.path.basename(a)})\n")
    print("```sql\n" + cuerpo + "\n```\n")
    if err:
        print(f"**ERROR al ejecutar:** `{err}`\n"); sys.exit(1)
    nfilas = len(rows) - 1
    print(f"**Resultado ({nfilas} fila{'s' if nfilas != 1 else ''}):**\n")
    print(tabla(rows) + "\n")
    print(f"**Por qué es correcto / con qué se comprobó:** {h['COMPRUEBA']}\n")
    if "CONTRASTE" in h:
        r2, e2 = psql_csv(h["CONTRASTE"])
        print(f"**{h['CONTRASTE-TXT']}:**\n\n```sql\n{h['CONTRASTE']}\n```\n")
        print((tabla(r2) if not e2 else f"Error devuelto por el gestor: `{e2}`") + "\n")
    if n in MANO and nfilas > 0:
        txt, sql = MANO[n]
        vals = rows[1]
        t2 = txt.format(*vals); s2 = sql.format(*vals)
        r3, e3 = psql_csv(s2)
        print(f"**{t2}**\n\n```sql\n{s2}\n```\n\n" + (tabla(r3) if not e3 else e3) + "\n")
