#!/usr/bin/env python3
"""Ejercicios 1.1 y 1.3 · Comprueba que cada expresión de cálculo de tuplas (calculo/NN-*.trc) devuelve las mismas filas que su SQL (calculo/NN-*.sql).
  · La expresión TRC se EVALÚA con un intérprete propio (este archivo) sobre los datos de relax/grupo.txt, el mismo texto que se carga en RelaX.
  · El SQL se ejecuta en PostgreSQL sobre el esquema "muestra" (la misma muestra de la que sale grupo.txt) y, aparte, sobre la base completa.
Aviso honesto: esto comprueba la LÓGICA de cada expresión; no comprueba que RelaX la acepte (su sintaxis exacta se prueba pegándola en la pestaña TRC).
Uso (raíz del repositorio): python3 practica9-12/scripts/verificar-calculo.py"""
import csv, glob, io, os, re, subprocess, sys
RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DB = os.environ.get("PGDATABASE", "deportes")

# ───────── 1. Datos del grupo de RelaX ─────────
def leer_grupo(path):
    rel, actual, cols = {}, None, None
    for linea in open(path, encoding="utf-8"):
        l = linea.rstrip("\n")
        m = re.match(r"^(\w+) = \{$", l)
        if m: actual, cols = m.group(1), None; rel[actual] = []; continue
        if l.strip() == "}": actual = None; continue
        if actual is None or not l.strip(): continue
        if cols is None:
            cols = [c.strip().split(":")[0] for c in l.strip().split(",")]; rel[actual] = (cols, []); continue
        fila = next(csv.reader([l.strip()], quotechar="'", skipinitialspace=True))
        tipos = None
        rel[actual][1].append(dict(zip(cols, fila)))
    return rel
def valor(v):
    if v is None or v == "null": return None
    try: return float(v)
    except ValueError: return v
GRUPO = leer_grupo(os.path.join(RAIZ, "practica9-12", "relax", "grupo.txt"))
for nombre, (cols, filas) in GRUPO.items():
    for f in filas:
        for k in f: f[k] = valor(f[k]) if not (isinstance(f[k], str) and f[k].startswith("'")) else f[k]
# los textos que parecen número (boletas) se leen como texto: se reconoce por la declaración :string del encabezado
TIPOS = {}
for linea in open(os.path.join(RAIZ, "practica9-12", "relax", "grupo.txt"), encoding="utf-8"):
    pass
def tipos_columnas(path):
    t, actual = {}, None
    for l in open(path, encoding="utf-8"):
        m = re.match(r"^(\w+) = \{$", l)
        if m: actual = m.group(1); t[actual] = None; continue
        if actual and t[actual] is None and ":" in l:
            t[actual] = {c.strip().split(":")[0]: c.strip().split(":")[1] for c in l.strip().split(",")}
    return t
TC = tipos_columnas(os.path.join(RAIZ, "practica9-12", "relax", "grupo.txt"))
def releer():
    rel, actual, cols = {}, None, None
    for linea in open(os.path.join(RAIZ, "practica9-12", "relax", "grupo.txt"), encoding="utf-8"):
        l = linea.rstrip("\n")
        m = re.match(r"^(\w+) = \{$", l)
        if m: actual, cols = m.group(1), None; rel[actual] = []; continue
        if l.strip() == "}": actual = None; continue
        if actual is None or not l.strip(): continue
        if cols is None: cols = [c.strip().split(":")[0] for c in l.strip().split(",")]; continue
        crudo = next(csv.reader([l.strip()], quotechar="'", skipinitialspace=True))
        fila = {}
        for c, v in zip(cols, crudo):
            if v == "null": fila[c] = None
            elif TC[actual][c] == "number": fila[c] = float(v)
            else: fila[c] = v
        rel[actual].append(fila)
    return rel
DATOS = releer()

# ───────── 2. Intérprete de cálculo relacional de tuplas ─────────
TOKEN = re.compile(r"\s*(?:(\{|\}|\(|\)|,|\||<>|!=|<=|>=|=|<|>|\.)|'((?:[^']|'')*)'|([A-Za-z_][A-Za-z_0-9]*)|(-?\d+(?:\.\d+)?))")
def tokens(s):
    pos, out = 0, []
    while pos < len(s):
        if s[pos:].strip() == "": break
        m = TOKEN.match(s, pos)
        if not m: raise SyntaxError(f"carácter inesperado en: {s[pos:pos+20]!r}")
        pos = m.end()
        if m.group(1): out.append(("op", m.group(1)))
        elif m.group(2) is not None: out.append(("str", m.group(2).replace("''", "'")))
        elif m.group(3): out.append(("id", m.group(3)))
        else: out.append(("num", float(m.group(4))))
    return out
class P:
    def __init__(self, s): self.t = tokens(s); self.i = 0
    def ver(self): return self.t[self.i] if self.i < len(self.t) else (None, None)
    def sig(self): x = self.t[self.i]; self.i += 1; return x
    def esp(self, v):
        k, x = self.sig()
        if x != v: raise SyntaxError(f"se esperaba {v!r} y vino {x!r}")
    def consulta(self):
        self.esp("{"); objetivo = []
        while True:
            v = self.sig()[1]; self.esp("."); a = self.sig()[1]; objetivo.append((v, a))
            if self.ver()[1] == ",": self.sig(); continue
            break
        self.esp("|"); f = self.disyuncion(); self.esp("}")
        return objetivo, f
    def disyuncion(self):
        izq = self.conjuncion()
        while self.ver() == ("id", "or"): self.sig(); izq = ("or", izq, self.conjuncion())
        return izq
    def conjuncion(self):
        izq = self.unaria()
        while self.ver() == ("id", "and"): self.sig(); izq = ("and", izq, self.unaria())
        return izq
    def unaria(self):
        k, v = self.ver()
        if (k, v) == ("id", "not"): self.sig(); return ("not", self.unaria())
        if (k, v) == ("id", "exists"):
            self.sig(); var = self.sig()[1]; self.esp("("); f = self.disyuncion(); self.esp(")"); return ("exists", var, f)
        if (k, v) == ("op", "("): self.sig(); f = self.disyuncion(); self.esp(")"); return f
        if k == "id" and self.t[self.i + 1] == ("op", "("):          # relación(variable)
            r = self.sig()[1]; self.esp("("); var = self.sig()[1]; self.esp(")"); return ("rel", r, var)
        izq = self.termino(); op = self.sig()[1]; der = self.termino(); return ("cmp", op, izq, der)
    def termino(self):
        k, v = self.sig()
        if k == "id":
            self.esp("."); return ("attr", v, self.sig()[1])
        return ("const", v)
def vars_rel(f, acc=None):
    """variable -> relación (de su primer átomo rel(var)); así cada variable queda atada a una relación (expresión segura)"""
    acc = {} if acc is None else acc
    if f[0] == "rel": acc.setdefault(f[2], f[1])
    elif f[0] in ("and", "or"): vars_rel(f[1], acc); vars_rel(f[2], acc)
    elif f[0] == "not": vars_rel(f[1], acc)
    elif f[0] == "exists": vars_rel(f[2], acc)
    return acc
def evaluar(f, env, dom):
    t = f[0]
    if t == "rel": return env[f[2]][0] == f[1]
    if t == "and": return evaluar(f[1], env, dom) and evaluar(f[2], env, dom)
    if t == "or": return evaluar(f[1], env, dom) or evaluar(f[2], env, dom)
    if t == "not": return not evaluar(f[1], env, dom)
    if t == "exists":
        var = f[1]
        if var not in dom: raise ValueError(f"la variable {var} no está atada a ninguna relación: expresión NO segura")
        return any(evaluar(f[2], {**env, var: (dom[var], fila)}, dom) for fila in DATOS[dom[var]])
    if t == "cmp":
        def v(x): return x[1] if x[0] == "const" else env[x[1]][1][x[2]]
        a, b = v(f[2]), v(f[3])
        if a is None or b is None: return False
        return {"=": a == b, "!=": a != b, "<>": a != b, "<": a < b, "<=": a <= b, ">": a > b, ">=": a >= b}[f[1]]
def ejecutar_trc(texto):
    objetivo, f = P(texto).consulta()
    dom = vars_rel(f)
    libres = []
    for v, _ in objetivo:
        if v not in libres: libres.append(v)
        if v not in dom: raise ValueError(f"la variable {v} no está atada a una relación: expresión NO segura")
    def prod(i, env):
        if i == len(libres): yield env; return
        for fila in DATOS[dom[libres[i]]]: yield from prod(i + 1, {**env, libres[i]: (dom[libres[i]], fila)})
    res = set()
    for env in prod(0, {}):
        if evaluar(f, env, dom): res.add(tuple(env[v][1][a] for v, a in objetivo))
    return res

# ───────── 3. SQL ─────────
def sql(texto, esquema):
    cuerpo = "".join(l for l in texto.splitlines(True) if not l.lstrip().startswith("--")).strip().rstrip(";")
    r = subprocess.run(["psql", "-X", "--csv", "-P", "null=<NULL>", "-v", "ON_ERROR_STOP=1", "-d", DB, "-c", f"SET search_path = {esquema}, public", "-c", cuerpo], capture_output=True, text=True)
    if r.returncode: sys.exit("psql: " + r.stderr)
    filas = list(csv.reader(io.StringIO(r.stdout)))
    filas = [f for f in filas if f != ["SET"]]          # etiqueta del primer -c
    return filas[0], filas[1:]
def norm(v):
    if v in (None, "<NULL>"): return None
    try: return float(v)
    except (TypeError, ValueError): return v

# (re)crea el esquema "muestra" con la misma muestra de la que sale grupo.txt (script de las prácticas 6-8)
r = subprocess.run(["psql", "-X", "-q", "-v", "ON_ERROR_STOP=1", "-d", DB, "-f", os.path.join(RAIZ, "practica6-8", "relax", "muestra.sql")], capture_output=True, text=True, cwd=os.path.join(RAIZ, "practica6-8"))
if r.returncode: sys.exit("muestra.sql: " + r.stderr)
malas = 0
print("Expresión de cálculo de tuplas evaluada sobre grupo.txt  ↔  SQL sobre el esquema muestra  (y filas en la base completa)")
for trc in sorted(glob.glob(os.path.join(RAIZ, "practica9-12", "calculo", "*.trc"))):
    base = trc[:-4]; nombre = os.path.basename(base)
    r1 = {tuple(norm(x) for x in f) for f in ejecutar_trc(open(trc, encoding="utf-8").read().strip())}
    cols, filas = sql(open(base + ".sql", encoding="utf-8").read(), "muestra")
    r2 = {tuple(norm(x) for x in f) for f in filas}
    _, completa = sql(open(base + ".sql", encoding="utf-8").read(), "public")
    ok = r1 == r2 and len(filas) == len(r2)          # además: el SQL no devolvió duplicados que el cálculo (un conjunto) no tendría
    malas += (not ok)
    print(f"  {'✔' if ok else '✘'} {nombre:46s} cálculo: {len(r1):3d} filas · SQL (muestra): {len(filas):3d} filas · base completa: {len(completa):4d} filas")
    if not ok:
        print("      solo en el cálculo:", sorted(r1 - r2, key=repr)[:5]); print("      solo en el SQL:     ", sorted(r2 - r1, key=repr)[:5])
# expresión insegura: debe ser rechazada por el intérprete (variable sin relación)
try:
    ejecutar_trc("{ t.nombre | t.carrera = 'ISC' }"); print("  ✘ la expresión insegura NO fue rechazada"); malas += 1
except ValueError as e:
    print(f"  ✔ expresión insegura {{ t.nombre | t.carrera = 'ISC' }} rechazada: {e}")
sys.exit(1 if malas else 0)
