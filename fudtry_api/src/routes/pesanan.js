const router = require('express').Router();
const { pool, tx } = require('../db');
const {
  HttpError, ah, normHp, logAksi, getSetting, authRequired, need, varianEfektif,
} = require('../util');

router.use(authRequired);

// ---------- Helper ----------
const BASE = `
  SELECT p.*, pl.nama_pelanggan, pl.no_hp AS hp_pelanggan, pl.id_user AS user_pelanggan,
         mp.nama_metode
  FROM pesanan p
  JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
  LEFT JOIN metode_pembayaran mp ON mp.id_metode = p.id_metode`;

const fmtNum = (n) => (Number.isInteger(n) ? String(n) : String(n).replace('.', ','));
const cap = (s) => s.charAt(0).toUpperCase() + s.slice(1);

async function fetchPesanan(conn, where = '', params = [], limit = 500) {
  const [rows] = await conn.query(
    `${BASE} ${where} ORDER BY p.tgl_masuk DESC, p.id_pesanan DESC LIMIT ${Number(limit)}`,
    params
  );
  if (!rows.length) return [];
  const ids = rows.map((r) => r.id_pesanan);
  const [det] = await conn.query(
    `SELECT d.*, l.nama_layanan, l.satuan_hitung, l.id_kategori, l.estimasi_reguler_jam, l.estimasi_express_jam
     FROM detail_pesanan d JOIN layanan l ON l.id_layanan = d.id_layanan
     WHERE d.id_pesanan IN (?) ORDER BY d.id_detail`,
    [ids]
  );
  const byOrder = new Map();
  for (const d of det) {
    if (!byOrder.has(d.id_pesanan)) byOrder.set(d.id_pesanan, []);
    byOrder.get(d.id_pesanan).push(d);
  }
  return rows.map((r) => {
    const ds = (byOrder.get(r.id_pesanan) || []).map((d, _i, arr) => ({
      ...d,
      varian: varianEfektif(d, r.kecepatan, arr.length, d.id_kategori),
    }));
    const jam = Math.max(
      0,
      ...ds.map((d) => (d.varian === 'express' ? d.estimasi_express_jam : d.estimasi_reguler_jam))
    );
    return {
      no: r.no_pesanan,
      pelanggan: r.nama_pelanggan,
      hp: r.hp_pelanggan,
      alamat: r.alamat,
      antarJemput: r.metode_penyerahan === 'antar_jemput',
      koli: r.jumlah_kantong,
      estimasiBerat: ds.map((d) => `${fmtNum(d.jumlah_estimasi)} ${d.satuan_hitung}`).join(', '),
      statusId: r.id_status,
      metode: r.nama_metode || null,
      lunas: r.status_bayar === 'lunas',
      biayaAntarJemput: r.biaya_antar_jemput,
      tgl: r.tgl_masuk,
      catatan: r.catatan || '',
      estimasiSelesai:
        r.estimasi_selesai || new Date(new Date(r.tgl_masuk).getTime() + jam * 3600 * 1000),
      items: ds.map((d) => ({
        layanan: d.nama_layanan,
        varian: cap(d.varian),
        satuan: d.satuan_hitung,
        jumlah: d.jumlah,
        harga: d.harga_satuan,
      })),
    };
  });
}

async function getByNo(conn, no, lock = false) {
  const [r] = await conn.query(
    `SELECT * FROM pesanan WHERE no_pesanan=? ${lock ? 'FOR UPDATE' : ''}`,
    [no]
  );
  if (!r.length) throw new HttpError(404, 'Pesanan tidak ditemukan');
  return r[0];
}

async function resolveItems(conn, items) {
  if (!Array.isArray(items) || !items.length) {
    throw new HttpError(400, 'Minimal satu item layanan');
  }
  const ids = [...new Set(items.map((i) => Number(i.layananId)))];
  const [ls] = await conn.query('SELECT * FROM layanan WHERE id_layanan IN (?)', [ids]);
  const map = new Map(ls.map((l) => [l.id_layanan, l]));
  return items.map((i) => {
    const l = map.get(Number(i.layananId));
    if (!l) throw new HttpError(400, 'Layanan tidak ditemukan');
    if (!l.aktif) throw new HttpError(400, `Layanan ${l.nama_layanan} sedang nonaktif`);
    const jumlah = Number(i.jumlah);
    if (!(jumlah > 0)) throw new HttpError(400, 'Jumlah harus lebih dari 0');
    // Varian express hanya untuk layanan kiloan (kategori 1)
    const varian =
      l.id_kategori === 1 && String(i.varian).toLowerCase() === 'express' ? 'express' : 'reguler';
    const harga = varian === 'express' ? l.harga_express : l.harga_reguler;
    return { l, varian, jumlah, harga, subtotal: Math.round(jumlah * harga * 100) / 100 };
  });
}

async function insertDetails(conn, idPesanan, rows, estimasi = []) {
  for (let i = 0; i < rows.length; i++) {
    const r = rows[i];
    await conn.query(
      `INSERT INTO detail_pesanan
       (id_pesanan, id_layanan, varian, jumlah_estimasi, jumlah, harga_satuan, subtotal)
       VALUES (?,?,?,?,?,?,?)`,
      [idPesanan, r.l.id_layanan, r.varian, estimasi[i] ?? r.jumlah, r.jumlah, r.harga, r.subtotal]
    );
  }
}

async function nomorBaru(conn) {
  const d = new Date();
  const p2 = (n) => String(n).padStart(2, '0');
  const prefix = `ORD-${p2(d.getFullYear() % 100)}${p2(d.getMonth() + 1)}${p2(d.getDate())}-`;
  const [r] = await conn.query(
    'SELECT no_pesanan FROM pesanan WHERE no_pesanan LIKE ? ORDER BY no_pesanan DESC LIMIT 1 FOR UPDATE',
    [`${prefix}%`]
  );
  const last = r.length ? parseInt(r[0].no_pesanan.slice(prefix.length), 10) : 0;
  return prefix + String(last + 1).padStart(3, '0');
}

/** Ubah status + catat riwayat + kirim notifikasi ke pelanggan (jika punya akun). */
async function pindahStatus(conn, p, statusId, user, catatan = null) {
  const [sr] = await conn.query('SELECT * FROM status_pesanan WHERE id_status=?', [statusId]);
  const st = sr[0];
  if (!st) throw new HttpError(400, 'Status tidak valid');

  const sets = ['id_status=?'];
  const args = [statusId];
  if (statusId === 9) sets.push('tgl_selesai=NOW()');
  if (statusId === 9 && p.metode_penyerahan === 'antar_sendiri') sets.push('tgl_diambil=NOW()');
  await conn.query(`UPDATE pesanan SET ${sets.join(', ')} WHERE id_pesanan=?`, [
    ...args,
    p.id_pesanan,
  ]);

  // Antar sendiri: pelunasan otomatis saat pakaian diambil
  if (statusId === 9 && p.metode_penyerahan === 'antar_sendiri' && p.status_bayar !== 'lunas') {
    const metode = p.id_metode || 1;
    await conn.query(
      `INSERT INTO pembayaran (id_pesanan, id_metode, id_user, jenis, jumlah)
       VALUES (?,?,?,'pelunasan',?)`,
      [p.id_pesanan, metode, user.id, p.total_tagihan]
    );
    await conn.query(
      "UPDATE pesanan SET status_bayar='lunas', id_metode=? WHERE id_pesanan=?",
      [metode, p.id_pesanan]
    );
  }

  await conn.query(
    'INSERT INTO riwayat_status (id_pesanan, id_status, id_user, catatan) VALUES (?,?,?,?)',
    [p.id_pesanan, statusId, user.id, catatan]
  );

  if (st.kirim_notifikasi) {
    const [pl] = await conn.query(
      'SELECT id_user FROM pelanggan WHERE id_pelanggan=?',
      [p.id_pelanggan]
    );
    if (pl[0] && pl[0].id_user) {
      await conn.query(
        `INSERT INTO notifikasi (id_user, id_pesanan, id_status, judul, isi)
         VALUES (?,?,?,?,?)`,
        [
          pl[0].id_user,
          p.id_pesanan,
          statusId,
          st.nama_status,
          String(st.deskripsi).slice(0, 255),
        ]
      );
    }
  }
}

// ---------- Endpoint ----------
router.get('/', need('Dashboard', 'Daftar Order', 'Antar Jemput'), ah(async (req, res) => {
  res.json(await fetchPesanan(pool));
}));

router.post('/', need('Order Baru'), ah(async (req, res) => {
  const b = req.body || {};
  const nama = (b.pelanggan || '').trim();
  const hp = normHp(b.hp);
  if (!nama || !hp) throw new HttpError(400, 'Nama dan No. HP pelanggan wajib diisi');
  const antarJemput = !!b.antarJemput;
  if (antarJemput && !(b.alamat || '').trim()) {
    throw new HttpError(400, 'Alamat penjemputan wajib diisi');
  }

  const no = await tx(async (c) => {
    const items = await resolveItems(c, b.items);

    // cari pelanggan berdasarkan no HP, kalau belum ada buat baru
    const [found] = await c.query('SELECT * FROM pelanggan WHERE no_hp=? LIMIT 1', [hp]);
    let pl = found[0];
    if (!pl) {
      const [ins] = await c.query(
        'INSERT INTO pelanggan (nama_pelanggan, no_hp, alamat, catatan) VALUES (?,?,?,?)',
        [nama, hp, (b.alamat || '').trim() || null, 'Dibuat dari aplikasi desktop']
      );
      pl = { id_pelanggan: ins.insertId, id_user: null, alamat: b.alamat || null };
    }

    const subtotal = items.reduce((s, i) => s + i.subtotal, 0);
    const biaya = antarJemput ? Number(await getSetting(c, 'biaya_antar_jemput', '0')) : 0;
    const jam = Math.max(
      ...items.map((i) => (i.varian === 'express' ? i.l.estimasi_express_jam : i.l.estimasi_reguler_jam))
    );
    const estimasi = b.estimasiSelesai
      ? new Date(b.estimasiSelesai)
      : new Date(Date.now() + jam * 3600 * 1000);
    const noPesanan = await nomorBaru(c);
    const statusAwal = antarJemput ? 1 : 3;

    const [r] = await c.query(
      `INSERT INTO pesanan
       (no_pesanan, id_pelanggan, id_kasir, id_status, sumber_order, metode_penyerahan,
        kecepatan, alamat, jumlah_kantong, estimasi_selesai, subtotal, biaya_antar_jemput,
        total_tagihan, status_bayar, catatan)
       VALUES (?,?,?,?, 'kasir', ?, ?, ?, 1, ?, ?, ?, ?, 'belum', ?)`,
      [
        noPesanan, pl.id_pelanggan, req.user.id, statusAwal,
        antarJemput ? 'antar_jemput' : 'antar_sendiri',
        items.some((i) => i.varian === 'express') ? 'express' : 'reguler',
        (b.alamat || '').trim() || pl.alamat || '-',
        estimasi, subtotal, biaya, subtotal + biaya,
        (b.catatan || '').trim() || null,
      ]
    );
    await insertDetails(c, r.insertId, items);
    const [pr] = await c.query('SELECT * FROM pesanan WHERE id_pesanan=?', [r.insertId]);
    // catat status awal + notifikasi
    await c.query(
      'INSERT INTO riwayat_status (id_pesanan, id_status, id_user, catatan) VALUES (?,?,?,?)',
      [r.insertId, statusAwal, req.user.id, 'Pesanan dibuat dari desktop']
    );
    if (pl.id_user) {
      const [st] = await c.query('SELECT * FROM status_pesanan WHERE id_status=?', [statusAwal]);
      await c.query(
        `INSERT INTO notifikasi (id_user, id_pesanan, id_status, judul, isi) VALUES (?,?,?,?,?)`,
        [pl.id_user, r.insertId, statusAwal, st[0].nama_status, String(st[0].deskripsi).slice(0, 255)]
      );
    }
    await logAksi(c, req.user.id, `Membuat pesanan ${noPesanan}`);
    void pr;
    return noPesanan;
  });

  const [created] = await fetchPesanan(pool, 'WHERE p.no_pesanan=?', [no], 1);
  res.status(201).json(created);
}));

// Urutan status. Antar jemput mengikuti mobile (OrderWorkflow): hanya maju satu langkah.
// Antar sendiri (walk-in) punya alur sendiri.
const ALUR_WALKIN = { 3: [5], 5: [6], 6: [11, 12], 11: [12], 12: [9] };

router.post('/:no/status', need('Daftar Order', 'Antar Jemput'), ah(async (req, res) => {
  const statusId = Number(req.body && req.body.statusId);
  await tx(async (c) => {
    const p = await getByNo(c, req.params.no, true);
    if ([9, 10].includes(p.id_status)) {
      throw new HttpError(400, 'Pesanan sudah selesai atau dibatalkan');
    }
    if (statusId === 10) {
      const [ok] = await c.query(
        `SELECT 1 FROM hak_akses WHERE jabatan=? AND menu='Batalkan Order' AND diizinkan=1`,
        [req.user.jabatan]
      );
      if (req.user.role !== 'admin' && !ok.length) {
        throw new HttpError(403, 'Kamu tidak boleh membatalkan order');
      }
    } else if (p.metode_penyerahan === 'antar_jemput') {
      if (p.id_status === 4) {
        throw new HttpError(400, 'Menunggu pembayaran. Pelanggan memilih metode di aplikasi, atau catat pembayaran dari halaman detail.');
      }
      if (statusId === 4) {
        throw new HttpError(400, 'Gunakan penimbangan untuk lanjut ke Menunggu Pembayaran');
      }
      if (statusId !== p.id_status + 1) throw new HttpError(400, 'Urutan status tidak valid');
      if (statusId === 9 && p.status_bayar !== 'lunas') {
        throw new HttpError(400, 'Pembayaran belum lunas. Konfirmasi tunai diterima terlebih dahulu.');
      }
    } else if (!(ALUR_WALKIN[p.id_status] || []).includes(statusId)) {
      throw new HttpError(400, 'Urutan status tidak valid');
    }
    await pindahStatus(c, p, statusId, req.user);
    await logAksi(c, req.user.id, `Mengubah status ${p.no_pesanan} ke #${statusId}`);
  });
  const [out] = await fetchPesanan(pool, 'WHERE p.no_pesanan=?', [req.params.no], 1);
  res.json(out);
}));

router.put('/:no/timbang', need('Antar Jemput'), ah(async (req, res) => {
  await tx(async (c) => {
    const p = await getByNo(c, req.params.no, true);
    if (p.metode_penyerahan !== 'antar_jemput') {
      throw new HttpError(400, 'Penimbangan hanya untuk pesanan antar jemput');
    }
    if (![3, 4].includes(p.id_status) || p.status_bayar === 'lunas') {
      throw new HttpError(400, 'Pesanan tidak bisa ditimbang pada status ini');
    }
    const items = await resolveItems(c, req.body && req.body.items);
    const [old] = await c.query(
      'SELECT jumlah_estimasi FROM detail_pesanan WHERE id_pesanan=? ORDER BY id_detail',
      [p.id_pesanan]
    );
    await c.query('DELETE FROM detail_pesanan WHERE id_pesanan=?', [p.id_pesanan]);
    await insertDetails(c, p.id_pesanan, items, old.map((o) => o.jumlah_estimasi));

    const subtotal = items.reduce((s, i) => s + i.subtotal, 0);
    const biaya = Number(await getSetting(c, 'biaya_antar_jemput', '0'));
    const berat = items.filter((i) => i.l.satuan_hitung === 'kg').reduce((s, i) => s + i.jumlah, 0);
    await c.query(
      `UPDATE pesanan SET subtotal=?, biaya_antar_jemput=?, total_tagihan=?, berat=?,
       id_kasir=? WHERE id_pesanan=?`,
      [subtotal, biaya, subtotal + biaya, berat || null, req.user.id, p.id_pesanan]
    );
    await pindahStatus(c, p, 4, req.user, 'Berat ditimbang, rincian harga dikirim');
    await logAksi(c, req.user.id, `Menimbang dan menetapkan harga pesanan ${p.no_pesanan}`);
  });
  const [out] = await fetchPesanan(pool, 'WHERE p.no_pesanan=?', [req.params.no], 1);
  res.json(out);
}));

/** Mencatat pilihan metode bayar (sama dengan pelanggan di mobile: OrderWorkflow::pay).
 *  QRIS  : langsung lunas + dicatat, status -> Dicuci.
 *  Tunai : status -> Dicuci, belum dibayar; uang dikonfirmasi saat Dalam Pengiriman. */
router.post('/:no/bayar', need('Antar Jemput'), ah(async (req, res) => {
  const pilih = String((req.body && req.body.metode) || '').toLowerCase();
  if (!['qris', 'tunai'].includes(pilih)) throw new HttpError(400, 'Metode pembayaran tidak valid');
  await tx(async (c) => {
    const p = await getByNo(c, req.params.no, true);
    if (p.metode_penyerahan !== 'antar_jemput' || p.id_status !== 4 || p.id_metode !== null) {
      throw new HttpError(409, 'Pesanan belum bisa dibayar');
    }
    const nama = pilih === 'qris' ? 'QRIS' : 'Tunai';
    const [m] = await c.query('SELECT id_metode FROM metode_pembayaran WHERE nama_metode=?', [nama]);
    if (!m.length) throw new HttpError(400, 'Metode pembayaran tidak tersedia');
    await c.query('UPDATE pesanan SET id_metode=? WHERE id_pesanan=?', [m[0].id_metode, p.id_pesanan]);
    if (pilih === 'qris') {
      await c.query(
        `INSERT INTO pembayaran (id_pesanan, id_metode, id_user, jenis, jumlah)
         VALUES (?,?,?,'pelunasan',?)`,
        [p.id_pesanan, m[0].id_metode, req.user.id, p.total_tagihan]
      );
      await c.query("UPDATE pesanan SET status_bayar='lunas' WHERE id_pesanan=?", [p.id_pesanan]);
    }
    await pindahStatus(c, { ...p, id_metode: m[0].id_metode }, 5, req.user, `Pembayaran ${nama}`);
    await logAksi(c, req.user.id, `Mencatat pembayaran ${nama} pesanan ${p.no_pesanan}`);
  });
  const [out] = await fetchPesanan(pool, 'WHERE p.no_pesanan=?', [req.params.no], 1);
  res.json(out);
}));

/** Uang tunai sudah diterima (OrderWorkflow::confirmCash): hanya saat Dalam Pengiriman. */
router.post('/:no/konfirmasi-tunai', need('Antar Jemput'), ah(async (req, res) => {
  await tx(async (c) => {
    const p = await getByNo(c, req.params.no, true);
    let tunai = false;
    if (p.id_metode) {
      const [m] = await c.query('SELECT nama_metode FROM metode_pembayaran WHERE id_metode=?', [p.id_metode]);
      tunai = !!m.length && m[0].nama_metode === 'Tunai';
    }
    if (!tunai || p.status_bayar === 'lunas') {
      throw new HttpError(409, 'Tidak ada pembayaran tunai yang perlu dikonfirmasi.');
    }
    if (p.id_status !== 8) {
      throw new HttpError(409, 'Tunai dikonfirmasi saat pesanan dalam pengiriman.');
    }
    await c.query(
      `INSERT INTO pembayaran (id_pesanan, id_metode, id_user, jenis, jumlah)
       VALUES (?,?,?,'pelunasan',?)`,
      [p.id_pesanan, p.id_metode, req.user.id, p.total_tagihan]
    );
    await c.query("UPDATE pesanan SET status_bayar='lunas' WHERE id_pesanan=?", [p.id_pesanan]);
    await logAksi(c, req.user.id, `Konfirmasi tunai diterima pesanan ${p.no_pesanan}`);
  });
  const [out] = await fetchPesanan(pool, 'WHERE p.no_pesanan=?', [req.params.no], 1);
  res.json(out);
}));

module.exports = router;
