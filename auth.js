// auth.js
// Route autentikasi admin

const express = require('express');
const router = express.Router();
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');

const { query } = require('./database');

// ============================================================
// SECRET KEY JWT
// ============================================================
const JWT_SECRET = process.env.JWT_SECRET || 'secretkey';

// ============================================================
// GENERATE TOKEN
// ============================================================
const generateToken = (user) => {
    return jwt.sign(user, JWT_SECRET, {
        expiresIn: '1d'
    });
};

// ============================================================
// VERIFY TOKEN MIDDLEWARE
// ============================================================
const verifyToken = (req, res, next) => {
    try {
        const authHeader = req.headers.authorization;

        if (!authHeader) {
            return res.status(401).json({
                success: false,
                message: 'Token tidak ditemukan.'
            });
        }

        const token = authHeader.split(' ')[1];

        if (!token) {
            return res.status(401).json({
                success: false,
                message: 'Token tidak valid.'
            });
        }

        const decoded = jwt.verify(token, JWT_SECRET);

        req.user = decoded;

        next();

    } catch (err) {
        return res.status(403).json({
            success: false,
            message: 'Token tidak valid.',
            error: err.message
        });
    }
};

// ============================================================
// POST LOGIN
// ============================================================
router.post('/login', async (req, res) => {
    try {
        const { username, password } = req.body;

        // Validasi
        if (!username || !password) {
            return res.status(400).json({
                success: false,
                message: 'Username dan password wajib diisi.'
            });
        }

        // Cari user
        const result = await query(
            'SELECT * FROM users WHERE username = $1',
            [username.trim()]
        );

        if (result.rows.length === 0) {
            return res.status(401).json({
                success: false,
                message: 'Username atau password salah.'
            });
        }

        const user = result.rows[0];

        // Cek password
        const isPasswordValid = await bcrypt.compare(
            password,
            user.password
        );

        if (!isPasswordValid) {
            return res.status(401).json({
                success: false,
                message: 'Username atau password salah.'
            });
        }

        // Generate token
        const token = generateToken({
            id: user.id,
            username: user.username,
            nama_lengkap: user.nama_lengkap
        });

        res.json({
            success: true,
            message: 'Login berhasil.',
            data: {
                token,
                user: {
                    id: user.id,
                    username: user.username,
                    nama_lengkap: user.nama_lengkap,
                    email: user.email
                }
            }
        });

    } catch (err) {
        console.error('Login Error:', err);

        res.status(500).json({
            success: false,
            message: 'Terjadi kesalahan server.',
            error: err.message
        });
    }
});

// ============================================================
// GET PROFILE
// ============================================================
router.get('/profile', verifyToken, async (req, res) => {
    try {

        const result = await query(
            'SELECT id, username, nama_lengkap, email FROM users WHERE id = $1',
            [req.user.id]
        );

        if (result.rows.length === 0) {
            return res.status(404).json({
                success: false,
                message: 'User tidak ditemukan.'
            });
        }

        res.json({
            success: true,
            data: result.rows[0]
        });

    } catch (err) {

        res.status(500).json({
            success: false,
            message: 'Terjadi kesalahan server.',
            error: err.message
        });

    }
});

// ============================================================
// VERIFY TOKEN
// ============================================================
router.post('/verify', verifyToken, (req, res) => {
    res.json({
        success: true,
        message: 'Token valid.',
        data: req.user
    });
});

// ============================================================
// CHANGE PASSWORD
// ============================================================
router.put('/change-password', verifyToken, async (req, res) => {

    try {

        const { password_lama, password_baru } = req.body;

        if (!password_lama || !password_baru) {
            return res.status(400).json({
                success: false,
                message: 'Password lama dan password baru wajib diisi.'
            });
        }

        if (password_baru.length < 6) {
            return res.status(400).json({
                success: false,
                message: 'Password baru minimal 6 karakter.'
            });
        }

        // Ambil user
        const result = await query(
            'SELECT * FROM users WHERE id = $1',
            [req.user.id]
        );

        const user = result.rows[0];

        // Verifikasi password lama
        const isValid = await bcrypt.compare(
            password_lama,
            user.password
        );

        if (!isValid) {
            return res.status(401).json({
                success: false,
                message: 'Password lama salah.'
            });
        }

        // Hash password baru
        const hashedPassword = await bcrypt.hash(
            password_baru,
            10
        );

        // Update password
        await query(
            'UPDATE users SET password = $1 WHERE id = $2',
            [hashedPassword, req.user.id]
        );

        res.json({
            success: true,
            message: 'Password berhasil diubah.'
        });

    } catch (err) {

        res.status(500).json({
            success: false,
            message: 'Terjadi kesalahan server.',
            error: err.message
        });

    }

});

module.exports = {
    router,
    verifyToken
};