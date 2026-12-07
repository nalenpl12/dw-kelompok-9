<%@ page session="true" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib uri="http://java.sun.com/jstl/core" prefix="c" %>
<%-- Dibuat oleh buat_query.py dari queries.json. Jangan diedit langsung. --%>
<!doctype html>
<html lang="id">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>OLAP View Pergerakan Persediaan AdventureWorks</title>
  <link rel="stylesheet" href="css/olap-view.css">
</head>
<body class="pv-home">
<header class="pv-header"><div class="wrap">
  <a class="pv-brand" href="index.jsp">OLAP View Pergerakan Persediaan AdventureWorks</a>
  <%@ include file="/WEB-INF/nav.jspf" %>
</div></header>

<main class="wrap">
  <h1 class="pv-title">Telusuri cube sendiri</h1>
  <p class="pv-sub">Setiap query membuka tabel pivot dari cube <b>Inventaris</b>. Tabel bisa di-drill, diputar, difilter, dan diekspor.
    Ada 5 query dalam 5 kelompok, mengikuti bagian di laman Analysis.</p>

  <section class="pv-group">
    <div class="pv-group-head"><h2>Kategori</h2><span class="pv-count">1 query</span></div>
    <div class="pv-grid">
      <a class="pv-cube" href="view.jsp?query=stok_kategori"><strong>Stok per kategori produk</strong><span>Total kuantitas stok menurut kategori. Telusuri sampai subkategori.</span><em>Buka</em></a>
    </div>
  </section>
  <section class="pv-group">
    <div class="pv-group-head"><h2>Produk</h2><span class="pv-count">1 query</span></div>
    <div class="pv-grid">
      <a class="pv-cube" href="view.jsp?query=stok_produk"><strong>Top dan Bottom 10 produk</strong><span>Sepuluh produk dengan stok tertinggi dan sepuluh terendah, hanya produk dengan catatan fakta.</span><em>Buka</em></a>
    </div>
  </section>
  <section class="pv-group">
    <div class="pv-group-head"><h2>Lokasi</h2><span class="pv-count">1 query</span></div>
    <div class="pv-grid">
      <a class="pv-cube" href="view.jsp?query=stok_lokasi"><strong>Stok per lokasi penyimpanan</strong><span>Total kuantitas persediaan per lokasi, dari terbesar ke terkecil.</span><em>Buka</em></a>
    </div>
  </section>
  <section class="pv-group">
    <div class="pv-group-head"><h2>Reorder Point</h2><span class="pv-count">1 query</span></div>
    <div class="pv-grid">
      <a class="pv-cube" href="view.jsp?query=reorder"><strong>Produk di bawah reorder point</strong><span>Total stok per produk dibandingkan dengan batas pemesanan ulang, tanpa filter lokasi.</span><em>Buka</em></a>
    </div>
  </section>
  <section class="pv-group">
    <div class="pv-group-head"><h2>Nilai Persediaan</h2><span class="pv-count">1 query</span></div>
    <div class="pv-grid">
      <a class="pv-cube" href="view.jsp?query=nilai_stok"><strong>Estimasi nilai persediaan per kategori dan lokasi</strong><span>Total nilai stok pada kombinasi kategori dan lokasi; biaya nol dipertahankan.</span><em>Buka</em></a>
    </div>
  </section>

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
<footer class="pv-footer">Sumber: data warehouse kelompok, schema <code>/WEB-INF/queries/schema.xml</code>. Mondrian dan JPivot.</footer>
</body>
</html>
