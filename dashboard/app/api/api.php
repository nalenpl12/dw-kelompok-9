<?php
/**
 * API baca-saja — Analisis Pergerakan Persediaan AdventureWorks.
 * Basis: dwo_fakta; pertanyaan bisnis P1–P5 dan validation.sql kelompok.
 * Filter: kategori (nama), lokasi (lokasi_key), produk (produk_key).
 * P4: filter menentukan produk kandidat, tetapi stok dihitung di semua lokasi.
 */
declare(strict_types=1);
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

const DARI = 'FROM fact_inventory f
 JOIN dim_produk p ON p.produk_key = f.produk_key
 JOIN dim_kategori k ON k.kategori_key = f.kategori_key
 JOIN dim_lokasi l ON l.lokasi_key = f.lokasi_key';

function teks(string $nama, string $default = ''): string {
    $v = $_GET[$nama] ?? $default;
    if (!is_string($v) || strlen($v) > 200) {
        throw new InvalidArgumentException('Parameter tidak valid: ' . $nama);
    }
    return $v;
}
function keyFilter(string $nama): ?int {
    $v = teks($nama);
    if ($v === '') return null;
    $n = filter_var($v, FILTER_VALIDATE_INT);
    if ($n === false) throw new InvalidArgumentException('Parameter harus berupa key numerik: ' . $nama);
    return $n;
}
function filter(?string $kategori, ?int $lokasi, ?int $produk): array {
    $w = ['1=1']; $p = [];
    if ($kategori !== null && $kategori !== '') { $w[] = 'k.nama_kategori = :kategori'; $p[':kategori'] = $kategori; }
    if ($lokasi !== null) { $w[] = 'f.lokasi_key = :lokasi'; $p[':lokasi'] = $lokasi; }
    if ($produk !== null) { $w[] = 'f.produk_key = :produk'; $p[':produk'] = $produk; }
    return ['WHERE ' . implode(' AND ', $w), $p];
}
function ambil(PDO $db, string $sql, array $param = []): array {
    $st = $db->prepare($sql);
    foreach ($param as $k => $v) {
        $st->bindValue($k, $v, is_int($v) ? PDO::PARAM_INT : PDO::PARAM_STR);
    }
    $st->execute();
    return $st->fetchAll();
}
function angka(array $rows, array $ints = [], array $floats = []): array {
    foreach ($rows as &$r) {
        foreach ($ints as $k) if (isset($r[$k])) $r[$k] = (int)$r[$k];
        foreach ($floats as $k) if (isset($r[$k])) $r[$k] = (float)$r[$k];
    }
    unset($r);
    return $rows;
}
function stokKategori(PDO $db, string $w, array $p): array {
    return angka(ambil($db, 'SELECT k.nama_kategori, SUM(f.quantity_stok) AS total_kuantitas ' . DARI . " $w GROUP BY k.nama_kategori ORDER BY k.nama_kategori", $p), ['total_kuantitas']);
}
function stokProduk(PDO $db, string $w, array $p): array {
    $sql = 'SELECT p.produk_key, p.nama_produk, SUM(f.quantity_stok) AS total_kuantitas ' . DARI . " $w GROUP BY p.produk_key, p.nama_produk HAVING SUM(f.quantity_stok) IS NOT NULL";
    return [
        'top' => angka(ambil($db, $sql . ' ORDER BY total_kuantitas DESC, p.produk_key ASC LIMIT 10', $p), ['produk_key','total_kuantitas']),
        'bottom' => angka(ambil($db, $sql . ' ORDER BY total_kuantitas ASC, p.produk_key ASC LIMIT 10', $p), ['produk_key','total_kuantitas'])
    ];
}
function stokLokasi(PDO $db, string $w, array $p): array {
    return angka(ambil($db, 'SELECT l.lokasi_key, l.nama_lokasi, SUM(f.quantity_stok) AS total_kuantitas ' . DARI . " $w GROUP BY l.lokasi_key, l.nama_lokasi ORDER BY total_kuantitas DESC, l.lokasi_key ASC", $p), ['lokasi_key','total_kuantitas']);
}
function reorder(PDO $db, string $w, array $p): array {
    // Pilih produk sesuai filter, lalu hitung stok total produk di semua lokasi.
    $kandidat = 'SELECT DISTINCT f.produk_key ' . DARI . " $w";
    $sql = 'SELECT p.produk_key, p.nama_produk, SUM(f.quantity_stok) AS total_kuantitas,
            p.reorder_point, p.reorder_point - SUM(f.quantity_stok) AS kekurangan
            FROM fact_inventory f JOIN dim_produk p ON p.produk_key = f.produk_key
            WHERE p.reorder_point IS NOT NULL AND f.produk_key IN (' . $kandidat . ')
            GROUP BY p.produk_key, p.nama_produk, p.reorder_point
            HAVING SUM(f.quantity_stok) < p.reorder_point
            ORDER BY total_kuantitas ASC, p.produk_key ASC';
    return angka(ambil($db, $sql, $p), ['produk_key','total_kuantitas','reorder_point','kekurangan']);
}
function nilaiStok(PDO $db, string $w, array $p): array {
    return angka(ambil($db, 'SELECT k.nama_kategori, l.lokasi_key, l.nama_lokasi,
        ROUND(SUM(f.nilai_stok),2) AS total_nilai_persediaan ' . DARI . " $w GROUP BY k.nama_kategori, l.lokasi_key, l.nama_lokasi ORDER BY k.nama_kategori, l.nama_lokasi, l.lokasi_key", $p), ['lokasi_key'], ['total_nilai_persediaan']);
}
function analisis(PDO $db, string $w, array $p): array {
    $ringkasan = angka(ambil($db, 'SELECT COUNT(*) AS jumlah_catatan,
        COUNT(DISTINCT f.produk_key) AS jumlah_produk, COUNT(DISTINCT f.lokasi_key) AS jumlah_lokasi,
        COALESCE(SUM(f.quantity_stok),0) AS total_kuantitas,
        COALESCE(ROUND(SUM(f.nilai_stok),2),0) AS total_nilai_persediaan,
        COALESCE(SUM(CASE WHEN f.unit_cost = 0 THEN 1 ELSE 0 END),0) AS cost_nol,
        COALESCE(SUM(CASE WHEN f.quantity_stok = 0 THEN 1 ELSE 0 END),0) AS quantity_nol,
        COALESCE(SUM(CASE WHEN f.unit_cost = 0 THEN f.quantity_stok ELSE 0 END),0) AS stok_cost_nol,
        COUNT(DISTINCT f.tanggal_key) AS jumlah_tanggal,
        MIN(t.tanggal) AS tanggal_awal, MAX(t.tanggal) AS tanggal_akhir '
        . DARI . " LEFT JOIN dim_tanggal t ON t.tanggal_key = f.tanggal_key $w", $p),
        ['jumlah_catatan','jumlah_produk','jumlah_lokasi','total_kuantitas','cost_nol','quantity_nol','stok_cost_nol','jumlah_tanggal'], ['total_nilai_persediaan'])[0];
    $ringkasan['jumlah_produk_dimensi'] = (int)ambil($db, 'SELECT COUNT(*) AS n FROM dim_produk')[0]['n'];
    $ringkasan['produk_tanpa_fakta'] = (int)ambil($db, 'SELECT COUNT(*) AS n FROM dim_produk p WHERE NOT EXISTS (SELECT 1 FROM fact_inventory f WHERE f.produk_key=p.produk_key)')[0]['n'];
    $kategori = stokKategori($db,$w,$p);
    usort($kategori, fn($a,$b) => ($b['total_kuantitas'] <=> $a['total_kuantitas']) ?: strcmp($a['nama_kategori'] ?? '',$b['nama_kategori'] ?? ''));
    $lokasi = stokLokasi($db,$w,$p);
    foreach ($kategori as &$r) $r['porsi'] = $ringkasan['total_kuantitas'] ? $r['total_kuantitas'] / $ringkasan['total_kuantitas'] : null;
    unset($r);
    foreach ($lokasi as &$r) $r['porsi'] = $ringkasan['total_kuantitas'] ? $r['total_kuantitas'] / $ringkasan['total_kuantitas'] : null;
    unset($r);
    $reorder = reorder($db,$w,$p);
    $ringkasan['jumlah_produk_reorder'] = count($reorder);
    $ringkasan['jumlah_kekurangan'] = array_sum(array_column($reorder,'kekurangan'));
    $ringkasan['porsi_cost_nol'] = $ringkasan['jumlah_catatan'] ? $ringkasan['cost_nol']/$ringkasan['jumlah_catatan'] : null;
    $nilaiKategori = angka(ambil($db, 'SELECT k.nama_kategori, ROUND(SUM(f.nilai_stok),2) AS total_nilai_persediaan ' . DARI . " $w GROUP BY k.nama_kategori ORDER BY total_nilai_persediaan DESC, k.nama_kategori",$p),[],['total_nilai_persediaan']);
    foreach ($nilaiKategori as &$r) $r['porsi'] = $ringkasan['total_nilai_persediaan'] ? $r['total_nilai_persediaan']/$ringkasan['total_nilai_persediaan'] : null;
    unset($r);
    return ['ringkasan'=>$ringkasan,'kategori'=>$kategori,'produk'=>stokProduk($db,$w,$p),'lokasi'=>$lokasi,'reorder'=>$reorder,'nilai_kategori'=>$nilaiKategori,'nilai_stok'=>nilaiStok($db,$w,$p)];
}
function detail(PDO $db, string $w, array $p): array {
    $cari = trim(teks('cari'));
    $hal = filter_var(teks('hal','1'), FILTER_VALIDATE_INT, ['options'=>['min_range'=>1,'max_range'=>1000000]]);
    if ($hal === false) throw new InvalidArgumentException('Halaman tidak valid');
    if ($cari !== '') {
        $w .= ' AND (p.nama_produk LIKE :cari1 OR p.nomor_produk LIKE :cari2 OR l.nama_lokasi LIKE :cari3 OR k.nama_kategori LIKE :cari4)';
        foreach (range(1,4) as $i) $p[':cari'.$i] = '%'.$cari.'%';
    }
    $dari = DARI . ' LEFT JOIN dim_tanggal t ON t.tanggal_key=f.tanggal_key LEFT JOIN dim_rak r ON r.rak_key=f.rak_key';
    $total = (int)ambil($db,'SELECT COUNT(*) AS n ' . $dari . " $w",$p)[0]['n'];
    $perHal = 20;
    $p[':batas'] = $perHal; $p[':offset'] = ($hal-1)*$perHal;
    $rows = angka(ambil($db,'SELECT f.inventory_key, t.tanggal, p.produk_key, p.nama_produk, p.nomor_produk,
      k.nama_kategori, k.nama_subkategori, l.nama_lokasi, r.shelf, r.bin,
      f.quantity_stok, f.unit_cost, f.nilai_stok, p.reorder_point ' . $dari . " $w ORDER BY f.inventory_key LIMIT :batas OFFSET :offset",$p),['inventory_key','produk_key','quantity_stok','reorder_point','bin'],['unit_cost','nilai_stok']);
    return ['hal'=>$hal,'per_hal'=>$perHal,'total'=>$total,'jumlah_halaman'=>(int)ceil($total/$perHal),'data'=>$rows];
}
try {
    $q = teks('q');
    $allowed = ['kategori','lokasi','produk','stok_kategori','stok_produk','stok_lokasi','reorder','nilai_stok','analisis','detail'];
    if (!in_array($q,$allowed,true)) throw new InvalidArgumentException('Endpoint tidak dikenal');
    [$w,$p] = filter(teks('kategori'),keyFilter('lokasi'),keyFilter('produk'));
    $cfg = require __DIR__ . '/config.php';
    $db = new PDO($cfg['dsn'],$cfg['user'],$cfg['pass'],[
        PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE=>PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES=>false
    ]);
    switch ($q) {
        case 'kategori': $out = ambil($db,'SELECT DISTINCT k.nama_kategori ' . DARI . ' ORDER BY k.nama_kategori'); break;
        case 'lokasi': $out = angka(ambil($db,'SELECT DISTINCT l.lokasi_key,l.nama_lokasi ' . DARI . ' ORDER BY l.nama_lokasi,l.lokasi_key'),['lokasi_key']); break;
        case 'produk': $out = angka(ambil($db,'SELECT DISTINCT p.produk_key,p.nama_produk,p.nomor_produk ' . DARI . ' ORDER BY p.nama_produk,p.produk_key'),['produk_key']); break;
        case 'stok_kategori': $out = stokKategori($db,$w,$p); break;
        case 'stok_produk': $out = stokProduk($db,$w,$p); break;
        case 'stok_lokasi': $out = stokLokasi($db,$w,$p); break;
        case 'reorder': $out = reorder($db,$w,$p); break;
        case 'nilai_stok': $out = nilaiStok($db,$w,$p); break;
        case 'analisis': $out = analisis($db,$w,$p); break;
        case 'detail': $out = detail($db,$w,$p); break;
    }
    echo json_encode($out, JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE | JSON_THROW_ON_ERROR);
} catch (InvalidArgumentException $e) {
    http_response_code(400);
    echo json_encode(['error'=>$e->getMessage()],JSON_UNESCAPED_UNICODE);
} catch (Throwable $e) {
    error_log('AdventureWorks API: '.$e->getMessage());
    http_response_code(500);
    echo json_encode(['error'=>'Data gagal dimuat. Periksa koneksi dan log PHP.'],JSON_UNESCAPED_UNICODE);
}
