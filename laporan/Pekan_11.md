# Laporan Progres Data Warehouse — Pekan 11

**Repositori Proyek:** `https://github.com/nalenpl12/dw-kelompok-9`  
**Studi Kasus:** Inventory Management (AdventureWorks)  
**Cakupan Tugas:** Desain Star Schema v2, Source-to-Target Mapping, Strategi SCD, Urutan Load, Desain Cube, Wireframe Dashboard, dan Uji Koneksi Pentaho (Tugas Pekan 10 untuk Steering Review Pekan 11)  
**Database Sumber & Target:** `dwo` → `dwo_fakta` (MySQL / phpMyAdmin)  
**Tools:** Pentaho Data Integration (Spoon v9.4), DBeaver Community Edition  
**Penyusun (ETL Developer):** Muhammad Achsani (NPM: 23082010174)  
**Kolaborator Repositori:** Nalendra Pradipta Loka (`nalenpl12`)

---

## 1. Penyempurnaan Star Schema Versi 2

Rancangan skema bintang (*Star Schema*) pada database `dwo_fakta` telah disempurnakan menjadi versi 2 sesuai catatan *Steering Review* sebelumnya. Skema berpusat pada satu tabel fakta `fact_inventory` yang terhubung ke lima tabel dimensi, yaitu `dim_tanggal`, `dim_produk`, `dim_kategori`, `dim_lokasi`, dan `dim_rak`. Dimensi waktu menggunakan struktur standar `dim_tanggal` versi 1.0 apa adanya dengan kunci `tanggal_key` berformat `YYYYMMDD` serta baris *unknown member* `-1` bertanggal `1900-01-01`. Dimensi produk (`dim_produk`) juga telah disesuaikan mengikuti struktur standar historis dengan menambahkan kolom `produk_id` sebagai *business key*, serta kolom `date_from`, `date_to`, dan `is_current` untuk melacak riwayat perubahan biaya standar.

Pada level *grain*, satu baris di dalam `fact_inventory` merepresentasikan *snapshot* kuantitas dan valuasi stok persediaan untuk satu produk, di satu lokasi gudang, pada satu posisi rak (`shelf` dan `bin`), sesuai tanggal pembaruan (`modified_date`). Tabel fakta menyimpan lima kunci asing (`tanggal_key`, `produk_key`, `kategori_key`, `lokasi_key`, `rak_key`) dengan *Primary Key* `inventory_key` (`BIGINT AUTO_INCREMENT`) serta aturan keunikan komposit `unique_inventory` pada kombinasi `(tanggal_key, produk_key, lokasi_key, rak_key)`. Tiga metrik numerik yang dicatat adalah `quantity_stok`, `unit_cost`, dan `nilai_stok`.

![Diagram Star Schema Versi 2](../docs/star_schema_v2.png)

---

## 2. Source-to-Target Mapping dan Urutan Load

Pemetaan lengkap seluruh kolom untuk setiap tabel dimensi dan tabel fakta telah didokumentasikan secara terpisah pada file [`docs/mapping.md`](../docs/mapping.md) menggunakan templat resmi satu tabel per tabel target. Setiap baris pemetaan mencantumkan nama kolom target, tipe data, referensi `tabel.kolom` sumber pada lapisan *staging*, logika transformasi, serta aturan penanganan nilai `NULL` agar konsisten saat diimplementasikan ke dalam transformasi Pentaho Data Integration.

Urutan pemuatan data (*load order*) ditetapkan mengikuti dependensi antar tabel guna mencegah pelanggaran *foreign key*. Tahap dimulai dari pemasangan statis `dim_tanggal` satu kali, dilanjutkan ekstraksi keenam tabel sumber dari `dwo` ke tabel `stg_*` di `dwo_fakta` dalam mode *truncate*. Setelah itu, baris lama pada tabel fakta dan dimensi dibersihkan dengan mempertahankan baris `-1` (`WHERE *_key > 0`) dan nilai `AUTO_INCREMENT` di-reset. Pemuatan kemudian berjalan berurutan untuk `dim_lokasi`, `dim_kategori`, `dim_rak`, dan `dim_produk`, lalu diakhiri oleh `fact_inventory` setelah seluruh *surrogate key* siap digunakan dalam proses *lookup*.

---

## 3. Strategi Slowly Changing Dimension (SCD)

Strategi penanganan perubahan data ditentukan untuk masing-masing tabel dimensi berdasarkan kebutuhan pelacakan histori dan karakteristik atribut bisnisnya. Tabel `dim_produk` menerapkan SCD Tipe 2 agar setiap perubahan `standard_cost` dari tabel `production_productcosthistory` tetap terekam sebagai baris versi baru, sehingga perhitungan valuasi stok (`nilai_stok`) pada suatu tanggal transaksi selalu mengacu pada biaya standar yang berlaku saat itu.

| Tabel Dimensi | Surrogate Key | Natural / Business Key | Strategi SCD | Kolom Penting & Alasan Pemilihan |
| :--- | :--- | :--- | :--- | :--- |
| `dim_tanggal` | `tanggal_key` | `tanggal` | **Tipe 0 (Statis)** | Atribut kalender (`tahun`, `semester`, `kuartal`, `bulan`, `nama_bulan`, dan atribut harian) tidak pernah berubah. |
| `dim_lokasi` | `lokasi_key` | `nama_lokasi` | **Tipe 1 (Overwrite)** | Perubahan `cost_rate` dan `availability` langsung menimpa nilai lama karena laporan berfokus pada kondisi kapasitas lokasi saat ini. |
| `dim_kategori` | `kategori_key` | `nama_kategori`, `nama_subkategori` | **Tipe 1 (Overwrite)** | Penyesuaian label kategori atau subkategori produk diperbarui langsung tanpa kebutuhan mempertahankan histori klasifikasi lama. |
| `dim_rak` | `rak_key` | `shelf`, `bin` | **Tipe 1 (Overwrite)** | Kode posisi fisik rak dan bin gudang bersifat tetap dan sederhana. |
| `dim_produk` | `produk_key` | `produk_id` | **Tipe 2 (Historis)** | Perubahan `standard_cost` dilacak menggunakan `date_from`, `date_to`, dan `is_current` agar valuasi stok historis tetap akurat sesuai periode transaksi. |

---

## 4. Desain Cube OLAP (Mondrian)

Desain kubus multidimensi `InventoryCube` disusun di atas tabel fakta `fact_inventory` sebagai cetak biru pembuatan skema Mondrian (`olap/schema.xml`) pada tahapan berikutnya. Dimensi `Waktu` dirancang di tingkat *Schema* sebagai *Shared Dimension* agar dapat dipanggil melalui `DimensionUsage`, serta dilengkapi `ordinalColumn="bulan"` pada level `Bulan` agar urutan bulan tampil kronologis dari Januari hingga Desember.

| Komponen | Nama | Sumber Tabel / Kolom | Hierarki / Level / Rumus | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| **Cube** | `InventoryCube` | `fact_inventory` | — | Tabel fakta utama persediaan |
| **Shared Dimension** | `Waktu` (`DimensionUsage`) | `dim_tanggal` (`foreignKey="tanggal_key"`) | `Tahun` (`tahun`) → `Kuartal` (`kuartal`) → `Bulan` (`nama_bulan`, `ordinalColumn="bulan"`) → `Tanggal` (`tanggal`) | Didefinisikan di level *Schema* agar dapat dipakai ulang |
| **Dimension** | `Kategori` | `dim_kategori` (`foreignKey="kategori_key"`) | `Nama Kategori` (`nama_kategori`) → `Nama Subkategori` (`nama_subkategori`) | Mendukung *drill-down* Q1 dan Q5 |
| **Dimension** | `Produk` | `dim_produk` (`foreignKey="produk_key"`) | `Nama Produk` (`nama_produk`) dengan properti `nomor_produk` dan `reorder_point` | Mengikuti versi biaya SCD Tipe 2 |
| **Dimension** | `Lokasi` | `dim_lokasi` (`foreignKey="lokasi_key"`) | `Nama Lokasi` (`nama_lokasi`) | Analisis distribusi stok antar lokasi (Q3) |
| **Dimension** | `Rak` | `dim_rak` (`foreignKey="rak_key"`) | `Shelf` (`shelf`) → `Bin` (`bin`) | Posisi fisik penyimpanan |
| **Measure** | `Total Stok` | `fact_inventory.quantity_stok` | `sum` | Total unit barang tersimpan |
| **Measure** | `Total Nilai Stok` | `fact_inventory.nilai_stok` | `sum` | Total valuasi biaya standar |
| **Measure** | `Jumlah Catatan Stok` | `fact_inventory.inventory_key` | `count` | Jumlah baris *snapshot* stok |
| **Calculated Member** | `Rata-Rata Biaya Unit` | Turunan MDX | `[Measures].[Total Nilai Stok] / [Measures].[Total Stok]` | Format `#,##0.0000` (rata-rata tertimbang biaya standar per unit) |
| **Calculated Member** | `Persentase Nilai Stok` | Turunan MDX | `[Measures].[Total Nilai Stok] / ([Measures].[Total Nilai Stok], [Kategori].[All Kategori])` | Format `0.00%` (proporsi nilai stok kategori terhadap total keseluruhan) |

---

## 5. Wireframe Dashboard dan Keterwakilan Pertanyaan Bisnis

Rancangan tata letak dashboard disusun agar kelima pertanyaan bisnis *Inventory Management* (Q1–Q5) terwakili secara eksplisit. Setiap komponen visual pada *wireframe* diberi label nomor pertanyaan bisnis yang dijawabnya sehingga alur pembacaan dari ringkasan eksekutif hingga rincian produk kritis terlihat jelas.

| Nomor Visual | Pertanyaan Bisnis | Bentuk Visualisasi | Dimensi & Measure |
| :---: | :--- | :--- | :--- |
| **V1** | **Q1:** Berapa jumlah stok per kategori produk? | Horizontal Bar Chart (*drill-down*) | `nama_kategori` → `nama_subkategori`, `Total Stok` |
| **V2** | **Q2:** Produk mana yang memiliki stok tertinggi dan terendah? | Tabel Top 10 & Bottom 10 Produk | `nama_produk`, `nomor_produk`, `Total Stok`, `Rata-Rata Biaya Unit` |
| **V3** | **Q3:** Lokasi gudang mana yang memiliki jumlah stok terbesar? | Column Chart / Treemap | `nama_lokasi` (filter `shelf` / `bin`), `Total Stok` |
| **V4** | **Q4:** Produk mana saja yang stoknya berada di bawah *reorder point*? | Tabel Peringatan Stok Kritis (*Exception Table*) | `nama_produk`, `Total Stok`, `reorder_point`, selisih stok |
| **V5** | **Q5:** Berapa estimasi total nilai stok berdasarkan biaya standar per kategori atau lokasi? | KPI Card & Stacked Bar Chart | `Total Nilai Stok`, `Rata-Rata Biaya Unit`, `nama_kategori` × `nama_lokasi`, filter `tahun` / `bulan` |

Perlu dicatat bahwa pertanyaan Q4 membandingkan akumulasi kuantitas stok terhadap atribut `reorder_point` pada level item produk. Apabila tidak dimodelkan sebagai *measure* atau *flag* khusus pada tabel fakta, evaluasi stok kritis tersebut perlu didukung melalui query SQL langsung pada lapisan pelaporan dashboard.

![Wireframe Dashboard Inventory Management](../docs/wireframe_dashboard.png)

---

## 6. Uji Koneksi Pentaho Data Integration (Spoon)

Instalasi Pentaho Data Integration (Spoon v9.4) telah disiapkan beserta driver JDBC MySQL (`mysql-connector-j-*.jar`) di dalam direktori `data-integration/lib/`. Koneksi ke database sumber `dwo` (`localhost:3306`) diuji menggunakan tipe `MySQL` (`Native JDBC`) dan menghasilkan status berhasil. Setelah koneksi tersimpan dan di-*share*, satu komponen `Table Input` sederhana berhasil dijalankan untuk menampilkan pratinjau baris data langsung dari tabel operasional di database `dwo`.

![Tangkapan Layar Uji Koneksi dan Table Input Pentaho Spoon](../docs/uji_pentaho_spoon.png)

---

## 7. Daftar Periksa Kesiapan Steering Review Pekan 11

- [x] Star schema versi 2 sesuai catatan sponsor
- [x] Star schema memakai `dim_tanggal` standar, `dim_produk` mengikuti struktur standar
- [x] Mapping lengkap untuk semua kolom dimensi dan fakta (`docs/mapping.md`)
- [x] Strategi SCD tertulis, minimal satu dimensi tipe 2 (`dim_produk`)
- [x] Urutan load tertulis
- [x] Tabel desain cube dengan minimal satu *calculated member*
- [x] *Wireframe* dashboard, semua pertanyaan bisnis (Q1–Q5) terwakili
- [x] Tangkapan layar Pentaho terhubung ke database sumber
- [x] Laporan `laporan/pekan-11.md` siap
