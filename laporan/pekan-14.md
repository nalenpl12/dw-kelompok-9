# Laporan Progres Data Warehouse — Pekan 14

**Kelompok:** 9 (`dw-kelompok-9`)  
**Studi Kasus:** Inventory Management (AdventureWorks)  
**Database Sumber & Target:** `dwo` $\rightarrow$ `dwo_fakta` (MariaDB / MySQL)  
**Tools OLAP:** Pentaho Schema Workbench & Mondrian OLAP Engine  

---

## 1. Perancangan & Validasi Skema OLAP (`olap/schema.xml`)

Skema OLAP `<Schema name="dwo">` dibangun di atas tabel fakta dan dimensi pada database `dwo_fakta`, serta telah divalidasi di Pentaho Schema Workbench tanpa elemen berwarna merah:

1. **Cube `Inventaris` (`dwo_fakta.fact_inventory`)**: Memetakan metrik persediaan terhadap lima dimensi aktif, yaitu `Waktu`, `Kategori`, `Produk`, `Lokasi`, dan `Rak`.
2. **Dimensi Waktu melalui `DimensionUsage`**: Dimensi `Waktu` (`type="TimeDimension"`) didefinisikan pada tingkat `<Schema>` menggunakan tabel `dim_tanggal` (`primaryKey="tanggal_key"`), kemudian direferensikan ke dalam cube melalui `<DimensionUsage name="Waktu" source="Waktu" foreignKey="tanggal_key"/>`.
3. **Pengurutan Kronologis Bulan**: Level `Bulan` pada hierarki `Waktu` dikonfigurasi dengan `column="bulan"`, `nameColumn="nama_bulan"`, dan `ordinalColumn="bulan"` agar urutan bulan tampil secara kronologis (1–12), bukan berdasarkan abjad nama bulan.
4. **Penyesuaian SCD Tipe 2 pada Dimensi `Produk`**: Level `Nama Produk` menggunakan surrogate key `column="produk_key"` dengan label `nameColumn="nama_produk"` serta properti `Reorder Point` (`column="reorder_point"`) agar setiap versi riwayat harga produk tetap unik.
5. **Measures & Calculated Member**: Cube menyediakan tiga *base measures* (`Total Kuantitas` dengan agregasi `sum`, `Jumlah Catatan Inventaris` dengan agregasi `count`, dan `Total Nilai Persediaan` dengan agregasi `sum`) serta satu *calculated member* bernama `Rata-rata Stok per Catatan`.

```xml
<!-- Shared Dimension Usage pada Cube Inventaris -->
<DimensionUsage foreignKey="tanggal_key" name="Waktu" source="Waktu"/>

<!-- Calculated Member: Rata-rata Stok per Catatan -->
<CalculatedMember dimension="Measures" name="Rata-rata Stok per Catatan" visible="true">
    <Formula>
        IIF(
            [Measures].[Jumlah Catatan Inventaris] = 0,
            NULL,
            [Measures].[Total Kuantitas] / [Measures].[Jumlah Catatan Inventaris]
        )
    </Formula>
    <CalculatedMemberProperty name="FORMAT_STRING" value="#,##0.0000"/>
</CalculatedMember>
