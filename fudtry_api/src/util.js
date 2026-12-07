const jwt = require('jsonwebtoken');
const { pool } = require('./db');

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

const ah = (fn) => (req, res, next) =>
  Promise.resolve(fn(req, res, next)).catch(next);

// Hanya dua jabatan karyawan. Role 'pelanggan' di database dipakai aplikasi mobile
// dan tidak pernah tampil/boleh login di desktop.
const ROLE_LABEL = {
  admin: 'Admin',
  kasir: 'Kasir dan Operator Cuci',
};
const LABEL_ROLE = Object.fromEntries(
  Object.entries(ROLE_LABEL).map(([k, v]) => [v, k])
);

const MENUS = [
  'Dashboard', 'Order Baru', 'Daftar Order', 'Antar Jemput', 'Pelanggan',
  'Laporan', 'Karyawan', 'Batalkan Order', 'Ubah Harga', 'Layanan & Harga',
];

/** Varian efektif sebuah item layanan.
 *  Aplikasi mobile tidak mengisi detail_pesanan.varian; ia hanya menyimpan pesanan.kecepatan
 *  dan hanya satu item per pesanan. Jadi untuk pesanan satu item kiloan, pakai kecepatan pesanan. */
function varianEfektif(d, kecepatan, jumlahItem, idKategori) {
  if (d.varian === 'express') return 'express';
  return kecepatan === 'express' && jumlahItem === 1 && idKategori === 1 ? 'express' : 'reguler';
}

const normHp = (s) => String(s || '').replace(/[^0-9]/g, '');

async function logAksi(conn, idUser, aksi) {
  await conn.query('INSERT INTO log_aktivitas (id_user, aksi) VALUES (?, ?)', [
    idUser || null,
    aksi,
  ]);
}

async function getSetting(conn, key, def = '') {
  const [r] = await conn.query('SELECT nilai FROM pengaturan WHERE kunci=?', [key]);
  return r.length ? r[0].nilai : def;
}

/** Wajib login sebagai karyawan aktif. */
const authRequired = ah(async (req, res, next) => {
  const h = req.headers.authorization || '';
  const token = h.startsWith('Bearer ') ? h.slice(7) : null;
  if (!token) throw new HttpError(401, 'Silakan login terlebih dahulu');
  let payload;
  try {
    payload = jwt.verify(token, process.env.JWT_SECRET || 'dev-secret');
  } catch {
    throw new HttpError(401, 'Sesi berakhir, silakan login lagi');
  }
  const [rows] = await pool.query(
    'SELECT id_user, nama_user, role, status_akun FROM users WHERE id_user=?',
    [payload.id]
  );
  const u = rows[0];
  if (!u || u.role === 'pelanggan' || u.status_akun !== 'aktif') {
    throw new HttpError(401, 'Akun tidak aktif');
  }
  req.user = {
    id: u.id_user,
    nama: u.nama_user,
    role: u.role,
    jabatan: ROLE_LABEL[u.role],
  };
  next();
});

/** Cek hak akses menu (Admin selalu boleh). Cukup salah satu menu terpenuhi. */
const need = (...menus) =>
  ah(async (req, res, next) => {
    if (req.user.role === 'admin') return next();
    const [r] = await pool.query(
      'SELECT 1 FROM hak_akses WHERE jabatan=? AND menu IN (?) AND diizinkan=1 LIMIT 1',
      [req.user.jabatan, menus]
    );
    if (!r.length) throw new HttpError(403, 'Kamu tidak punya akses untuk tindakan ini');
    next();
  });

const adminOnly = (req, res, next) =>
  req.user.role === 'admin'
    ? next()
    : next(new HttpError(403, 'Hanya admin yang boleh melakukan ini'));

async function hakAksesMap(conn = pool) {
  const [rows] = await conn.query(
    'SELECT jabatan, menu FROM hak_akses WHERE diizinkan=1'
  );
  const out = { Admin: [...MENUS], 'Kasir dan Operator Cuci': [] };
  for (const r of rows) {
    if (r.jabatan === 'Admin') continue;
    (out[r.jabatan] ||= []).push(r.menu);
  }
  return out;
}

module.exports = {
  HttpError, ah, ROLE_LABEL, LABEL_ROLE, MENUS, normHp, varianEfektif,
  logAksi, getSetting, authRequired, need, adminOnly, hakAksesMap,
};
