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
ent = Cliente(); st, d = ent.entrar("entrenador.cmendoza", CLAVE_PERSONAL); ok(st == 200 and d["usuario"]["rol"] == "entrenador", "login del entrenador de la selección 1")
otro = Cliente(); otro.entrar("entrenador.lortega", CLAVE_PERSONAL)
ges = Cliente(); st, d = ges.entrar("gestor.rvargas", CLAVE_PERSONAL); ok(st == 200 and d["usuario"]["rol"] == "gestor", "login del gestor")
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
e2 = Cliente(); e2.entrar(B2, "Clave-estudiante-1")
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
for c, ruta in [(ent, "admin.php?accion=bitacora"), (ges, "admin.php?accion=usuarios"), (e1, "admin.php?accion=personal")]:
    st, d = c.llamar(ruta); ok(st == 403, f"un no-administrador en {ruta} → 403", st)

print("══ Administración")
st, d = adm.llamar("admin.php", {"accion": "crear_usuario", "rol": "entrenador", "id_personal": 1, "usuario": "entrenador.cmendoza", "clave": "Otra-clave-12345"}); ok(st == 409, "usuario repetido → 409", (st, d))
st, d = adm.llamar("admin.php", {"accion": "evaluacion_beca"}); ok(st == 200 and d["evaluadas"] >= 2, f"abrir evaluación de beca ({d.get('evaluadas')} estudiantes)", (st, d))
st, d = adm.llamar("admin.php", {"accion": "evaluacion_beca"}); ok(st == 200, "repetirla el mismo día no duplica ni falla")
st, d = adm.llamar("admin.php?accion=bitacora"); ev = {b["evento"] for b in d["bitacora"]}; ok({"login_ok", "login_fallido"} <= ev, "la bitácora registra accesos correctos y fallidos")
ok(sql("SELECT count(*) FROM acceso_bitacora WHERE evento='bloqueo'") != "0", "la bitácora registra el bloqueo")

print("══ Cambio de clave y cierre de sesión")
st, d = e1.llamar("cambiar-clave.php", {"actual": "mal-la-actual-1", "nueva": "Nueva-clave-12345"}); ok(st == 403, "clave actual incorrecta → 403", (st, d))
st, d = e1.llamar("cambiar-clave.php", {"actual": "Clave-estudiante-1", "nueva": "corta"}); ok(st == 422, "clave nueva débil → 422", (st, d))
st, d = e1.llamar("cambiar-clave.php", {"actual": "Clave-estudiante-1", "nueva": "Nueva-clave-12345"}); ok(st == 200, "clave cambiada")
ok(Cliente().entrar(B1, "Clave-estudiante-1")[0] == 401 and Cliente().entrar(B1, "Nueva-clave-12345")[0] == 200, "la clave anterior ya no sirve; la nueva sí")
st, d = e1.llamar("logout.php", {}); ok(st == 200, "cerrar sesión")
st, d = e1.llamar("mi-perfil.php"); ok(st == 401, "tras cerrar sesión, mi-perfil → 401", st)

print(); print("RESULTADO:", "todas las pruebas pasaron" if not fallas else f"{fallas} fallaron"); sys.exit(1 if fallas else 0)
