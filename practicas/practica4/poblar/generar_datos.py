#!/usr/bin/env python3
"""Generador de datos SINTÉTICOS para la base de Gestión Deportiva Escolar.
Semilla fija: la misma ejecución produce siempre los mismos CSV (reproducible).
Uso:  python3 poblar/generar_datos.py   (escribe en ../datos/)
No usa bibliotecas externas. Los nombres son combinaciones de listas de nombres
y apellidos comunes: no corresponden a personas reales."""
import csv, random, os, datetime as dt
random.seed(2026)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'datos')
os.makedirs(OUT, exist_ok=True)
HOY = dt.date(2026, 11, 16)

NOMBRES = "Ana Luis María José Carlos Sofía Diego Valeria Jorge Fernanda Miguel Daniela Andrés Camila Ricardo Paola Daniel Regina Emiliano Ximena Adrián Renata Iván Lucía Héctor Mariana Raúl Alejandra Eduardo Karla Omar Natalia Sergio Abril Pablo Itzel Gael Frida Bruno Jimena".split()
APELLIDOS = "García Hernández López Martínez González Rodríguez Pérez Sánchez Ramírez Cruz Flores Gómez Morales Vázquez Jiménez Reyes Díaz Torres Gutiérrez Ruiz Mendoza Aguilar Ortiz Castillo Moreno Romero Álvarez Chávez Herrera Medina Ríos Salazar Vargas Domínguez Guerrero Estrada Navarro Soto Campos Cortés Fuentes".split()
DEPORTES = [("Futbol soccer","Deporte de conjunto"),("Basquetbol","Deporte de conjunto"),("Voleibol","Deporte de conjunto"),
            ("Natacion","Deporte individual"),("Atletismo","Pruebas de pista y campo"),("Beisbol","Deporte de conjunto"),
            ("Tae kwon do","Artes marciales"),("Ajedrez","Deporte mental"),("Futbol americano","Deporte de conjunto"),
            ("Tenis de mesa","Deporte de raqueta"),("Badminton","Deporte de raqueta"),("Halterofilia","Fuerza")]
CARRERAS = ["ISC"]*55 + ["IIA"]*30 + ["LCD"]*15
LUGARES = ["Cancha 1 ESCOM","Cancha 2 ESCOM","Gimnasio ESCOM","Alberca Olimpica IPN","Estadio Wilfrido Massieu","Pista de atletismo Zacatenco","Auditorio deportivo"]
MOTIVOS = ["Partido oficial","Entrenamiento en horario de clase","Competencia interpolitecnica","Torneo estatal","Concentracion de la seleccion","Viaje a competencia","Examen medico deportivo"]

def w(nombre, cab, filas):
    with open(os.path.join(OUT, nombre + '.csv'), 'w', newline='', encoding='utf-8') as f:
        c = csv.writer(f); c.writerow(cab); c.writerows(filas)
    print(f"{nombre}.csv: {len(filas)} filas")
def nombre(): return random.choice(NOMBRES), random.choice(APELLIDOS), (random.choice(APELLIDOS) if random.random() < .92 else '')
def tel(): return '55' + ''.join(random.choice('0123456789') for _ in range(8))
def sin_acentos(s): return s.translate(str.maketrans('áéíóúÁÉÍÓÚñÑ','aeiouAEIOUnN')).lower()

# deporte
w('deporte', ['id_deporte','nombre','descripcion','estado'], [(i+1,n,d,'activo') for i,(n,d) in enumerate(DEPORTES)])

# personal: 16 entrenadores (ids 1-16) + 4 gestores (17-20)
personal, entrenadores, gestores = [], [], []
usados = set()
def correo_unico(n, a):
    base = sin_acentos(n[0] + a); c = f"{base}@ipn.mx"; k = 2
    while c in usados: c = f"{base}{k}@ipn.mx"; k += 1
    usados.add(c); return c
for pid in range(1, 21):
    n, a, m = nombre(); tipo = 'ENTRENADOR' if pid <= 16 else 'GESTOR'
    personal.append((pid, f"{n} {a}" + (f" {m}" if m else ''), tel(), correo_unico(n, a), tipo))
    if tipo == 'ENTRENADOR':
        entrenadores.append((pid, 'ENTRENADOR', random.choice(["Licencia nacional C","Licencia nacional B","Certificacion CONADE nivel 1","Certificacion CONADE nivel 2"])))
    else:
        gestores.append((pid, 'GESTOR', random.choice(["Jefe de Gestion Deportiva","Coordinador de eventos","Auxiliar administrativo","Responsable de becas"]), random.randint(1, 3)))
w('personal_deportivo', ['id_personal','nombre','telefono','correo','tipo'], personal)
w('entrenador', ['id_personal','tipo','certificacion'], entrenadores)
w('gestor_deportivo', ['id_personal','tipo','cargo','nivel_acceso'], gestores)

# selecciones: 14 (7 deportes x 2 ramas), cada una con un entrenador distinto
selecciones = []
for i in range(14):
    d = i // 2 + 1; rama = 'varonil' if i % 2 == 0 else 'femenil'
    selecciones.append((i+1, f"{DEPORTES[d-1][0]} {rama}", rama, random.choice(['activa','activa','activa','inactiva']), d, i+1))
w('seleccion', ['id_seleccion','nombre','rama','estado','id_deporte','id_entrenador'], selecciones)

# estudiantes
est, boletas, nss_vistos = [], set(), set()
while len(est) < 320:
    b = f"{random.choice([2022,2023,2024,2025])}630{random.randint(0,999):03d}"
    if b in boletas: continue
    boletas.add(b); n, a, m = nombre()
    prom = round(min(10, max(5.0, random.gauss(8.1, 1.0))), 2); adeu = random.choices([0,1,2,3,4], [55,22,12,7,4])[0]
    nss = ''.join(random.choice('0123456789') for _ in range(11))
    while nss in nss_vistos: nss = ''.join(random.choice('0123456789') for _ in range(11))
    nss_vistos.add(nss)
    t = tel()
    sel = random.randint(1, 14)       # todo estudiante pertenece a una selección (1,1)
    est.append((b, n, a, m, t, f"{b}@alumno.ipn.mx", nss, random.choice(CARRERAS), prom, adeu, sel))
w('estudiante', ['boleta','nombre','apellido_paterno','apellido_materno','telefono','correo','nss','carrera','promedio','adeudos','id_seleccion'], est)

# teléfonos de emergencia (multivaluado): 1 a 3 por estudiante, distintos entre sí y del propio
tem = []
for r in est:
    vistos_t = {r[4]}
    for _ in range(random.choice([1, 1, 2, 3])):
        te = tel()
        while te in vistos_t: te = tel()
        vistos_t.add(te); tem.append((r[0], te))
w('estudiante_telefono_emergencia', ['boleta','telefono'], tem)

# documentos médicos: 1 o 2 por estudiante
docs = []
for r in est:
    for k in range(1, random.choice([1, 2, 2]) + 1):
        em = HOY - dt.timedelta(days=random.randint(10, 700))
        docs.append((r[0], f'OF-{k:03d}', random.choice(['constancia','examen','certificado','examen']), em, em + dt.timedelta(days=365), f"docs/{r[0]}_{k}.pdf"))
w('documento_medico', ['boleta','num_oficio','tipo_documento','fecha_emision','fecha_vencimiento','archivo'], docs)

# actividades: 18 por selección
acts = []
for s in selecciones:
    dias = sorted(random.sample(range(0, 150), 18))
    for k, d in enumerate(dias, 1):
        hi = dt.time(random.choice([7,9,11,14,16,17,18]), random.choice([0,30]))
        hf = (dt.datetime.combine(HOY, hi) + dt.timedelta(minutes=random.choice([90,120,150]))).time()
        tipo = random.choices(['entrenamiento','partido','competencia','otro'], [60,22,13,5])[0]
        acts.append((s[0], k, tipo, dt.date(2026, 8, 3) + dt.timedelta(days=d), hi.strftime('%H:%M'), hf.strftime('%H:%M'), random.choice(LUGARES)))
w('actividad_deportiva', ['id_seleccion','num_actividad','tipo_actividad','fecha','hora_inicio','hora_fin','lugar'], acts)

# evaluaciones de beca (resultado según la regla del negocio)
ev = []
for r in est:
    for k in (1, 2)[:random.choice([1, 2, 2])]:
        prom = r[8] if k == 1 else round(min(10, max(0, r[8] + random.uniform(-.6, .6))), 2)
        adeu = r[9] if k == 1 else max(0, r[9] + random.choice([-1, 0, 0, 1]))
        res = 'acreedor' if prom >= 6.0 and adeu <= 1 else 'no_acreedor'
        ev.append((r[0], k, dt.date(2026, 2, 2) + dt.timedelta(days=random.randint(0, 40) + 120 * (k - 1)), prom, adeu, res))
w('evaluacion_beca', ['boleta','num_evaluacion','fecha_evaluacion','promedio','adeudos','resultado'], ev)

# solicitudes y justificantes
por_sel = {}
for a in acts: por_sel.setdefault(a[0], []).append(a)
sol, aut, jus, vistos = [], [], [], set()
sid = jid = 0
def firma(sid_, pid, tipo, fecha, res): aut.append((sid_, pid, tipo, fecha, res, ''))
while len(sol) < 600:
    r = random.choice(est)
    a = random.choice(por_sel[r[10]])
    clave = (r[0], a[0], a[1])
    if clave in vistos: continue
    vistos.add(clave); sid += 1
    fs = a[3] - dt.timedelta(days=random.randint(1, 10))
    estado = random.choices(['autorizada','rechazada','pendiente'], [55,15,30])[0]
    ent = r[10]                      # el entrenador de la selección k es el id k
    ges = random.randint(17, 20)
    def fecha_firma(): return max(fs, min(fs + dt.timedelta(days=random.randint(0, 3)), HOY))
    f_ent, f_ges = fecha_firma(), fecha_firma()
    fr = ''
    if estado == 'autorizada':       # las dos firmas, ambas "autorizada"
        firma(sid, ent, 'ENTRENADOR', f_ent, 'autorizada'); firma(sid, ges, 'GESTOR', f_ges, 'autorizada')
        fr = max(f_ent, f_ges)
    elif estado == 'rechazada':      # al menos una "rechazada"; la otra firma puede faltar o ser "autorizada"
        quien = random.choice(['ENTRENADOR', 'GESTOR']); otra = random.choice(['falta', 'autorizada'])
        fechas = {'ENTRENADOR': (ent, f_ent), 'GESTOR': (ges, f_ges)}
        usadas = []
        for tipo, (pid, f) in fechas.items():
            if tipo == quien: firma(sid, pid, tipo, f, 'rechazada'); usadas.append(f)
            elif otra == 'autorizada': firma(sid, pid, tipo, f, 'autorizada'); usadas.append(f)
        fr = max(usadas)
    else:                            # pendiente: sin firmas o solo una "autorizada"
        if random.random() < .5:
            tipo, pid, f = random.choice([('ENTRENADOR', ent, f_ent), ('GESTOR', ges, f_ges)])
            firma(sid, pid, tipo, f, 'autorizada')
    sol.append((sid, r[0], a[0], a[1], fs, random.choice(MOTIVOS), estado, fr))
    if estado == 'autorizada':
        jid += 1
        cad = max(fr, a[3]) + dt.timedelta(days=random.randint(7, 120))
        jus.append((jid, sid, 'autorizada', fr, cad, random.choices(['vigente','cancelado'], [93,7])[0], f"justificantes/J{jid:05d}.pdf"))
w('solicitud_justificante', ['id_solicitud','boleta','id_seleccion','num_actividad','fecha_solicitud','motivo','estado','fecha_respuesta'], sol)
w('autorizacion', ['id_solicitud','id_personal','tipo_revisor','fecha_autorizacion','resultado','observacion'], aut)
w('justificante', ['id_justificante','id_solicitud','estado_solicitud','fecha_emision','fecha_caducidad','estado','archivo'], jus)
