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

// ---------- utilidades de interfaz ----------
function toast(texto, tipo = 'ok') {
  const t = document.createElement('div'); t.className = 'toast ' + tipo; t.textContent = texto; t.setAttribute('role', 'status'); $('toasts').appendChild(t);
  setTimeout(() => t.classList.add('fuera'), 4200); setTimeout(() => t.remove(), 4800);
}
/** Cuadro de diálogo con campos. Devuelve un objeto con los valores o null si se cancela. campos: {name,label,type,options,hint,placeholder,valor} */
function dialogo({ titulo, texto = '', campos = [], ok = 'Aceptar', peligro = false }) {
  return new Promise(resolve => {
    const dlg = $('dlg'), f = $('dlg-form'); $('dlg-titulo').textContent = titulo; $('dlg-texto').textContent = texto; aviso('msg-dlg', '', '');
    $('dlg-campos').innerHTML = campos.map(c => `<label class="field"><span>${esc(c.label)}${c.hint ? ` <small>${esc(c.hint)}</small>` : ''}</span>${c.type === 'select'
      ? `<select name="${esc(c.name)}" required><option value="">Elija…</option>${c.options.map(([v, l]) => `<option value="${esc(v)}">${esc(l)}</option>`).join('')}</select>`
      : `<input name="${esc(c.name)}" type="${esc(c.type || 'text')}" value="${esc(c.valor || '')}" placeholder="${esc(c.placeholder || '')}" autocomplete="off" required>`}</label>`).join('');
    const b = $('dlg-ok'); b.textContent = ok; b.className = 'btn' + (peligro ? ' danger' : '');
    let listo = false; const cerrar = v => { if (listo) return; listo = true; dlg.close(); resolve(v); };
    f.onsubmit = e => { e.preventDefault(); if (!f.reportValidity()) return; cerrar(Object.fromEntries(new FormData(f))); };
    $('dlg-cancelar').onclick = () => cerrar(null); dlg.oncancel = () => cerrar(null);
    dlg.showModal(); const p = f.querySelector('input,select'); if (p) p.focus();
  });
}
/** Barra de pestañas del panel. lista: [{id,titulo,n}]. */
function pintarTabs(lista, activa, cambiar) {
  const nav = $('tabs'); nav.hidden = !lista.length;
  nav.innerHTML = lista.map(t => `<button class="tab${t.id === activa ? ' active' : ''}" data-t="${t.id}" role="tab" aria-selected="${t.id === activa}">${esc(t.titulo)}${t.n ? `<span class="count">${esc(t.n)}</span>` : ''}</button>`).join('');
  nav.querySelectorAll('[data-t]').forEach(b => b.addEventListener('click', () => cambiar(b.dataset.t)));
}
const vacio = (icono, titulo, texto) => `<article class="card full vacio"><div class="ico">${icono}</div><h2>${esc(titulo)}</h2><p class="muted">${esc(texto)}</p></article>`;
const metricas = t => [['Estudiantes activos', t.estudiantes], ['Solicitudes pendientes', t.solicitudes_pendientes], ['Justificantes vigentes', t.justificantes_vigentes], ['Documentos por vencer (30 días)', t.documentos_por_vencer]]
  .map(([n, v]) => `<article class="card stat"><span class="muted tiny">${n}</span><strong class="metric">${esc(v)}</strong></article>`).join('');
const pestana = {};            // pestaña activa por rol

// ---------- sesión ----------
async function iniciar() {
  const s = await api('sesion.php'); csrf = s.csrf || ''; usuario = s.autenticado ? s.usuario : null;
  api('salud.php').then(d => { $('estado-bd').textContent = d.ok ? 'Conectado a la base de datos' : 'Sin conexión con la base de datos'; });
  api('selecciones.php').then(d => { $('sel').innerHTML = '<option value="">Elija…</option>' + (d.selecciones || []).map(x => `<option value="${esc(x.id_seleccion)}">${esc(x.nombre)} (${esc(x.rama)})</option>`).join(''); });
  mostrar();
}
function mostrar() {
  $('publico').hidden = !!usuario; $('privado').hidden = !usuario; $('sesion-info').hidden = !usuario; $('logo').hidden = !!usuario;
  $('hoja').hidden = true; $('panel-clave').hidden = true; $('tabs').hidden = true; $('tabs').innerHTML = '';
  if (usuario) { $('quien').textContent = usuario.rol === 'admin' ? 'Administración' : `${usuario.nombre} · ${ROL[usuario.rol]}`; $('panel').innerHTML = '<div class="cargando card full">Cargando…</div>'; ({ estudiante: panelEstudiante, entrenador: panelEntrenador, gestor: panelGestor, admin: panelAdmin })[usuario.rol](); }
}
function irA(tab) {
  document.querySelectorAll('[data-tab]').forEach(x => { x.classList.toggle('active', x.dataset.tab === tab); x.setAttribute('aria-pressed', x.dataset.tab === tab); });
  $('tab-login').classList.toggle('active', tab === 'login'); $('tab-registro').classList.toggle('active', tab === 'registro');
}
document.querySelectorAll('[data-tab]').forEach(b => b.addEventListener('click', () => irA(b.dataset.tab)));
$('ir-registro').addEventListener('click', e => { e.preventDefault(); irA('registro'); });
document.querySelectorAll('.choice').forEach(c => c.addEventListener('click', () => {
  document.querySelectorAll('.choice').forEach(x => { x.classList.toggle('active', x === c); x.setAttribute('aria-checked', x === c); });
  $('f-registro').hidden = c.dataset.tipo !== 'estudiante'; $('f-entrenador').hidden = c.dataset.tipo !== 'entrenador';
}));
$('f-login').addEventListener('submit', async e => {
  e.preventDefault(); if (!e.target.reportValidity()) return;
  $('btn-login').disabled = true; aviso('msg-login', '', '');
  const d = await api('login.php', Object.fromEntries(new FormData(e.target)));
  $('btn-login').disabled = false;
  if (d.ok) { csrf = d.csrf; usuario = d.usuario; e.target.reset(); mostrar(); } else aviso('msg-login', d.pendiente ? 'info' : 'err', d.error || 'No se pudo iniciar sesión');
});
$('btn-salir').addEventListener('click', async () => { await api('logout.php', {}); const s = await api('sesion.php'); csrf = s.csrf; usuario = null; mostrar(); });
$('btn-clave').addEventListener('click', () => { $('panel-clave').hidden = !$('panel-clave').hidden; if (!$('panel-clave').hidden) $('panel-clave').scrollIntoView({ behavior: 'smooth' }); });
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
$('f-entrenador').addEventListener('submit', async e => {
  e.preventDefault(); if (!e.target.reportValidity()) return;
  $('btn-entrenador').disabled = true; aviso('msg-entrenador', '', '');
  const d = await api('registrar-entrenador.php', Object.fromEntries(new FormData(e.target)));
  $('btn-entrenador').disabled = false;
  if (d.ok) { aviso('msg-entrenador', 'ok', d.mensaje); e.target.reset(); } else aviso('msg-entrenador', 'err', d.error || 'No se pudo enviar la solicitud');
});

// ---------- justificante (se muestra y se imprime) ----------
async function verJustificante(id) {
  const d = await api('justificante.php?id=' + encodeURIComponent(id));
  if (!d.ok) return toast(d.error, 'err');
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
  const TDOC = { examen: 'Examen médico', receta: 'Receta', consulta: 'Consulta médica', constancia: 'Constancia', certificado: 'Certificado', otro: 'Otro' };
  const kb = n => n >= 1048576 ? (n / 1048576).toFixed(1) + ' MB' : Math.max(1, Math.round(n / 1024)) + ' KB';
  const docs = d.documentos.map(x => `<tr><td><strong>${esc(TDOC[x.tipo_documento] || x.tipo_documento)}</strong>${x.descripcion ? `<br><span class="muted tiny">${esc(x.descripcion)}</span>` : ''}</td>
    <td>${fecha(x.fecha_emision)}</td><td>${fecha(x.fecha_vencimiento)}</td><td>${badge(x.estado)}</td>
    <td class="acciones">${x.tiene_archivo ? `<a class="btn small" href="${API}documentos.php?id=${encodeURIComponent(x.num_oficio)}" target="_blank" rel="noopener">Ver (${kb(x.tamano_bytes)})</a><button class="btn small danger" data-eliminar-doc="${esc(x.num_oficio)}">Eliminar</button>` : '<span class="muted tiny">registro sin archivo</span>'}</td></tr>`);
  const tieneExamen = d.documentos.some(x => x.tipo_documento === 'examen');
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
    <article class="card full"><h2>Mis documentos médicos</h2>
      ${tabla(['Documento', 'Emisión', 'Vencimiento', 'Estado', ''], docs, 'Aún no has subido documentos médicos.')}
      <h3 class="subir">Subir un documento</h3>
      <form id="f-doc" class="form-row" novalidate>
        <select id="doc-tipo" aria-label="Tipo de documento" required>
          <option value="examen"${tieneExamen ? ' disabled' : ''}>Examen médico${tieneExamen ? ' (ya subido)' : ' (solo uno)'}</option>
          <option value="receta"${tieneExamen ? ' selected' : ''}>Receta médica</option><option value="consulta">Consulta médica</option></select>
        <label class="field inline"><span class="tiny muted">Fecha del documento</span><input id="doc-fecha" type="date" required max="${new Date().toISOString().slice(0, 10)}"></label>
        <input id="doc-desc" placeholder="Descripción (médico, motivo…)" aria-label="Descripción" maxlength="120">
        <input id="doc-archivo" type="file" accept="application/pdf,.pdf" aria-label="Archivo" required>
        <button class="btn" id="btn-doc" type="submit">Subir</button></form>
      <div class="msg" id="msg-doc" role="status" aria-live="polite"></div>
      <div class="note">Solo archivos PDF de hasta 3 MB. Solo puedes tener <strong>un examen médico</strong>; recetas y consultas puedes subir las que necesites. Solo tú ves tus archivos.</div></article>`;
  $('f-doc').addEventListener('submit', async ev => {
    ev.preventDefault(); const arch = $('doc-archivo').files[0];
    if (!$('doc-fecha').value) return aviso('msg-doc', 'err', 'Indica la fecha del documento');
    if (!arch) return aviso('msg-doc', 'err', 'Selecciona un archivo');
    if (!/\.pdf$/i.test(arch.name) && arch.type !== 'application/pdf') return aviso('msg-doc', 'err', 'Solo se aceptan archivos PDF');
    if (arch.size > 3 * 1048576) return aviso('msg-doc', 'err', 'El archivo pesa más de 3 MB');
    const fd = new FormData(); fd.append('tipo', $('doc-tipo').value); fd.append('fecha_emision', $('doc-fecha').value); fd.append('descripcion', $('doc-desc').value); fd.append('archivo', arch);
    $('btn-doc').disabled = true; aviso('msg-doc', 'info', 'Subiendo…');
    let r; try { const resp = await fetch(API + 'documentos.php', { method: 'POST', headers: { 'X-CSRF': csrf }, body: fd, credentials: 'same-origin' }); r = await resp.json(); r.status = resp.status; }
    catch { r = { ok: false, error: 'No hay conexión con el servidor' }; }
    if (r.status === 401) { usuario = null; return mostrar(); }
    if (r.ok) { await panelEstudiante(); toast('Documento subido'); } else { aviso('msg-doc', 'err', r.error || 'No se pudo subir el documento'); $('btn-doc').disabled = false; }
  });
  cont.querySelectorAll('[data-eliminar-doc]').forEach(b => b.addEventListener('click', async () => {
    if (!confirm('¿Eliminar este documento? Esta acción no se puede deshacer.')) return;
    const r = await api('documentos.php?eliminar=1', { num_oficio: b.dataset.eliminarDoc }); if (r.ok) { await panelEstudiante(); toast('Documento eliminado'); } else toast(r.error, 'err');
  }));
  $('f-solicitud').addEventListener('submit', async ev => {
    ev.preventDefault(); if (!$('sol-act').value || !$('sol-motivo').value.trim()) return aviso('msg-sol', 'err', 'Elige una actividad y escribe el motivo');
    $('btn-sol').disabled = true;
    const r = await api('solicitar.php', { num_actividad: $('sol-act').value, motivo: $('sol-motivo').value });
    if (r.ok) { await panelEstudiante(); aviso('msg-sol', 'ok', `Solicitud ${r.folio} enviada (${r.estado}).`); } else { aviso('msg-sol', 'err', r.error); $('btn-sol').disabled = false; }
  });
  cont.querySelectorAll('[data-cancelar]').forEach(b => b.addEventListener('click', async () => {
    if (!confirm('¿Cancelar esta solicitud?')) return;
    const r = await api('cancelar.php', { id_solicitud: b.dataset.cancelar }); if (r.ok) panelEstudiante(); else toast(r.error, 'err');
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
    if (r.ok) { toast(r.estado === 'autorizada' ? 'Solicitud autorizada.' : r.estado === 'rechazada' ? 'Solicitud rechazada.' : 'Firma registrada.'); recargar(); } else { toast(r.error, 'err'); b.disabled = false; }
  }));
}

// ---------- actividades (entrenador de la selección, gestor y administrador) ----------
function htmlActividades(sels) {
  if (!sels.length) return vacio('📅', 'Aún no hay una selección', 'Cuando el administrador te asigne una selección podrás programar sus actividades aquí.');
  const hoy = new Date(Date.now() - new Date().getTimezoneOffset() * 60000).toISOString().slice(0, 10);
  return `<article class="card full"><h2>Programar una actividad</h2><p class="muted">Los estudiantes de la selección verán la actividad para pedir su justificante.</p>
    <form id="f-act" novalidate><div class="fields">
      <label class="field span2"><span>Selección</span><select name="id_seleccion" required>${sels.map(s => `<option value="${esc(s.id_seleccion)}">${esc(s.nombre)} (${esc(s.rama)})</option>`).join('')}</select></label>
      <label class="field"><span>Tipo</span><select name="tipo_actividad" required>${Object.entries(TIPO).map(([v, l]) => `<option value="${v}">${l}</option>`).join('')}</select></label>
      <label class="field"><span>Lugar</span><input name="lugar" maxlength="100" required placeholder="Cancha, gimnasio, alberca…"></label>
      <label class="field"><span>Fecha</span><input name="fecha" type="date" min="${hoy}" required></label>
      <label class="field"><span>Inicio</span><input name="hora_inicio" type="time" required></label>
      <label class="field"><span>Fin</span><input name="hora_fin" type="time" required></label></div>
      <div class="msg" id="msg-act" role="status" aria-live="polite"></div><p><button class="btn" type="submit">Programar actividad</button></p></form></article>
    <article class="card full"><h2>Próximas actividades</h2><div id="lista-act" class="cargando">Cargando…</div></article>`;
}
function enlazarActividades() {
  const f = $('f-act'); if (!f) return;
  const cargar = async () => {
    const r = await api('actividades.php?id_seleccion=' + encodeURIComponent(f.id_seleccion.value));
    $('lista-act').className = ''; $('lista-act').innerHTML = r.ok ? tabla(['Fecha', 'Horario', 'Tipo', 'Lugar'], r.actividades.map(a => `<tr><td>${fecha(a.fecha)}</td><td>${hora(a.hora_inicio)} – ${hora(a.hora_fin)}</td><td>${esc(TIPO[a.tipo_actividad] || a.tipo_actividad)}</td><td>${esc(a.lugar)}</td></tr>`), 'No hay actividades próximas.') : `<div class="msg err">${esc(r.error)}</div>`;
  };
  f.id_seleccion.addEventListener('change', cargar);
  f.addEventListener('submit', async e => {
    e.preventDefault(); if (!f.reportValidity()) return; aviso('msg-act', '', '');
    const r = await api('actividades.php', Object.fromEntries(new FormData(f)));
    if (r.ok) { toast('Actividad programada.'); ['lugar', 'fecha', 'hora_inicio', 'hora_fin'].forEach(k => f[k].value = ''); cargar(); } else aviso('msg-act', 'err', r.error);
  });
  cargar();
}
function pintarVista(html, enlazar) { $('panel').innerHTML = html; if (enlazar) enlazar($('panel')); }

// ---------- entrenador ----------
async function panelEntrenador() {
  const d = await api('entrenador.php');
  if (!d.ok) { $('panel').innerHTML = `<article class="card full"><div class="msg err">${esc(d.error)}</div></article>`; return; }
  const activa = pestana.entrenador || 'solicitudes';
  pintarTabs([{ id: 'solicitudes', titulo: 'Solicitudes', n: d.por_revisar.length }, { id: 'plantilla', titulo: 'Mi selección' }, { id: 'actividades', titulo: 'Actividades' }], activa, t => { pestana.entrenador = t; panelEntrenador(); });
  const cab = `<article class="card full banda"><div><span class="muted tiny">Tu selección</span><h2>${d.selecciones.map(s => esc(s.nombre) + ' (' + esc(s.rama) + ')').join(' · ') || 'Sin selección asignada'}</h2></div><span class="badge">${d.plantilla.length} integrante(s)</span></article>`;
  if (!d.selecciones.length && activa !== 'actividades') return pintarVista(vacio('⏳', 'Aún no tienes una selección', 'El administrador te asignará una selección. Cuando lo haga, aquí verás tu plantilla y las solicitudes de tus estudiantes.'));
  if (activa === 'plantilla') return pintarVista(cab + `<article class="card full"><h2>Plantilla</h2>${tabla(['Boleta', 'Nombre', 'Carrera', 'Promedio', 'Adeudos'], d.plantilla.map(x => `<tr><td>${esc(x.boleta)}</td><td>${esc(x.nombre)}</td><td>${esc(x.carrera)}</td><td>${esc(x.promedio)}</td><td>${esc(x.adeudos)}</td></tr>`), 'Aún no hay estudiantes en tu selección.')}</article>`);
  if (activa === 'actividades') return pintarVista(htmlActividades(d.selecciones), enlazarActividades);
  pintarVista(cab + `<article class="card full"><h2>Solicitudes por revisar</h2>${tabla(['Folio', 'Estudiante', 'Actividad', 'Motivo', 'Resolver'], d.por_revisar.map(x => `<tr><td>${esc(x.id_solicitud)}</td><td>${esc(x.estudiante)}<br><span class="muted tiny">${esc(x.boleta)}</span></td><td>${esc(TIPO[x.tipo_actividad] || x.tipo_actividad)} · ${fecha(x.fecha)}</td><td>${esc(x.motivo)}</td><td>${botonesFirma(x.id_solicitud)}</td></tr>`), 'No hay solicitudes pendientes de tu revisión.')}</article>
    <article class="card full"><h2>Mis últimas firmas</h2>${tabla(['Folio', 'Boleta', 'Actividad', 'Mi firma', 'Estado'], d.resueltas.map(x => `<tr><td>${esc(x.id_solicitud)}</td><td>${esc(x.boleta)}</td><td>${esc(TIPO[x.tipo_actividad] || x.tipo_actividad)} · ${fecha(x.fecha)}</td><td>${badge(x.mi_firma)}</td><td>${badge(x.estado)}</td></tr>`), 'Aún no has firmado solicitudes.')}</article>`, c => enlazarFirmas(c, panelEntrenador));
}

// ---------- vistas compartidas por gestor y administrador ----------
const filaEmitido = x => `<tr><td>J-${String(x.id_justificante).padStart(5, '0')}</td><td>${esc(x.id_solicitud)}</td><td>${esc(x.boleta)}</td><td>${esc(TIPO[x.tipo_actividad] || x.tipo_actividad)} · ${fecha(x.fecha)}</td><td>${fecha(x.fecha_emision)}</td><td>${fecha(x.fecha_caducidad)}</td><td>${badge(x.estado)}</td><td><button class="btn small" onclick="verJustificante(${x.id_justificante})">Ver</button></td></tr>`;
const htmlEmitidos = g => `<article class="card full"><h2>Justificantes emitidos (últimos 15)</h2>${tabla(['Folio', 'Solicitud', 'Boleta', 'Actividad', 'Emisión', 'Caduca', 'Estado', ''], g.emitidos.map(filaEmitido), 'Aún no se han emitido justificantes.')}</article>`;
const htmlPorSeleccion = g => `<article class="card full"><h2>Por selección</h2>${tabla(['Selección', 'Deporte', 'Estudiantes', 'Promedio', 'Pendientes'], g.selecciones.map(x => `<tr><td>${esc(x.nombre)} (${esc(x.rama)})</td><td>${esc(x.deporte)}</td><td>${esc(x.estudiantes)}</td><td>${esc(x.promedio ?? '—')}</td><td>${esc(x.pendientes)}</td></tr>`), 'Aún no hay selecciones.')}</article>`;
const htmlPorValidar = g => `<article class="card full"><h2>Solicitudes por validar</h2><p class="muted">El entrenador ya autorizó; falta tu validación para emitir el justificante.</p>${tabla(['Folio', 'Estudiante', 'Actividad', 'Motivo', 'Resolver'], g.por_validar.map(x => `<tr><td>${esc(x.id_solicitud)}</td><td>${esc(x.estudiante)}<br><span class="muted tiny">${esc(x.boleta)}</span></td><td>${esc(TIPO[x.tipo_actividad] || x.tipo_actividad)} · ${fecha(x.fecha)}</td><td>${esc(x.motivo)}${x.obs_entrenador ? `<br><span class="muted tiny">Entrenador: ${esc(x.obs_entrenador)}</span>` : ''}</td><td>${botonesFirma(x.id_solicitud)}</td></tr>`), 'No hay solicitudes por validar.')}</article>`;

// ---------- gestor ----------
async function panelGestor() {
  const g = await api('gestion.php');
  if (!g.ok) { $('panel').innerHTML = `<article class="card full"><div class="msg err">${esc(g.error)}</div></article>`; return; }
  const activa = pestana.gestor || 'validar';
  pintarTabs([{ id: 'validar', titulo: 'Por validar', n: g.por_validar.length }, { id: 'emitidos', titulo: 'Justificantes' }, { id: 'selecciones', titulo: 'Selecciones' }, { id: 'actividades', titulo: 'Actividades' }], activa, t => { pestana.gestor = t; panelGestor(); });
  if (activa === 'emitidos') return pintarVista(htmlEmitidos(g));
  if (activa === 'selecciones') return pintarVista(htmlPorSeleccion(g));
  if (activa === 'actividades') return pintarVista(htmlActividades(g.selecciones), enlazarActividades);
  pintarVista(metricas(g.totales) + htmlPorValidar(g), c => enlazarFirmas(c, panelGestor));
}

// ---------- administración ----------
async function panelAdmin() {
  const [g, us, ca, bi] = await Promise.all([api('gestion.php'), api('admin.php?accion=usuarios'), api('admin.php?accion=catalogos'), api('admin.php?accion=bitacora')]);
  if (!g.ok || !us.ok) { $('panel').innerHTML = `<article class="card full"><div class="msg err">${esc(g.error || us.error)}</div></article>`; return; }
  const pend = us.usuarios.filter(u => u.estado === 'pendiente');
  const activa = pestana.admin || 'resumen';
  pintarTabs([{ id: 'resumen', titulo: 'Resumen' }, { id: 'cuentas', titulo: 'Cuentas', n: pend.length }, { id: 'personal', titulo: 'Nuevo personal' }, { id: 'catalogo', titulo: 'Deportes y selecciones' }, { id: 'actividades', titulo: 'Actividades' }, { id: 'sistema', titulo: 'Sistema' }], activa, t => { pestana.admin = t; panelAdmin(); });
  const recargar = () => panelAdmin();
  const accion = async (cuerpo, ok) => { const r = await api('admin.php', cuerpo); if (r.ok) { toast(ok); recargar(); } else toast(r.error, 'err'); return r; };
  if (activa === 'resumen') return pintarVista(metricas(g.totales) + htmlPorValidar(g) + htmlPorSeleccion(g) + htmlEmitidos(g), c => enlazarFirmas(c, panelAdmin));
  if (activa === 'actividades') return pintarVista(htmlActividades(g.selecciones), enlazarActividades);

  if (activa === 'cuentas') {
    const estado = u => u.estado === 'pendiente' ? badge('pendiente') : (u.activo ? '<span class="badge">activa</span>' : '<span class="badge danger">desactivada</span>') + (u.bloqueado_hasta && new Date(u.bloqueado_hasta) > new Date() ? ' <span class="badge danger">bloqueada</span>' : '');
    const filas = us.usuarios.filter(u => u.estado !== 'pendiente').map(u => `<tr><td>${esc(u.nombre_usuario)}</td><td>${esc(u.nombre)}</td><td>${esc(ROL[u.rol])}</td><td>${estado(u)}</td><td>${esc(u.ultimo_acceso ? String(u.ultimo_acceso).slice(0, 16) : 'nunca')}</td>
      <td class="acciones">${u.rol === 'admin' ? '' : `<button class="btn small light" data-act="${u.id_usuario}" data-val="${u.activo ? 0 : 1}">${u.activo ? 'Desactivar' : 'Activar'}</button><button class="btn small light" data-desb="${u.id_usuario}">Desbloquear</button>`}<button class="btn small light" data-clave="${u.id_usuario}" data-nom="${esc(u.nombre_usuario)}">Nueva clave</button></td></tr>`);
    const tarjetas = pend.map(u => `<div class="pendiente"><div><strong>${esc(u.nombre)}</strong><br><span class="muted tiny">${esc(u.nombre_usuario)} · tel. ${esc(u.telefono || '—')}${u.certificacion ? ' · ' + esc(u.certificacion) : ''}</span></div>
      <div class="acciones"><button class="btn small" data-aprobar="${u.id_usuario}">Aprobar</button><button class="btn small danger" data-rechazar="${u.id_usuario}" data-nom="${esc(u.nombre)}">Rechazar</button></div></div>`).join('');
    pintarVista(`<article class="card full"><h2>Solicitudes de entrenador por aprobar ${pend.length ? `<span class="badge warn">${pend.length}</span>` : ''}</h2>
      ${pend.length ? `<p class="muted">Estas personas se registraron como entrenador. No pueden entrar hasta que apruebes su cuenta; después asígnales una selección en «Deportes y selecciones».</p>${tarjetas}` : '<p class="empty">No hay solicitudes pendientes.</p>'}</article>
      <article class="card full"><h2>Cuentas</h2>${tabla(['Usuario', 'Nombre', 'Perfil', 'Estado', 'Último acceso', ''], filas, 'Sin cuentas.')}</article>`, c => {
      c.querySelectorAll('[data-aprobar]').forEach(b => b.addEventListener('click', () => accion({ accion: 'resolver_cuenta', id_usuario: b.dataset.aprobar, aprobar: true }, 'Cuenta aprobada. Ya puede iniciar sesión.')));
      c.querySelectorAll('[data-rechazar]').forEach(b => b.addEventListener('click', async () => { if (await dialogo({ titulo: 'Rechazar solicitud', texto: `Se eliminará la solicitud de ${b.dataset.nom}. Podrá volver a registrarse.`, ok: 'Rechazar', peligro: true })) accion({ accion: 'resolver_cuenta', id_usuario: b.dataset.rechazar, aprobar: false }, 'Solicitud rechazada.'); }));
      c.querySelectorAll('[data-act]').forEach(b => b.addEventListener('click', () => accion({ accion: 'activar', id_usuario: b.dataset.act, activo: b.dataset.val === '1' }, b.dataset.val === '1' ? 'Cuenta activada.' : 'Cuenta desactivada.')));
      c.querySelectorAll('[data-desb]').forEach(b => b.addEventListener('click', () => accion({ accion: 'desbloquear', id_usuario: b.dataset.desb }, 'Cuenta desbloqueada.')));
      c.querySelectorAll('[data-clave]').forEach(b => b.addEventListener('click', async () => {
        const v = await dialogo({ titulo: 'Nueva clave', texto: `Define una clave nueva para ${b.dataset.nom}. Se desbloquea la cuenta.`, campos: [{ name: 'clave', label: 'Clave nueva', hint: 'mínimo 10, letras y números', type: 'password' }], ok: 'Guardar clave' });
        if (v) { const r = await api('admin.php', { accion: 'restablecer_clave', id_usuario: b.dataset.clave, clave: v.clave }); toast(r.ok ? 'Clave restablecida.' : r.error, r.ok ? 'ok' : 'err'); }
      }));
    });
    return;
  }

  if (activa === 'personal') {
    pintarVista(`<article class="card full narrow"><h2>Crear cuenta de personal</h2><p class="muted">Registra a una persona nueva y su cuenta en un solo paso. Entrará con su correo.</p>
      <form id="f-personal" novalidate><div class="fields">
        <label class="field span2"><span>Perfil</span><select name="tipo" id="p-tipo" required><option value="ENTRENADOR">Entrenador</option><option value="GESTOR">Gestor deportivo</option></select></label>
        <label class="field span2"><span>Nombre completo</span><input name="nombre" maxlength="120" required></label>
        <label class="field"><span>Correo <small>será su usuario</small></span><input name="correo" type="email" maxlength="100" required></label>
        <label class="field"><span>Teléfono <small>10 a 15 dígitos</small></span><input name="telefono" type="tel" inputmode="numeric" pattern="[0-9]{10,15}" maxlength="15" required></label>
        <label class="field span2"><span id="p-detalle-l">Certificación <small>opcional</small></span><input name="detalle" maxlength="100"></label>
        <label class="field span2"><span>Clave inicial <small>mínimo 10, letras y números; la persona puede cambiarla al entrar</small></span><input name="clave" type="password" minlength="10" autocomplete="new-password" required></label></div>
        <div class="msg" id="msg-personal" role="status" aria-live="polite"></div><p><button class="btn" type="submit">Crear cuenta</button></p></form></article>`, c => {
      const f = $('f-personal'); $('p-tipo').addEventListener('change', () => { $('p-detalle-l').innerHTML = $('p-tipo').value === 'GESTOR' ? 'Cargo <small>opcional</small>' : 'Certificación <small>opcional</small>'; });
      f.addEventListener('submit', async e => {
        e.preventDefault(); if (!f.reportValidity()) return;
        const r = await api('admin.php', { accion: 'crear_personal', ...Object.fromEntries(new FormData(f)) });
        if (r.ok) { toast('Cuenta creada. Ya puede iniciar sesión con su correo.'); f.reset(); aviso('msg-personal', '', ''); } else aviso('msg-personal', 'err', r.error);
      });
    });
    return;
  }

  if (activa === 'catalogo') {
    if (!ca.ok) return pintarVista(`<article class="card full"><div class="msg err">${esc(ca.error)}</div></article>`);
    const libres = ca.entrenadores.filter(e => !e.id_seleccion);
    const filas = ca.selecciones.map(s => `<tr><td>${esc(s.nombre)} (${esc(s.rama)})</td><td>${esc(s.deporte)}</td><td>${esc(s.entrenador)}<br><span class="muted tiny">${esc(s.correo_entrenador)}</span></td><td>${esc(s.estudiantes)}</td><td>${s.estado === 'activa' ? '<span class="badge">activa</span>' : '<span class="badge danger">inactiva</span>'}</td>
      <td class="acciones"><button class="btn small light" data-asignar="${s.id_seleccion}" data-nom="${esc(s.nombre)} (${esc(s.rama)})">Cambiar entrenador</button><button class="btn small light" data-estado="${s.id_seleccion}" data-val="${s.estado === 'activa' ? 'inactiva' : 'activa'}">${s.estado === 'activa' ? 'Desactivar' : 'Activar'}</button></td></tr>`);
    pintarVista(`<article class="card"><h2>Nuevo deporte</h2><form id="f-deporte" novalidate><div class="fields one">
        <label class="field"><span>Nombre</span><input name="nombre" maxlength="60" required></label>
        <label class="field"><span>Descripción <small>opcional</small></span><input name="descripcion" maxlength="250"></label></div>
        <div class="msg" id="msg-deporte" role="status"></div><p><button class="btn" type="submit">Crear deporte</button></p></form></article>
      <article class="card"><h2>Nueva selección</h2>${libres.length && ca.deportes.length ? `<form id="f-seleccion" novalidate><div class="fields one">
        <label class="field"><span>Nombre</span><input name="nombre" maxlength="80" required placeholder="Ej. Voleibol ESCOM"></label>
        <label class="field"><span>Rama</span><select name="rama" required><option value="">Elija…</option><option value="varonil">Varonil</option><option value="femenil">Femenil</option></select></label>
        <label class="field"><span>Deporte</span><select name="id_deporte" required><option value="">Elija…</option>${ca.deportes.map(d => `<option value="${esc(d.id_deporte)}">${esc(d.nombre)}</option>`).join('')}</select></label>
        <label class="field"><span>Entrenador <small>sin selección asignada</small></span><select name="id_entrenador" required><option value="">Elija…</option>${libres.map(e => `<option value="${esc(e.id_personal)}">${esc(e.nombre)}</option>`).join('')}</select></label></div>
        <div class="msg" id="msg-seleccion" role="status"></div><p><button class="btn" type="submit">Crear selección</button></p></form>` : '<p class="empty">Para crear una selección necesitas un deporte y un entrenador activo sin selección. Aprueba o crea entrenadores en «Cuentas» y «Nuevo personal».</p>'}</article>
      <article class="card full"><h2>Selecciones</h2>${tabla(['Selección', 'Deporte', 'Entrenador', 'Estudiantes', 'Estado', ''], filas, 'Aún no hay selecciones.')}</article>`, c => {
      const enviar = (id, accionNombre, msg, ok) => { const f = $(id); if (f) f.addEventListener('submit', async e => { e.preventDefault(); if (!f.reportValidity()) return; const r = await api('admin.php', { accion: accionNombre, ...Object.fromEntries(new FormData(f)) }); if (r.ok) { toast(ok); recargar(); } else aviso(msg, 'err', r.error); }); };
      enviar('f-deporte', 'crear_deporte', 'msg-deporte', 'Deporte creado.'); enviar('f-seleccion', 'crear_seleccion', 'msg-seleccion', 'Selección creada.');
      c.querySelectorAll('[data-asignar]').forEach(b => b.addEventListener('click', async () => {
        if (!libres.length) return toast('No hay entrenadores activos sin selección. Aprueba o crea uno primero.', 'err');
        const v = await dialogo({ titulo: 'Cambiar entrenador', texto: b.dataset.nom, campos: [{ name: 'id_entrenador', label: 'Nuevo entrenador', type: 'select', options: libres.map(e => [e.id_personal, e.nombre]) }], ok: 'Asignar' });
        if (v) { const r = await api('admin.php', { accion: 'asignar_entrenador', id_seleccion: b.dataset.asignar, id_entrenador: v.id_entrenador }); if (r.ok) { toast('Entrenador asignado.'); recargar(); } else toast(r.error, 'err'); }
      }));
      c.querySelectorAll('[data-estado]').forEach(b => b.addEventListener('click', () => accion({ accion: 'estado_seleccion', id_seleccion: b.dataset.estado, estado: b.dataset.val }, 'Estado actualizado.')));
    });
    return;
  }

  // sistema: cierre de semestre y bitácora
  pintarVista(`<article class="card"><h2>Cierre de semestre</h2><p class="muted">Abre la evaluación de beca de hoy para todos los estudiantes activos (se puede repetir el mismo día).</p>
      <button class="btn" id="btn-eval" type="button">Abrir evaluación de beca</button></article>
    <article class="card"><h2>Seguridad</h2><p class="muted">Las claves se guardan cifradas (bcrypt). Cinco intentos fallidos bloquean la cuenta 15 minutos; desde «Cuentas» puedes desbloquearla o definir una clave nueva.</p></article>
    <article class="card full"><h2>Accesos recientes</h2>${bi.ok ? tabla(['Fecha', 'Usuario', 'Evento'], bi.bitacora.map(b => `<tr><td>${esc(String(b.fecha).slice(0, 16))}</td><td>${esc(b.nombre_usuario)}</td><td>${esc(b.evento.replace(/_/g, ' '))}</td></tr>`), 'Sin accesos.') : `<div class="msg err">${esc(bi.error)}</div>`}</article>`, c => {
    $('btn-eval').addEventListener('click', async () => { const r = await api('admin.php', { accion: 'evaluacion_beca' }); toast(r.ok ? `Evaluación abierta: ${r.evaluadas} estudiante(s).` : r.error, r.ok ? 'ok' : 'err'); });
  });
}
iniciar();
