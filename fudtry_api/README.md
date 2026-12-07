# Fudtry API (untuk aplikasi desktop kasir/admin)

API ini membaca dan menulis langsung ke database `laundrywashpoint`
(tabel yang sama dengan aplikasi mobile pelanggan).

## 1. Jalankan migrasi database (sekali saja)

File `db/02-desktop-additions.sql` menambah kolom/tabel yang dibutuhkan desktop
(hak akses, log aktivitas, persetujuan karyawan, status Disetrika/Siap Diambil, dll).
Hanya menambah, tidak menghapus data. Jalankan SETELAH `01-laundrywashpoint_v2.sql`.

- MySQL di Docker (PowerShell):
  `Get-Content -Raw db\02-desktop-additions.sql | docker exec -i NAMA_CONTAINER_MYSQL mysql -uroot -pPASSWORD_ROOT`
- MySQL lokal (XAMPP/Laragon): buka phpMyAdmin, tab Import, pilih `02-desktop-additions.sql`.
- Supaya otomatis pada database baru: salin file itu ke `backend/docker/db/` di repo-mu
  (berjalan setelah file 01 saat volume masih kosong).

## 2. Jalankan API

1. Pasang Node.js LTS (nodejs.org).
2. `copy .env.example .env`, lalu isi DB_USER / DB_PASSWORD sesuai MySQL-mu.
3. `npm install`
4. `npm start`
5. Cek di browser: http://localhost:3000/api/health  → harus `{"ok":true,"db":"terhubung"}`

Login bawaan (dari file SQL): `admin` / `password`, `kasir` / `password`.

## Endpoint ringkas
POST /api/auth/login, /api/auth/register
GET/POST /api/pesanan, POST /api/pesanan/:no/status, PUT /api/pesanan/:no/timbang,
PATCH /api/pesanan/:no/metode, POST /api/pesanan/:no/bayar
GET/POST/PUT /api/layanan, POST /api/layanan/:id/toggle, GET/PUT /api/pengaturan
GET/PATCH/DELETE /api/karyawan, GET/PUT /api/hak-akses, GET /api/log
