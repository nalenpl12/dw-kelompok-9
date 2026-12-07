#!/usr/bin/env python3
"""
buat_query.py  |  Membuat file JSP OLAP view dari queries.json dan koneksi.json.

Yang dibuat:
  WEB-INF/queries/<id>.jsp   satu file per query: koneksi, schema, MDX awal, judul
  WEB-INF/nav.jspf           navigasi ke Dashboard dan Analysis
  index.jsp                  daftar query, dikelompokkan per grup

Jalankan dari folder olap-view:
  python3 buat_query.py

Jalankan ulang setiap kali queries.json atau koneksi.json berubah.
Daftar di index.jsp ikut dibuat ulang, jadi jumlah query selalu cocok.
"""
import html, json, os, sys
from urllib.parse import quote

DIR = os.path.dirname(os.path.abspath(__file__))
def baca(nama):
    p = os.path.join(DIR, nama)
    if not os.path.exists(p):
        sys.exit(f"{nama} tidak ditemukan. Untuk koneksi.json, salin dari koneksi.example.json lalu isi.")
    with open(p, encoding='utf-8') as f:
        return json.load(f)

Q = baca('queries.json')
K = baca('koneksi.json')

# ---------- koneksi JDBC ----------
user, pw = quote(str(K['user']), safe=''), quote(str(K['password']), safe='')
if K['rdbms'] == 'postgresql':
    driver = 'org.postgresql.Driver'
    url = f"jdbc:postgresql://{K['host']}:{K['port']}/{K['database']}?user={user}&password={pw}"
elif K['rdbms'] == 'mysql':
    driver = 'com.mysql.cj.jdbc.Driver'
    url = (f"jdbc:mysql://{K['host']}:{K['port']}/{K['database']}?user={user}&password={pw}"
           "&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC&characterEncoding=UTF-8")
else:
    sys.exit("rdbms harus 'postgresql' atau 'mysql'")

# ---------- pemeriksaan isi ----------
ids = set()
for q in Q['queries']:
    if not q['id'].replace('_', '').isalnum():
        sys.exit(f"id '{q['id']}' hanya boleh huruf, angka, dan garis bawah (dipakai sebagai nama file)")
    if q['id'] in ids:
        sys.exit(f"id '{q['id']}' dipakai dua kali")
    ids.add(q['id'])
    for kolom in ('judul', 'deskripsi'):
        if any(c in q[kolom] for c in '<>&'):
            sys.exit(f"{q['id']}.{kolom} tidak boleh berisi < > &")
    if '${' in q['mdx'] or '<%' in q['mdx']:
        sys.exit(f"MDX {q['id']} tidak boleh berisi ${{ atau <%")

os.makedirs(os.path.join(DIR, 'WEB-INF', 'queries'), exist_ok=True)

# ---------- WEB-INF/queries/<id>.jsp ----------
for q in Q['queries']:
    isi = f'''<%@ page session="true" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib uri="http://www.tonbeller.com/jpivot" prefix="jp" %>
<%@ taglib uri="http://java.sun.com/jstl/core" prefix="c" %>
<%-- Dibuat oleh buat_query.py dari queries.json. Jangan diedit langsung. --%>

<jp:mondrianQuery id="query01" jdbcDriver="{driver}"
  jdbcUrl="{url}"
  catalogUri="{Q['schema']}">
{q['mdx']}
</jp:mondrianQuery>

<c:set var="title01" scope="session">{q['judul']}</c:set>
<c:set var="desc01" scope="session">{q['deskripsi']}</c:set>
<c:set var="bagian01" scope="session">{q['bagian']}</c:set>
'''
    with open(os.path.join(DIR, 'WEB-INF', 'queries', q['id'] + '.jsp'), 'w', encoding='utf-8') as f:
        f.write(isi)

# ---------- WEB-INF/nav.jspf ----------
e = html.escape
with open(os.path.join(DIR, 'WEB-INF', 'nav.jspf'), 'w', encoding='utf-8') as f:
    f.write(f'''<%-- Dibuat oleh buat_query.py. Disisipkan ke index.jsp dan view.jsp. --%>
<c:set var="analysisUrl" value="{e(K['url_analysis'])}"/>
<nav class="pv-nav" aria-label="Laman">
  <a href="{e(K['url_dashboard'])}">Dashboard</a>
  <a href="{e(K['url_analysis'])}">Analysis</a>
  <a href="index.jsp" aria-current="page">OLAP view</a>
</nav>
''')

# ---------- index.jsp ----------
grup = {}
for q in Q['queries']:
    grup.setdefault(q['grup'], []).append(q)
bagian = []
for g, daftar in grup.items():
    kartu = '\n'.join(
        f'      <a class="pv-cube" href="view.jsp?query={q["id"]}"><strong>{e(q["judul"])}</strong>'
        f'<span>{e(q["deskripsi"])}</span><em>Buka</em></a>' for q in daftar)
    bagian.append(f'''  <section class="pv-group">
    <div class="pv-group-head"><h2>{e(g)}</h2><span class="pv-count">{len(daftar)} query</span></div>
    <div class="pv-grid">
{kartu}
    </div>
  </section>''')

with open(os.path.join(DIR, 'index.jsp'), 'w', encoding='utf-8') as f:
    f.write(f'''<%@ page session="true" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib uri="http://java.sun.com/jstl/core" prefix="c" %>
<%-- Dibuat oleh buat_query.py dari queries.json. Jangan diedit langsung. --%>
<!doctype html>
<html lang="id">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{e(Q['judul'])}</title>
  <link rel="stylesheet" href="css/olap-view.css">
</head>
<body class="pv-home">
<header class="pv-header"><div class="wrap">
  <a class="pv-brand" href="index.jsp">{e(Q['judul'])}</a>
  <%@ include file="/WEB-INF/nav.jspf" %>
</div></header>

<main class="wrap">
  <h1 class="pv-title">Telusuri cube sendiri</h1>
  <p class="pv-sub">Setiap query membuka tabel pivot dari cube <b>Inventaris</b>. Tabel bisa di-drill, diputar, difilter, dan diekspor.
    Ada {len(Q['queries'])} query dalam {len(grup)} kelompok, mengikuti bagian di laman Analysis.</p>

{chr(10).join(bagian)}

  <section class="pv-card pv-tips">
    <div class="pv-card-title">Cara pakai singkat</div>
    <ol>
      <li>Klik tanda <b>+</b> atau <b>&minus;</b> di judul baris atau kolom untuk drill down atau menutup kembali.</li>
      <li>Tombol <b>kubus</b> di toolbar membuka navigator: pindahkan dimensi ke baris, kolom, atau filter.</li>
      <li>Tombol <b>tukar sumbu</b> memutar tabel. Tombol <b>grafik</b> menampilkan chart dari tabel yang sama.</li>
      <li>Ikon <b>Excel</b> dan <b>PDF</b> mengekspor tampilan saat ini.</li>
    </ol>
  </section>
</main>
<footer class="pv-footer">Sumber: data warehouse kelompok, schema <code>{e(Q['schema'])}</code>. Mondrian dan JPivot.</footer>
</body>
</html>
''')

print(f"Selesai: {len(Q['queries'])} query, {len(grup)} grup, koneksi {K['rdbms']} ke {K['host']}:{K['port']}/{K['database']}")
