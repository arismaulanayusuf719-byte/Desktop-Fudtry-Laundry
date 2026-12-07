const router = require('express').Router();
const { pool } = require('../db');
const { ah, authRequired, need } = require('../util');

router.use(authRequired);

router.get('/', need('Pelanggan'), ah(async (req, res) => {
  const [rows] = await pool.query(`
    SELECT pl.id_pelanggan, pl.nama_pelanggan, pl.no_hp, pl.alamat,
           COUNT(p.id_pesanan) AS jumlah_pesanan
    FROM pelanggan pl
    LEFT JOIN pesanan p ON p.id_pelanggan = pl.id_pelanggan
    GROUP BY pl.id_pelanggan, pl.nama_pelanggan, pl.no_hp, pl.alamat
    ORDER BY pl.id_pelanggan DESC`);
  res.json(rows.map((r) => ({
    id: r.id_pelanggan,
    nama: r.nama_pelanggan,
    hp: r.no_hp,
    alamat: r.alamat || '',
    jumlahPesanan: Number(r.jumlah_pesanan),
  })));
}));

module.exports = router;