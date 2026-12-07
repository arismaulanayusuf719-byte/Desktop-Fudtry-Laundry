const router = require('express').Router();
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { pool, tx } = require('../db');
const {
  HttpError, ah, ROLE_LABEL, LABEL_ROLE, normHp,
  logAksi, getSetting, hakAksesMap,
} = require('../util');

router.post('/login', ah(async (req, res) => {
  const { username, password } = req.body || {};
  if (!username || !password) {
    throw new HttpError(400, 'Email/username dan password wajib diisi');
  }
  const [rows] = await pool.query(
    `SELECT * FROM users
     WHERE (username=? OR email=?) AND role <> 'pelanggan' LIMIT 1`,
    [username.trim(), username.trim()]
  );
  const u = rows[0];
  if (!u || !(await bcrypt.compare(password, u.password_hash))) {
    throw new HttpError(401, 'Username atau password salah');
  }
  if (u.status_akun === 'menunggu') throw new HttpError(403, 'Akun belum disetujui admin');
  if (u.status_akun === 'nonaktif') throw new HttpError(403, 'Akun sedang dinonaktifkan');

  const token = jwt.sign({ id: u.id_user }, process.env.JWT_SECRET || 'dev-secret', {
    expiresIn: '12h',
  });
  res.json({
    token,
    user: {
      id: u.id_user,
      nama: u.nama_user,
      username: u.username,
      email: u.email || '',
      hp: u.no_hp || '',
      jabatan: ROLE_LABEL[u.role],
    },
    hakAkses: await hakAksesMap(),
    biayaAntarJemput: Number(await getSetting(pool, 'biaya_antar_jemput', '0')),
  });
}));

router.post('/register', ah(async (req, res) => {
  const b = req.body || {};
  const nama = (b.nama || '').trim();
  const hp = normHp(b.hp);
  const email = (b.email || '').trim().toLowerCase();
  const username = (b.username || '').trim();
  const password = b.password || '';
  const role = LABEL_ROLE[b.jabatan];

  if (!nama || !hp || !email || !username || !password || !b.kode) {
    throw new HttpError(400, 'Semua kolom wajib diisi');
  }
  if (!role || role === 'admin') throw new HttpError(400, 'Jabatan tidak valid');
  if (password.length < 8) throw new HttpError(400, 'Password minimal 8 karakter');
  if (b.kode !== (await getSetting(pool, 'kode_registrasi'))) {
    throw new HttpError(400, 'Kode registrasi salah');
  }

  const [dup] = await pool.query(
    'SELECT username, email, no_hp FROM users WHERE username=? OR email=? OR no_hp=?',
    [username, email, hp]
  );
  if (dup.length) {
    const d = dup[0];
    if (d.username === username) throw new HttpError(409, 'Username sudah dipakai');
    if (d.email === email) throw new HttpError(409, 'Email sudah terdaftar');
    throw new HttpError(409, 'No. HP sudah terdaftar');
  }

  const hash = await bcrypt.hash(password, 10);
  await tx(async (c) => {
    await c.query(
      `INSERT INTO users (nama_user, username, email, password_hash, role, no_hp, aktif, status_akun)
       VALUES (?,?,?,?,?,?,0,'menunggu')`,
      [nama, username, email, hash, role, hp]
    );
    await logAksi(c, null, `Pendaftaran karyawan baru: ${nama}`);
  });
  res.status(201).json({ ok: true });
}));

module.exports = router;
