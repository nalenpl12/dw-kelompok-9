# Deployment AdventureWorks — Kelompok 9

Panduan demonstrasi aplikasi Analisis Pergerakan Persediaan AdventureWorks melalui Apache Virtual Host, reverse proxy Tomcat, dan Cloudflare Quick Tunnel. Aplikasi tetap di-host pada laptop Windows; Cloudflare menyediakan akses HTTPS sementara.

## Arsitektur

```text
Browser (HTTPS)
  -> Cloudflare Quick Tunnel
  -> cloudflared
  -> Apache 127.0.0.1:82
       |-- /, /analysis, /api/api.php -> PHP PDO
       |-- /olap-adventureworks/ -> Tomcat 127.0.0.1:8080
                                   -> Mondrian / JPivot
       PHP dan Mondrian -> MariaDB dwo_fakta (3306; aw_baca, SELECT)
```

Lingkungan uji yang dilaporkan: Apache XAMPP 2.4.58, PHP Apache 8.2.12, MariaDB 10.4.32, Tomcat 8.5.96, Java 8, Mondrian 3.5.0, JPivot dengan patch `withLocus()`, dan cloudflared 2026.12.0. PHP CLI 8.4.16 digunakan pada pengembangan awal, tetapi PHP Development Server tidak diperlukan pada mode Apache.

## 1. Prasyarat

- Database `dwo_fakta` telah diisi melalui ETL, user `aw_baca` memiliki hak SELECT saja.
- File lokal `app/api/config.php` dan `olap-view/koneksi.json` telah dikonfigurasi sesuai README proyek.
- OLAP telah di-generate dan dipasang pada `C:/xampp/tomcat/webapps/olap-adventureworks`, dengan runtime kompatibel serta patch JPivot yang diperlukan. Jangan menimpa instalasi Northwind.
- Apache, MariaDB, dan Tomcat tersedia di XAMPP. Port 82 bebas.
- Cloudflared tersedia (`winget install --id Cloudflare.cloudflared --exact`, kemudian buka CMD baru dan jalankan `cloudflared --version`).

## 2. Konfigurasi Apache

1. Backup `C:/xampp/apache/conf/httpd.conf` dan `C:/xampp/apache/conf/extra/httpd-vhosts.conf` di luar document root.
2. Pada `httpd.conf`, tambahkan `Listen 127.0.0.1:82` jika belum ada. Pertahankan konfigurasi Listen lain yang digunakan XAMPP.
3. Pastikan `proxy_module`, `proxy_http_module`, `rewrite_module`, dan `headers_module` aktif, serta `Include conf/extra/httpd-vhosts.conf` aktif. Jangan menduplikasi LoadModule.
4. Gunakan [contoh Virtual Host](httpd-vhosts.example.conf) pada `httpd-vhosts.conf`. Sesuaikan kedua path `DocumentRoot` dan `Directory` dengan folder `dashboard/app` aktual. Jangan menduplikasi virtual host port 82 yang sudah ada.
5. Validasi dari CMD:

```cmd
cd /d C:\xampp\apache\bin
httpd.exe -t
httpd.exe -S
```

Pastikan `Syntax OK`, tidak ada warning DocumentRoot, dan virtual host `127.0.0.1:82` terdaftar. Restart Apache.

## 3. Navigasi lintas server

- Pada `app/assets/config.js`, gunakan `api: 'api/api.php'` dan `olap: '/olap-adventureworks/'`; pertahankan identitas aplikasi lainnya.
- Pada `olap-view/koneksi.json` lokal, gunakan `"url_dashboard": "/"` dan `"url_analysis": "/analysis"`. Password tetap lokal.
- Untuk pemasangan baru, jalankan generator dan deployment sesuai README OLAP. Untuk instalasi AdventureWorks yang sudah berfungsi, jalankan `python buat_query.py` dari folder `olap-view`, stop Tomcat, backup file lama di luar webapps, lalu salin `WEB-INF/nav.jspf` hasil generator ke `C:/xampp/tomcat/webapps/olap-adventureworks/WEB-INF/nav.jspf`. Start Tomcat. Tidak perlu menjalankan deploy_aw.py lagi hanya untuk perubahan navigasi.
- Karena URL sekarang relatif terhadap Apache, port 8001 dan 8080 bukan alamat utama untuk navigasi lintas halaman.

## 4. Pengujian lokal

Start Apache, MySQL, dan Tomcat. Buka:

| Halaman | URL |
|---|---|
| Dashboard | http://127.0.0.1:82/ |
| Analysis | http://127.0.0.1:82/analysis |
| API | http://127.0.0.1:82/api/api.php?q=stok_kategori |
| OLAP | http://127.0.0.1:82/olap-adventureworks/ |

Periksa navigasi dua arah, lima visualisasi, penjelajah, lima query MDX dan fungsi JPivot. API stok per kategori harus menghasilkan total stok 306.810 unit pada baseline data yang diuji. Jika API HTTP 500, periksa `C:/xampp/apache/logs/aw-analysis-error.log` dan status MariaDB; connection refused dapat berarti MySQL berhenti.

Pastikan URL `/api/config.php`, `/api/config.example.php`, `/phpmyadmin/`, `/olap-adventureworks/xmla`, `/olap-adventureworks/testpage.jsp`, `/olap-adventureworks/WEB-INF/`, dan `/olap-adventureworks/META-INF/` tidak dapat diakses. Ini pemeriksaan dasar, bukan audit keamanan menyeluruh.

## 5. Cloudflare Quick Tunnel

Metode yang dipilih untuk demonstrasi singkat adalah Quick Tunnel tanpa autentikasi pengunjung (tanpa username/password atau OTP). Tidak memerlukan domain sendiri. Contoh Virtual Host tidak memuat blok Basic Authentication. Jika pernah mengaktifkan Basic Authentication, hapus blok autentikasi tersebut dari Virtual Host, tetapi pertahankan aturan penolakan akses URL sensitif. Validasi sintaks Apache dan restart setelah perubahan.

Akses tanpa autentikasi bersifat publik bagi siapa pun yang memiliki URL. Gunakan hanya data demonstrasi yang boleh dipublikasikan, dalam waktu sesingkat mungkin. Runtime Tomcat/Mondrian/JPivot lama memiliki risiko keamanan; alamat acak bukan kontrol akses. Quick Tunnel tidak memiliki jaminan uptime dan tidak ditujukan untuk produksi.

Dengan Apache, MySQL, Tomcat, dan internet aktif, jalankan di CMD:

```cmd
cloudflared tunnel --url http://127.0.0.1:82
```

Gunakan URL HTTPS `*.trycloudflare.com` yang benar-benar diberikan CMD. Jangan menyimpan URL sementara sebagai alamat permanen di kode atau README. Jangan tutup CMD ketika demo berlangsung. Tidak perlu membuat tunnel terpisah untuk MySQL, Tomcat, atau phpMyAdmin, dan tidak perlu port forwarding router.

Jika log melaporkan kegagalan QUIC melalui IPv6, alternatif pengujian adalah:

```cmd
cloudflared tunnel --url http://127.0.0.1:82 --protocol http2 --edge-ip-version 4
```

Status `Registered tunnel connection` hanya membuktikan koneksi ke edge; uji akses browser secara terpisah. Pada pengujian terakhir, akses publik tanpa autentikasi belum terkonfirmasi berhasil. Jangan menganggap perubahan transport menjamin masalah akses selesai.

## 6. Validasi melalui internet dan penghentian

Uji melalui HP dengan data seluler: Dashboard, Analysis, OLAP, filter, penjelajah, drill/pivot, dan navigasi tetap pada hostname HTTPS yang sama. Pastikan laman utama tidak meminta login dan uji lagi seluruh URL sensitif. Jika muncul redirect ke localhost atau HTTP, hentikan publikasi dan periksa konfigurasi proxy/redirect sebelum melanjutkan.

Setelah demo, tekan `Ctrl+C` di CMD cloudflared. URL Quick Tunnel dapat berubah ketika dibuat ulang. Laptop harus menyala dan layanan berjalan selama akses diperlukan. Tidak perlu menjalankan Pentaho, DBeaver, VS Code, atau PHP Development Server untuk demo.

## 7. Keamanan repository

Commit hanya konfigurasi contoh tanpa kredensial. Jangan commit `config.php`, `koneksi.json`, file `.htpasswd`, token Cloudflare, JSP query hasil generate, file backup/log sensitif atau folder instalasi Tomcat. Simpan path lokal dan password aktual di komputer masing-masing. Jika kredensial pernah terunggah, rotasi dan koordinasikan pembersihan riwayat Git.

Referensi: [Panduan Quick Tunnel](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/), [Apache reverse proxy](https://httpd.apache.org/docs/2.4/howto/reverse_proxy.html).
