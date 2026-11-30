-- Validasi SQL untuk OLAP Cube Inventaris | MySQL 8.0.30
-- Jalankan setiap query secara terpisah di phpMyAdmin.
-- Bandingkan nama member dan nilai dengan hasil query.mdx.

-- Q1: Berapa total kuantitas stok berdasarkan kategori produk?
-- Penjelasan: JOIN menghubungkan fakta dengan kategori; SUM dan GROUP BY
-- menghasilkan total quantity_stok untuk setiap nama kategori.
SELECT
    k.nama_kategori,
    SUM(f.quantity_stok) AS total_kuantitas
FROM dwo_fakta.fact_inventory AS f
JOIN dwo_fakta.dim_kategori AS k
    ON f.kategori_key = k.kategori_key
GROUP BY
    k.nama_kategori
ORDER BY
    k.nama_kategori ASC;

-- Q2: Apa saja lima produk dengan total kuantitas
-- stok tertinggi dan lima produk dengan stok terendah?
-- Penjelasan: CTE menghitung total stok setiap produk. Dua LIMIT 5 memilih
-- kelompok tertinggi dan terendah, lalu UNION ALL menggabungkannya.
-- Kolom kelompok mengatur urutan: lima tertinggi, lalu lima terendah.
WITH total_stok AS (
    SELECT
        p.nama_produk,
        SUM(f.quantity_stok) AS total_kuantitas
    FROM dwo_fakta.fact_inventory AS f
    JOIN dwo_fakta.dim_produk AS p
        ON f.produk_key = p.produk_key
    GROUP BY
        p.produk_key,
        p.nama_produk
    HAVING SUM(f.quantity_stok) IS NOT NULL
)

SELECT
    nama_produk,
    total_kuantitas
FROM (
    (
        SELECT *, 1 AS kelompok
        FROM total_stok
        ORDER BY total_kuantitas DESC
        LIMIT 5
    )

    UNION ALL

    (
        SELECT *, 2 AS kelompok
        FROM total_stok
        ORDER BY total_kuantitas ASC
        LIMIT 5
    )
) AS hasil
ORDER BY
    kelompok,
    CASE WHEN kelompok = 1 THEN total_kuantitas END DESC,
    CASE WHEN kelompok = 2 THEN total_kuantitas END ASC;

-- Q3: Lokasi penyimpanan mana yang memiliki total kuantitas stok terbesar?
-- Penjelasan: Mengelompokkan stok per lokasi dan mengurutkannya menurun.
SELECT
    l.nama_lokasi,
    SUM(f.quantity_stok) AS total_kuantitas
FROM dwo_fakta.fact_inventory AS f
JOIN dwo_fakta.dim_lokasi AS l
    ON f.lokasi_key = l.lokasi_key
GROUP BY
    l.lokasi_key,
    l.nama_lokasi
ORDER BY total_kuantitas DESC;

-- Q4: Produk apa saja yang memiliki total kuantitas stok di bawah reorder point?
-- Penjelasan: HAVING membandingkan total stok per produk dengan reorder_point.
-- WHERE mengabaikan reorder point NULL; hasil diurutkan menaik.
SELECT
    p.nama_produk,
    SUM(f.quantity_stok) AS total_kuantitas,
    p.reorder_point
FROM dwo_fakta.fact_inventory AS f
JOIN dwo_fakta.dim_produk AS p
    ON f.produk_key = p.produk_key
WHERE p.reorder_point IS NOT NULL
GROUP BY
    p.produk_key,
    p.nama_produk,
    p.reorder_point
HAVING
    SUM(f.quantity_stok) < p.reorder_point
ORDER BY total_kuantitas ASC;

-- Q5: Berapa total nilai persediaan berdasarkan kategori produk dan lokasi penyimpanan?
-- Penjelasan: Menggabungkan fakta, kategori dan lokasi; menjumlahkan nilai_stok
-- per kombinasi kategori-lokasi. Pembulatan dua desimal mengikuti format MDX.
SELECT
    k.nama_kategori,
    l.nama_lokasi,
    ROUND(SUM(f.nilai_stok), 2)
        AS total_nilai_persediaan
FROM dwo_fakta.fact_inventory AS f
JOIN dwo_fakta.dim_kategori AS k
    ON f.kategori_key = k.kategori_key
JOIN dwo_fakta.dim_lokasi AS l
    ON f.lokasi_key = l.lokasi_key
GROUP BY
    k.nama_kategori,
    l.lokasi_key,
    l.nama_lokasi
ORDER BY
    k.nama_kategori ASC,
    l.nama_lokasi ASC;

-- Catatan: Semua query mencakup seluruh periode, bukan khusus stok terkini.
-- Q2: Jika ada nilai seri pada batas lima besar/kecil, pilihan produk dapat berbeda.
