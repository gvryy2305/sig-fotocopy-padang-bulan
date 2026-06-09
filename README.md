# 🗺️ SIG Pemetaan Usaha Fotokopi & Percetakan

## Kawasan Pendidikan Padang Bulan, Kota Medan

Sistem Informasi Geografis berbasis web untuk pemetaan usaha fotokopi dan percetakan di sekitar kawasan pendidikan Padang Bulan, Medan.

---

## 📁 Struktur Project

```
sig-padangbulan/
├── backend/
│   ├── config/
│   │   └── database.js          # Koneksi PostgreSQL
│   ├── middleware/
│   │   └── auth.js              # Middleware JWT Auth
│   ├── routes/
│   │   ├── auth.js              # Route Login/Auth
│   │   └── usaha.js             # Route CRUD Usaha
│   ├── .env.example             # Template konfigurasi
│   ├── package.json
│   └── server.js                # Entry point Express
├── frontend/
│   ├── css/
│   │   └── style.css            # Stylesheet utama
│   ├── index.html               # Halaman peta publik
│   ├── login.html               # Halaman login admin
│   └── admin.html               # Dashboard admin
└── database/
    └── init.sql                 # Script SQL lengkap
```

---

## ⚙️ Teknologi yang Digunakan

| Komponen  | Teknologi                       |
| --------- | ------------------------------- |
| Backend   | Node.js + Express.js            |
| Frontend  | HTML, CSS, JavaScript (vanilla) |
| Peta      | Leaflet.js + OpenStreetMap      |
| Database  | PostgreSQL + PostGIS            |
| Auth      | JWT (jsonwebtoken)              |
| Password  | bcrypt                          |
| DB Client | pg (node-postgres)              |

---

## 🛠️ Langkah Instalasi

### 1. Prasyarat

Pastikan sudah terinstall:

- **Node.js** v18+ → https://nodejs.org
- **PostgreSQL** v14+ → https://www.postgresql.org/download
- **PostGIS extension** (biasanya ada dalam PostgreSQL installer)

### 2. Clone / Download Project

```bash
# Jika menggunakan git
git clone <repo-url>
cd sig-padangbulan

# Atau ekstrak ZIP ke folder sig-padangbulan
```

### 3. Setup Database PostgreSQL

#### 3.1 Buka PostgreSQL (psql atau pgAdmin)

```bash
# Via terminal (Linux/Mac)
sudo -u postgres psql

# Via Command Prompt (Windows, setelah install PostgreSQL)
psql -U postgres
```

#### 3.2 Buat database

```sql
CREATE DATABASE sig_padangbulan;
\c sig_padangbulan
```

#### 3.3 Jalankan script SQL

```bash
# Via terminal
psql -U postgres -d sig_padangbulan -f database/init.sql

# Atau copy-paste isi file database/init.sql ke pgAdmin Query Tool
```

### 4. Konfigurasi Backend

```bash
cd backend

# Copy file konfigurasi
cp .env.example .env

# Edit file .env dengan text editor
nano .env   # Linux/Mac
notepad .env  # Windows
```

**Isi file `.env`:**

```env
PORT=3000
NODE_ENV=development
DB_HOST=localhost
DB_PORT=5432
DB_NAME=sig_padangbulan
DB_USER=postgres
DB_PASSWORD=your_postgres_password
JWT_SECRET=sig_padangbulan_secret_key_2024
JWT_EXPIRES_IN=24h
```

### 5. Install Dependencies

```bash
c
npm install
```

### 6. Jalankan Server

```bash
# Mode development (auto-restart jika ada perubahan)
npm run dev

# Mode production
npm start
```

Output yang diharapkan:

```
╔══════════════════════════════════════════════════════╗
║   🗺️  SIG Padang Bulan - Kota Medan                  ║
║   🚀 Server berjalan di: http://localhost:3000       ║
╚══════════════════════════════════════════════════════╝
✅ Terhubung ke PostgreSQL database
✅ Database time: 2024-01-01T...
✅ PostGIS version: 3.x.x...
```

### 7. Buka Aplikasi

| URL                         | Deskripsi              |
| --------------------------- | ---------------------- |
| http://localhost:3000       | Peta publik interaktif |
| http://localhost:3000/login | Login admin            |
| http://localhost:3000/admin | Dashboard admin        |
| http://localhost:3000/api   | Info API               |

**Kredensial default admin:**

- Username: `admin`
- Password: `admin123`

---

## 🔗 API Endpoints

### Auth

```
POST   /api/auth/login          Login admin
POST   /api/auth/verify         Verifikasi token
GET    /api/auth/profile        Profil user (butuh token)
PUT    /api/auth/change-password Ganti password (butuh token)
```

### Usaha (Data)

```
GET    /api/usaha               Semua data usaha
GET    /api/usaha?jenis=fotokopi       Filter jenis
GET    /api/usaha?search=andi          Filter pencarian
GET    /api/usaha/geojson       Data format GeoJSON
GET    /api/usaha/stats         Statistik data
GET    /api/usaha/:id           Detail satu usaha
POST   /api/usaha               Tambah usaha (auth)
PUT    /api/usaha/:id           Edit usaha (auth)
DELETE /api/usaha/:id           Hapus usaha (auth)
```

### Contoh Request API

**Login:**

```bash
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"admin123"}'
```

**Ambil semua usaha:**

```bash
curl http://localhost:3000/api/usaha
```

**Tambah usaha (perlu token dari login):**

```bash
curl -X POST http://localhost:3000/api/usaha \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{
    "nama_usaha": "Fotokopi Baru",
    "jenis_usaha": "fotokopi",
    "alamat": "Jl. Universitas No. 99, Padang Bulan",
    "latitude": 3.5900,
    "longitude": 98.6750,
    "jam_buka": "08.00 - 21.00",
    "kontak": "0812-0000-0000"
  }'
```

**Edit usaha:**

```bash
curl -X PUT http://localhost:3000/api/usaha/1 \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{"jam_buka": "07.00 - 22.00"}'
```

**Hapus usaha:**

```bash
curl -X DELETE http://localhost:3000/api/usaha/1 \
  -H "Authorization: Bearer YOUR_TOKEN"
```

---

## 🗺️ Fitur Aplikasi

### Halaman Peta Publik (/)

- ✅ Peta interaktif Leaflet.js dengan OpenStreetMap
- ✅ Marker lokasi usaha dengan ikon berbeda per jenis
- ✅ Popup detail: nama, alamat, jam buka, kontak, deskripsi
- ✅ Tombol "Buka di Google Maps" dari popup
- ✅ Sidebar daftar lokasi
- ✅ Pencarian real-time
- ✅ Filter jenis usaha (Fotokopi / Percetakan / Keduanya)
- ✅ Statistik jumlah usaha
- ✅ Toggle layer peta (OSM / Satelit)

### Dashboard Admin (/admin)

- ✅ Statistik ringkasan (total, per jenis)
- ✅ Tabel data lengkap dengan pagination info
- ✅ Tambah data baru (form + peta picker koordinat)
- ✅ Edit data yang ada
- ✅ Hapus data dengan konfirmasi
- ✅ Modal detail data
- ✅ Pencarian dan filter di tabel admin
- ✅ Proteksi JWT (redirect ke login jika belum auth)

---

## 🔧 Troubleshooting

**Error: Cannot connect to PostgreSQL**

- Pastikan PostgreSQL service berjalan
- Cek konfigurasi DB_USER, DB_PASSWORD di .env
- Cek apakah database `sig_padangbulan` sudah dibuat

**Error: Extension postgis does not exist**

- Install PostGIS: `sudo apt install postgresql-14-postgis-3` (Ubuntu)
- Atau download dari https://postgis.net/install/

**Error: Port 3000 already in use**

- Ganti PORT di .env menjadi 3001 atau lainnya
- Atau kill process yang menggunakan port 3000

**Marker tidak muncul di peta**

- Buka Developer Tools (F12) → Console
- Pastikan tidak ada error CORS
- Cek Network tab → request ke /api/usaha

---

## 👨‍💻 Dikembangkan untuk

Tugas/Skripsi SIG - Universitas/Institusi
Kawasan Pendidikan Padang Bulan, Kota Medan, Sumatera Utara

---

## 📝 Lisensi

MIT License - Bebas digunakan untuk keperluan akademik dan pengembangan.
