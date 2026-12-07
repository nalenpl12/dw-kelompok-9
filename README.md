# Analisis Pergerakan Persediaan AdventureWorks

Proyek mata kuliah Data Warehouse — Pertemuan 14 dan presentasi Pertemuan 15.

Aplikasi menyajikan kondisi persediaan yang tercatat dalam AdventureWorks melalui Dashboard, Analysis, dan OLAP View. Ketiga laman membaca data warehouse `dwo_fakta`. Tanggal fakta berasal dari `ModifiedDate`; data tidak merepresentasikan riwayat transaksi barang masuk/keluar atau snapshot berkala. Oleh karena itu, analisis dibatasi pada kondisi inventaris yang tercatat, bukan tren arus persediaan.

## 1. Identitas dan dokumen proyek

- Kelompok: 9
- Anggota dan peran: [isi sesuai pembagian kerja]
- Repository: https://github.com/nalenpl12/dw-kelompok-9.git
- Acuan tugas: https://dwo.kubela.id/pertemuan-14.html

**Sebelum rilis:** lengkapi bagian bertanda kurung siku menggunakan file asli kelompok. File database sumber, DDL, pembangkit dim_tanggal, keseluruhan ETL dan dokumen pekan sebelumnya belum tersedia dalam bahan penyusunan README ini; nama dan lokasi sebenarnya harus diverifikasi oleh tim. Jangan mengganti file tersebut dengan contoh Northwind.

## 2. Pertanyaan bisnis

| ID | Pertanyaan | Visualisasi Dashboard | ID API / OLAP |
|---|---|---|---|
| P1 | Berapa jumlah stok per kategori produk? | Bar vertikal | `stok_kategori` |
| P2 | Produk apa yang stoknya tertinggi dan terendah? | Bar horizontal Top/Bottom 10 | `stok_produk` |
| P3 | Lokasi mana yang menyimpan stok terbesar? | Bar horizontal | `stok_lokasi` |
| P4 | Produk apa yang total stoknya kurang dari reorder point? | Tabel | `reorder` |
| P5 | Berapa estimasi nilai stok menurut kategori dan lokasi? | Matriks | `nilai_stok` |

Filter global: kategori, lokasi, produk. Tidak ada filter waktu pada Dashboard. Kartu KPI terpisah tidak ditambahkan agar sesuai wireframe pekan 10; ringkasan tersedia di Analysis.

## 3. Arsitektur dan perangkat

```text
AdventureWorks (sumber)
        |
        v
Pentaho Data Integration (staging, dimensi, fakta)
        |
        v
MariaDB / dwo_fakta
        | akun aw_baca (SELECT)
        +--> PHP PDO API --> Dashboard dan Analysis
        +--> Mondrian + JPivot di Tomcat --> OLAP View
```

Lingkungan pengujian yang dilaporkan tim: Windows, XAMPP/MariaDB 10.4.32 (3306), PHP 8.4.16 + pdo_mysql, Python 3.13, Java 8 (JDK), Tomcat 8.5.96 (8080), Mondrian 3.5.0, JPivot (patch `withLocus()`), MySQL Connector/J 8.0.33, Chart.js 4.4.1 (CDN), Pentaho Data Integration [isi versi yang dipakai]. DBeaver/phpMyAdmin untuk pemeriksaan SQL. Internet diperlukan untuk grafik CDN bila belum tersedia lokal.

Catatan: panduan tugas menyebut Tomcat 9; lingkungan uji aktual menggunakan Tomcat 8.5.96. Konfirmasikan penerimaan versi ini dengan dosen. Gunakan lingkungan lokal untuk demo, bukan server publik.

## 4. Struktur repository

Struktur berikut menggunakan asumsi folder `dashboard` berada di root repository kelompok. Sesuaikan dengan struktur aktual tanpa memindahkan file lama secara sembarangan.

```text
<repository>/
  README.md
  docs/                         # dokumen kelompok dari pekan sebelumnya
  [database sumber, ddl.sql, dim_tanggal, ETL dan desain cube: lokasi aktual]
  dashboard/
    app/
      .gitignore
      api/
        api.php
        config.example.php
      assets/
        app.css
        app.js
        config.js
      index.html
      analysis.html
    olap-view/
      .gitignore
      README.md
      buat_query.py
      cek_query.py
      deploy_aw.py
      koneksi.example.json
      queries.json
      view.jsp
      css/olap-view.css
      WEB-INF/queries/schema.xml
      hasil-yang-diharapkan.md  # dihasilkan oleh cek_query.py
      hasil-yang-diharapkan.json
    docs/
      pertanyaan-bisnis.md
      dashboard-wireframe.png
      StarschemaV2.png
      query.mdx
      validation.sql
      validasi-konsistensi.md
```

File lokal `config.php`, `koneksi.json`, dan `WEB-INF/queries/*.jsp` hasil generate tidak di-commit. `index.jsp` dan `WEB-INF/nav.jspf` dapat dibuat ulang dengan generator. Jangan unggah folder Tomcat/deployment utuh, backup kredensial, atau log yang berisi password.

## 5. Menjalankan proyek dari nol

### 5.1. Database sumber, DDL, kalender dan ETL

1. Pasang dan jalankan MariaDB/MySQL. Siapkan data sumber AdventureWorks dari [lokasi file/backup atau petunjuk impor sumber asli kelompok]. Ikuti urutan impor dan nama database sumber yang digunakan ETL kelompok.
2. Jalankan `ddl.sql` dari [path DDL aktual] untuk membentuk tabel staging dan/atau data warehouse `dwo_fakta` sesuai desain kelompok. Jika staging dibuat oleh skrip berbeda, ikuti [path dan urutan skrip staging].
3. Isi `dim_tanggal` dengan [path skrip/transformasi kalender aktual] sesuai rentang dan format key `YYYYMMDD` milik kelompok. Jangan menjalankan pengisian dua kali tanpa memeriksa mekanisme truncate/upsert.
4. Buka Pentaho Spoon, sesuaikan koneksi lokal untuk ekstraksi, staging dan DW. Jalankan [nama job/urutan transformasi ekstraksi aktual], lalu [urutan transformasi dimensi aktual] sampai `dim_produk`, `dim_kategori`, `dim_lokasi`, `dim_rak` dan `dim_tanggal` terisi.
5. Jalankan `t10_fact_inventory.ktr` ([path aktual]) setelah semua dimensi siap. Transformasi membaca staging inventory, mengambil key dimensi dan menghitung nilai stok. Periksa log dan jumlah baris. Jangan mengulang ETL tanpa memastikan prosedur reload/idempotensi kelompok untuk menghindari duplikasi.
6. Jalankan SQL validasi dan bandingkan dengan baseline (bagian 6).

Tabel utama: `fact_inventory`, `dim_produk`, `dim_kategori`, `dim_lokasi`, `dim_rak`, `dim_tanggal`. Grain yang diperiksa adalah catatan per kombinasi produk, lokasi, rak dan tanggal modifikasi.

### 5.2. User database baca-saja

Jalankan sebagai administrator database, hanya jika akun belum ada. Ganti placeholder password sebelum menjalankan; jangan simpan password aktual di repository.

```sql
CREATE USER 'aw_baca'@'localhost' IDENTIFIED BY 'GANTI_PASSWORD_LOKAL';
GRANT SELECT ON dwo_fakta.* TO 'aw_baca'@'localhost';
SHOW GRANTS FOR 'aw_baca'@'localhost';
```

Jika akun sudah tersedia, periksa hak aksesnya dan gunakan kredensial lokal yang sama untuk PHP dan Mondrian. Akun tidak memerlukan hak INSERT, UPDATE atau DELETE.

### 5.3. Dashboard dan Analysis (CMD Windows)

Dari root repository:

```cmd
cd dashboard\app
copy api\config.example.php api\config.php
```

Jika `config.php` sudah ada, jangan menimpanya. Edit secara lokal sehingga konfigurasi menjadi:

```php
<?php
return [
    'dsn' => 'mysql:host=127.0.0.1;port=3306;dbname=dwo_fakta;charset=utf8mb4',
    'user' => 'aw_baca',
    'pass' => 'GANTI_PASSWORD_LOKAL',
];
```

Pastikan `config.example.php` juga menunjuk ke `dwo_fakta` dengan password contoh, bukan password asli. Pastikan `assets/config.js` menggunakan API `api/api.php` dan URL OLAP `http://localhost:8080/olap-adventureworks/`.

```cmd
php -m | findstr /i pdo_mysql
php -S localhost:8001 -t .
```

Biarkan CMD berjalan. Buka:
- Dashboard: http://localhost:8001/index.html
- Analysis: http://localhost:8001/analysis.html
- API uji: http://localhost:8001/api/api.php?q=stok_kategori
- Simulasi narasi: http://localhost:8001/analysis.html?simulasi=turun

Endpoint API: `kategori`, `lokasi`, `produk`, `stok_kategori`, `stok_produk`, `stok_lokasi`, `reorder`, `nilai_stok`, `analisis`, `detail`. Backend memakai daftar query yang telah ditentukan dan prepared statement PDO. Filter kategori memakai nama, lokasi dan produk memakai key numerik.

### 5.4. Persiapan Mondrian dan JPivot pada instalasi baru

Jika instalasi Northwind yang sudah dipatch tersedia di `C:\xampp\tomcat\webapps\olap-northwind`, lanjutkan ke 5.5. Jika belum, siapkan runtime terlebih dahulu:

1. Pasang Java 8 dan Tomcat yang kompatibel dengan paket Mondrian/JPivot dosen (panduan menyarankan Tomcat 9; uji tim menggunakan XAMPP Tomcat 8.5.96). Pastikan Tomcat benar-benar memakai JDK 8, misalnya melalui `bin/setenv.bat` yang menunjuk ke lokasi JDK lokal. Jangan memakai Tomcat 10+ untuk paket JPivot lama berbasis `javax.servlet`.
2. Ikuti https://dwo.kubela.id/tutorial-northwind.html untuk paket `mondrian.war` dari dosen. Deploy sebagai `olap-northwind.war`, jalankan Tomcat sekali hingga folder terbuat, lalu stop Tomcat. Gunakan paket versi yang kompatibel dengan patch yang diuji tim; script deployment memerlukan layout XAMPP yang sama.
3. Pasang `mysql-connector-j-8.0.33.jar` pada `olap-northwind/WEB-INF/lib`. Pastikan `mondrian.jar` tersedia di folder yang sama.
4. Pada `WEB-INF/web.xml`, pastikan filter `JPivotController` dipetakan ke `/view.jsp` (selain mapping bawaan); atur welcome-file `index.jsp` bila memakai URL root. Jangan menduplikasi mapping yang sudah ada.
5. Untuk versi class yang mengalami `EmptyStackException` saat navigator, gunakan script `patch_jpivot.py` yang sebelumnya diuji tim [simpan path script, mis. dashboard/olap-view/patch_jpivot.py]. Jalankan saat Tomcat stop dan sesuaikan path JDK/Tomcat dalam script jika berbeda. Script ditujukan khusus untuk class `MondrianMemberTree` versi yang diuji, menambahkan `withLocus()` pada lima call site dan menolak patch ulang. Jangan menerapkan ke versi class yang berbeda secara paksa. Uji navigator setelah deployment.

Rincian setup asli: https://dwo.kubela.id/pertemuan-14.html dan tutorial Northwind. Jangan menggunakan password asli Northwind dari komputer lain; yang dibutuhkan adalah runtime kompatibel dan class yang sudah dipatch.

### 5.5. Generate dan deploy OLAP AdventureWorks

Buka CMD baru dari root repository:

```cmd
cd dashboard\olap-view
copy koneksi.example.json koneksi.json
```

Jangan menimpa koneksi lokal yang sudah benar. Isi `koneksi.json`: host `127.0.0.1`, port `3306`, database `dwo_fakta`, user `aw_baca`, password lokal, URL Dashboard dan Analysis pada port 8001. Jalankan:

```cmd
python buat_query.py
set "PATH=C:\xampp\mysql\bin;%PATH%"
python cek_query.py -u aw_baca -d dwo_fakta -p
```

Generator menghasilkan `index.jsp`, `WEB-INF/nav.jspf`, dan lima JSP query; file query berisi kredensial. `cek_query.py` menghasilkan `hasil-yang-diharapkan.md` dan JSON SQL pembanding. Setelah memastikan Tomcat stop:

```cmd
python deploy_aw.py
```

Ketik `YES` setelah benar-benar menghentikan Tomcat. Script menyalin runtime Northwind yang sudah dipatch dan memasang file AdventureWorks ke `C:\xampp\tomcat\webapps\olap-adventureworks`. Script menolak menimpa target yang sudah ada. Untuk deployment ulang, backup target di luar `webapps` terlebih dahulu, lalu jalankan kembali dengan Tomcat berhenti. Jangan menghapus atau menimpa Northwind. Jika instalasi Tomcat tidak menggunakan path XAMPP tersebut, sesuaikan `TOMCAT` pada script dan prasyarat runtime.

Start Tomcat. Buka http://localhost:8080/olap-adventureworks/index.jsp. Lima query awal tersedia melalui `view.jsp?query=<id>`. Schema asli kelompok: `dashboard/olap-view/WEB-INF/queries/schema.xml`, cube `Inventaris`. Query Q2 pada implementasi akhir menggunakan Top/Bottom 10 (asli 5), tanpa modifikasi schema.

## 6. Validasi

```sql
SELECT COUNT(*) AS jumlah_baris,
       SUM(quantity_stok) AS total_stok,
       ROUND(SUM(nilai_stok), 2) AS total_nilai
FROM dwo_fakta.fact_inventory;
```

Baseline hasil uji yang dilaporkan tim: 993 baris fakta, 306.810 unit stok, estimasi nilai 19.225.834,03 (satuan mata uang sumber); 405 produk memiliki fakta, 14 lokasi, tujuh produk di bawah reorder point dengan kekurangan total 106 unit. Seluruh angka acuan dapat berubah setelah data sumber berubah.

- [Dokumentasi konsistensi](dashboard/docs/validasi-konsistensi.md)
- [SQL asli kelompok](dashboard/docs/validation.sql)
- [MDX dan SQL final](dashboard/olap-view/queries.json)
- [Hasil SQL pembanding](dashboard/olap-view/hasil-yang-diharapkan.md)

Bandingkan dalam keadaan tanpa filter dan tanpa simulasi, lalu uji filter kategori Components (47.214 unit) dan lokasi Subassembly (88.422 unit) dengan saringan yang setara. Nilai seri pada batas peringkat dapat menyebabkan urutan/anggota Q2 berbeda; dokumentasikan jika terjadi. Status cocok dicatat berdasarkan laporan pengujian tim; lengkapi identitas penguji pada dokumen validasi.

Ketentuan perbandingan per tahun dalam panduan belum diterapkan. Konfirmasikan kepada dosen apakah validasi dimensi bisnis dapat menggantikannya. Jika diminta, lakukan pemeriksaan teknis per tahun ModifiedDate dengan SQL/MDX setara dan jangan menafsirkan hasil sebagai perubahan stok antarperiode.

## 7. Definisi dan keterbatasan

- Total stok = SUM(quantity_stok). Estimasi nilai stok = SUM(nilai_stok), dengan nilai per fakta berdasarkan kuantitas × biaya standar; satuan mata uang mengikuti sumber.
- Reorder point berlaku pada tingkat produk. Dashboard dengan filter lokasi memilih produk kandidat, tetapi menghitung stok produk dari seluruh lokasi. MDX P4 awal tanpa filter lokasi. Kekurangan terhadap ROP bukan otomatis jumlah order optimal.
- 533 dari 993 catatan memiliki unit cost nol; penyebab perlu ditelusuri pada sumber/lookup. Nilai nol berbeda dari kombinasi tanpa fakta.
- 99 dari 504 produk dimensi tidak memiliki catatan fakta; bukan otomatis stok nol.
- Kategori tanpa klasifikasi tetap diperhitungkan. Kuantitas besar bukan bukti overstock tanpa data kebutuhan.
- ModifiedDate bukan riwayat arus masuk/keluar. Tidak digunakan untuk tren historis.

## 8. Dokumen akhir dan keamanan

Pastikan dokumen berikut ada di `docs/` repository: piagam proyek, kamus data, mapping sumber-target, desain cube, permintaan perubahan. Tambahkan link dengan nama file aktual: [isi link dokumen kelompok]. Pertahankan wireframe, pertanyaan bisnis, SQL/MDX dan dokumentasi validasi.

Periksa `.gitignore` dan status Git. Jangan commit password, konfigurasi lokal, JSP berisi koneksi, atau backup/log yang mengandung kredensial. Periksa juga konfigurasi koneksi Pentaho (password di dalam XML, termasuk nilai tersamarkan), SQL dump dan dokumentasi. Gunakan placeholder/variabel koneksi pada salinan yang dibagikan jika perlu. Jika password asli sudah pernah ter-commit, rotasi kredensial dan koordinasikan pembersihan riwayat dengan tim sebelum rilis.

## 9. Demo dan rilis

Jalankan database, PHP dan Tomcat; buka ketiga laman. Tunjukkan alur sumber–staging–dimensi–fakta, filter Dashboard, temuan dan rekomendasi Analysis, satu drill/pivot/slice OLAP, lalu buktikan satu angka melalui SQL. Lakukan latihan lengkap dengan stopwatch dan catat durasi aktual: [isi durasi dan tanggal latihan]. Sesuaikan dengan jadwal presentasi dosen.

Setelah dokumen, keamanan, versi runtime dan validasi diperiksa, commit hasil final dan buat tag `v1.0` pada commit yang benar. Koordinasikan branch dan tag dengan anggota kelompok. Jangan menimpa tag yang sudah ada.
