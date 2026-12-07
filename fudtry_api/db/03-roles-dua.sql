-- =========================================================
-- 03-roles-dua.sql
-- Untuk database yang SUDAH menjalankan 02-desktop-additions.sql versi lama
-- (yang punya jabatan Operator Cuci dan Kurir).
-- Hasil: hanya dua jabatan karyawan: Admin, dan Kasir dan Operator Cuci.
-- Aman dijalankan ulang. Tidak perlu dijalankan di database baru.
-- =========================================================
USE laundrywashpoint;

-- 1. Operator Cuci dan Kurir lama digabung ke Kasir
UPDATE users SET role = 'kasir' WHERE role IN ('operator_cuci', 'kurir');

-- 2. Role kembali ke asalnya (pelanggan tetap ada untuk aplikasi mobile)
ALTER TABLE users
  MODIFY role ENUM('admin','kasir','pelanggan') NOT NULL DEFAULT 'pelanggan';

-- 3. Hak akses: hapus jabatan lama, ganti nama Kasir
DELETE FROM hak_akses WHERE jabatan IN ('Operator Cuci', 'Kurir');
UPDATE hak_akses SET jabatan = 'Kasir dan Operator Cuci' WHERE jabatan = 'Kasir';
