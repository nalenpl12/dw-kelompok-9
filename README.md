# Analisis Pergerakan Persediaan AdventureWorks

**Kelompok 9 — Data Warehouse & OLAP**  
Program Studi Sistem Informasi, UPN Veteran Jawa Timur — 2026

## Anggota kelompok

| Nama | NPM | Peran utama |
|---|---|---|
| Nalendra Pradipta Loka | 23082010196 | Project Manager |
| Muqammad Saifuddin Ramadhan | 23082010217 | Data Modeler |
| Muhammad Achsani | 23082010174 | ETL Developer |
| Ricky Widyadhana | 23082010187 | OLAP Developer |
| Ahmad Haris Insanul Kamil | 23082010186 | Dashboard Developer |

## 1. Deskripsi proyek

Proyek ini membangun Data Warehouse persediaan AdventureWorks menggunakan MariaDB, Pentaho Data Integration, Mondrian, JPivot, serta dashboard berbasis web. Data persediaan diekstraksi dari database operasional, ditransformasikan ke star schema, kemudian disajikan melalui dashboard dan analisis multidimensi.

Analisis berfokus pada kuantitas stok, lokasi penyimpanan, reorder point, dan estimasi nilai persediaan. Tanggal berasal dari ModifiedDate; data ini bukan riwayat lengkap transaksi barang masuk dan keluar.

### Pertanyaan bisnis

| Kode | Pertanyaan | Visualisasi |
|---|---|---|
| Q1 | Berapa jumlah stok per kategori produk? | Diagram batang |
| Q2 | Produk apa yang stoknya tertinggi dan terendah? | Top/Bottom 10 |
| Q3 | Lokasi mana yang menyimpan stok terbesar? | Diagram batang |
| Q4 | Produk apa yang total stoknya kurang dari reorder point? | Tabel peringatan |
| Q5 | Berapa estimasi nilai stok menurut kategori dan lokasi? | Matriks |

## 2. Arsitektur dan model data

```text
AdventureWorks (MariaDB)
    -> Pentaho ETL -> Staging -> Data Warehouse (dwo_fakta)
                                    |-> PHP API -> Dashboard / Analysis
                                    |-> Mondrian / JPivot -> OLAP
                         Apache reverse proxy -> Browser
```

![Star Schema](docs/StarschemaV2.png)

Tabel fakta `fact_inventory` menyimpan kuantitas, biaya unit, dan estimasi nilai stok. Lima dimensi: tanggal, produk, kategori, lokasi, dan rak. Estimasi nilai stok dihitung dari kuantitas dikalikan biaya unit; bukan nilai penjualan.

Dokumentasi: [grain](docs/grain.md), [bus matrix](docs/bus-matrix.md), [kamus data](docs/kamus-data.md), [mapping](docs/mapping.md), [desain cube](docs/desainCube.md).

## 3. Kebutuhan perangkat lunak

Versi berikut merupakan lingkungan pengembangan yang digunakan, bukan batas minimum kompatibilitas.

| Perangkat lunak | Versi |
|---|---|
| Windows | 11 64-bit |
| MariaDB | 10.4.32 |
| Pentaho Data Integration (Spoon) | 9.4.0.0-343 |
| Java untuk Pentaho | Oracle JRE 8u511 |
| PHP (PDO MySQL) | 8.2.12 |
| Apache HTTP Server | 2.4.58 |
| Apache Tomcat | 8.5.96 |
| Java untuk Tomcat | Eclipse Temurin JDK 8u514-b01 |
| Mondrian | 3.5.0 |
| JPivot | Kompatibel dengan Mondrian 3.5.0 (patch `withLocus()`) |
| MySQL Connector/J | 8.0.33 |
| Python | 3.12.10 |
| Git | 2.45.1.windows.1 |

Panduan menggunakan XAMPP di `C:\xampp`, MariaDB port 3306, Tomcat port 8080, dan Apache port 82. Gunakan lingkungan lokal untuk runtime OLAP lama.

## 4. Struktur repository

```text
dw-kelompok-9/
├── dashboard/
│   ├── app/             # Dashboard, Analysis, API, aset
│   ├── docs/            # Deployment dan validasi
│   └── olap-view/       # Schema Mondrian, MDX, generator dan deployment
├── docs/                # Dokumentasi desain dan ETL
├── etl/                 # Job dan transformation Pentaho
├── laporan/             # Laporan proyek
├── sql/                 # DDL, dimensi tanggal, staging, pengujian
└── README.md
```

## 5. Instalasi database

### 5.1 Database sumber

Clone repository melalui URL GitHub proyek atau unduh ZIP, lalu buka CMD pada folder hasil clone. Start MySQL di XAMPP. Siapkan dump AdventureWorks untuk MariaDB yang memuat tabel `production_location`, `production_product`, `production_productcategory`, `production_productsubcategory`, `production_productcosthistory`, dan `production_productinventory`, beserta dependensinya (antara lain `production_unitmeasure` dan `production_productmodel`). Gunakan dump asli kelas bila tersedia.

**Prasyarat eksternal:** dump sumber belum tersedia pada daftar file repository yang diperiksa. Contoh import berikut mengasumsikan dump tersedia sebagai `adventureworks.sql` di folder proyek dan tidak mengalihkan database melalui perintah USE internal.

```cmd
"C:\xampp\mysql\bin\mysql.exe" -u root -p -e "CREATE DATABASE IF NOT EXISTS adventureworks CHARACTER SET utf8mb4;"
"C:\xampp\mysql\bin\mysql.exe" -u root -p adventureworks < adventureworks.sql
```

### 5.2 Membuat Data Warehouse

Jalankan dari folder utama repository pada database baru/kosong. `ddl.sql` menghapus dan membuat ulang tabel fakta serta empat dimensi; jangan jalankan pada database aktif tanpa backup.

```cmd
"C:\xampp\mysql\bin\mysql.exe" -u root -p < sql\create_database.sql
"C:\xampp\mysql\bin\mysql.exe" -u root -p dwo_fakta < sql\dim_tanggal.sql
"C:\xampp\mysql\bin\mysql.exe" -u root -p dwo_fakta < sql\ddl.sql
```

Dimensi tanggal memuat 2.192 baris (2010–2015 dan satu unknown member dengan key -1).

### 5.3 Menyiapkan staging untuk ETL repository

**Catatan kompatibilitas:** `sql/staging.sql` adalah export struktur staging dari database demonstrasi, bukan struktur yang cocok langsung dengan transformation versi repository. Jangan mengimpornya untuk jalur ETL repository tanpa penyesuaian. Untuk database kosong, gunakan SQL berikut di MariaDB sebagai struktur staging yang mengikuti alias ekstraksi `t01_ekstrak.ktr` (rancangan ini belum diuji end-to-end).

```sql
USE dwo_fakta;
CREATE TABLE stg_product_category (product_category_id INT, name VARCHAR(100), modified_date DATETIME);
CREATE TABLE stg_product_subcategory (product_subcategory_id INT, product_category_id INT, name VARCHAR(100), modified_date DATETIME);
CREATE TABLE stg_location (location_id INT, name VARCHAR(100), cost_rate DOUBLE, availability DOUBLE, modified_date DATETIME);
CREATE TABLE stg_product (product_id INT, name VARCHAR(100), product_number VARCHAR(25), product_subcategory_id INT, standard_cost DECIMAL(19,4), reorder_point INT, modified_date DATETIME);
CREATE TABLE stg_product_cost_history (product_id INT, start_date DATETIME, end_date DATETIME, standard_cost DECIMAL(19,4), modified_date DATETIME);
CREATE TABLE stg_product_inventory (product_id INT, location_id INT, shelf VARCHAR(10), bin INT, quantity INT, modified_date DATETIME);
```

## 6. Menjalankan ETL

1. Buka Spoon menggunakan Java 8.
2. Buka `etl/t01_ekstrak.ktr`. Edit koneksi `sumber` menjadi database `adventureworks`, host `localhost`, port `3306`. Koneksi `dw` menggunakan `dwo_fakta`. Isi username/password lokal dan lakukan Test Connection.
3. Periksa koneksi `dw` pada seluruh transformation dan job. Simpan perubahan lokal tanpa mempublikasikan kredensial.
4. Buka `etl/job_utama.kjb`. Sesuaikan path setiap transformation ke lokasi clone aktual, atau gunakan `${Internal.Job.Filename.Directory}/nama_file.ktr`.
5. Jalankan job dan periksa seluruh step selesai tanpa error.

Urutan transformation: `t01_ekstrak` → pembersihan fakta/dimensi oleh job → `t02_dim_lokasi` → `t03_dim_kategori` → `t04_dim_rak` → `t05_dim_produk` → `t10_fact_inventory`.

![Job Pentaho](docs/job_utama_spoon.png)

## 7. Konfigurasi akses baca aplikasi

Masuk ke MariaDB sebagai administrator, lalu buat akun baca khusus. Ganti password contoh dengan password lokal yang kuat.

```sql
CREATE USER IF NOT EXISTS 'aw_baca'@'localhost' IDENTIFIED BY 'GANTI_PASSWORD_LOKAL';
GRANT SELECT ON dwo_fakta.* TO 'aw_baca'@'localhost';
```

Jika akun sudah ada, gunakan password akun tersebut atau atur ulang secara terencana. Jangan commit password aktual.

## 8. Instalasi OLAP (Mondrian dan JPivot)

1. Siapkan Tomcat dengan Java 8. Pada `C:\xampp\tomcat\bin\setenv.bat`, sesuaikan lokasi Java:

   ```bat
   @echo off
   set "JAVA_HOME=C:\Program Files\Java\jdk8u514-b01"
   set "JRE_HOME=%JAVA_HOME%\jre"
   ```

2. Siapkan instalasi Northwind yang berfungsi di `C:\xampp\tomcat\webapps\olap-northwind`, mengikuti [tutorial Northwind](https://dwo.kubela.id/tutorial-northwind.html), dengan Mondrian 3.5.0, Connector/J 8.0.33, dan patch JPivot `withLocus()` yang kompatibel. Paket runtime terpatch belum disertakan dalam repository; ini merupakan prasyarat deployment.
3. Dari folder proyek jalankan:

   ```cmd
   cd dashboard\olap-view
   copy koneksi.example.json koneksi.json
   ```

4. Edit `koneksi.json`: database `dwo_fakta`, user `aw_baca`, password lokal, host `127.0.0.1`, port `3306`, `url_dashboard` menjadi `/`, dan `url_analysis` menjadi `/analysis`.
5. Generate query JSP dan navigasi, kemudian stop Tomcat melalui XAMPP sebelum deployment:

   ```cmd
   python buat_query.py
   python deploy_aw.py
   ```

   Ketik `YES` saat diminta konfirmasi Tomcat telah berhenti. Script menyalin instalasi Northwind yang berfungsi ke `olap-adventureworks` dan memasang schema serta query proyek. Jika target sudah ada, script berhenti tanpa menimpa instalasi.
6. Start Tomcat. Uji `http://localhost:8080/olap-adventureworks/index.jsp`. Gunakan URL Apache pada bagian berikut untuk navigasi Dashboard dan OLAP terpadu.

Schema: [schema.xml](dashboard/olap-view/WEB-INF/queries/schema.xml). Query: [queries.json](dashboard/olap-view/queries.json).

## 9. Menjalankan Dashboard

Dari folder utama repository:

```cmd
copy dashboard\app\api\config.example.php dashboard\app\api\config.php
```

Edit `config.php` agar menggunakan konfigurasi berikut (contoh bawaan repository masih dapat merujuk ke Northwind):

```php
<?php
return [
    'dsn' => 'mysql:host=127.0.0.1;port=3306;dbname=dwo_fakta;charset=utf8mb4',
    'user' => 'aw_baca',
    'pass' => 'GANTI_PASSWORD_LOKAL',
];
```

Pada `dashboard/app/assets/config.js`, pastikan `api: 'api/api.php'` dan `olap: '/olap-adventureworks/'`.

Konfigurasi Apache:

1. Backup konfigurasi Apache. Tambahkan `Listen 127.0.0.1:82` pada `C:\xampp\apache\conf\httpd.conf` jika belum ada.
2. Aktifkan modul `proxy_module`, `proxy_http_module`, `rewrite_module`, `headers_module`, serta `Include conf/extra/httpd-vhosts.conf`.
3. Gunakan [contoh Virtual Host](dashboard/docs/httpd-vhosts.example.conf) pada `C:\xampp\apache\conf\extra\httpd-vhosts.conf`. Sesuaikan path DocumentRoot dan Directory dengan lokasi clone. Pertahankan aturan pemblokiran URL sensitif.
4. Periksa konfigurasi:

   ```cmd
   "C:\xampp\apache\bin\httpd.exe" -t
   "C:\xampp\apache\bin\httpd.exe" -S
   ```

5. Start/restart Apache, MySQL, dan Tomcat melalui XAMPP.

| Halaman | URL lokal |
|---|---|
| Dashboard | http://127.0.0.1:82/ |
| Analysis | http://127.0.0.1:82/analysis |
| OLAP | http://127.0.0.1:82/olap-adventureworks/ |
| API contoh | http://127.0.0.1:82/api/api.php?q=stok_kategori |

Panduan tambahan: [deployment](dashboard/docs/deployment.md). Cloudflare Tunnel bersifat opsional, tidak diperlukan untuk instalasi lokal.

## 10. Validasi hasil ETL

Jalankan query berikut setelah ETL:

```sql
SELECT COUNT(*) AS jumlah_baris,
       SUM(quantity_stok) AS total_kuantitas,
       SUM(nilai_stok) AS total_nilai_persediaan
FROM dwo_fakta.fact_inventory;
```

Baseline database demonstrasi yang diperiksa pada 21 Desember 2026:

| Indikator | Hasil |
|---|---:|
| Jumlah baris fakta | 993 |
| Total kuantitas | 306810 |
| Total estimasi nilai persediaan | 19225834.0312 |

Bandingkan dengan sumber:

```sql
SELECT COUNT(*) AS jumlah_baris, SUM(Quantity) AS total_kuantitas
FROM adventureworks.production_productinventory;
```

Dokumentasi pengujian tambahan: [validation.sql](dashboard/docs/validation.sql) dan [validasi konsistensi](dashboard/docs/validasi-konsistensi.md).
