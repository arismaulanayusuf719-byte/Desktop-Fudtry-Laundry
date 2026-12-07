const router = require('express').Router();
const { pool } = require('../db');
const { HttpError, ah, authRequired, need, varianEfektif } = require('../util');

router.use(authRequired);

// Pesanan dibatalkan (status 10) tidak dihitung, sama seperti view v_rekap_harian.

/** Daftar pelanggan + jumlah pesanan (untuk halaman Pelanggan). */
router.get('/pelanggan', need('Pelanggan'), ah(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT pl.id_pelanggan AS id, pl.nama_pelanggan AS nama, pl.no_hp AS hp, pl.alamat,
            COUNT(p.id_pesanan) AS jumlahPesanan
     FROM pelanggan pl
     LEFT JOIN pesanan p ON p.id_pelanggan = pl.id_pelanggan AND p.id_status <> 10
     GROUP BY pl.id_pelanggan, pl.nama_pelanggan, pl.no_hp, pl.alamat
     ORDER BY pl.nama_pelanggan`
  );
  res.json(rows.map((r) => ({
    id: r.id,
    nama: r.nama,
    hp: r.hp,
    alamat: r.alamat || '',
    jumlahPesanan: Number(r.jumlahPesanan),
  })));
}));

/** Ringkasan + rekap harian (30 hari transaksi terakhir) untuk halaman Laporan. */
router.get('/laporan', need('Laporan'), ah(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT DATE_FORMAT(tgl_masuk, '%Y-%m-%d') AS tanggal,
            COUNT(*) AS jumlah,
            SUM(total_tagihan) AS total,
            SUM(CASE WHEN status_bayar = 'lunas' THEN total_tagihan ELSE 0 END) AS lunas
     FROM pesanan
     WHERE id_status <> 10
     GROUP BY DATE_FORMAT(tgl_masuk, '%Y-%m-%d')
     ORDER BY tanggal DESC
     LIMIT 30`
  );
  const harian = rows.map((r) => ({
    tanggal: r.tanggal,
    jumlah: Number(r.jumlah),
    total: Number(r.total || 0),
  }));
  res.json({
    jumlahPesanan: rows.reduce((s, r) => s + Number(r.jumlah), 0),
    totalTagihan: rows.reduce((s, r) => s + Number(r.total || 0), 0),
    totalLunas: rows.reduce((s, r) => s + Number(r.lunas || 0), 0),
    harian,
  });
}));

/** Rincian pesanan pada rentang waktu (untuk cetak PDF).
 *  Query: dari=YYYY-MM-DD HH:MM  sampai=YYYY-MM-DD HH:MM */
router.get('/laporan/detail', need('Laporan'), ah(async (req, res) => {
  const re = /^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$/;
  const { dari, sampai } = req.query;
  if (!re.test(dari || '') || !re.test(sampai || '')) {
    throw new HttpError(400, 'Format waktu harus YYYY-MM-DD HH:MM');
  }
  const [rows] = await pool.query(
    `SELECT p.no_pesanan AS no,
            DATE_FORMAT(p.tgl_masuk, '%d-%m-%Y %H:%i') AS waktu,
            pl.nama_pelanggan AS pelanggan,
            sp.nama_status AS status,
            p.status_bayar AS bayar,
            p.total_tagihan AS total
     FROM pesanan p
     JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
     JOIN status_pesanan sp ON sp.id_status = p.id_status
     WHERE p.id_status <> 10 AND p.tgl_masuk BETWEEN ? AND ?
     ORDER BY p.tgl_masuk, p.id_pesanan
     LIMIT 5000`,
    [`${dari}:00`, `${sampai}:59`]
  );
  res.json(rows.map((r) => ({ ...r, total: Number(r.total) })));
}));

/** Daftar pesanan satu pelanggan (bentuk data sama dengan /laporan/detail). */
router.get('/pelanggan/:id/pesanan', need('Pelanggan'), ah(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT p.no_pesanan AS no,
            DATE_FORMAT(p.tgl_masuk, '%d-%m-%Y %H:%i') AS waktu,
            pl.nama_pelanggan AS pelanggan,
            sp.nama_status AS status,
            p.status_bayar AS bayar,
            p.total_tagihan AS total
     FROM pesanan p
     JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
     JOIN status_pesanan sp ON sp.id_status = p.id_status
     WHERE p.id_pelanggan = ? AND p.id_status <> 10
     ORDER BY p.tgl_masuk DESC, p.id_pesanan DESC
     LIMIT 500`,
    [req.params.id]
  );
  res.json(rows.map((r) => ({ ...r, total: Number(r.total) })));
}));

/** Rincian lengkap satu pesanan: pelanggan, item, riwayat status, pembayaran. */
router.get('/rincian/:no', need('Laporan', 'Pelanggan', 'Daftar Order', 'Antar Jemput'), ah(async (req, res) => {
  const [r] = await pool.query(
    `SELECT p.*, pl.nama_pelanggan, pl.no_hp AS hp_pelanggan, pl.alamat AS alamat_pelanggan,
            sp.nama_status, mp.nama_metode, u.nama_user AS kasir,
            DATE_FORMAT(p.tgl_masuk, '%d-%m-%Y %H:%i') AS f_masuk,
            DATE_FORMAT(p.estimasi_selesai, '%d-%m-%Y %H:%i') AS f_estimasi,
            DATE_FORMAT(p.jadwal_jemput, '%d-%m-%Y %H:%i') AS f_jadwal
     FROM pesanan p
     JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
     JOIN status_pesanan sp ON sp.id_status = p.id_status
     LEFT JOIN metode_pembayaran mp ON mp.id_metode = p.id_metode
     LEFT JOIN users u ON u.id_user = p.id_kasir
     WHERE p.no_pesanan = ?`,
    [req.params.no]
  );
  const p = r[0];
  if (!p) throw new HttpError(404, 'Pesanan tidak ditemukan');

  const [items] = await pool.query(
    `SELECT d.*, l.nama_layanan, l.satuan_hitung, l.id_kategori
     FROM detail_pesanan d JOIN layanan l ON l.id_layanan = d.id_layanan
     WHERE d.id_pesanan = ? ORDER BY d.id_detail`,
    [p.id_pesanan]
  );
  const [riwayat] = await pool.query(
    `SELECT sp.nama_status AS status, rs.catatan,
            DATE_FORMAT(rs.waktu, '%d-%m-%Y %H:%i') AS waktu, u.nama_user AS oleh
     FROM riwayat_status rs
     JOIN status_pesanan sp ON sp.id_status = rs.id_status
     LEFT JOIN users u ON u.id_user = rs.id_user
     WHERE rs.id_pesanan = ? ORDER BY rs.waktu, rs.id_riwayat`,
    [p.id_pesanan]
  );
  const [bayar] = await pool.query(
    `SELECT pb.jumlah, pb.jenis, m.nama_metode AS metode,
            DATE_FORMAT(pb.tgl_bayar, '%d-%m-%Y %H:%i') AS waktu, u.nama_user AS oleh
     FROM pembayaran pb
     JOIN metode_pembayaran m ON m.id_metode = pb.id_metode
     LEFT JOIN users u ON u.id_user = pb.id_user
     WHERE pb.id_pesanan = ? ORDER BY pb.tgl_bayar, pb.id_pembayaran`,
    [p.id_pesanan]
  );

  res.json({
    no: p.no_pesanan,
    tanggal: p.f_masuk,
    estimasiSelesai: p.f_estimasi,
    jadwalJemput: p.f_jadwal,
    pemisahan: p.pemisahan === 'pisahkan_warna' ? 'Pisahkan warna' : 'Digabung',
    kantong: p.jumlah_kantong,
    sumber: p.sumber_order,
    statusId: p.id_status,
    status: p.nama_status,
    bayar: p.status_bayar,
    metode: p.nama_metode || null,
    jenis: p.metode_penyerahan === 'antar_jemput' ? 'Antar Jemput' : 'Antar Sendiri',
    alamat: p.alamat || '',
    catatan: p.catatan || '',
    kasir: p.kasir || '-',
    berat: p.berat == null ? null : Number(p.berat),
    pelanggan: { nama: p.nama_pelanggan, hp: p.hp_pelanggan, alamat: p.alamat_pelanggan || '' },
    items: items.map((d) => ({
      layanan: d.nama_layanan,
      varian: varianEfektif(d, p.kecepatan, items.length, d.id_kategori) === 'express' ? 'Express' : 'Reguler',
      satuan: d.satuan_hitung,
      jumlah: Number(d.jumlah),
      harga: Number(d.harga_satuan),
      subtotal: Number(d.subtotal),
    })),
    subtotal: Number(p.subtotal),
    biayaAntarJemput: Number(p.biaya_antar_jemput),
    total: Number(p.total_tagihan),
    riwayat,
    pembayaran: bayar.map((b) => ({ ...b, jumlah: Number(b.jumlah) })),
  });
}));

module.exports = router;
