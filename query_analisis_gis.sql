-- ============================================================
-- QUERY DATA ANALISIS
-- SIG Pemetaan Usaha Fotokopi & Percetakan - Padang Bulan Medan
-- ============================================================
-- Catatan: Membutuhkan ekstensi PostGIS (sudah aktif di init.sql)
-- ============================================================


-- ============================================================
-- BAGIAN 1: STATISTIK DASAR
-- ============================================================

-- 1.1 Total keseluruhan usaha
SELECT COUNT(*) AS total_usaha
FROM usaha;

-- 1.2 Jumlah usaha per jenis
SELECT
    jenis_usaha,
    COUNT(*) AS jumlah,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS persentase
FROM usaha
GROUP BY jenis_usaha
ORDER BY jumlah DESC;

-- 1.3 Usaha yang paling baru ditambahkan (5 teratas)
SELECT
    id,
    nama_usaha,
    jenis_usaha,
    alamat,
    created_at
FROM usaha
ORDER BY created_at DESC
LIMIT 5;

-- 1.4 Usaha yang paling lama terdaftar (5 pertama)
SELECT
    id,
    nama_usaha,
    jenis_usaha,
    alamat,
    created_at
FROM usaha
ORDER BY created_at ASC
LIMIT 5;

-- 1.5 Usaha yang pernah diperbarui (updated_at berbeda dari created_at)
SELECT
    id,
    nama_usaha,
    created_at,
    updated_at,
    AGE(updated_at, created_at) AS selisih_waktu
FROM usaha
WHERE updated_at > created_at
ORDER BY updated_at DESC;


-- ============================================================
-- BAGIAN 2: ANALISIS SPASIAL (PostGIS)
-- ============================================================

-- 2.1 Titik pusat (centroid) dari seluruh lokasi usaha
SELECT
    ST_AsText(ST_Centroid(ST_Collect(geom))) AS titik_pusat,
    ST_X(ST_Centroid(ST_Collect(geom)))      AS longitude_pusat,
    ST_Y(ST_Centroid(ST_Collect(geom)))      AS latitude_pusat
FROM usaha;

-- 2.2 Bounding box / area cakupan seluruh usaha
SELECT
    ST_AsText(ST_Envelope(ST_Collect(geom))) AS bounding_box,
    ST_XMin(ST_Collect(geom)) AS lon_min,
    ST_XMax(ST_Collect(geom)) AS lon_max,
    ST_YMin(ST_Collect(geom)) AS lat_min,
    ST_YMax(ST_Collect(geom)) AS lat_max
FROM usaha;

-- 2.3 Jarak antar setiap usaha ke usaha lain (dalam meter)
-- Menampilkan pasangan usaha yang paling dekat
SELECT
    a.nama_usaha AS usaha_a,
    b.nama_usaha AS usaha_b,
    ROUND(ST_Distance(a.geom::geography, b.geom::geography)::numeric, 2) AS jarak_meter
FROM usaha a
JOIN usaha b ON a.id < b.id
ORDER BY jarak_meter ASC
LIMIT 10;

-- 2.4 Pasangan usaha yang paling jauh satu sama lain
SELECT
    a.nama_usaha AS usaha_a,
    b.nama_usaha AS usaha_b,
    ROUND(ST_Distance(a.geom::geography, b.geom::geography)::numeric, 2) AS jarak_meter
FROM usaha a
JOIN usaha b ON a.id < b.id
ORDER BY jarak_meter DESC
LIMIT 5;

-- 2.5 Radius pencarian: semua usaha dalam 500 meter dari titik pusat
-- (Ganti koordinat sesuai kebutuhan, misal: dekat kampus USU)
SELECT
    id,
    nama_usaha,
    jenis_usaha,
    alamat,
    ROUND(ST_Distance(
        geom::geography,
        ST_SetSRID(ST_MakePoint(98.6750, 3.5880), 4326)::geography
    )::numeric, 2) AS jarak_dari_pusat_meter
FROM usaha
WHERE ST_DWithin(
    geom::geography,
    ST_SetSRID(ST_MakePoint(98.6750, 3.5880), 4326)::geography,
    500  -- radius 500 meter
)
ORDER BY jarak_dari_pusat_meter ASC;

-- 2.6 Klaster usaha: kelompokkan berdasarkan kedekatan lokasi (grid 300m)
-- Menghitung kepadatan usaha per sel grid ~0.003 derajat
SELECT
    ROUND(longitude::numeric, 3) AS lon_grid,
    ROUND(latitude::numeric, 3)  AS lat_grid,
    COUNT(*)                     AS jumlah_usaha,
    STRING_AGG(nama_usaha, ', ' ORDER BY nama_usaha) AS daftar_usaha
FROM usaha
GROUP BY lon_grid, lat_grid
HAVING COUNT(*) > 1
ORDER BY jumlah_usaha DESC;

-- 2.7 Usaha terdekat dari setiap usaha (nearest neighbor)
SELECT
    u.id,
    u.nama_usaha,
    u.jenis_usaha,
    (
        SELECT v.nama_usaha
        FROM usaha v
        WHERE v.id <> u.id
        ORDER BY u.geom <-> v.geom
        LIMIT 1
    ) AS usaha_terdekat,
    ROUND(
        ST_Distance(
            u.geom::geography,
            (SELECT v.geom FROM usaha v WHERE v.id <> u.id ORDER BY u.geom <-> v.geom LIMIT 1)::geography
        )::numeric, 2
    ) AS jarak_terdekat_meter
FROM usaha u
ORDER BY jarak_terdekat_meter ASC;

-- 2.8 Distribusi usaha berdasarkan kuadran (NE/NW/SE/SW dari centroid)
WITH pusat AS (
    SELECT
        ST_X(ST_Centroid(ST_Collect(geom))) AS lon_c,
        ST_Y(ST_Centroid(ST_Collect(geom))) AS lat_c
    FROM usaha
)
SELECT
    CASE
        WHEN latitude > pusat.lat_c AND longitude > pusat.lon_c THEN 'Timur Laut (NE)'
        WHEN latitude > pusat.lat_c AND longitude <= pusat.lon_c THEN 'Barat Laut (NW)'
        WHEN latitude <= pusat.lat_c AND longitude > pusat.lon_c THEN 'Tenggara (SE)'
        ELSE 'Barat Daya (SW)'
    END AS kuadran,
    COUNT(*) AS jumlah_usaha
FROM usaha, pusat
GROUP BY kuadran
ORDER BY jumlah_usaha DESC;


-- ============================================================
-- BAGIAN 3: ANALISIS TEKS & LAYANAN
-- ============================================================

-- 3.1 Usaha yang buka lebih awal dari jam 07.00
SELECT
    nama_usaha,
    jenis_usaha,
    jam_buka
FROM usaha
WHERE jam_buka ILIKE '%06%' OR jam_buka ILIKE '%05%'
ORDER BY nama_usaha;

-- 3.2 Usaha yang buka 24 jam atau sampai lewat tengah malam
SELECT
    nama_usaha,
    jenis_usaha,
    jam_buka
FROM usaha
WHERE jam_buka ILIKE '%24%'
   OR jam_buka ILIKE '%23%'
   OR jam_buka ILIKE '%00%'
ORDER BY nama_usaha;

-- 3.3 Usaha yang buka di hari Minggu / setiap hari
SELECT
    nama_usaha,
    jenis_usaha,
    jam_buka
FROM usaha
WHERE jam_buka ILIKE '%minggu%'
   OR jam_buka ILIKE '%setiap hari%'
   OR jam_buka ILIKE '%senin - minggu%'
ORDER BY nama_usaha;

-- 3.4 Usaha yang menyebut layanan "penjilidan" dalam deskripsi
SELECT
    nama_usaha,
    jenis_usaha,
    deskripsi
FROM usaha
WHERE deskripsi ILIKE '%jilid%'
ORDER BY nama_usaha;

-- 3.5 Usaha yang melayani mahasiswa / dekat kampus (berdasarkan deskripsi/alamat)
SELECT
    nama_usaha,
    jenis_usaha,
    alamat,
    deskripsi
FROM usaha
WHERE deskripsi ILIKE '%mahasiswa%'
   OR alamat    ILIKE '%universitas%'
   OR alamat    ILIKE '%kampus%'
   OR alamat    ILIKE '%USU%'
ORDER BY nama_usaha;

-- 3.6 Pencarian teks bebas (full-text search) - contoh kata kunci "banner"
SELECT
    nama_usaha,
    jenis_usaha,
    deskripsi
FROM usaha
WHERE to_tsvector('indonesian', COALESCE(nama_usaha,'') || ' ' ||
                               COALESCE(deskripsi,'') || ' ' ||
                               COALESCE(alamat,''))
      @@ plainto_tsquery('indonesian', 'banner')
ORDER BY nama_usaha;

-- 3.7 Nomor kontak yang menggunakan provider tertentu
-- (berdasarkan awalan nomor HP)
SELECT
    nama_usaha,
    kontak,
    CASE
        WHEN kontak LIKE '0812%' OR kontak LIKE '0813%' THEN 'Telkomsel'
        WHEN kontak LIKE '0821%' OR kontak LIKE '0822%' OR kontak LIKE '0823%' THEN 'Telkomsel'
        WHEN kontak LIKE '0851%' OR kontak LIKE '0852%' OR kontak LIKE '0853%' THEN 'Telkomsel'
        WHEN kontak LIKE '0856%' OR kontak LIKE '0857%' OR kontak LIKE '0858%' THEN 'Telkomsel'
        WHEN kontak LIKE '0877%' OR kontak LIKE '0878%' THEN 'Telkomsel'
        WHEN kontak LIKE '0811%' OR kontak LIKE '0816%' OR kontak LIKE '0819%' THEN 'Telkomsel'
        WHEN kontak LIKE '0814%' OR kontak LIKE '0815%' OR kontak LIKE '0816%' THEN 'Indosat'
        WHEN kontak LIKE '0818%' OR kontak LIKE '0817%' THEN 'XL/Axis'
        ELSE 'Lainnya'
    END AS provider
FROM usaha
ORDER BY provider, nama_usaha;


-- ============================================================
-- BAGIAN 4: ANALISIS JALAN / LOKASI
-- ============================================================

-- 4.1 Jumlah usaha per nama jalan
SELECT
    REGEXP_REPLACE(alamat, '(Jl\.?\s+\S+\s+\S+).*', '\1') AS nama_jalan,
    COUNT(*) AS jumlah_usaha,
    STRING_AGG(nama_usaha, ', ' ORDER BY nama_usaha) AS daftar_usaha
FROM usaha
GROUP BY nama_jalan
ORDER BY jumlah_usaha DESC;

-- 4.2 Usaha di Jl. Dr. Mansyur
SELECT id, nama_usaha, jenis_usaha, alamat, latitude, longitude
FROM usaha
WHERE alamat ILIKE '%mansyur%'
ORDER BY latitude DESC;

-- 4.3 Usaha di Jl. Jamin Ginting
SELECT id, nama_usaha, jenis_usaha, alamat, latitude, longitude
FROM usaha
WHERE alamat ILIKE '%jamin ginting%'
ORDER BY latitude DESC;

-- 4.4 Usaha di Jl. Universitas
SELECT id, nama_usaha, jenis_usaha, alamat, latitude, longitude
FROM usaha
WHERE alamat ILIKE '%universitas%'
ORDER BY latitude DESC;


-- ============================================================
-- BAGIAN 5: ANALISIS KOMPETISI & DENSITAS
-- ============================================================

-- 5.1 Usaha dengan persaingan langsung terdekat (sama jenis, jarak < 300m)
SELECT
    a.id,
    a.nama_usaha,
    a.jenis_usaha,
    b.nama_usaha AS pesaing_terdekat,
    ROUND(ST_Distance(a.geom::geography, b.geom::geography)::numeric, 2) AS jarak_meter
FROM usaha a
JOIN usaha b
    ON a.id <> b.id
    AND a.jenis_usaha = b.jenis_usaha
    AND ST_DWithin(a.geom::geography, b.geom::geography, 300)
ORDER BY jarak_meter ASC;

-- 5.2 Indeks kepadatan: berapa usaha dalam radius 1 km dari setiap usaha?
SELECT
    u.id,
    u.nama_usaha,
    u.jenis_usaha,
    (
        SELECT COUNT(*)
        FROM usaha v
        WHERE v.id <> u.id
          AND ST_DWithin(u.geom::geography, v.geom::geography, 1000)
    ) AS jumlah_usaha_dalam_1km
FROM usaha u
ORDER BY jumlah_usaha_dalam_1km DESC;

-- 5.3 Usaha yang paling "terisolir" (terjauh dari usaha lain)
SELECT
    u.id,
    u.nama_usaha,
    u.jenis_usaha,
    u.alamat,
    MIN(ST_Distance(u.geom::geography, v.geom::geography)) AS jarak_ke_tetangga_terdekat_meter
FROM usaha u
JOIN usaha v ON u.id <> v.id
GROUP BY u.id, u.nama_usaha, u.jenis_usaha, u.alamat
ORDER BY jarak_ke_tetangga_terdekat_meter DESC
LIMIT 5;

-- 5.4 Perbandingan fotokopi vs percetakan per wilayah jalan
SELECT
    CASE
        WHEN alamat ILIKE '%universitas%' THEN 'Jl. Universitas'
        WHEN alamat ILIKE '%mansyur%'     THEN 'Jl. Dr. Mansyur'
        WHEN alamat ILIKE '%jamin ginting%' THEN 'Jl. Jamin Ginting'
        WHEN alamat ILIKE '%setia budi%'  THEN 'Jl. Setia Budi'
        WHEN alamat ILIKE '%harmonika%'   THEN 'Jl. Harmonika'
        WHEN alamat ILIKE '%gajah mada%'  THEN 'Jl. Gajah Mada'
        ELSE 'Jalan Lain'
    END AS jalan,
    SUM(CASE WHEN jenis_usaha = 'fotokopi' THEN 1 ELSE 0 END)             AS fotokopi,
    SUM(CASE WHEN jenis_usaha = 'percetakan' THEN 1 ELSE 0 END)           AS percetakan,
    SUM(CASE WHEN jenis_usaha = 'fotokopi_percetakan' THEN 1 ELSE 0 END)  AS fotokopi_percetakan,
    COUNT(*) AS total
FROM usaha
GROUP BY jalan
ORDER BY total DESC;


-- ============================================================
-- BAGIAN 6: LAPORAN RINGKAS (DASHBOARD)
-- ============================================================

-- 6.1 Ringkasan eksekutif untuk dashboard
SELECT
    (SELECT COUNT(*) FROM usaha)                                             AS total_usaha,
    (SELECT COUNT(*) FROM usaha WHERE jenis_usaha = 'fotokopi')             AS total_fotokopi,
    (SELECT COUNT(*) FROM usaha WHERE jenis_usaha = 'percetakan')           AS total_percetakan,
    (SELECT COUNT(*) FROM usaha WHERE jenis_usaha = 'fotokopi_percetakan')  AS total_gabungan,
    (SELECT COUNT(*) FROM usaha WHERE jam_buka ILIKE '%minggu%')            AS buka_hari_minggu,
    (SELECT COUNT(*) FROM usaha WHERE deskripsi ILIKE '%mahasiswa%'
        OR alamat ILIKE '%kampus%' OR alamat ILIKE '%universitas%')         AS dekat_kampus;

-- 6.2 GeoJSON ringkas seluruh usaha (untuk export ke peta)
SELECT json_build_object(
    'type', 'FeatureCollection',
    'total', COUNT(*),
    'features', json_agg(
        json_build_object(
            'type', 'Feature',
            'geometry', ST_AsGeoJSON(geom)::json,
            'properties', json_build_object(
                'id',          id,
                'nama_usaha',  nama_usaha,
                'jenis_usaha', jenis_usaha,
                'alamat',      alamat,
                'jam_buka',    jam_buka,
                'kontak',      kontak,
                'deskripsi',   deskripsi
            )
        )
        ORDER BY id
    )
) AS geojson_collection
FROM usaha;

-- 6.3 Matriks jarak lengkap antar semua usaha (meter)
SELECT
    a.nama_usaha AS dari,
    b.nama_usaha AS ke,
    ROUND(ST_Distance(a.geom::geography, b.geom::geography)::numeric, 1) AS jarak_meter
FROM usaha a
CROSS JOIN usaha b
WHERE a.id <> b.id
ORDER BY a.id, jarak_meter;

-- 6.4 Rekap penambahan data per bulan (tren pertumbuhan)
SELECT
    TO_CHAR(created_at, 'YYYY-MM') AS bulan,
    COUNT(*)                        AS usaha_baru,
    SUM(COUNT(*)) OVER (ORDER BY TO_CHAR(created_at, 'YYYY-MM')) AS kumulatif
FROM usaha
GROUP BY bulan
ORDER BY bulan;

-- 6.5 Tampilkan semua data lengkap dari view siap pakai
SELECT * FROM v_usaha_detail;


-- ============================================================
-- BAGIAN 7: QUERY UNTUK KEBUTUHAN API/ENDPOINT TAMBAHAN
-- ============================================================

-- 7.1 Endpoint: cari usaha terdekat dari koordinat pengguna
-- (Ganti :user_lon dan :user_lat dengan koordinat aktual)
-- Contoh: pengguna di dekat gerbang USU (98.6750, 3.5880)
SELECT
    id,
    nama_usaha,
    jenis_usaha,
    alamat,
    jam_buka,
    kontak,
    latitude,
    longitude,
    ROUND(ST_Distance(
        geom::geography,
        ST_SetSRID(ST_MakePoint(98.6750, 3.5880), 4326)::geography
    )::numeric, 2) AS jarak_meter
FROM usaha
ORDER BY geom <-> ST_SetSRID(ST_MakePoint(98.6750, 3.5880), 4326)
LIMIT 5;

-- 7.2 Endpoint: filter gabungan (jenis + radius + pencarian nama)
SELECT
    id,
    nama_usaha,
    jenis_usaha,
    alamat,
    ROUND(ST_Distance(
        geom::geography,
        ST_SetSRID(ST_MakePoint(98.6750, 3.5880), 4326)::geography
    )::numeric, 2) AS jarak_meter
FROM usaha
WHERE jenis_usaha IN ('fotokopi', 'fotokopi_percetakan')
  AND ST_DWithin(
      geom::geography,
      ST_SetSRID(ST_MakePoint(98.6750, 3.5880), 4326)::geography,
      1000  -- radius 1 km
  )
  AND (nama_usaha ILIKE '%print%' OR deskripsi ILIKE '%print%')
ORDER BY jarak_meter;

-- 7.3 Endpoint: statistik lengkap untuk halaman admin
SELECT
    jenis_usaha,
    COUNT(*)                                           AS total,
    MIN(created_at)                                    AS pertama_ditambah,
    MAX(created_at)                                    AS terakhir_ditambah,
    MAX(updated_at)                                    AS terakhir_diperbarui,
    ROUND(AVG(latitude)::numeric, 6)                   AS rata_rata_lat,
    ROUND(AVG(longitude)::numeric, 6)                  AS rata_rata_lon
FROM usaha
GROUP BY jenis_usaha
UNION ALL
SELECT
    'TOTAL'     AS jenis_usaha,
    COUNT(*)    AS total,
    MIN(created_at), MAX(created_at), MAX(updated_at),
    ROUND(AVG(latitude)::numeric, 6),
    ROUND(AVG(longitude)::numeric, 6)
FROM usaha
ORDER BY jenis_usaha;

-- ============================================================
-- AKHIR FILE QUERY ANALISIS
-- ============================================================
