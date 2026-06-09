// backend/routes/usaha.js
// CRUD API untuk data usaha fotokopi & percetakan

const express = require('express');
const router = express.Router();
const { query } = require('./database');
const { verifyToken } = require('./auth');

// ============================================================
// GET /api/usaha
// Ambil semua data usaha (public)
// Query params: jenis, search, limit, offset
// ============================================================
router.get('/', async (req, res) => {
    try {
        const { jenis, search, limit = 100, offset = 0 } = req.query;

        let sql = `
            SELECT
                id, nama_usaha, jenis_usaha, alamat,
                latitude, longitude,
                ST_AsGeoJSON(geom)::json as geojson,
                jam_buka, kontak, deskripsi,
                created_at, updated_at
            FROM usaha
            WHERE 1=1
        `;
        const params = [];
        let paramCount = 1;

        // Filter jenis usaha
        if (jenis && jenis !== 'semua') {
            sql += ` AND jenis_usaha = $${paramCount}`;
            params.push(jenis);
            paramCount++;
        }

        // Filter pencarian
        if (search) {
            sql += ` AND (
                nama_usaha ILIKE $${paramCount} OR
                alamat ILIKE $${paramCount} OR
                deskripsi ILIKE $${paramCount}
            )`;
            params.push(`%${search}%`);
            paramCount++;
        }

        sql += ` ORDER BY id ASC LIMIT $${paramCount} OFFSET $${paramCount + 1}`;
        params.push(parseInt(limit), parseInt(offset));

        const result = await query(sql, params);

        // Count total
        let countSql = 'SELECT COUNT(*) FROM usaha WHERE 1=1';
        const countParams = [];
        let countParam = 1;
        if (jenis && jenis !== 'semua') {
            countSql += ` AND jenis_usaha = $${countParam}`;
            countParams.push(jenis);
            countParam++;
        }
        if (search) {
            countSql += ` AND (nama_usaha ILIKE $${countParam} OR alamat ILIKE $${countParam})`;
            countParams.push(`%${search}%`);
        }
        const countResult = await query(countSql, countParams);

        res.json({
            success: true,
            total: parseInt(countResult.rows[0].count),
            data: result.rows
        });

    } catch (err) {
        console.error('GET /usaha error:', err);
        res.status(500).json({
            success: false,
            message: 'Gagal mengambil data usaha.',
            error: err.message
        });
    }
});

// ============================================================
// GET /api/usaha/geojson
// Ambil data dalam format GeoJSON untuk Leaflet
// ============================================================
router.get('/geojson', async (req, res) => {
    try {
        const { jenis, search } = req.query;

        let sql = `
            SELECT
                id, nama_usaha, jenis_usaha, alamat,
                latitude, longitude,
                jam_buka, kontak, deskripsi
            FROM usaha WHERE 1=1
        `;
        const params = [];
        let paramCount = 1;

        if (jenis && jenis !== 'semua') {
            sql += ` AND jenis_usaha = $${paramCount}`;
            params.push(jenis);
            paramCount++;
        }
        if (search) {
            sql += ` AND (nama_usaha ILIKE $${paramCount} OR alamat ILIKE $${paramCount})`;
            params.push(`%${search}%`);
        }
        sql += ' ORDER BY id ASC';

        const result = await query(sql, params);

        // Buat GeoJSON FeatureCollection
        const geojson = {
            type: 'FeatureCollection',
            features: result.rows.map(row => ({
                type: 'Feature',
                geometry: {
                    type: 'Point',
                    coordinates: [parseFloat(row.longitude), parseFloat(row.latitude)]
                },
                properties: {
                    id: row.id,
                    nama_usaha: row.nama_usaha,
                    jenis_usaha: row.jenis_usaha,
                    alamat: row.alamat,
                    jam_buka: row.jam_buka,
                    kontak: row.kontak,
                    deskripsi: row.deskripsi
                }
            }))
        };

        res.json(geojson);

    } catch (err) {
        res.status(500).json({
            success: false,
            message: 'Gagal mengambil data GeoJSON.',
            error: err.message
        });
    }
});

// ============================================================
// GET /api/usaha/stats
// Statistik data usaha
// ============================================================
router.get('/stats', async (req, res) => {
    try {
        const totalResult = await query('SELECT COUNT(*) as total FROM usaha');
        const jenisResult = await query(`
            SELECT jenis_usaha, COUNT(*) as jumlah
            FROM usaha
            GROUP BY jenis_usaha
            ORDER BY jumlah DESC
        `);

        const stats = {
            total: parseInt(totalResult.rows[0].total),
            per_jenis: {}
        };
        jenisResult.rows.forEach(row => {
            stats.per_jenis[row.jenis_usaha] = parseInt(row.jumlah);
        });

        res.json({ success: true, data: stats });
    } catch (err) {
        res.status(500).json({
            success: false,
            message: 'Gagal mengambil statistik.',
            error: err.message
        });
    }
});

// ============================================================
// GET /api/usaha/:id
// Ambil satu data usaha
// ============================================================
router.get('/:id', async (req, res) => {
    try {
        const { id } = req.params;

        if (isNaN(parseInt(id))) {
            return res.status(400).json({ success: false, message: 'ID tidak valid.' });
        }

        const result = await query(`
            SELECT
                id, nama_usaha, jenis_usaha, alamat,
                latitude, longitude,
                ST_AsGeoJSON(geom)::json as geojson,
                jam_buka, kontak, deskripsi,
                created_at, updated_at
            FROM usaha WHERE id = $1
        `, [parseInt(id)]);

        if (result.rows.length === 0) {
            return res.status(404).json({
                success: false,
                message: 'Data usaha tidak ditemukan.'
            });
        }

        res.json({ success: true, data: result.rows[0] });

    } catch (err) {
        res.status(500).json({
            success: false,
            message: 'Gagal mengambil data usaha.',
            error: err.message
        });
    }
});

// ============================================================
// POST /api/usaha
// Tambah data usaha baru (butuh token)
// ============================================================
router.post('/', verifyToken, async (req, res) => {
    try {
        const { nama_usaha, jenis_usaha, alamat, latitude, longitude, jam_buka, kontak, deskripsi } = req.body;

        // Validasi
        if (!nama_usaha || !jenis_usaha || !alamat || !latitude || !longitude) {
            return res.status(400).json({
                success: false,
                message: 'Field wajib: nama_usaha, jenis_usaha, alamat, latitude, longitude.'
            });
        }

        const validJenis = ['fotokopi', 'percetakan', 'fotokopi_percetakan'];
        if (!validJenis.includes(jenis_usaha)) {
            return res.status(400).json({
                success: false,
                message: 'Jenis usaha tidak valid. Pilih: fotokopi, percetakan, fotokopi_percetakan.'
            });
        }

        const lat = parseFloat(latitude);
        const lon = parseFloat(longitude);

        if (isNaN(lat) || isNaN(lon)) {
            return res.status(400).json({ success: false, message: 'Koordinat tidak valid.' });
        }

        const result = await query(`
            INSERT INTO usaha (nama_usaha, jenis_usaha, alamat, latitude, longitude, jam_buka, kontak, deskripsi)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
            RETURNING *
        `, [nama_usaha.trim(), jenis_usaha, alamat.trim(), lat, lon,
            jam_buka || null, kontak || null, deskripsi || null]);

        res.status(201).json({
            success: true,
            message: 'Data usaha berhasil ditambahkan!',
            data: result.rows[0]
        });

    } catch (err) {
        console.error('POST /usaha error:', err);
        res.status(500).json({
            success: false,
            message: 'Gagal menambahkan data usaha.',
            error: err.message
        });
    }
});

// ============================================================
// PUT /api/usaha/:id
// Update data usaha (butuh token)
// ============================================================
router.put('/:id', verifyToken, async (req, res) => {
    try {
        const { id } = req.params;
        const { nama_usaha, jenis_usaha, alamat, latitude, longitude, jam_buka, kontak, deskripsi } = req.body;

        if (isNaN(parseInt(id))) {
            return res.status(400).json({ success: false, message: 'ID tidak valid.' });
        }

        // Cek apakah data ada
        const existing = await query('SELECT id FROM usaha WHERE id = $1', [parseInt(id)]);
        if (existing.rows.length === 0) {
            return res.status(404).json({ success: false, message: 'Data usaha tidak ditemukan.' });
        }

        // Validasi
        if (jenis_usaha) {
            const validJenis = ['fotokopi', 'percetakan', 'fotokopi_percetakan'];
            if (!validJenis.includes(jenis_usaha)) {
                return res.status(400).json({
                    success: false,
                    message: 'Jenis usaha tidak valid.'
                });
            }
        }

        const result = await query(`
            UPDATE usaha SET
                nama_usaha = COALESCE($1, nama_usaha),
                jenis_usaha = COALESCE($2, jenis_usaha),
                alamat = COALESCE($3, alamat),
                latitude = COALESCE($4, latitude),
                longitude = COALESCE($5, longitude),
                jam_buka = COALESCE($6, jam_buka),
                kontak = COALESCE($7, kontak),
                deskripsi = COALESCE($8, deskripsi)
            WHERE id = $9
            RETURNING *
        `, [
            nama_usaha ? nama_usaha.trim() : null,
            jenis_usaha || null,
            alamat ? alamat.trim() : null,
            latitude ? parseFloat(latitude) : null,
            longitude ? parseFloat(longitude) : null,
            jam_buka !== undefined ? jam_buka : null,
            kontak !== undefined ? kontak : null,
            deskripsi !== undefined ? deskripsi : null,
            parseInt(id)
        ]);

        res.json({
            success: true,
            message: 'Data usaha berhasil diperbarui!',
            data: result.rows[0]
        });

    } catch (err) {
        console.error('PUT /usaha error:', err);
        res.status(500).json({
            success: false,
            message: 'Gagal memperbarui data usaha.',
            error: err.message
        });
    }
});

// ============================================================
// DELETE /api/usaha/:id
// Hapus data usaha (butuh token)
// ============================================================
router.delete('/:id', verifyToken, async (req, res) => {
    try {
        const { id } = req.params;

        if (isNaN(parseInt(id))) {
            return res.status(400).json({ success: false, message: 'ID tidak valid.' });
        }

        const result = await query(
            'DELETE FROM usaha WHERE id = $1 RETURNING id, nama_usaha',
            [parseInt(id)]
        );

        if (result.rows.length === 0) {
            return res.status(404).json({
                success: false,
                message: 'Data usaha tidak ditemukan.'
            });
        }

        res.json({
            success: true,
            message: `Data "${result.rows[0].nama_usaha}" berhasil dihapus.`,
            data: result.rows[0]
        });

    } catch (err) {
        console.error('DELETE /usaha error:', err);
        res.status(500).json({
            success: false,
            message: 'Gagal menghapus data usaha.',
            error: err.message
        });
    }
});

module.exports = {
    router,
    verifyToken
};
