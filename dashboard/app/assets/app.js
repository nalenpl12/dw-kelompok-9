// app.js  |  Fungsi bersama untuk laman Dashboard dan Analysis.
const APP = window.APP;

// ---------- format angka ----------
const fmt = {
  rp:   v => v == null ? '–' : '$' + Math.round(v).toLocaleString('id-ID'),
  jt:   v => v == null ? '–' : '$' + (v / 1e6).toLocaleString('id-ID', { maximumFractionDigits: 2 }) + ' juta',
  bil:  v => v == null ? '–' : Math.round(v).toLocaleString('id-ID'),
  pct:  v => v == null ? '–' : (v * 100).toLocaleString('id-ID', { maximumFractionDigits: 1 }) + '%',
  pp:   v => v == null ? '–' : (v * 100).toLocaleString('id-ID', { maximumFractionDigits: 1 }) + ' poin',
  hari: v => v == null ? '–' : Number(v).toLocaleString('id-ID', { maximumFractionDigits: 1 }) + ' hari',
  th:   v => v == null ? '–' : String(v),
  teks: v => v == null ? '–' : String(v),
  tgl:  v => v ? new Date(v + 'T00:00:00').toLocaleDateString('id-ID', { day: 'numeric', month: 'long', year: 'numeric' }) : '–',
  bln:  v => v ? new Date(v + 'T00:00:00').toLocaleDateString('id-ID', { month: 'long', year: 'numeric' }) : '–'
};
const BULAN = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const WARNA = ['#1D5FA6', '#D99212', '#2F7D4F', '#8A4FBF', '#B4441B', '#3C8D93', '#6B7A8F'];
const esc = s => String(s ?? '').replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

// ---------- memanggil API ----------
async function api(q, param = {}) {
  const p = new URLSearchParams({ q });
  Object.entries(param).forEach(([k, v]) => { if (v !== '' && v != null) p.set(k, v); });
  const r = await fetch(APP.api + '?' + p);
  if (!r.ok) throw new Error('API ' + q + ' gagal (' + r.status + ')');
  return r.json();
}

// Tautan ke satu query di OLAP view
const olapLink = id => APP.olap + 'view.jsp?query=' + encodeURIComponent(id);

// ---------- navigasi tiga laman ----------
function renderNav(aktif) {
  const L = [['dashboard', 'Dashboard', 'index.html'], ['analysis', 'Analysis', 'analysis.html'], ['olap', 'OLAP view', APP.olap]];
  document.getElementById('appnav').innerHTML =
    `<div class="navin"><a class="brand" href="index.html">${esc(APP.judul)}<small>${esc(APP.kelompok)}</small></a>
     <nav aria-label="Laman">${L.map(([k, t, h]) =>
       `<a href="${esc(h)}" ${k === aktif ? 'aria-current="page"' : ''}>${t}</a>`).join('')}</nav></div>`;
}

// ---------- chart: buat baru atau perbarui ----------
const charts = {};
if (typeof Chart !== 'undefined') Chart.defaults.locale = 'id-ID';   // pemisah ribuan sama dengan teks
function gambar(id, type, data, options) {
  if (typeof Chart === 'undefined') return;
  if (charts[id]) { charts[id].data = data; charts[id].update(); return; }
  charts[id] = new Chart(document.getElementById(id), { type, data,
    options: Object.assign({ responsive: true, maintainAspectRatio: false }, options) });
}

function tampilkanError(el, e) {
  el.textContent = 'Data gagal dimuat: ' + e.message + '. Cek api/config.php dan koneksi database.';
  el.hidden = false;
}
