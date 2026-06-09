// backend/config/database.js
// Koneksi ke PostgreSQL menggunakan node-postgres (pg)

const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
    host: process.env.DB_HOST || 'localhost',
    port: parseInt(process.env.DB_PORT) || 5432,
    database: process.env.DB_NAME || 'sig_padangbulan',
    user: process.env.DB_USER || 'postgres',
    password: process.env.DB_PASSWORD || 'postgres123',
    max: 20,                    // maksimal koneksi di pool
    idleTimeoutMillis: 30000,   // timeout koneksi idle
    connectionTimeoutMillis: 2000,
});

// Test koneksi
pool.on('connect', () => {
    console.log('✅ Terhubung ke PostgreSQL database');
});

pool.on('error', (err) => {
    console.error('❌ Error koneksi PostgreSQL:', err.message);
});

// Helper query
const query = async (text, params) => {
    const start = Date.now();
    try {
        const res = await pool.query(text, params);
        const duration = Date.now() - start;
        if (process.env.NODE_ENV === 'development') {
            console.log(`📊 Query executed: ${duration}ms | Rows: ${res.rowCount}`);
        }
        return res;
    } catch (error) {
        console.error('❌ Query error:', error.message);
        throw error;
    }
};

// Test koneksi awal
const testConnection = async () => {
    try {
        const result = await pool.query('SELECT NOW() as current_time, PostGIS_Version() as postgis_version');
        console.log('✅ Database time:', result.rows[0].current_time);
        console.log('✅ PostGIS version:', result.rows[0].postgis_version);
    } catch (err) {
        console.error('❌ Gagal test koneksi database:', err.message);
        console.error('   Pastikan PostgreSQL berjalan dan konfigurasi .env sudah benar');
    }
};

module.exports = { pool, query, testConnection };
