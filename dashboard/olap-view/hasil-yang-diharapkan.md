# Hasil yang diharapkan di OLAP view

Dibuat oleh `cek_query.py` dari SQL pembanding di `queries.json`.
Angka di tabel JPivot harus sama (format angka bisa berbeda). Ini tampilan awal, sebelum drill.

## Stok per kategori produk (`view.jsp?query=stok_kategori`)

```
SELECT
    {[Measures].[Total Kuantitas]} ON COLUMNS,
    NON EMPTY [Kategori].[Nama Kategori].Members ON ROWS
FROM [Inventaris]
```

| nama_kategori | total_kuantitas |
|---|---|
| Accessories | 9128 |
| Bikes | 15536 |
| Clothing | 5940 |
| Components | 47214 |
| Tanpa Kategori | 228992 |

## Top dan Bottom 10 produk (`view.jsp?query=stok_produk`)

```
WITH
SET [Produk Berstok] AS
    FILTER(
        [Produk].[Nama Produk].Members,
        NOT ISEMPTY([Measures].[Total Kuantitas])
    )
SET [Sepuluh Tertinggi] AS
    TOPCOUNT([Produk Berstok], 10, [Measures].[Total Kuantitas])
SET [Sepuluh Terendah] AS
    BOTTOMCOUNT([Produk Berstok], 10, [Measures].[Total Kuantitas])
SELECT
    {[Measures].[Total Kuantitas]} ON COLUMNS,
    UNION([Sepuluh Tertinggi], [Sepuluh Terendah], ALL) ON ROWS
FROM [Inventaris]
```

| nama_produk | total_kuantitas |
|---|---|
| Hex Nut 7 | 1911 |
| Hex Nut 23 | 1901 |
| Thin-Jam Hex Nut 3 | 1901 |
| Hex Nut 10 | 1888 |
| Hex Nut 14 | 1880 |
| Metal Tread Plate | 1837 |
| Hex Nut 18 | 1824 |
| Hex Nut 2 | 1808 |
| Thin-Jam Hex Nut 7 | 1781 |
| Hex Nut 6 | 1781 |
| Women's Tights, M | 0 |
| Half-Finger Gloves, M | 0 |
| Short-Sleeve Classic Jersey, M | 0 |
| Hitch Rack - 4-Bike | 0 |
| Short-Sleeve Classic Jersey, L | 36 |
| Half-Finger Gloves, L | 36 |
| Women's Tights, L | 36 |
| Bike Wash - Dissolver | 36 |
| Paint - Black | 47 |
| Paint - Silver | 65 |

## Stok per lokasi penyimpanan (`view.jsp?query=stok_lokasi`)

```
SELECT
    {[Measures].[Total Kuantitas]} ON COLUMNS,
    ORDER(
        FILTER(
            [Lokasi].[Nama Lokasi].Members,
            NOT ISEMPTY([Measures].[Total Kuantitas])
        ),
        [Measures].[Total Kuantitas],
        BDESC
    ) ON ROWS
FROM [Inventaris]
```

| nama_lokasi | total_kuantitas |
|---|---|
| Subassembly | 88422 |
| Miscellaneous Storage | 77882 |
| Tool Crib | 71729 |
| Finished Goods Storage | 17319 |
| Final Assembly | 16775 |
| Metal Storage | 14636 |
| Frame Forming | 8919 |
| Sheet Metal Racks | 5549 |
| Frame Welding | 3485 |
| Debur and Polish | 958 |
| Paint | 508 |
| Specialized Paint | 332 |
| Paint Shop | 186 |
| Paint Storage | 110 |

## Produk di bawah reorder point (`view.jsp?query=reorder`)

```
WITH
MEMBER [Measures].[Reorder Point] AS
    [Produk].CurrentMember.Properties("Reorder Point")
SELECT
    {
        [Measures].[Total Kuantitas],
        [Measures].[Reorder Point]
    } ON COLUMNS,
    ORDER(
        FILTER(
            [Produk].[Nama Produk].Members,
            NOT ISEMPTY([Measures].[Total Kuantitas])
            AND NOT ISEMPTY([Measures].[Reorder Point])
            AND [Measures].[Total Kuantitas] < [Measures].[Reorder Point]
        ),
        [Measures].[Total Kuantitas],
        BASC
    ) ON ROWS
FROM [Inventaris]
```

| nama_produk | total_kuantitas | reorder_point |
|---|---|---|
| Hitch Rack - 4-Bike | 0 | 3 |
| Half-Finger Gloves, M | 0 | 3 |
| Short-Sleeve Classic Jersey, M | 0 | 3 |
| Women's Tights, M | 0 | 3 |
| HL Mountain Seat/Saddle | 355 | 375 |
| Lower Head Race | 701 | 750 |
| Hex Nut 1 | 725 | 750 |

## Estimasi nilai persediaan per kategori dan lokasi (`view.jsp?query=nilai_stok`)

```
SELECT
    {[Measures].[Total Nilai Persediaan]} ON COLUMNS,
    NON EMPTY
    CROSSJOIN(
        [Kategori].[Nama Kategori].Members,
        [Lokasi].[Nama Lokasi].Members
    ) ON ROWS
FROM [Inventaris]
```

| nama_kategori | nama_lokasi | total_nilai_persediaan |
|---|---|---|
| Accessories | Finished Goods Storage | 44868.12 |
| Accessories | Miscellaneous Storage | 23111.99 |
| Accessories | Subassembly | 20231.65 |
| Bikes | Final Assembly | 7561831.65 |
| Bikes | Finished Goods Storage | 7061820.88 |
| Clothing | Finished Goods Storage | 138132.93 |
| Components | Debur and Polish | 349458.15 |
| Components | Final Assembly | 356948.76 |
| Components | Frame Forming | 421012.52 |
| Components | Frame Welding | 445743.08 |
| Components | Metal Storage | 520110.94 |
| Components | Miscellaneous Storage | 475301.75 |
| Components | Paint | 145047.40 |
| Components | Specialized Paint | 108594.42 |
| Components | Subassembly | 1307263.71 |
| Components | Tool Crib | 246356.08 |
| Tanpa Kategori | Final Assembly | 0.00 |
| Tanpa Kategori | Frame Forming | 0.00 |
| Tanpa Kategori | Frame Welding | 0.00 |
| Tanpa Kategori | Metal Storage | 0.00 |
| Tanpa Kategori | Miscellaneous Storage | 0.00 |
| Tanpa Kategori | Paint | 0.00 |
| Tanpa Kategori | Paint Shop | 0.00 |
| Tanpa Kategori | Paint Storage | 0.00 |
| Tanpa Kategori | Sheet Metal Racks | 0.00 |
| Tanpa Kategori | Subassembly | 0.00 |
| Tanpa Kategori | Tool Crib | 0.00 |
