-- ============================================================
-- SIG Pemetaan Usaha Fotokopi & Percetakan - Padang Bulan Medan
-- Script SQL Lengkap
-- ============================================================

-- Buat database (jalankan sebagai superuser postgres)
-- CREATE DATABASE sig_padangbulan;

-- Aktifkan ekstensi PostGIS
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS postgis_topology;

-- ============================================================
-- TABEL USERS (Admin)
-- ============================================================
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    nama_lengkap VARCHAR(100),
    email VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- TABEL USAHA
-- ============================================================
CREATE TABLE IF NOT EXISTS usaha (
    id SERIAL PRIMARY KEY,
    nama_usaha VARCHAR(150) NOT NULL,
    jenis_usaha VARCHAR(50) NOT NULL CHECK (jenis_usaha IN ('fotokopi', 'percetakan', 'fotokopi_percetakan')),
    alamat TEXT NOT NULL,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    geom GEOMETRY(Point, 4326),
    jam_buka VARCHAR(100),
    kontak VARCHAR(50),
    deskripsi TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Index spasial untuk performa query
CREATE INDEX IF NOT EXISTS idx_usaha_geom ON usaha USING GIST(geom);
CREATE INDEX IF NOT EXISTS idx_usaha_jenis ON usaha(jenis_usaha);

-- Trigger otomatis update geom dari lat/lon
CREATE OR REPLACE FUNCTION update_geom()
RETURNS TRIGGER AS $$
BEGIN
    NEW.geom = ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326);
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_geom
BEFORE INSERT OR UPDATE ON usaha
FOR EACH ROW EXECUTE FUNCTION update_geom();

-- ============================================================
-- DATA ADMIN DEFAULT
-- password: admin123 (hashed dengan bcrypt)
-- ============================================================
INSERT INTO users (username, password, nama_lengkap, email)
VALUES (
    'admin',
    '$2b$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lHHG',
    'Administrator SIG',
    'admin@sig-padangbulan.id'
) ON CONFLICT (username) DO NOTHING;

-- ============================================================
-- DATA CONTOH USAHA (10+ lokasi di Padang Bulan, Medan)
-- ============================================================
INSERT INTO usaha (nama_usaha, jenis_usaha, alamat, latitude, longitude, jam_buka, kontak, deskripsi) VALUES
(
    'Fotokopi & Print Universitas',
    'fotokopi_percetakan',
    'Jl. Universitas No. 12, Padang Bulan, Medan Baru',
    3.5880, 98.6750,
    'Senin - Sabtu: 07.00 - 22.00',
    '0812-3456-7890',
    'Menyediakan fotokopi, print, penjilidan, dan laminating. Dekat gerbang USU.'
),
(
    'Andi Copy Center',
    'fotokopi',
    'Jl. Dr. Mansyur No. 45, Padang Bulan, Medan Baru',
    3.5895, 98.6765,
    'Senin - Minggu: 08.00 - 21.00',
    '0813-5678-9012',
    'Spesialis fotokopi cepat, scan dokumen, dan print hitam putih/warna.'
),
(
    'Percetakan Sinar Baru',
    'percetakan',
    'Jl. Jamin Ginting No. 88, Padang Bulan, Medan Baru',
    3.5870, 98.6780,
    'Senin - Sabtu: 08.00 - 20.00',
    '0811-2233-4455',
    'Percetakan offset dan digital. Spanduk, brosur, kartu nama, undangan.'
),
(
    'USU Print & Fotokopi',
    'fotokopi_percetakan',
    'Jl. Universitas No. 5A, Kampus USU, Padang Bulan',
    3.5905, 98.6740,
    'Senin - Jumat: 07.30 - 21.00, Sabtu: 08.00 - 17.00',
    '0822-9988-7766',
    'Berlokasi di dalam kawasan kampus USU. Melayani mahasiswa dan dosen.'
),
(
    'Digital Print Express',
    'percetakan',
    'Jl. Dr. Mansyur No. 102, Padang Bulan, Medan Selayang',
    3.5915, 98.6755,
    'Senin - Sabtu: 09.00 - 21.00',
    '0877-1122-3344',
    'Cetak foto, poster, banner, X-banner. Pengerjaan cepat 1 jam jadi.'
),
(
    'Fotokopi Berkah Jaya',
    'fotokopi',
    'Jl. Setia Budi No. 67, Padang Bulan, Medan Selayang',
    3.5855, 98.6770,
    'Senin - Minggu: 07.00 - 22.30',
    '0856-4433-2211',
    'Fotokopi, print, penjilidan spiral dan buku. Harga terjangkau.'
),
(
    'Citra Offset Printing',
    'percetakan',
    'Jl. Gajah Mada No. 23, Padang Bulan, Medan Baru',
    3.5930, 98.6720,
    'Senin - Sabtu: 08.00 - 17.00',
    '0851-6677-8899',
    'Percetakan skala besar dan kecil. Buku, majalah, kalender, nota.'
),
(
    'Copy & Print Mahasiswa',
    'fotokopi_percetakan',
    'Jl. Harmonika No. 15, Padang Bulan Selayang II',
    3.5845, 98.6790,
    'Senin - Minggu: 06.30 - 23.00',
    '0819-3344-5566',
    '24 jam weekday. Layanan fotokopi, print, jilid, dan scan.'
),
(
    'Toko Buku & Fotokopi Pintar',
    'fotokopi',
    'Jl. Dr. Mansyur No. 78, Simpang Pos, Padang Bulan',
    3.5925, 98.6800,
    'Senin - Sabtu: 07.30 - 21.30',
    '0821-7788-9900',
    'Fotokopi dan print plus penjualan alat tulis kantor dan buku pelajaran.'
),
(
    'Mitra Print Studio',
    'percetakan',
    'Jl. Jamin Ginting No. 45, Padang Bulan, Medan Baru',
    3.5865, 98.6810,
    'Senin - Sabtu: 09.00 - 20.00',
    '0812-8899-0011',
    'Studio desain dan cetak. Undangan pernikahan, backdrop, sticker, dll.'
),
(
    'Fotokopi Kampus Murah',
    'fotokopi',
    'Jl. Universitas No. 30, Padang Bulan, Medan Baru',
    3.5935, 98.6730,
    'Senin - Minggu: 07.00 - 22.00',
    '0823-1122-3344',
    'Harga terjangkau khusus mahasiswa. Fotokopi, scan, print tugas akhir.'
),
(
    'Rizky Digital Printing',
    'percetakan',
    'Jl. Setia Budi No. 112, Tanjung Sari, Medan Selayang',
    3.5840, 98.6760,
    'Senin - Sabtu: 08.30 - 20.30',
    '0857-9900-1122',
    'Print digital berkualitas tinggi. Foto, poster, vinyl, MMT banner.'
),
(
    'Center Copy & Jilid',
    'fotokopi_percetakan',
    'Jl. Harmonika No. 45, Padang Bulan Selayang I',
    3.5850, 98.6820,
    'Senin - Jumat: 07.00 - 22.00, Sabtu-Minggu: 08.00 - 20.00',
    '0818-2233-4455',
    'Penjilidan skripsi, tesis, laporan. Fotokopi dan print warna/B&W.'
);

-- ============================================================
-- VIEW untuk data lengkap dengan koordinat WKT
-- ============================================================
CREATE OR REPLACE VIEW v_usaha_detail AS
SELECT
    id,
    nama_usaha,
    jenis_usaha,
    alamat,
    latitude,
    longitude,
    ST_AsText(geom) as geom_wkt,
    ST_AsGeoJSON(geom)::json as geojson,
    jam_buka,
    kontak,
    deskripsi,
    created_at,
    updated_at
FROM usaha
ORDER BY id;

-- Tampilkan hasil insert
SELECT id, nama_usaha, jenis_usaha, alamat FROM usaha ORDER BY id;
