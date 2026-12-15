#!/usr/bin/env python3
"""Prueba de extremo a extremo de la aplicación (HTTP real contra PHP + PostgreSQL). Sale con código 1 si algo falla.
Uso: BASE=http://127.0.0.1:8088 PSQL="psql -X -At -h /tmp -p 5440 -d app_final" python3 app/pruebas/probar_app.py"""
import json, os, subprocess, sys, urllib.request, urllib.error, http.cookiejar, random, time
BASE = os.environ.get("BASE", "http://127.0.0.1:8088"); PSQL = os.environ["PSQL"].split()
CLAVE_ADMIN = os.environ.get("CLAVE_ADMIN", "Admin-prueba-2026"); CLAVE_PERSONAL = os.environ.get("CLAVE_PERSONAL", "Personal-prueba-2026")
fallas = 0
def ok(c, msg, detalle=""):
    global fallas
    print(("  ✔ " if c else "  ✘ ") + msg + ("" if c else f"  → {detalle}")); fallas += (not c)
class Cliente:
    def __init__(s): s.cj = http.cookiejar.CookieJar(); s.op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(s.cj)); s.csrf = ""
    def llamar(s, ruta, cuerpo=None, csrf=True, extra=None):
        h = {"Content-Type": "application/json"}
        if csrf and s.csrf: h["X-CSRF"] = s.csrf
        if extra: h.update(extra)
        req = urllib.request.Request(BASE + "/api/" + ruta, data=None if cuerpo is None else json.dumps(cuerpo).encode(), headers=h)
        try: r = s.op.open(req); return r.status, json.loads(r.read() or b"{}")
        except urllib.error.HTTPError as e:
            try: return e.code, json.loads(e.read() or b"{}")
            except Exception: return e.code, {}
    def subir(s, campos, nombre="doc.pdf", datos=b"", csrf=True):
        lim = "----prueba" + str(random.randint(10**8, 10**9)); cuerpo = b""
        for k, v in campos.items(): cuerpo += f'--{lim}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode()
        if nombre is not None: cuerpo += f'--{lim}\r\nContent-Disposition: form-data; name="archivo"; filename="{nombre}"\r\nContent-Type: application/octet-stream\r\n\r\n'.encode() + datos + b"\r\n"
        cuerpo += f"--{lim}--\r\n".encode()
        h = {"Content-Type": "multipart/form-data; boundary=" + lim}
        if csrf and s.csrf: h["X-CSRF"] = s.csrf
        try: r = s.op.open(urllib.request.Request(BASE + "/api/documentos.php", data=cuerpo, headers=h)); return r.status, json.loads(r.read() or b"{}")
        except urllib.error.HTTPError as e:
            try: return e.code, json.loads(e.read() or b"{}")
            except Exception: return e.code, {}
    def bajar(s, num):
        try: r = s.op.open(urllib.request.Request(BASE + "/api/documentos.php?id=" + num)); return r.status, r.headers, r.read()
        except urllib.error.HTTPError as e: return e.code, e.headers, e.read()
    def sesion(s): c, d = s.llamar("sesion.php"); s.csrf = d.get("csrf", ""); return d
    def entrar(s, u, c):
        s.sesion(); st, d = s.llamar("login.php", {"usuario": u, "clave": c})
        if st == 200: s.csrf = d["csrf"]
        return st, d
def sql(q): return subprocess.run(PSQL + ["-c", q], capture_output=True, text=True).stdout.strip()
def sql_como(rol, q): return subprocess.run(PSQL[:-2] + ["-U", rol, "-d", PSQL[-1], "-c", q], capture_output=True, text=True)

sufijo = str(random.randint(10**6, 10**7 - 1))
def datos(boleta, sel=1, clave="Clave-estudiante-1"):
    return {"boleta": boleta, "nombre": "Prueba", "apellido_paterno": "Automatica", "apellido_materno": "Test", "telefono": "5511223344", "correo": f"p{boleta}@prueba.mx",
            "nss": "1" + boleta, "carrera": "ISC", "promedio": "8.50", "id_seleccion": str(sel), "telefono_emergencia": "5599887766", "clave": clave}
B1, B2 = "2026" + sufijo[:6], "2026" + sufijo[1:7]

print("══ Salud y acceso público")
anon = Cliente(); anon.sesion()
st, d = anon.llamar("salud.php"); ok(st == 200 and d.get("ok"), "salud.php responde (hay conexión con la base)")
for ruta in ["mi-perfil.php", "entrenador.php", "gestion.php", "admin.php?accion=usuarios", "justificante.php?id=1"]:
    st, d = anon.llamar(ruta); ok(st == 401, f"sin sesión, {ruta} → 401", st)
st, d = anon.llamar("login.php", {"usuario": "x", "clave": "y"}, csrf=False); ok(st == 403, "POST sin token CSRF → 403", st)

print("══ Registro de estudiantes (alta atómica ficha + teléfono + cuenta)")
st, d = anon.llamar("registrar.php", datos(B1), csrf=False); ok(st == 201, f"registro válido de {B1} → 201", (st, d))
st, d = anon.llamar("registrar.php", datos(B1), csrf=False); ok(st == 409, "boleta repetida → 409", (st, d))
st, d = anon.llamar("registrar.php", datos(B2, clave="corta1"), csrf=False); ok(st == 422 and "10 caracteres" in d.get("error", ""), "clave débil rechazada (422)", (st, d))
ok(sql(f"SELECT count(*) FROM estudiante WHERE boleta='{B2}'") == "0", "el rechazo no dejó estudiante a medias (todo o nada)")
x = datos(B2); x["telefono_emergencia"] = x["telefono"]
st, d = anon.llamar("registrar.php", x, csrf=False); ok(st == 422, "teléfono de emergencia igual al del estudiante → 422", (st, d))
ok(sql(f"SELECT count(*) FROM estudiante WHERE boleta='{B2}'") == "0" and sql(f"SELECT count(*) FROM usuario WHERE nombre_usuario='{B2}'") == "0", "tampoco quedó cuenta")
st, d = anon.llamar("registrar.php", datos(B2), csrf=False); ok(st == 201, f"segundo estudiante {B2} → 201", (st, d))

print("══ Inicio de sesión")
e1 = Cliente()
st, d = e1.entrar(B1, "equivocada-123"); ok(st == 401 and d["error"] == "Usuario o clave incorrectos", "clave incorrecta → 401")
st2, d2 = Cliente().entrar("no-existe-nadie", "equivocada-123"); ok(st2 == 401 and d2["error"] == d["error"], "usuario inexistente → el MISMO mensaje (no revela qué cuentas existen)")
st, d = e1.entrar(B1, "Clave-estudiante-1"); ok(st == 200 and d["usuario"]["rol"] == "estudiante", "login correcto del estudiante")
h = sql(f"SELECT hash_clave FROM usuario WHERE nombre_usuario='{B1}'"); ok(h.startswith("$2a$") and "Clave-estudiante-1" not in h, "la clave está guardada como hash bcrypt, no en claro")
ok(sql_como("app_deportes", "SELECT * FROM usuario").returncode != 0, "la aplicación (rol app_deportes) NO puede leer la tabla usuario")
r = sql_como("app_deportes", "INSERT INTO solicitud_justificante (boleta, id_seleccion, num_actividad, motivo) VALUES ('x',1,1,'x')"); ok(r.returncode != 0 and "permission denied" in r.stderr, "la aplicación NO puede insertar solicitudes directamente (solo por procedimiento)")

print("══ Control por rol")
for ruta in ["entrenador.php", "gestion.php", "admin.php?accion=usuarios"]:
    st, d = e1.llamar(ruta); ok(st == 403, f"estudiante en {ruta} → 403", st)
st, d = e1.llamar("firmar.php", {"id_solicitud": 1, "resultado": "autorizada"}); ok(st == 403, "estudiante no puede firmar → 403", st)
st, d = e1.llamar("mi-perfil.php"); ok(st == 200 and d["estudiante"]["boleta"] == B1 and "nss" not in d["estudiante"] and "••••" in d["estudiante"]["telefono"], "mi-perfil: solo MIS datos, sin NSS, teléfono enmascarado")

print("══ Solicitud de justificante (estudiante)")
act = d["actividades"]; ok(len(act) >= 3, f"hay actividades próximas en mi selección ({len(act)})")
n1, n2 = act[0]["num_actividad"], act[1]["num_actividad"]
st, d = e1.llamar("solicitar.php", {"num_actividad": n1, "motivo": "Partido de la selección, falto a clase"}); f1 = d.get("folio"); ok(st == 201 and f1, "solicitud 1 creada (pendiente)", (st, d))
st, d = e1.llamar("solicitar.php", {"num_actividad": n1, "motivo": "otra vez la misma"}); ok(st == 409, "misma actividad otra vez → 409", (st, d))
st, d = e1.llamar("solicitar.php", {"num_actividad": 999, "motivo": "actividad que no existe"}); ok(st == 422, "actividad que no es de mi selección → 422", (st, d))
st, d = e1.llamar("solicitar.php", {"num_actividad": n2, "motivo": "ab"}); ok(st == 422, "motivo demasiado corto → 422", (st, d))
st, d = e1.llamar("solicitar.php", {"num_actividad": n2, "motivo": "Entrenamiento largo"}); f2 = d.get("folio"); ok(st == 201, "solicitud 2 creada", (st, d))
st, d = e1.llamar("solicitar.php", {"num_actividad": act[2]["num_actividad"], "motivo": "La voy a cancelar yo"}); f3 = d.get("folio")
st, d = e1.llamar("cancelar.php", {"id_solicitud": f3}); ok(st == 200, "cancelar una solicitud propia pendiente", (st, d))

print("══ Firma por pasos: entrenador → gestor → justificante")
ent = Cliente(); st, d = ent.entrar("carlos.mendoza@ipn.mx", CLAVE_PERSONAL); ok(st == 200 and d["usuario"]["rol"] == "entrenador", "login del entrenador de la selección 1")
otro = Cliente(); otro.entrar("laura.ortega@ipn.mx", CLAVE_PERSONAL)
ges = Cliente(); st, d = ges.entrar("rosa.vargas@ipn.mx", CLAVE_PERSONAL); ok(st == 200 and d["usuario"]["rol"] == "gestor", "login del gestor")
st, d = ent.llamar("entrenador.php"); ok(st == 200 and any(str(x["id_solicitud"]) == str(f1) for x in d["por_revisar"]), "el entrenador ve la solicitud por revisar")
st, d = otro.llamar("entrenador.php"); ok(st == 200 and not any(str(x["id_solicitud"]) == str(f1) for x in d["por_revisar"]), "otro entrenador NO ve solicitudes de selecciones ajenas")
st, d = otro.llamar("firmar.php", {"id_solicitud": f1, "resultado": "autorizada"}); ok(st == 403, "un entrenador de otra selección no puede firmar → 403", (st, d))
st, d = ges.llamar("firmar.php", {"id_solicitud": f1, "resultado": "autorizada"}); ok(st == 422 and "entrenador" in d.get("error", ""), "el gestor no puede firmar antes que el entrenador → 422", (st, d))
st, d = ent.llamar("firmar.php", {"id_solicitud": f1, "resultado": "rechazada", "observacion": "x"}); ok(st == 422, "rechazar sin motivo suficiente → 422", (st, d))
st, d = ent.llamar("firmar.php", {"id_solicitud": f1, "resultado": "autorizada", "observacion": "Visto bueno"}); ok(st == 200 and d["estado"] == "pendiente", "el entrenador autoriza: sigue pendiente (falta el gestor)", (st, d))
st, d = ent.llamar("firmar.php", {"id_solicitud": f1, "resultado": "autorizada"}); ok(st in (409, 422), "el entrenador no puede firmar dos veces", (st, d))
st, d = ges.llamar("gestion.php"); ok(st == 200 and any(str(x["id_solicitud"]) == str(f1) for x in d["por_validar"]), "el gestor la ve por validar")
st, d = ges.llamar("firmar.php", {"id_solicitud": f1, "resultado": "autorizada"}); ok(st == 200 and d["estado"] == "autorizada", "el gestor autoriza → solicitud autorizada", (st, d))
st, d = e1.llamar("mi-perfil.php"); s1 = [x for x in d["solicitudes"] if str(x["id_solicitud"]) == str(f1)][0]
ok(s1["estado"] == "autorizada" and s1["id_justificante"] and s1["firma_entrenador"] == "autorizada" and s1["firma_gestor"] == "autorizada", "el estudiante ve su solicitud autorizada con las dos firmas y su justificante")
jid = s1["id_justificante"]
st, d = e1.llamar(f"justificante.php?id={jid}"); ok(st == 200 and d["justificante"]["boleta"] == B1 and d["justificante"]["firma_entrenador"], "el estudiante abre su justificante")
B3 = "2026" + sufijo[2:7] + "9"; anon.llamar("registrar.php", datos(B3), csrf=False)
e2 = Cliente(); st, d = e2.entrar(B3, "Clave-estudiante-1"); ok(st == 200, "otro estudiante entra con su cuenta", (st, d))
st, d = e2.llamar(f"justificante.php?id={jid}"); ok(st == 404, "otro estudiante NO puede ver ese justificante (404)", st)
st, d = otro.llamar(f"justificante.php?id={jid}"); ok(st == 404, "un entrenador de otra selección NO puede verlo (404)", st)
st, d = ent.llamar(f"justificante.php?id={jid}"); ok(st == 200, "el entrenador de la selección sí")
st, d = ent.llamar("firmar.php", {"id_solicitud": f2, "resultado": "rechazada", "observacion": "Ese día había clase importante"}); ok(st == 200 and d["estado"] == "rechazada", "el entrenador rechaza con motivo → rechazada de inmediato", (st, d))
st, d = e1.llamar("mi-perfil.php"); s2 = [x for x in d["solicitudes"] if str(x["id_solicitud"]) == str(f2)][0]; ok(s2["estado"] == "rechazada" and "clase importante" in (s2["motivo_rechazo"] or ""), "el estudiante ve el motivo del rechazo")
st, d = e1.llamar("cancelar.php", {"id_solicitud": f2}); ok(st in (404, 422), "no se puede cancelar una solicitud ya resuelta", (st, d))
ok(sql("SELECT count(*) FROM justificante j JOIN solicitud_justificante s USING (id_solicitud) WHERE s.estado <> 'autorizada'") == "0", "ningún justificante cuelga de una solicitud no autorizada")

print("══ Bloqueo por intentos fallidos y recuperación")
for i in range(5): Cliente().entrar(B2, f"mala-clave-{i}")
st, d = Cliente().entrar(B2, "Clave-estudiante-1"); ok(st == 429, "tras 5 fallos la cuenta se bloquea aunque la clave sea la correcta → 429", (st, d))
adm = Cliente(); st, d = adm.entrar("admin", CLAVE_ADMIN); ok(st == 200 and d["usuario"]["rol"] == "admin", "login del administrador")
st, d = adm.llamar("admin.php?accion=usuarios"); ok(st == 200 and any(u["nombre_usuario"] == B2 for u in d["usuarios"]), "el administrador ve las cuentas (sin hashes)")
ok(all("hash" not in k for u in d["usuarios"] for k in u), "la lista de cuentas no trae el hash")
id_b2 = [u for u in d["usuarios"] if u["nombre_usuario"] == B2][0]["id_usuario"]
st, d = adm.llamar("admin.php", {"accion": "desbloquear", "id_usuario": id_b2}); ok(st == 200, "el administrador desbloquea la cuenta")
st, d = Cliente().entrar(B2, "Clave-estudiante-1"); ok(st == 200, "la cuenta vuelve a entrar")
st, d = adm.llamar("admin.php", {"accion": "activar", "id_usuario": id_b2, "activo": False}); st, d = Cliente().entrar(B2, "Clave-estudiante-1"); ok(st == 401, "una cuenta desactivada no entra")
for c, ruta in [(ent, "admin.php?accion=bitacora"), (ges, "admin.php?accion=usuarios"), (e1, "admin.php?accion=catalogos")]:
    st, d = c.llamar(ruta); ok(st == 403, f"un no-administrador en {ruta} → 403", st)

print("══ Administración")
st, d = adm.llamar("admin.php", {"accion": "crear_personal", "tipo": "ENTRENADOR", "nombre": "Repetido", "telefono": "5500000001", "correo": "carlos.mendoza@ipn.mx", "clave": "Otra-clave-12345"}); ok(st == 409, "correo de personal repetido → 409", (st, d))
st, d = adm.llamar("admin.php", {"accion": "evaluacion_beca"}); ok(st == 200 and d["evaluadas"] >= 2, f"abrir evaluación de beca ({d.get('evaluadas')} estudiantes)", (st, d))
st, d = adm.llamar("admin.php", {"accion": "evaluacion_beca"}); ok(st == 200, "repetirla el mismo día no duplica ni falla")
st, d = adm.llamar("admin.php?accion=bitacora"); ev = {b["evento"] for b in d["bitacora"]}; ok({"login_ok", "login_fallido"} <= ev, "la bitácora registra accesos correctos y fallidos")
ok(sql("SELECT count(*) FROM acceso_bitacora WHERE evento='bloqueo'") != "0", "la bitácora registra el bloqueo")

print("══ Gestión de cuentas desde la aplicación (sin tocar la base)")
sfx = sufijo[:5]
# 1) alta pública del entrenador: queda pendiente
corr = f"entrena{sfx}@ipn.mx"
pub = Cliente(); pub.sesion()
st, d = pub.llamar("registrar-entrenador.php", {"nombre": "Nuevo Entrenador Prueba", "telefono": "5512300000", "correo": corr, "certificacion": "Nivel 1", "clave": "corta"}, csrf=False); ok(st == 422, "entrenador con clave débil → 422", (st, d))
st, d = pub.llamar("registrar-entrenador.php", {"nombre": "Nuevo Entrenador Prueba", "telefono": "5512300000", "correo": corr, "certificacion": "Nivel 1", "clave": "Clave-entrenador-1"}, csrf=False); ok(st == 201, "alta pública del entrenador → 201", (st, d))
st, d = pub.llamar("registrar-entrenador.php", {"nombre": "Otro", "telefono": "5512300001", "correo": corr, "clave": "Clave-entrenador-1"}, csrf=False); ok(st == 409, "correo repetido → 409", (st, d))
ok(sql(f"SELECT estado || '/' || activo::text FROM usuario WHERE nombre_usuario='{corr}'") == "pendiente/false", "la cuenta del entrenador quedó PENDIENTE e inactiva")
nuevo_ent = Cliente(); st, d = nuevo_ent.entrar(corr, "Clave-entrenador-1"); ok(st == 403 and d.get("pendiente"), "una cuenta pendiente no puede entrar (mensaje de aprobación pendiente)", (st, d))
st, d = Cliente().entrar(corr, "clave-equivocada-1"); ok(st == 401, "con clave equivocada una cuenta pendiente no revela su estado → 401", (st, d))
# 2) el administrador la ve y la aprueba
st, d = adm.llamar("admin.php?accion=usuarios"); pend = [u for u in d["usuarios"] if u["nombre_usuario"] == corr]; ok(st == 200 and pend and pend[0]["estado"] == "pendiente", "el administrador ve la solicitud pendiente")
id_pend = pend[0]["id_usuario"]
st, d = ent.llamar("admin.php", {"accion": "resolver_cuenta", "id_usuario": id_pend, "aprobar": True}); ok(st == 403, "un entrenador NO puede aprobar cuentas → 403", st)
st, d = adm.llamar("admin.php", {"accion": "resolver_cuenta", "id_usuario": id_pend, "aprobar": True}); ok(st == 200, "el administrador aprueba la cuenta", (st, d))
st, d = adm.llamar("admin.php", {"accion": "resolver_cuenta", "id_usuario": id_pend, "aprobar": True}); ok(st == 404, "aprobar dos veces → 404 (ya no está pendiente)", (st, d))
st, d = nuevo_ent.entrar(corr, "Clave-entrenador-1"); ok(st == 200 and d["usuario"]["rol"] == "entrenador", "tras aprobarla, el entrenador entra con su correo")
st, d = nuevo_ent.llamar("entrenador.php"); ok(st == 200 and d["selecciones"] == [], "sin selección asignada ve su panel vacío")
# 3) el administrador crea deporte y selección y asigna al entrenador
st, d = adm.llamar("admin.php?accion=catalogos"); ok(st == 200 and any(e["correo"] == corr for e in d["entrenadores"]), "el catálogo lista al nuevo entrenador activo")
st, d = adm.llamar("admin.php", {"accion": "crear_deporte", "nombre": f"Voleibol {sfx}", "descripcion": "Deporte de conjunto"}); ok(st == 201, "crear deporte", (st, d)); id_dep = d.get("id_deporte")
st, d = adm.llamar("admin.php", {"accion": "crear_deporte", "nombre": f"Voleibol {sfx}"}); ok(st == 409, "deporte repetido → 409", (st, d))
id_ent_nuevo = [e for e in adm.llamar("admin.php?accion=catalogos")[1]["entrenadores"] if e["correo"] == corr][0]["id_personal"]
st, d = adm.llamar("admin.php", {"accion": "crear_seleccion", "nombre": f"Voleibol ESCOM {sfx}", "rama": "mixta", "id_deporte": id_dep, "id_entrenador": id_ent_nuevo}); ok(st == 422, "rama inválida → 422", (st, d))
st, d = adm.llamar("admin.php", {"accion": "crear_seleccion", "nombre": f"Voleibol ESCOM {sfx}", "rama": "femenil", "id_deporte": id_dep, "id_entrenador": id_ent_nuevo}); ok(st == 201, "crear selección con el nuevo entrenador", (st, d)); id_sel = d.get("id_seleccion")
st, d = adm.llamar("admin.php", {"accion": "asignar_entrenador", "id_seleccion": id_sel, "id_entrenador": 1}); ok(st == 409, "un entrenador no puede dirigir dos selecciones → 409", (st, d))
st, d = nuevo_ent.llamar("entrenador.php"); ok(st == 200 and len(d["selecciones"]) == 1, "el entrenador ya ve su selección")
# 4) actividades: las crea el entrenador de ESA selección
futuro = time.strftime("%Y-%m-%d", time.localtime(time.time() + 86400 * 9))
act = {"id_seleccion": id_sel, "tipo_actividad": "entrenamiento", "fecha": futuro, "hora_inicio": "16:00", "hora_fin": "18:00", "lugar": "Cancha 2"}
st, d = nuevo_ent.llamar("actividades.php", act); ok(st == 201 and d["num_actividad"] == 1, "el entrenador crea una actividad en su selección", (st, d))
st, d = otro.llamar("actividades.php", act); ok(st == 403, "otro entrenador no crea actividades en una selección ajena → 403", (st, d))
st, d = e1.llamar("actividades.php", act); ok(st == 403, "un estudiante no crea actividades → 403", (st, d))
st, d = nuevo_ent.llamar("actividades.php", {**act, "hora_fin": "15:00"}); ok(st == 422, "hora de fin anterior al inicio → 422", (st, d))
st, d = nuevo_ent.llamar("actividades.php", {**act, "fecha": "2020-01-01"}); ok(st == 422, "fecha pasada → 422", (st, d))
st, d = nuevo_ent.llamar("actividades.php", act); ok(st == 409 and "fecha y hora" in d["error"], "misma selección, misma fecha y hora → 409 con mensaje claro", (st, d))
st, d = ges.llamar("actividades.php", {**act, "tipo_actividad": "partido", "hora_inicio": "19:00", "hora_fin": "20:30"}); ok(st == 201 and d["num_actividad"] == 2, "el gestor también crea actividades (numeración consecutiva)", (st, d))
st, d = nuevo_ent.llamar(f"actividades.php?id_seleccion={id_sel}"); ok(st == 200 and len(d["actividades"]) == 2, "se listan las actividades de la selección")
# 5) el administrador crea personal directamente, restablece claves
corr2 = f"gestor{sfx}@ipn.mx"
st, d = adm.llamar("admin.php", {"accion": "crear_personal", "tipo": "GESTOR", "nombre": "Gestor Prueba Dos", "telefono": "5512300002", "correo": corr2, "detalle": "Coordinación", "clave": "Clave-gestor-2026"}); ok(st == 201, "el administrador crea un gestor (ficha + cuenta en un paso)", (st, d)); id_g2 = d.get("id_usuario")
g2 = Cliente(); st, d = g2.entrar(corr2, "Clave-gestor-2026"); ok(st == 200 and d["usuario"]["rol"] == "gestor", "el gestor nuevo entra con su correo")
st, d = adm.llamar("admin.php", {"accion": "crear_personal", "tipo": "GESTOR", "nombre": "Mala Clave", "telefono": "5512300003", "correo": f"mala{sfx}@ipn.mx", "clave": "corta"}); ok(st == 422, "crear personal con clave débil → 422", (st, d))
ok(sql(f"SELECT count(*) FROM personal_deportivo WHERE correo='mala{sfx}@ipn.mx'") == "0", "…y no deja ficha a medias (todo o nada)")
st, d = adm.llamar("admin.php", {"accion": "restablecer_clave", "id_usuario": id_g2, "clave": "Clave-restablecida-9"}); ok(st == 200, "restablecer clave", (st, d))
ok(Cliente().entrar(corr2, "Clave-gestor-2026")[0] == 401 and Cliente().entrar(corr2, "Clave-restablecida-9")[0] == 200, "la clave anterior ya no sirve; la restablecida sí")
st, d = adm.llamar("admin.php", {"accion": "restablecer_clave", "id_usuario": id_g2, "clave": "corta"}); ok(st == 422, "restablecer con clave débil → 422", (st, d))
st, d = ges.llamar("admin.php", {"accion": "restablecer_clave", "id_usuario": id_g2, "clave": "Otra-clave-12345"}); ok(st == 403, "el gestor no restablece claves → 403", st)
# 6) rechazar una solicitud pendiente borra la ficha y permite volver a registrarse
corr3 = f"rechazo{sfx}@ipn.mx"
pub.llamar("registrar-entrenador.php", {"nombre": "Para Rechazar", "telefono": "5512300004", "correo": corr3, "clave": "Clave-entrenador-1"}, csrf=False)
id_r = [u for u in adm.llamar("admin.php?accion=usuarios")[1]["usuarios"] if u["nombre_usuario"] == corr3][0]["id_usuario"]
st, d = adm.llamar("admin.php", {"accion": "resolver_cuenta", "id_usuario": id_r, "aprobar": False}); ok(st == 200, "el administrador rechaza la solicitud", (st, d))
ok(sql(f"SELECT count(*) FROM personal_deportivo WHERE correo='{corr3}'") == "0", "al rechazar no queda ficha")
st, d = pub.llamar("registrar-entrenador.php", {"nombre": "Para Rechazar", "telefono": "5512300004", "correo": corr3, "clave": "Clave-entrenador-1"}, csrf=False); ok(st == 201, "la persona rechazada puede volver a solicitar", (st, d))
ev = {b["evento"] for b in adm.llamar("admin.php?accion=bitacora")[1]["bitacora"]}; ok({"cuenta_pendiente", "cuenta_aprobada", "cuenta_rechazada", "clave_restablecida"} <= ev, "la bitácora registra pendientes, aprobaciones, rechazos y restablecimientos")
ok(sql_como("app_deportes", "SELECT fn_resolver_cuenta(1, true)").returncode != 0, "la aplicación (rol app_deportes) NO puede aprobar cuentas")
ok(sql_como("app_deportes", "SELECT fn_crear_personal('x','5500000000','x@x.mx','GESTOR','x','Clave-valida-1')").returncode != 0, "la aplicación NO puede crear personal")

print("══ Documentos médicos del estudiante (un examen, varias recetas)")
PDF = b"%PDF-1.4\n1 0 obj<</Type/Catalog>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n"
PNG = bytes.fromhex("89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000d49444154789c6360f8cfc0f01f0005000201a5f645400000000049454e44ae426082")
hoy = time.strftime("%Y-%m-%d")
e1.sesion(); st, d = e1.entrar(B1, "Clave-estudiante-1"); ok(st == 200, "el estudiante entra para gestionar sus documentos")
st, d = e1.subir({"tipo": "examen", "fecha_emision": hoy, "descripcion": "Examen del IMSS"}, "examen.pdf", PDF); ok(st == 201 and d.get("num_oficio", "").startswith("DOC-"), "sube su examen médico (PDF) → 201", (st, d))
num_examen = d.get("num_oficio", "")
st, d = e1.subir({"tipo": "examen", "fecha_emision": hoy}, "otro.pdf", PDF); ok(st == 409 and "un examen" in d.get("error", "").lower(), "un SEGUNDO examen se rechaza (solo uno) → 409", (st, d))
st, d = e1.subir({"tipo": "receta", "fecha_emision": hoy, "descripcion": "Receta 1"}, "r1.pdf", PDF); ok(st == 201, "sube una receta → 201", (st, d)); num_r1 = d.get("num_oficio", "")
st, d = e1.subir({"tipo": "receta", "fecha_emision": hoy, "descripcion": "Receta 2"}, "r2.pdf", PDF); ok(st == 201, "sube otra receta (PDF) → 201", (st, d))
st, d = e1.subir({"tipo": "receta", "fecha_emision": hoy}, "foto.png", PNG); ok(st == 422 and d.get("error") == "Solo se aceptan archivos PDF", "una imagen PNG se rechaza: solo PDF → 422", (st, d))
st, d = e1.subir({"tipo": "receta", "fecha_emision": hoy}, "foto.jpg", b"\xff\xd8\xff\xe0" + b"0" * 50); ok(st == 422, "una imagen JPG se rechaza → 422", (st, d))
st, d = e1.subir({"tipo": "consulta", "fecha_emision": hoy}, "c.pdf", PDF); ok(st == 201, "sube una consulta → 201 (varias permitidas)", (st, d))
st, d = e1.llamar("mi-perfil.php"); mis = [x for x in d["documentos"] if x.get("tiene_archivo")]
ok(st == 200 and len(mis) == 4 and sum(x["tipo_documento"] == "examen" for x in mis) == 1, "mi-perfil lista 4 documentos con archivo y un solo examen", [x["tipo_documento"] for x in mis])
ok(all("contenido" not in x for x in d["documentos"]), "el listado NO arrastra el contenido de los archivos")
st, h, cuerpo = e1.bajar(num_examen); ok(st == 200 and cuerpo == PDF and h.get("Content-Type") == "application/pdf", "descarga su examen: mismo contenido y tipo application/pdf", (st, h.get("Content-Type")))
ok(h.get("X-Content-Type-Options") == "nosniff" and "sandbox" in (h.get("Content-Security-Policy") or ""), "la descarga lleva nosniff y CSP sandbox")
B3 = "2026" + sufijo[2:7] + "9"; anon.llamar("registrar.php", datos(B3), csrf=False)
e2 = Cliente(); st, d = e2.entrar(B3, "Clave-estudiante-1"); ok(st == 200, "otro estudiante entra con su cuenta", (st, d))
st, h, cuerpo = e2.bajar(num_examen); ok(st == 404, "otro estudiante NO puede ver ese archivo → 404", st)
st, d = e2.llamar("documentos.php?eliminar=1", {"num_oficio": num_examen}); ok(st == 404, "otro estudiante NO puede eliminarlo → 404", (st, d))
st, d = e1.subir({"tipo": "receta", "fecha_emision": hoy}, "falso.pdf", b"esto es texto, no un PDF"); ok(st == 422 and "PDF" in d.get("error", ""), "un archivo falso con extensión .pdf se rechaza (se revisa el contenido)", (st, d))
st, d = e1.subir({"tipo": "receta", "fecha_emision": hoy}, "grande.pdf", PDF + b"0" * (3 * 1048576 + 10)); ok(st == 422 and "3 MB" in d.get("error", ""), "archivo de más de 3 MB → 422", (st, d))
st, d = e1.subir({"tipo": "receta", "fecha_emision": "2999-01-01"}, "f.pdf", PDF); ok(st == 422, "fecha futura → 422", (st, d))
st, d = e1.subir({"tipo": "constancia", "fecha_emision": hoy}, "f.pdf", PDF); ok(st == 422, "tipo no permitido para subir → 422", (st, d))
st, d = e1.subir({"tipo": "receta", "fecha_emision": hoy}, None); ok(st == 422, "sin archivo → 422", (st, d))
st, d = e1.subir({"tipo": "receta", "fecha_emision": hoy}, "f.pdf", PDF, csrf=False); ok(st == 403, "subida sin token CSRF → 403", st)
st, d = Cliente().subir({"tipo": "receta", "fecha_emision": hoy}, "f.pdf", PDF); ok(st == 401, "sin sesión no se puede subir → 401", st)
st, d = adm.subir({"tipo": "receta", "fecha_emision": hoy}, "f.pdf", PDF); ok(st == 403, "un administrador NO sube documentos médicos → 403", st)
ok(sql(f"SELECT octet_length(contenido)||'/'||mime_type FROM documento_medico WHERE num_oficio='{num_examen}'") == f"{len(PDF)}/application/pdf", "el archivo quedó guardado en la base (BYTEA) con su tipo y tamaño")
r = sql_como("postgres", f"INSERT INTO documento_medico (boleta,num_oficio,tipo_documento,fecha_emision,fecha_vencimiento,archivo) VALUES ('{B1}','X-1','examen',CURRENT_DATE,CURRENT_DATE+10,'docs/x1.pdf')")
ok(r.returncode != 0 and "uq_un_examen_por_estudiante" in r.stderr, "la base misma impide un segundo examen (índice único parcial), aunque se salten la aplicación")
st, d = e1.llamar("documentos.php?eliminar=1", {"num_oficio": num_r1}); ok(st == 200, "elimina una de sus recetas → 200", (st, d))
st, h, _ = e1.bajar(num_r1); ok(st == 404, "la receta eliminada ya no se descarga")
st, d = e1.llamar("documentos.php?eliminar=1", {"num_oficio": num_examen}); ok(st == 200, "elimina su examen", (st, d))
st, d = e1.subir({"tipo": "examen", "fecha_emision": hoy}, "nuevo.pdf", PDF); ok(st == 201, "ya puede subir un examen nuevo → 201", (st, d))
r = sql_como("app_deportes", "SELECT fn_subir_documento('0','examen',CURRENT_DATE,'x','x','application/pdf','\\x25504446'::bytea)"); ok("no está activa" in r.stderr and "permission denied" not in r.stderr, "el rol de la aplicación puede ejecutar la función de subida (y esta valida la ficha)", r.stderr)
ok(sql_como("consulta_deportes", "INSERT INTO documento_medico (boleta,num_oficio,tipo_documento,fecha_emision,fecha_vencimiento,archivo) VALUES ('x','x','otro',CURRENT_DATE,CURRENT_DATE+1,'docs/x.pdf')").returncode != 0, "el rol de solo consulta NO puede insertar documentos")

print("══ Cambio de clave y cierre de sesión")
st, d = e1.llamar("cambiar-clave.php", {"actual": "mal-la-actual-1", "nueva": "Nueva-clave-12345"}); ok(st == 403, "clave actual incorrecta → 403", (st, d))
st, d = e1.llamar("cambiar-clave.php", {"actual": "Clave-estudiante-1", "nueva": "corta"}); ok(st == 422, "clave nueva débil → 422", (st, d))
st, d = e1.llamar("cambiar-clave.php", {"actual": "Clave-estudiante-1", "nueva": "Nueva-clave-12345"}); ok(st == 200, "clave cambiada")
ok(Cliente().entrar(B1, "Clave-estudiante-1")[0] == 401 and Cliente().entrar(B1, "Nueva-clave-12345")[0] == 200, "la clave anterior ya no sirve; la nueva sí")
st, d = e1.llamar("logout.php", {}); ok(st == 200, "cerrar sesión")
st, d = e1.llamar("mi-perfil.php"); ok(st == 401, "tras cerrar sesión, mi-perfil → 401", st)

print(); print("RESULTADO:", "todas las pruebas pasaron" if not fallas else f"{fallas} fallaron"); sys.exit(1 if fallas else 0)
