-- =========================================================
-- 02-desktop-additions.sql
-- Tambahan skema untuk aplikasi desktop kasir/admin Fudtry Laundry.
-- Jalankan SEKALI setelah 01-laundrywashpoint_v2.sql.
-- Aman untuk aplikasi mobile pelanggan (hanya menambah, tidak menghapus).
-- =========================================================
USE laundrywashpoint;

-- Tabel baru di-reset supaya skrip ini bisa dijalankan ulang setelah 01 di-import ulang.
DROP TABLE IF EXISTS hak_akses;
DROP TABLE IF EXISTS log_aktivitas;
DROP TABLE IF EXISTS pengaturan;

-- 1. Status persetujuan akun karyawan.
--    Jabatan desktop hanya dua: role 'admin' = Admin, role 'kasir' = Kasir dan Operator Cuci.
--    Role 'pelanggan' tetap ada karena dipakai aplikasi mobile.
ALTER TABLE users
  ADD COLUMN status_akun ENUM('menunggu','aktif','nonaktif') NOT NULL DEFAULT 'aktif' AFTER aktif;

-- 2. Pesanan: antar sendiri vs antar jemput, biaya antar jemput, estimasi selesai
ALTER TABLE pesanan
  ADD COLUMN metode_penyerahan ENUM('antar_sendiri','antar_jemput') NOT NULL DEFAULT 'antar_jemput' AFTER sumber_order,
  ADD COLUMN biaya_antar_jemput DECIMAL(12,2) NOT NULL DEFAULT 0 AFTER subtotal,
  ADD COLUMN estimasi_selesai DATETIME NULL AFTER tgl_masuk;

-- 3. Varian (reguler/express) per item layanan
ALTER TABLE detail_pesanan
  ADD COLUMN varian ENUM('reguler','express') NOT NULL DEFAULT 'reguler' AFTER id_layanan;

-- 4. Status baru untuk alur antar sendiri (walk-in)
INSERT INTO status_pesanan (id_status, nama_status, deskripsi, urutan, kirim_notifikasi) VALUES
(11, 'Disetrika',     'Pakaian sedang disetrika',               11, 1),
(12, 'Siap Diambil',  'Pakaian siap diambil di laundry',        12, 1);

-- 5. Matriks hak akses
CREATE TABLE hak_akses (
    jabatan VARCHAR(30) NOT NULL,
    menu VARCHAR(50) NOT NULL,
    diizinkan BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (jabatan, menu)
) ENGINE=InnoDB;

INSERT INTO hak_akses (jabatan, menu, diizinkan) VALUES
('Admin', 'Dashboard', 1),
('Admin', 'Order Baru', 1),
('Admin', 'Daftar Order', 1),
('Admin', 'Antar Jemput', 1),
('Admin', 'Pelanggan', 1),
('Admin', 'Laporan', 1),
('Admin', 'Karyawan', 1),
('Admin', 'Batalkan Order', 1),
('Admin', 'Ubah Harga', 1),
('Admin', 'Layanan & Harga', 1),
('Kasir dan Operator Cuci', 'Dashboard', 1),
('Kasir dan Operator Cuci', 'Order Baru', 1),
('Kasir dan Operator Cuci', 'Daftar Order', 1),
('Kasir dan Operator Cuci', 'Antar Jemput', 1),
('Kasir dan Operator Cuci', 'Pelanggan', 1),
('Kasir dan Operator Cuci', 'Laporan', 0),
('Kasir dan Operator Cuci', 'Karyawan', 0),
('Kasir dan Operator Cuci', 'Batalkan Order', 0),
('Kasir dan Operator Cuci', 'Ubah Harga', 0),
('Kasir dan Operator Cuci', 'Layanan & Harga', 0);

-- 6. Riwayat aktivitas administratif
CREATE TABLE log_aktivitas (
    id_log INT AUTO_INCREMENT PRIMARY KEY,
    id_user INT NULL,
    aksi VARCHAR(255) NOT NULL,
    waktu DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_log_user FOREIGN KEY (id_user)
        REFERENCES users(id_user) ON UPDATE CASCADE ON DELETE SET NULL,
    INDEX idx_log_waktu (waktu)
) ENGINE=InnoDB;

-- 7. Pengaturan (biaya antar jemput, kode registrasi karyawan)
CREATE TABLE pengaturan (
    kunci VARCHAR(50) PRIMARY KEY,
    nilai VARCHAR(255) NOT NULL
) ENGINE=InnoDB;

INSERT INTO pengaturan (kunci, nilai) VALUES
('biaya_antar_jemput', '0'),
('kode_registrasi', 'FUDTRY2026');
