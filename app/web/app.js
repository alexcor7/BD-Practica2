// Interfaz del portal (versión final): inicio de sesión y un panel por rol. Todo lo que se muestra viene de la base a través de /api/*.php.
const API = 'api/';
const $ = id => document.getElementById(id);
const esc = v => String(v ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const fecha = s => { if (!s) return ''; const [y, m, d] = String(s).slice(0, 10).split('-'); return `${d}/${m}/${y}`; };
const hora = s => String(s || '').slice(0, 5);
const TIPO = { entrenamiento: 'Entrenamiento', partido: 'Partido', competencia: 'Competencia', otro: 'Otra actividad' };
const ROL = { estudiante: 'Estudiante', entrenador: 'Entrenador', gestor: 'Gestor deportivo', admin: 'Administración' };
let csrf = '', usuario = null;

async function api(ruta, cuerpo) {
  const op = cuerpo === undefined ? {} : { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-CSRF': csrf }, body: JSON.stringify(cuerpo) };
  let d; try { const r = await fetch(API + ruta, { ...op, credentials: 'same-origin' }); d = await r.json(); if (!r.ok && d.ok !== false) d.ok = false; d.status = r.status; }
  catch { d = { ok: false, error: 'No hay conexión con el servidor' }; }
  if (d.status === 401 && usuario) { usuario = null; mostrar(); }          // la sesión caducó
  return d;
}
function aviso(id, tipo, texto) { const m = $(id); if (!m) return; m.className = 'msg' + (tipo ? ' ' + tipo : ''); m.textContent = texto || ''; }
const badge = e => `<span class="badge${({ vigente: '', autorizada: '', pendiente: ' warn', 'por vencer': ' warn', rechazada: ' danger', vencido: ' danger', cancelado: ' danger' })[e] ?? ''}">${esc(e)}</span>`;
const firma = f => f ? badge(f) : '<span class="muted tiny">sin firma</span>';
const tabla = (cols, filas, vacio) => `<div class="scroll"><table><thead><tr>${cols.map(c => `<th>${c}</th>`).join('')}</tr></thead><tbody>${filas.length ? filas.join('') : `<tr><td colspan="${cols.length}" class="empty">${vacio}</td></tr>`}</tbody></table></div>`;

// ---------- sesión ----------
async function iniciar() {
  const s = await api('sesion.php'); csrf = s.csrf || ''; usuario = s.autenticado ? s.usuario : null;
  api('salud.php').then(d => { $('estado-bd').textContent = d.ok ? 'Conectado a la base de datos' : 'Sin conexión con la base de datos'; });
  api('selecciones.php').then(d => { $('sel').innerHTML = '<option value="">Elija…</option>' + (d.selecciones || []).map(x => `<option value="${esc(x.id_seleccion)}">${esc(x.nombre)} (${esc(x.rama)})</option>`).join(''); });
  mostrar();
}
function mostrar() {
  $('publico').hidden = !!usuario; $('privado').hidden = !usuario; $('sesion-info').hidden = !usuario; $('logo').hidden = !!usuario;
  $('hoja').hidden = true; $('panel-clave').hidden = true;
  if (usuario) { $('quien').textContent = `${usuario.nombre} · ${ROL[usuario.rol]}`; ({ estudiante: panelEstudiante, entrenador: panelEntrenador, gestor: panelGestor, admin: panelAdmin })[usuario.rol](); }
}
document.querySelectorAll('[data-tab]').forEach(b => b.addEventListener('click', () => {
  document.querySelectorAll('[data-tab]').forEach(x => { x.classList.toggle('active', x === b); x.setAttribute('aria-pressed', x === b); });
  $('tab-login').classList.toggle('active', b.dataset.tab === 'login'); $('tab-registro').classList.toggle('active', b.dataset.tab === 'registro');
}));
$('f-login').addEventListener('submit', async e => {
  e.preventDefault(); if (!e.target.reportValidity()) return;
  $('btn-login').disabled = true; aviso('msg-login', '', '');
  const d = await api('login.php', Object.fromEntries(new FormData(e.target)));
  $('btn-login').disabled = false;
  if (d.ok) { csrf = d.csrf; usuario = d.usuario; e.target.reset(); mostrar(); } else aviso('msg-login', 'err', d.error || 'No se pudo iniciar sesión');
});
$('btn-salir').addEventListener('click', async () => { await api('logout.php', {}); const s = await api('sesion.php'); csrf = s.csrf; usuario = null; mostrar(); });
$('btn-clave').addEventListener('click', () => { $('panel-clave').hidden = !$('panel-clave').hidden; });
$('f-clave').addEventListener('submit', async e => {
  e.preventDefault(); if (!e.target.reportValidity()) return;
  const d = await api('cambiar-clave.php', Object.fromEntries(new FormData(e.target)));
  if (d.ok) { aviso('msg-clave', 'ok', 'Clave actualizada.'); e.target.reset(); } else aviso('msg-clave', 'err', d.error);
});
$('f-registro').addEventListener('submit', async e => {
  e.preventDefault(); if (!e.target.reportValidity()) return;
  $('btn-registro').disabled = true; aviso('msg-registro', '', '');
  const d = await api('registrar.php', Object.fromEntries(new FormData(e.target)));
  $('btn-registro').disabled = false;
  if (d.ok) { aviso('msg-registro', 'ok', d.mensaje); e.target.reset(); } else aviso('msg-registro', 'err', d.error || 'No se pudo registrar');
});

// ---------- justificante (se muestra y se imprime) ----------
async function verJustificante(id) {
  const d = await api('justificante.php?id=' + encodeURIComponent(id));
  if (!d.ok) return alert(d.error);
  const j = d.justificante;
  $('hoja').innerHTML = `<h2>Justificante deportivo ESCOM-IPN · folio J-${String(j.id_justificante).padStart(5, '0')}</h2><dl>
    <dt>Estudiante</dt><dd>${esc(j.estudiante)}</dd><dt>Boleta</dt><dd>${esc(j.boleta)} · ${esc(j.carrera)}</dd>
    <dt>Selección</dt><dd>${esc(j.seleccion)}</dd><dt>Actividad</dt><dd>${esc(TIPO[j.tipo_actividad] || j.tipo_actividad)} · ${fecha(j.fecha_actividad)}</dd>
    <dt>Motivo</dt><dd>${esc(j.motivo)}</dd><dt>Autorizó (entrenador)</dt><dd>${esc(j.firma_entrenador)}</dd><dt>Validó (gestor)</dt><dd>${esc(j.firma_gestor)}</dd>
    <dt>Emitido / vigente hasta</dt><dd>${fecha(j.fecha_emision)} / ${fecha(j.fecha_caducidad)} ${badge(j.estado)}</dd></dl>
    <p class="no-print"><button class="btn" onclick="window.print()">Imprimir</button> <button class="btn light" onclick="document.getElementById('hoja').hidden=true">Cerrar</button></p>`;
  $('hoja').hidden = false; $('hoja').scrollIntoView({ behavior: 'smooth' });
}
window.verJustificante = verJustificante;

// ---------- estudiante ----------
async function panelEstudiante() {
  const d = await api('mi-perfil.php'); const cont = $('panel');
  if (!d.ok) { cont.innerHTML = `<article class="card full"><div class="msg err">${esc(d.error)}</div></article>`; return; }
  const e = d.estudiante;
  const docs = d.documentos.map(x => `<tr><td>${esc(x.tipo_documento)}</td><td>${fecha(x.fecha_emision)}</td><td>${fecha(x.fecha_vencimiento)}</td><td>${badge(x.estado)}</td></tr>`);
  const sols = d.solicitudes.map(x => `<tr><td>${esc(x.id_solicitud)}</td><td>${esc(TIPO[x.tipo_actividad] || x.tipo_actividad)} · ${fecha(x.fecha)}</td><td>${firma(x.firma_entrenador)}</td><td>${firma(x.firma_gestor)}</td><td>${badge(x.estado)}${x.motivo_rechazo ? `<br><span class="muted tiny">${esc(x.motivo_rechazo)}</span>` : ''}</td>
    <td class="acciones">${x.id_justificante ? `<button class="btn small" onclick="verJustificante(${x.id_justificante})">Ver justificante</button>` : ''}${x.estado === 'pendiente' ? `<button class="btn small danger" data-cancelar="${esc(x.id_solicitud)}">Cancelar</button>` : ''}</td></tr>`);
  const libres = d.actividades.filter(a => !a.ya_solicitada);
  cont.innerHTML = `
    <article class="card"><h2>Mis datos</h2><div class="data">
      <div><span class="muted tiny">Nombre</span><strong>${esc([e.nombre, e.apellido_paterno, e.apellido_materno].filter(Boolean).join(' '))}</strong></div>
      <div><span class="muted tiny">Boleta</span><strong>${esc(e.boleta)}</strong></div><div><span class="muted tiny">Carrera</span><strong>${esc(e.carrera)}</strong></div>
      <div><span class="muted tiny">Teléfono</span><strong>${esc(e.telefono)}</strong></div>
      <div><span class="muted tiny">Contactos de emergencia</span><strong>${esc(e.contactos)} registrado(s)</strong></div></div></article>
    <article class="card"><h2>Mi situación</h2><div class="data">
      <div><span class="muted tiny">Promedio</span><strong class="metric">${esc(e.promedio)}</strong></div><div><span class="muted tiny">Adeudos</span><strong class="metric">${esc(e.adeudos)}</strong></div>
      <div><span class="muted tiny">Selección</span><strong>${esc(e.seleccion)} (${esc(e.rama)})</strong></div><div><span class="muted tiny">Entrenador</span><strong>${esc(e.entrenador)}</strong></div></div>
      <p>${badge(e.elegible_beca ? 'vigente' : 'pendiente').replace(/>[^<]*</, e.elegible_beca ? '>Elegible para evaluación de beca<' : '>No elegible por ahora<')}</p>
      <p class="tiny muted">Elegibilidad académica (promedio ≥ 6 y máximo 1 adeudo); no garantiza una beca.</p></article>
    <article class="card full"><h2>Solicitar justificante</h2>
      <form id="f-solicitud" class="form-row" novalidate>
        <select id="sol-act" aria-label="Actividad" required>${libres.map(a => `<option value="${esc(a.num_actividad)}">${esc(TIPO[a.tipo_actividad] || a.tipo_actividad)} · ${fecha(a.fecha)} · ${hora(a.hora_inicio)}</option>`).join('') || '<option value="">Sin actividades disponibles</option>'}</select>
        <input id="sol-motivo" placeholder="Motivo de la solicitud" aria-label="Motivo" maxlength="250" required>
        <button class="btn" id="btn-sol" type="submit"${libres.length ? '' : ' disabled'}>Enviar solicitud</button></form>
      <div class="msg" id="msg-sol" role="status" aria-live="polite"></div>
      <div class="note">Flujo: revisión del entrenador → validación del gestor → emisión del justificante.</div></article>
    <article class="card full"><h2>Mis solicitudes</h2>${tabla(['Folio', 'Actividad', 'Entrenador', 'Gestor', 'Estado', ''], sols, 'Aún no tienes solicitudes.')}</article>
    <article class="card full"><h2>Mis documentos médicos</h2>${tabla(['Documento', 'Emisión', 'Vencimiento', 'Estado'], docs, 'Aún no hay documentos médicos registrados.')}</article>`;
  $('f-solicitud').addEventListener('submit', async ev => {
    ev.preventDefault(); if (!$('sol-act').value || !$('sol-motivo').value.trim()) return aviso('msg-sol', 'err', 'Elige una actividad y escribe el motivo');
    $('btn-sol').disabled = true;
    const r = await api('solicitar.php', { num_actividad: $('sol-act').value, motivo: $('sol-motivo').value });
    if (r.ok) { await panelEstudiante(); aviso('msg-sol', 'ok', `Solicitud ${r.folio} enviada (${r.estado}).`); } else { aviso('msg-sol', 'err', r.error); $('btn-sol').disabled = false; }
  });
  cont.querySelectorAll('[data-cancelar]').forEach(b => b.addEventListener('click', async () => {
    if (!confirm('¿Cancelar esta solicitud?')) return;
    const r = await api('cancelar.php', { id_solicitud: b.dataset.cancelar }); if (r.ok) panelEstudiante(); else alert(r.error);
  }));
}

// ---------- firma (entrenador y gestor) ----------
function botonesFirma(id) { return `<div class="acciones"><input class="obs" data-obs="${id}" placeholder="Observación (obligatoria al rechazar)" maxlength="250" aria-label="Observación">
  <button class="btn small" data-firmar="${id}" data-res="autorizada">Autorizar</button><button class="btn small danger" data-firmar="${id}" data-res="rechazada">Rechazar</button></div>`; }
function enlazarFirmas(cont, recargar) {
  cont.querySelectorAll('[data-firmar]').forEach(b => b.addEventListener('click', async () => {
    const id = b.dataset.firmar, obs = cont.querySelector(`[data-obs="${id}"]`).value;
    b.disabled = true;
    const r = await api('firmar.php', { id_solicitud: id, resultado: b.dataset.res, observacion: obs });
    if (r.ok) recargar(); else { alert(r.error); b.disabled = false; }
  }));
}

// ---------- entrenador ----------
async function panelEntrenador() {
  const d = await api('entrenador.php'); const cont = $('panel');
  if (!d.ok) { cont.innerHTML = `<article class="card full"><div class="msg err">${esc(d.error)}</div></article>`; return; }
  const nom = id => { const s = d.selecciones.find(x => x.id_seleccion == id); return s ? `${s.nombre} (${s.rama})` : ''; };
  cont.innerHTML = `
    <article class="card full"><h2>${d.selecciones.map(s => esc(s.nombre) + ' (' + esc(s.rama) + ')').join(' · ') || 'Sin selección asignada'}</h2><span class="badge">${d.plantilla.length} integrante(s)</span></article>
    <article class="card full"><h2>Solicitudes por revisar</h2>${tabla(['Folio', 'Estudiante', 'Actividad', 'Motivo', 'Resolver'], d.por_revisar.map(x => `<tr><td>${esc(x.id_solicitud)}</td><td>${esc(x.estudiante)}<br><span class="muted tiny">${esc(x.boleta)}</span></td><td>${esc(TIPO[x.tipo_actividad] || x.tipo_actividad)} · ${fecha(x.fecha)}</td><td>${esc(x.motivo)}</td><td>${botonesFirma(x.id_solicitud)}</td></tr>`), 'No hay solicitudes pendientes de tu revisión.')}</article>
    <article class="card full"><h2>Plantilla</h2>${tabla(['Boleta', 'Nombre', 'Carrera', 'Promedio', 'Adeudos'], d.plantilla.map(x => `<tr><td>${esc(x.boleta)}</td><td>${esc(x.nombre)}</td><td>${esc(x.carrera)}</td><td>${esc(x.promedio)}</td><td>${esc(x.adeudos)}</td></tr>`), 'Aún no hay estudiantes en tu selección.')}</article>
    <article class="card"><h2>Próximas actividades</h2>${d.actividades.length ? d.actividades.map(a => `<p><strong>${esc(TIPO[a.tipo_actividad] || a.tipo_actividad)}</strong><br><span class="muted tiny">${fecha(a.fecha)} · ${hora(a.hora_inicio)} · ${esc(a.lugar)}</span></p>`).join('') : '<p class="empty">No hay actividades próximas.</p>'}</article>
    <article class="card"><h2>Mis últimas firmas</h2>${tabla(['Folio', 'Boleta', 'Mi firma', 'Estado'], d.resueltas.map(x => `<tr><td>${esc(x.id_solicitud)}</td><td>${esc(x.boleta)}</td><td>${badge(x.mi_firma)}</td><td>${badge(x.estado)}</td></tr>`), 'Aún no has firmado solicitudes.')}</article>`;
  enlazarFirmas(cont, panelEntrenador);
}

// ---------- gestor ----------
async function panelGestor() {
  const d = await api('gestion.php'); const cont = $('panel');
  if (!d.ok) { cont.innerHTML = `<article class="card full"><div class="msg err">${esc(d.error)}</div></article>`; return; }
  cont.innerHTML = resumenHtml(d, true); enlazarFirmas(cont, panelGestor);
}
function resumenHtml(d, puedeFirmar) {
  const t = d.totales;
  return `
    <article class="card"><h2>Estudiantes activos</h2><strong class="metric">${esc(t.estudiantes)}</strong></article>
    <article class="card"><h2>Solicitudes pendientes</h2><strong class="metric">${esc(t.solicitudes_pendientes)}</strong></article>
    <article class="card"><h2>Justificantes vigentes</h2><strong class="metric">${esc(t.justificantes_vigentes)}</strong></article>
    <article class="card"><h2>Documentos vencidos o por vencer (30 días)</h2><strong class="metric">${esc(t.documentos_por_vencer)}</strong></article>
    <article class="card full"><h2>Solicitudes por validar (el entrenador ya autorizó)</h2>${tabla(['Folio', 'Estudiante', 'Actividad', 'Motivo', puedeFirmar ? 'Resolver' : ''], d.por_validar.map(x => `<tr><td>${esc(x.id_solicitud)}</td><td>${esc(x.estudiante)}<br><span class="muted tiny">${esc(x.boleta)}</span></td><td>${esc(TIPO[x.tipo_actividad] || x.tipo_actividad)} · ${fecha(x.fecha)}</td><td>${esc(x.motivo)}</td><td>${puedeFirmar ? botonesFirma(x.id_solicitud) : ''}</td></tr>`), 'No hay solicitudes por validar.')}</article>
    <article class="card full"><h2>Justificantes emitidos (últimos 15)</h2>${tabla(['Folio', 'Solicitud', 'Boleta', 'Actividad', 'Emisión', 'Caduca', 'Estado', ''], d.emitidos.map(x => `<tr><td>J-${String(x.id_justificante).padStart(5, '0')}</td><td>${esc(x.id_solicitud)}</td><td>${esc(x.boleta)}</td><td>${esc(TIPO[x.tipo_actividad] || x.tipo_actividad)} · ${fecha(x.fecha)}</td><td>${fecha(x.fecha_emision)}</td><td>${fecha(x.fecha_caducidad)}</td><td>${badge(x.estado)}</td><td><button class="btn small" onclick="verJustificante(${x.id_justificante})">Ver</button></td></tr>`), 'Aún no se han emitido justificantes.')}</article>
    <article class="card full"><h2>Por selección</h2>${tabla(['Selección', 'Deporte', 'Estudiantes', 'Promedio', 'Pendientes'], d.selecciones.map(x => `<tr><td>${esc(x.nombre)} (${esc(x.rama)})</td><td>${esc(x.deporte)}</td><td>${esc(x.estudiantes)}</td><td>${esc(x.promedio ?? '—')}</td><td>${esc(x.pendientes)}</td></tr>`), '')}</article>`;
}

// ---------- administración ----------
async function panelAdmin() {
  const [g, us, bi, pe] = await Promise.all([api('gestion.php'), api('admin.php?accion=usuarios'), api('admin.php?accion=bitacora'), api('admin.php?accion=personal')]);
  const cont = $('panel'); const sinAdmin = !us.ok;
  const usuarios = (us.usuarios || []).map(u => `<tr><td>${esc(u.nombre_usuario)}</td><td>${esc(u.nombre)}</td><td>${esc(ROL[u.rol])}</td><td>${u.activo ? badge('vigente').replace('vigente', 'activa') : badge('cancelado').replace('cancelado', 'desactivada')}${u.bloqueado_hasta && new Date(u.bloqueado_hasta) > new Date() ? ' ' + badge('rechazada').replace('rechazada', 'bloqueada') : ''}</td><td>${esc(u.ultimo_acceso ? String(u.ultimo_acceso).slice(0, 16) : 'nunca')}</td>
    <td class="acciones">${u.rol === 'admin' ? '' : `<button class="btn small light" data-act="${u.id_usuario}" data-val="${u.activo ? 0 : 1}">${u.activo ? 'Desactivar' : 'Activar'}</button><button class="btn small light" data-desb="${u.id_usuario}">Desbloquear</button>`}</td></tr>`);
  cont.innerHTML = (g.ok ? resumenHtml(g, false) : '') + `
    <article class="card full"><h2>Cuentas</h2>${sinAdmin ? `<div class="msg err">${esc(us.error)}</div>` : tabla(['Usuario', 'Nombre', 'Perfil', 'Estado', 'Último acceso', ''], usuarios, 'Sin cuentas.')}</article>
    <article class="card full"><h2>Crear cuenta de personal</h2>
      <form id="f-usuario" novalidate><div class="fields">
        <label class="field"><span>Persona</span><select name="id_personal" required><option value="">Elija…</option>${(pe.personal || []).map(p => `<option value="${esc(p.id_personal)}" data-rol="${p.tipo === 'GESTOR' ? 'gestor' : 'entrenador'}">${esc(p.nombre)} (${p.tipo === 'GESTOR' ? 'gestor' : 'entrenador'})</option>`).join('')}</select></label>
        <label class="field"><span>Usuario <small>minúsculas, 3 a 40</small></span><input name="usuario" maxlength="40" required></label>
        <label class="field span2"><span>Clave inicial <small>mínimo 10, letras y números</small></span><input name="clave" type="password" minlength="10" autocomplete="new-password" required></label></div>
        <div class="msg" id="msg-usuario" role="status" aria-live="polite"></div><p><button class="btn" type="submit">Crear cuenta</button></p></form></article>
    <article class="card"><h2>Cierre de semestre</h2><p class="muted">Abre la evaluación de beca de hoy para todos los estudiantes activos (se puede repetir el mismo día).</p>
      <button class="btn" id="btn-eval" type="button">Abrir evaluación de beca</button><div class="msg" id="msg-eval" role="status" aria-live="polite"></div></article>
    <article class="card"><h2>Accesos recientes</h2>${bi.ok ? tabla(['Fecha', 'Usuario', 'Evento'], bi.bitacora.slice(0, 10).map(b => `<tr><td>${esc(String(b.fecha).slice(0, 16))}</td><td>${esc(b.nombre_usuario)}</td><td>${esc(b.evento.replace('_', ' '))}</td></tr>`), 'Sin accesos.') : `<div class="msg err">${esc(bi.error)}</div>`}</article>`;
  const f = $('f-usuario');
  if (f) f.addEventListener('submit', async e => {
    e.preventDefault(); if (!f.reportValidity()) return;
    const op = f.id_personal.selectedOptions[0];
    const r = await api('admin.php', { accion: 'crear_usuario', rol: op.dataset.rol, id_personal: f.id_personal.value, usuario: f.usuario.value, clave: f.clave.value });
    if (r.ok) panelAdmin(); else aviso('msg-usuario', 'err', r.error);
  });
  cont.querySelectorAll('[data-act]').forEach(b => b.addEventListener('click', async () => { const r = await api('admin.php', { accion: 'activar', id_usuario: b.dataset.act, activo: b.dataset.val === '1' }); if (r.ok) panelAdmin(); else alert(r.error); }));
  cont.querySelectorAll('[data-desb]').forEach(b => b.addEventListener('click', async () => { const r = await api('admin.php', { accion: 'desbloquear', id_usuario: b.dataset.desb }); if (r.ok) panelAdmin(); else alert(r.error); }));
  const ev = $('btn-eval'); if (ev) ev.addEventListener('click', async () => { const r = await api('admin.php', { accion: 'evaluacion_beca' }); aviso('msg-eval', r.ok ? 'ok' : 'err', r.ok ? `Evaluación abierta: ${r.evaluadas} estudiante(s).` : r.error); });
}
iniciar();
