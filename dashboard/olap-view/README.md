# OLAP View Pergerakan Persediaan AdventureWorks

Adaptasi generator Northwind untuk cube Inventaris, database dwo_fakta. Schema XML kelompok disalin persis. Query dan SQL kelompok dipertahankan, kecuali Q2 diselaraskan menjadi Top/Bottom 10 (SQL juga diberi urutan nama pada nilai seri). Lima ID sama dengan tautan Analysis. Tidak ada filter waktu pada query awal. Tanggal adalah ModifiedDate, bukan riwayat arus masuk/keluar.

## Jalankan lokal
1. Salin koneksi.example.json menjadi koneksi.json, isi password aw_baca. Jangan commit koneksi.json atau JSP hasil generate karena mengandung kredensial.
2. python buat_query.py
3. set "PATH=C:\xampp\mysql\bin;%PATH%" (CMD Windows)
4. python cek_query.py -u aw_baca -d dwo_fakta -p
5. Stop Tomcat. Salin aplikasi olap-northwind yang sudah dipatch ke olap-adventureworks dengan python deploy_aw.py. Script menolak menimpa target yang sudah ada.
6. Start Tomcat, buka http://localhost:8080/olap-adventureworks/index.jsp. PHP pada localhost:8001 tetap berjalan untuk navigasi.

## Validasi
Bandingkan hasil-yang-diharapkan.md dengan lima query JPivot tanpa filter. Q2 dapat berbeda pada anggota yang nilainya seri di batas peringkat. Q4 membandingkan total stok semua lokasi; jangan menginterpretasikan filter lokasi pada MDX sebagai batas pemesanan per lokasi. Q5 membedakan nilai 0 dan sel kosong. Uji navigator, drill pada kategori, swap axes, filter dan tautan dua arah.

Lingkungan: Tomcat 8.5.96, Java 8, Mondrian 3.5.0, Connector/J 8.0.33 dan patch withLocus pada JPivot yang sudah diuji pengguna di Northwind. Eksekusi pada AdventureWorks perlu diuji lokal.
