const router = require('express').Router();
const { pool, tx } = require('../db');
const {
  HttpError, ah, ROLE_LABEL, LABEL_ROLE, MENUS,
  logAksi, getSetting, authRequired, need, adminOnly, hakAksesMap,
} = require('../util');

router.use(authRequired);

// ---------- Layanan ----------
const layananJson = (l) => ({
  id: l.id_layanan,
  nama: l.nama_layanan,
  satuan: l.satuan_hitung,
  hargaReguler: l.harga_reguler,
  // Varian express hanya untuk kiloan; layanan satuan tidak punya varian
  hargaExpress: l.id_kategori === 1 ? l.harga_express : null,
  estReguler: l.estimasi_reguler_jam,
  estExpress: l.estimasi_express_jam,
  aktif: !!l.aktif,
});

router.get('/layanan', ah(async (req, res) => {
  const [r] = await pool.query('SELECT * FROM layanan ORDER BY id_layanan');
  res.json(r.map(layananJson));
}));

function parseLayanan(b) {
  const nama = (b.nama || '').trim();
  const satuan = b.satuan;
  const reguler = Number(b.hargaReguler);
  if (!nama) throw new HttpError(400, 'Nama layanan wajib diisi');
  if (!['kg', 'pcs', 'pasang'].includes(satuan)) throw new HttpError(400, 'Satuan tidak valid');
  if (!(reguler > 0)) throw new HttpError(400, 'Harga reguler harus lebih dari 0');
  const kategori = satuan === 'kg' ? 1 : 2;
  const express = kategori === 1 && b.hargaExpress != null ? Number(b.hargaExpress) : reguler;
  if (!(express > 0)) throw new HttpError(400, 'Harga express tidak valid');
  return { nama, satuan, reguler, express, kategori };
}

router.post('/layanan', need('Layanan & Harga'), ah(async (req, res) => {
  const v = parseLayanan(req.body || {});
  await tx(async (c) => {
    await c.query(
      `INSERT INTO layanan (id_kategori, nama_layanan, satuan_hitung, harga_reguler, harga_express)
       VALUES (?,?,?,?,?)`,
      [v.kategori, v.nama, v.satuan, v.reguler, v.express]
    );
    await logAksi(c, req.user.id, `Menambah layanan ${v.nama}`);
  });
  res.status(201).json({ ok: true });
}));

router.put('/layanan/:id', need('Layanan & Harga'), ah(async (req, res) => {
  const v = parseLayanan(req.body || {});
  await tx(async (c) => {
    const [old] = await c.query('SELECT * FROM layanan WHERE id_layanan=?', [req.params.id]);
    if (!old.length) throw new HttpError(404, 'Layanan tidak ditemukan');
    await c.query(
      `UPDATE layanan SET id_kategori=?, nama_layanan=?, satuan_hitung=?, harga_reguler=?, harga_express=?
       WHERE id_layanan=?`,
      [v.kategori, v.nama, v.satuan, v.reguler, v.express, req.params.id]
    );
    const hargaBerubah = old[0].harga_reguler !== v.reguler || old[0].harga_express !== v.express;
    await logAksi(
      c, req.user.id,
      hargaBerubah ? `Mengubah harga layanan ${v.nama}` : `Mengubah layanan ${v.nama}`
    );
  });
  res.json({ ok: true });
}));

router.post('/layanan/:id/toggle', need('Layanan & Harga'), ah(async (req, res) => {
  await tx(async (c) => {
    const [r] = await c.query('SELECT * FROM layanan WHERE id_layanan=?', [req.params.id]);
    if (!r.length) throw new HttpError(404, 'Layanan tidak ditemukan');
    await c.query('UPDATE layanan SET aktif=? WHERE id_layanan=?', [r[0].aktif ? 0 : 1, req.params.id]);
    await logAksi(c, req.user.id, `${r[0].aktif ? 'Menonaktifkan' : 'Mengaktifkan'} layanan ${r[0].nama_layanan}`);
  });
  res.json({ ok: true });
}));

// ---------- Pengaturan ----------
router.get('/pengaturan', ah(async (req, res) => {
  res.json({ biayaAntarJemput: Number(await getSetting(pool, 'biaya_antar_jemput', '0')) });
}));

router.put('/pengaturan', need('Layanan & Harga'), ah(async (req, res) => {
  const v = Number(req.body && req.body.biayaAntarJemput);
  if (!(v >= 0)) throw new HttpError(400, 'Biaya tidak valid');
  await tx(async (c) => {
    await c.query(
      `INSERT INTO pengaturan (kunci, nilai) VALUES ('biaya_antar_jemput', ?)
       ON DUPLICATE KEY UPDATE nilai=VALUES(nilai)`,
      [String(v)]
    );
    await logAksi(c, req.user.id, 'Mengubah biaya antar jemput');
  });
  res.json({ ok: true });
}));

// ---------- Karyawan ----------
const karyawanJson = (u) => ({
  id: u.id_user,
  nama: u.nama_user,
  email: u.email || '',
  username: u.username,
  hp: u.no_hp || '',
  jabatan: ROLE_LABEL[u.role],
  status: u.status_akun,
});

router.get('/karyawan', need('Karyawan'), ah(async (req, res) => {
  const [r] = await pool.query(
    "SELECT * FROM users WHERE role <> 'pelanggan' ORDER BY id_user"
  );
  res.json(r.map(karyawanJson));
}));

router.patch('/karyawan/:id', need('Karyawan'), ah(async (req, res) => {
  const b = req.body || {};
  await tx(async (c) => {
    const [r] = await c.query("SELECT * FROM users WHERE id_user=? AND role <> 'pelanggan'", [req.params.id]);
    const u = r[0];
    if (!u) throw new HttpError(404, 'Karyawan tidak ditemukan');
    if (b.status) {
      if (!['menunggu', 'aktif', 'nonaktif'].includes(b.status)) throw new HttpError(400, 'Status tidak valid');
      if (u.id_user === req.user.id && b.status !== 'aktif') {
        throw new HttpError(400, 'Kamu tidak bisa menonaktifkan akunmu sendiri');
      }
      await c.query('UPDATE users SET status_akun=?, aktif=? WHERE id_user=?', [
        b.status, b.status === 'aktif' ? 1 : 0, u.id_user,
      ]);
      const aksi = { aktif: u.status_akun === 'menunggu' ? 'Menyetujui akun' : 'Mengaktifkan akun', nonaktif: 'Menonaktifkan akun', menunggu: 'Mengembalikan ke menunggu akun' }[b.status];
      await logAksi(c, req.user.id, `${aksi} ${u.nama_user}`);
    }
    if (b.jabatan) {
      const role = LABEL_ROLE[b.jabatan];
      if (!role) throw new HttpError(400, 'Jabatan tidak valid');
      if (u.role === 'admin') throw new HttpError(400, 'Jabatan admin tidak bisa diubah');
      await c.query('UPDATE users SET role=? WHERE id_user=?', [role, u.id_user]);
      await logAksi(c, req.user.id, `Mengubah jabatan ${u.nama_user} menjadi ${b.jabatan}`);
    }
  });
  res.json({ ok: true });
}));

router.delete('/karyawan/:id', need('Karyawan'), ah(async (req, res) => {
  await tx(async (c) => {
    const [r] = await c.query("SELECT * FROM users WHERE id_user=? AND role <> 'pelanggan'", [req.params.id]);
    const u = r[0];
    if (!u) throw new HttpError(404, 'Karyawan tidak ditemukan');
    if (u.status_akun !== 'menunggu') {
      throw new HttpError(400, 'Hanya pendaftaran yang menunggu persetujuan yang bisa ditolak');
    }
    await c.query('DELETE FROM users WHERE id_user=?', [u.id_user]);
    await logAksi(c, req.user.id, `Menolak pendaftaran ${u.nama_user}`);
  });
  res.json({ ok: true });
}));

// ---------- Hak akses ----------
router.get('/hak-akses', ah(async (req, res) => {
  res.json(await hakAksesMap());
}));

router.put('/hak-akses', adminOnly, ah(async (req, res) => {
  const body = req.body || {};
  await tx(async (c) => {
    for (const jabatan of ['Kasir dan Operator Cuci']) {
      const allowed = new Set((body[jabatan] || []).filter((m) => MENUS.includes(m)));
      for (const menu of MENUS) {
        await c.query(
          `INSERT INTO hak_akses (jabatan, menu, diizinkan) VALUES (?,?,?)
           ON DUPLICATE KEY UPDATE diizinkan=VALUES(diizinkan)`,
          [jabatan, menu, allowed.has(menu) ? 1 : 0]
        );
      }
    }
    await logAksi(c, req.user.id, 'Memperbarui hak akses');
  });
  res.json(await hakAksesMap());
}));

// ---------- Riwayat aktivitas ----------
router.get('/log', need('Karyawan'), ah(async (req, res) => {
  const [r] = await pool.query(
    `SELECT l.aksi, l.waktu, COALESCE(u.nama_user, 'Sistem') AS oleh
     FROM log_aktivitas l LEFT JOIN users u ON u.id_user = l.id_user
     ORDER BY l.waktu DESC, l.id_log DESC LIMIT 50`
  );
  res.json(r);
}));

module.exports = router;
