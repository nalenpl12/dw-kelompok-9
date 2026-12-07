# Validasi Konsistensi Angka — Analisis Pergerakan Persediaan AdventureWorks

## Identitas pengujian

- Tanggal pengujian: 07 Desember 2026
- Penguji: Kelompok 9
- Database: `dwo_fakta`
- Cube: `Inventaris`
- Kondisi: tanpa filter, Analysis tanpa simulasi, MDX awal.

## 1. Pencocokan hasil

Angka SQL di bawah merupakan acuan pemeriksaan sebelumnya. Berdasarkan konfirmasi penguji, hasil Dashboard, Analysis, dan OLAP View sesuai dengan SQL pembanding. Angka yang tidak ditampilkan langsung diperoleh dari agregasi baris yang relevan. Dokumentasi ini mencatat hasil pengujian yang dikonfirmasi oleh penguji. Hasil dapat diperiksa ulang melalui aplikasi dan SQL pembanding.

| P | Indikator | SQL acuan | Dashboard | Analysis | OLAP | Status |
|---|---|---:|---:|---:|---:|---|
| P1 | Total stok | 306.810 | 306.810 | 306.810 | 306.810 | Cocok |
| P1 | Tanpa Kategori | 228.992 | 228.992 | 228.992 | 228.992 | Cocok |
| P1 | Components | 47.214 | 47.214 | 47.214 | 47.214 | Cocok |
| P2 | Stok Hex Nut 7 | 1.911 | 1.911 | 1.911 | 1.911 | Cocok |
| P2 | Produk stok nol dalam Bottom 10 | 4 | 4 | 4 | 4 | Cocok |
| P3 | Subassembly | 88.422 | 88.422 | 88.422 | 88.422 | Cocok |
| P3 | Miscellaneous Storage | 77.882 | 77.882 | 77.882 | 77.882 | Cocok |
| P4 | Produk di bawah reorder point | 7 | 7 | 7 | 7 | Cocok |
| P4 | Total kekurangan terhadap reorder point | 106 | 106 | 106 | 106 | Cocok |
| P5 | Total estimasi nilai persediaan | 19.225.834,03 | 19.225.834,03 | 19.225.834,03 | 19.225.834,03 | Cocok |
| P5 | Nilai persediaan Bikes | 14.623.652,53 | 14.623.652,53 | 14.623.652,53 | 14.623.652,53 | Cocok |

Catatan: Jika tidak tersedia sebagai angka langsung, hitung dari baris relevan tanpa menghitung subtotal dua kali. Bandingkan nilai uang pada presisi dua desimal dan catat selisih pembulatan jika ada. Cocokkan juga seluruh rincian lima query dengan `olap-view/hasil-yang-diharapkan.md`.

## 2. Pengujian filter setara

| Kasus | SQL acuan | Dashboard | OLAP | Status |
|---|---:|---:|---:|---|
| Kategori Components, total kuantitas | 47.214 | 47.214 | 47.214 | Cocok |
| Lokasi Subassembly, total kuantitas | 88.422 | 88.422 | 88.422 | Cocok |

Status filter dicatat berdasarkan konfirmasi bahwa seluruh pengujian telah sesuai. Pastikan dua kasus di atas memang termasuk dalam pengujian yang dilakukan; jika belum, ubah status menjadi Belum diuji.

Analysis utama tanpa filter global, sehingga tidak dibandingkan dengan Dashboard yang sedang difilter. Penjelajah mempunyai filter sendiri.

```sql
SELECT SUM(f.quantity_stok) AS total_kuantitas
FROM dwo_fakta.fact_inventory f
JOIN dwo_fakta.dim_kategori k ON f.kategori_key = k.kategori_key
WHERE k.nama_kategori = 'Components';

SELECT SUM(f.quantity_stok) AS total_kuantitas
FROM dwo_fakta.fact_inventory f
JOIN dwo_fakta.dim_lokasi l ON f.lokasi_key = l.lokasi_key
WHERE l.nama_lokasi = 'Subassembly';
```

## 3. Definisi dan batasan

- Kuantitas: SUM(quantity_stok); nilai: SUM(nilai_stok), estimasi berbasis biaya standar dalam satuan mata uang sumber.
- P2: 10 produk teratas dan 10 terbawah berdasarkan agregat stok; peringkat hanya untuk produk dengan fakta. Urutan atau keanggotaan pada nilai seri di batas peringkat dapat berbeda; periksa nilai dan catat perbedaannya.
- P4: stok total per produk dibandingkan dengan reorder_point. Pada Dashboard, filter lokasi memilih kandidat produk, sedangkan stok kandidat dijumlahkan dari seluruh lokasi. MDX awal P4 tanpa filter lokasi. Jangan menyamakan P4 yang menggunakan slicer lokasi biasa dengan kebijakan kandidat Dashboard.
- P5: kombinasi tanpa fakta berbeda dengan nilai nol; jangan mengubah sel kosong menjadi nol. Nilai nol dari biaya nol dipertahankan.
- ModifiedDate bukan periode arus barang; Dashboard tidak menggunakan filter waktu. Panduan pertemuan 14 menyebut perbandingan per tahun; konfirmasikan penerapan validasi per dimensi bisnis kepada dosen. Jika diperlukan, uji tahun modifikasi secara teknis di SQL dan OLAP tanpa mengartikan hasilnya sebagai tren persediaan.

## 4. Bukti validasi dan reproduksi hasil

Bukti utama kesesuaian angka disajikan dalam tabel pencocokan hasil (bagian 1) dan tabel pengujian filter (bagian 2). Pengujian dapat direproduksi menggunakan sumber berikut.

| Dokumen atau komponen | Kegunaan |
|---|---|
| [validation.sql](validation.sql) | SQL pembanding asli kelompok untuk P1–P5; Q2 versi awal menggunakan Top & Bottom 5. |
| [queries.json](../olap-view/queries.json) | MDX dan SQL pembanding implementasi akhir P1–P5, termasuk Top & Bottom 10 pada Q2. |
| [hasil-yang-diharapkan.md](../olap-view/hasil-yang-diharapkan.md) | Hasil SQL pembanding yang dihasilkan oleh `cek_query.py` pada lingkungan pengujian. |
| [Dashboard](http://localhost:8001/index.html) | Visualisasi kelima pertanyaan bisnis dan filter global. |
| [Analysis](http://localhost:8001/analysis.html) | Narasi, angka pendukung, rekomendasi, dan penjelajah data. |
| [OLAP View](http://localhost:8080/olap-adventureworks/) | Pengujian lima query MDX melalui Mondrian dan JPivot. |

Untuk mengulangi pemeriksaan, jalankan MySQL, PHP Server, dan Tomcat, lalu buka ketiga halaman aplikasi. Gunakan kondisi filter yang sama dengan SQL pembanding. Untuk P2 gunakan SQL pada `queries.json` agar jumlah peringkat sesuai implementasi akhir. SQL untuk dua kasus filter tersedia pada bagian 2.

Tangkapan layar bersifat opsional sebagai bukti pendukung; dokumentasi ini tidak mengklaim adanya lampiran screenshot. Pemeriksaan langsung dapat dilakukan saat demo. Pastikan file hasil SQL tersedia setelah menjalankan `cek_query.py`; alamat localhost di atas berlaku pada lingkungan pengujian.

## 5. Kesimpulan

- Jumlah indikator cocok: 11 / 11 (100% dari indikator yang diperiksa).
- Selisih: tidak ada selisih yang dilaporkan pada indikator yang diperiksa.
- Status pengujian angka: lulus berdasarkan konfirmasi penguji.
- Status dokumentasi: lengkapi identitas pengujian dan pastikan dokumen pembanding tersedia. Konfirmasi kepada dosen mengenai ketentuan perbandingan per tahun masih diperlukan.

Berdasarkan hasil pengujian, kelima pertanyaan bisnis menghasilkan angka yang konsisten antara Dashboard, Analysis, OLAP View, dan SQL pembanding pada cakupan dan definisi perhitungan yang setara. Kesimpulan ini terbatas pada indikator dan kasus uji yang didokumentasikan.

Acuan tugas: https://dwo.kubela.id/pertemuan-14.html
