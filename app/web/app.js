// Interfaz del portal. Todo lo que se muestra viene de la base de datos a traves de /api/*.php.
const API = (window.API_BASE || 'api/');
const $ = id => document.getElementById(id);
const esc = v => String(v ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const fecha = s => { if (!s) return ''; const [y, m, d] = String(s).slice(0, 10).split('-'); return `${d}/${m}/${y}`; };
const hora = s => String(s || '').slice(0, 5);
const TIPO = { entrenamiento: 'Entrenamiento', partido: 'Partido', competencia: 'Competencia', otro: 'Otra actividad' };

async function api(ruta, opciones) {
  const r = await fetch(API + ruta, opciones);
  let d; try { d = await r.json(); } catch { d = { ok: false, error: 'Respuesta inesperada del servidor' }; }
  if (!r.ok && d.ok !== false) d.ok = false;
  return d;
}
function aviso(id, tipo, texto) { const m = $(id); m.className = 'msg' + (tipo ? ' ' + tipo : ''); m.textContent = texto || ''; }
const badgeEstado = e => ({ vigente: '', 'por vencer': ' warn', vencido: ' danger', autorizada: '', pendiente: ' warn', rechazada: ' danger' }[e] ?? '');

// ---- perfiles ----
document.querySelectorAll('.role').forEach(b => b.addEventListener('click', () => {
  document.querySelectorAll('.role').forEach(x => { x.classList.toggle('active', x === b); x.setAttribute('aria-pressed', x === b); });
  document.querySelectorAll('.section').forEach(s => s.classList.toggle('active', s.id === b.dataset.role));
  if (b.dataset.role === 'administrativo') cargarResumen();
}));

// ---- estado de la base y catalogo ----
api('salud.php').then(d => { $('estado-bd').textContent = d.ok ? 'Conectado a la base de datos' : 'Sin conexión con la base de datos'; });
api('selecciones.php').then(d => {
  const op = '<option value="">Elija…</option>' + (d.selecciones || []).map(x => `<option value="${esc(x.id_seleccion)}">${esc(x.nombre)} (${esc(x.rama)})</option>`).join('');
  $('sel').innerHTML = op; $('sel-entrenador').innerHTML = op;
}).catch(() => { $('sel').innerHTML = '<option value="">No se pudo cargar el catálogo</option>'; });

// ---- registro (INSERT en la base) ----
$('f-registro').addEventListener('submit', async e => {
  e.preventDefault();
  if (!e.target.reportValidity()) return;
  $('btn-registro').disabled = true; aviso('msg-registro', '', '');
  try {
    const datos = Object.fromEntries(new FormData(e.target));
    const d = await api('registrar.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(datos) });
    if (d.ok) {
      aviso('msg-registro', 'ok', `Registro guardado: boleta ${d.boleta}. Ya puedes consultar tu perfil.`);
      $('boleta-perfil').value = d.boleta; e.target.reset(); verPerfil(d.boleta);
    } else aviso('msg-registro', 'err', d.error || 'No se pudo registrar');
  } catch { aviso('msg-registro', 'err', 'No hay conexión con el servidor'); }
  finally { $('btn-registro').disabled = false; }
});

// ---- perfil (SELECT) y solicitud de justificante (INSERT) ----
$('f-perfil').addEventListener('submit', e => { e.preventDefault(); if (e.target.reportValidity()) verPerfil($('boleta-perfil').value.trim()); });
async function verPerfil(boleta) {
  aviso('msg-perfil', '', ''); const cont = $('perfil');
  const d = await api('perfil.php?boleta=' + encodeURIComponent(boleta)).catch(() => ({ ok: false, error: 'No hay conexión con el servidor' }));
  if (!d.ok) { cont.hidden = true; aviso('msg-perfil', 'err', d.error); return; }
  const e = d.estudiante;
  const docs = d.documentos.length ? d.documentos.map(x => `<tr><td>${esc(x.tipo_documento)}</td><td>${fecha(x.fecha_emision)}</td><td>${fecha(x.fecha_vencimiento)}</td><td><span class="badge${badgeEstado(x.estado)}">${esc(x.estado)}</span></td></tr>`).join('') : '<tr><td colspan="4" class="empty">Aún no hay documentos médicos registrados.</td></tr>';
  const sols = d.solicitudes.length ? d.solicitudes.map(x => `<tr><td>${esc(x.id_solicitud)}</td><td>${esc(TIPO[x.tipo_actividad] || x.tipo_actividad)} · ${fecha(x.fecha)}</td><td><span class="badge${badgeEstado(x.estado)}">${esc(x.estado)}</span></td></tr>`).join('') : '<tr><td colspan="3" class="empty">Aún no tienes solicitudes.</td></tr>';
  const acts = d.actividades.length ? d.actividades.map(a => `<p><strong>${esc(TIPO[a.tipo_actividad] || a.tipo_actividad)}</strong><br><span class="muted tiny">${fecha(a.fecha)} · ${hora(a.hora_inicio)}–${hora(a.hora_fin)} · ${esc(a.lugar)}</span></p>`).join('<hr style="border:0;border-top:1px solid var(--line)">') : '<p class="empty">No hay actividades próximas.</p>';
  const opciones = d.actividades.map(a => `<option value="${esc(a.num_actividad)}">${esc(TIPO[a.tipo_actividad] || a.tipo_actividad)} · ${fecha(a.fecha)}</option>`).join('');
  cont.innerHTML = `
    <article class="card"><h2>Mis datos</h2><div class="data">
      <div><span class="muted tiny">Nombre</span><strong>${esc([e.nombre, e.apellido_paterno, e.apellido_materno].filter(Boolean).join(' '))}</strong></div>
      <div><span class="muted tiny">Boleta</span><strong>${esc(e.boleta)}</strong></div>
      <div><span class="muted tiny">Carrera</span><strong>${esc(e.carrera)}</strong></div>
      <div><span class="muted tiny">Teléfono</span><strong>${esc(e.telefono)}</strong></div>
      <div><span class="muted tiny">Contactos de emergencia</span><strong>${esc(e.contactos)} registrado(s)</strong></div>
      <div><span class="muted tiny">Registro</span><strong>${fecha(e.fecha_registro)}</strong></div></div></article>
    <article class="card"><h2>Mi situación académica y deportiva</h2><div class="data">
      <div><span class="muted tiny">Promedio</span><strong class="metric">${esc(e.promedio)}</strong></div>
      <div><span class="muted tiny">Materias adeudadas</span><strong class="metric">${esc(e.adeudos)}</strong></div>
      <div><span class="muted tiny">Selección</span><strong>${esc(e.seleccion)} (${esc(e.rama)})</strong></div>
      <div><span class="muted tiny">Entrenador</span><strong>${esc(e.entrenador)}</strong></div></div>
      <p><span class="badge${e.elegible_beca ? '' : ' warn'}">${e.elegible_beca ? 'Elegible para evaluación de beca' : 'No elegible por ahora'}</span></p>
      <p class="tiny muted">La elegibilidad es académica (promedio ≥ 6 y máximo 1 adeudo) y no garantiza el otorgamiento de una beca.</p></article>
    <article class="card full"><h2>Mis documentos médicos</h2><div class="scroll"><table><thead><tr><th>Documento</th><th>Emisión</th><th>Vencimiento</th><th>Estado</th></tr></thead><tbody>${docs}</tbody></table></div></article>
    <article class="card"><h2>Próximas actividades</h2>${acts}</article>
    <article class="card"><h2>Solicitar justificante</h2>
      <p class="muted">Selecciona una actividad y registra el motivo de tu ausencia académica.</p>
      <form id="f-solicitud" class="form-row" novalidate>
        <select id="sol-act" aria-label="Actividad" required>${opciones || '<option value="">Sin actividades próximas</option>'}</select>
        <input id="sol-motivo" placeholder="Motivo de la solicitud" aria-label="Motivo" maxlength="250" required>
        <button class="btn" id="btn-sol" type="submit"${opciones ? '' : ' disabled'}>Enviar solicitud</button>
      </form>
      <div class="msg" id="msg-sol" role="status" aria-live="polite"></div>
      <div class="note">Flujo: revisión del entrenador → validación administrativa → generación del justificante.</div></article>
    <article class="card full"><h2>Mis solicitudes</h2><div class="scroll"><table><thead><tr><th>Folio</th><th>Actividad</th><th>Estado</th></tr></thead><tbody>${sols}</tbody></table></div></article>`;
  cont.hidden = false;
  const fs = $('f-solicitud');
  if (fs) fs.addEventListener('submit', async ev => {
    ev.preventDefault(); if (!$('sol-act').value || !$('sol-motivo').value.trim()) return aviso('msg-sol', 'err', 'Elige una actividad y escribe el motivo');
    $('btn-sol').disabled = true;
    const r = await api('solicitar.php', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ boleta: e.boleta, num_actividad: $('sol-act').value, motivo: $('sol-motivo').value }) }).catch(() => ({ ok: false, error: 'No hay conexión con el servidor' }));
    if (r.ok) verPerfil(e.boleta).then(() => aviso('msg-sol', 'ok', `Solicitud ${r.folio} enviada (${r.estado}).`));
    else { aviso('msg-sol', 'err', r.error); $('btn-sol').disabled = false; }
  });
}

// ---- entrenador (SELECT) ----
$('f-roster').addEventListener('submit', async e => {
  e.preventDefault(); aviso('msg-roster', '', ''); const id = $('sel-entrenador').value; const cont = $('roster');
  if (!id) return aviso('msg-roster', 'err', 'Elige una selección');
  const d = await api('roster.php?id_seleccion=' + encodeURIComponent(id)).catch(() => ({ ok: false, error: 'No hay conexión con el servidor' }));
  if (!d.ok) { cont.hidden = true; return aviso('msg-roster', 'err', d.error); }
  const s = d.seleccion;
  const pl = d.plantilla.length ? d.plantilla.map(x => `<tr><td>${esc(x.boleta)}</td><td>${esc(x.nombre)}</td><td>${esc(x.carrera)}</td><td>${esc(x.promedio)}</td><td>${esc(x.adeudos)}</td></tr>`).join('') : '<tr><td colspan="5" class="empty">Aún no hay estudiantes en esta selección.</td></tr>';
  const pe = d.pendientes.length ? d.pendientes.map(x => `<tr><td>${esc(x.id_solicitud)}</td><td>${esc(x.boleta)}</td><td>${esc(TIPO[x.tipo_actividad] || x.tipo_actividad)} · ${fecha(x.fecha)}</td><td>${esc(x.motivo)}</td></tr>`).join('') : '<tr><td colspan="4" class="empty">No hay solicitudes pendientes.</td></tr>';
  const ac = d.actividades.length ? d.actividades.map(a => `<p><strong>${esc(TIPO[a.tipo_actividad] || a.tipo_actividad)}</strong><br><span class="muted tiny">${fecha(a.fecha)} · ${hora(a.hora_inicio)} · ${esc(a.lugar)}</span></p>`).join('') : '<p class="empty">No hay actividades próximas.</p>';
  cont.innerHTML = `
    <article class="card full"><div class="inline"><div><h2 style="margin:0">${esc(s.nombre)} (${esc(s.rama)})</h2><span class="muted">${esc(s.deporte)} · Entrenador: ${esc(s.entrenador)}</span></div><span class="badge">${d.plantilla.length} integrante(s)</span></div></article>
    <article class="card full"><h2>Plantilla</h2><div class="scroll"><table><thead><tr><th>Boleta</th><th>Nombre</th><th>Carrera</th><th>Promedio</th><th>Adeudos</th></tr></thead><tbody>${pl}</tbody></table></div></article>
    <article class="card"><h2>Próximas actividades</h2>${ac}</article>
    <article class="card"><h2>Solicitudes pendientes de revisión</h2><div class="scroll"><table><thead><tr><th>Folio</th><th>Boleta</th><th>Actividad</th><th>Motivo</th></tr></thead><tbody>${pe}</tbody></table></div></article>`;
  cont.hidden = false;
});

// ---- administrativo (SELECT agregado) ----
async function cargarResumen() {
  const cont = $('resumen');
  const d = await api('resumen.php').catch(() => ({ ok: false, error: 'No hay conexión con el servidor' }));
  if (!d.ok) { cont.innerHTML = `<article class="card full"><div class="msg err">${esc(d.error)}</div></article>`; return; }
  const t = d.totales;
  const filas = d.selecciones.map(x => `<tr><td>${esc(x.nombre)} (${esc(x.rama)})</td><td>${esc(x.deporte)}</td><td>${esc(x.estudiantes)}</td><td>${esc(x.promedio ?? '—')}</td><td>${esc(x.pendientes)}</td></tr>`).join('');
  cont.innerHTML = `
    <article class="card"><h2>Estudiantes activos</h2><strong class="metric">${esc(t.estudiantes)}</strong></article>
    <article class="card"><h2>Solicitudes pendientes</h2><strong class="metric">${esc(t.solicitudes_pendientes)}</strong></article>
    <article class="card"><h2>Selecciones activas</h2><strong class="metric">${esc(t.selecciones)}</strong></article>
    <article class="card"><h2>Documentos vencidos o por vencer (30 días)</h2><strong class="metric">${esc(t.documentos_por_vencer)}</strong></article>
    <article class="card full"><h2>Por selección</h2><div class="scroll"><table><thead><tr><th>Selección</th><th>Deporte</th><th>Estudiantes</th><th>Promedio</th><th>Solicitudes pendientes</th></tr></thead><tbody>${filas}</tbody></table></div></article>`;
}
