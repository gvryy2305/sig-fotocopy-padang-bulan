// server.js
// Entry point Express.js Server - FIXED VERSION
// Dengan Landing Page Support

const express = require('express');
const cors = require('cors');
const path = require('path');
const fs = require('fs');
require('dotenv').config();

const { testConnection } = require('./database');
const auth = require('./auth');
const usaha = require('./usaha');

const app = express();
const PORT = process.env.PORT || 3000;
const FRONTEND_PATH = __dirname;

// ============================================================
// LOGGING MIDDLEWARE (Debug)
// ============================================================
app.use((req, res, next) => {
    console.log(`📡 ${new Date().toISOString()} | ${req.method} ${req.url}`);
    next();
});

// ============================================================
// CORS MIDDLEWARE
// ============================================================
app.use(cors({
    origin: '*',
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization']
}));

// ============================================================
// BODY PARSER MIDDLEWARE
// ============================================================
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({
    extended: true,
    limit: '10mb'
}));

// ============================================================
// API ROUTES (Harus sebelum static files)
// ============================================================
app.use('/api/auth', auth.router);
app.use('/api/usaha', usaha.router);

// ============================================================
// API INFO & HEALTH CHECK
// ============================================================
app.get('/api', (req, res) => {
    res.json({
        success: true,
        message: '🗺️ SIG Pemetaan Usaha Fotokopi & Percetakan',
        version: '1.0.0',
        endpoints: {
            auth: '/api/auth',
            usaha: '/api/usaha',
            stats: '/api/usaha/stats'
        }
    });
});

app.get('/api/health', (req, res) => {
    res.json({
        success: true,
        status: 'OK',
        timestamp: new Date().toISOString(),
        uptime: process.uptime(),
        memory: process.memoryUsage()
    });
});

// ============================================================
// FRONTEND ROUTES (Landing Page & lainnya)
// ============================================================

// Route untuk landing page (halaman utama)
app.get('/', (req, res) => {
    const landingPath = path.join(__dirname, 'landing.html');
    
    // Cek apakah file landing.html ada
    if (fs.existsSync(landingPath)) {
        console.log('✅ Serving landing.html');
        res.sendFile(landingPath);
    } else {
        console.log('⚠️ landing.html not found, serving index.html instead');
        // Fallback ke index.html jika landing.html belum ada
        res.sendFile(path.join(__dirname, 'index.html'));
    }
});

// Route untuk halaman peta interaktif
app.get('/peta', (req, res) => {
    console.log('✅ Serving map page (index.html)');
    res.sendFile(path.join(__dirname, 'index.html'));
});

// Route explicit untuk index.html
app.get('/index.html', (req, res) => {
    console.log('✅ Serving index.html');
    res.sendFile(path.join(__dirname, 'index.html'));
});

// Route untuk admin panel
app.get('/admin', (req, res) => {
    const adminPath = path.join(__dirname, 'admin.html');
    if (fs.existsSync(adminPath)) {
        console.log('✅ Serving admin.html');
        res.sendFile(adminPath);
    } else {
        res.status(404).json({
            success: false,
            message: 'Admin panel not found'
        });
    }
});

// Route untuk login page
app.get('/login', (req, res) => {
    const loginPath = path.join(__dirname, 'login.html');
    if (fs.existsSync(loginPath)) {
        console.log('✅ Serving login.html');
        res.sendFile(loginPath);
    } else {
        res.status(404).json({
            success: false,
            message: 'Login page not found'
        });
    }
});

// ============================================================
// STATIC FILES (CSS, JS, Images, etc)
// ============================================================
// Serve static files dengan priority ke folder yang spesifik
app.use('/css', express.static(path.join(__dirname, 'css')));
app.use('/js', express.static(path.join(__dirname, 'js')));
app.use('/images', express.static(path.join(__dirname, 'images')));

// General static files (harus setelah route spesifik)
app.use(express.static(FRONTEND_PATH));

// ============================================================
// 404 HANDLER untuk API
// ============================================================
app.use('/api/*', (req, res) => {
    res.status(404).json({
        success: false,
        message: `Endpoint ${req.method} ${req.originalUrl} tidak ditemukan.`,
        availableEndpoints: {
            auth: '/api/auth (POST: login, register)',
            usaha: '/api/usaha (GET, POST, PUT, DELETE)',
            stats: '/api/usaha/stats (GET)',
            health: '/api/health (GET)'
        }
    });
});

// ============================================================
// 404 HANDLER untuk Frontend
// ============================================================
app.use((req, res) => {
    // Cek apakah request dari browser (bukan API)
    const acceptHeader = req.headers.accept || '';
    
    if (acceptHeader.includes('text/html')) {
        // Untuk browser, redirect ke landing page
        console.log(`⚠️ 404 - Redirecting to landing page: ${req.url}`);
        res.status(404).sendFile(path.join(__dirname, 'landing.html'));
    } else {
        // Untuk API request
        res.status(404).json({
            success: false,
            message: `Halaman ${req.url} tidak ditemukan`
        });
    }
});

// ============================================================
// GLOBAL ERROR HANDLER
// ============================================================
app.use((err, req, res, next) => {
    console.error('❌ Server error:', err);
    console.error('Stack trace:', err.stack);
    
    // Cek apakah response sudah dikirim
    if (res.headersSent) {
        return next(err);
    }
    
    res.status(500).json({
        success: false,
        message: 'Internal server error.',
        error: process.env.NODE_ENV === 'development' ? err.message : undefined
    });
});

// ============================================================
// START SERVER
// ============================================================
const server = app.listen(PORT, async () => {
    console.log('');
    console.log('╔══════════════════════════════════════════════════════════════╗');
    console.log('║   🗺️  SIG PADANG BULAN - KOTA MEDAN                          ║');
    console.log('║   Sistem Informasi Geografis Usaha Fotokopi & Percetakan    ║');
    console.log('╠══════════════════════════════════════════════════════════════╣');
    console.log(`║   🚀 LANDING PAGE:    http://localhost:${PORT}/               ║`);
    console.log(`║   🗺️  MAP PAGE:       http://localhost:${PORT}/peta          ║`);
    console.log(`║   🗺️  INDEX PAGE:     http://localhost:${PORT}/index.html    ║`);
    console.log(`║   📡 API BASE:        http://localhost:${PORT}/api           ║`);
    console.log(`║   💚 HEALTH CHECK:    http://localhost:${PORT}/api/health    ║`);
    console.log(`║   🔐 ADMIN PANEL:     http://localhost:${PORT}/admin         ║`);
    console.log(`║   🔑 LOGIN PAGE:      http://localhost:${PORT}/login         ║`);
    console.log('╠══════════════════════════════════════════════════════════════╣');
    console.log(`║   📁 Frontend Path:   ${FRONTEND_PATH}`);
    console.log(`║   🌍 Environment:     ${process.env.NODE_ENV || 'development'}`);
    console.log('╚══════════════════════════════════════════════════════════════╝');
    console.log('');
    
    // Test database connection
    await testConnection();
    
    // Check if landing.html exists
    const landingPath = path.join(__dirname, 'landing.html');
    if (fs.existsSync(landingPath)) {
        console.log('✅ landing.html ditemukan');
    } else {
        console.log('⚠️ PERINGATAN: landing.html tidak ditemukan!');
        console.log('   Buat file landing.html di root folder project');
    }
    
    console.log('');
    console.log('✨ Server siap menerima request!');
    console.log('');
});

// ============================================================
// GRACEFUL SHUTDOWN
// ============================================================
process.on('SIGTERM', () => {
    console.log('🛑 SIGTERM signal received: closing HTTP server');
    server.close(() => {
        console.log('✅ HTTP server closed');
        process.exit(0);
    });
});

process.on('SIGINT', () => {
    console.log('🛑 SIGINT signal received: closing HTTP server');
    server.close(() => {
        console.log('✅ HTTP server closed');
        process.exit(0);
    });
});

module.exports = app;