require('dotenv').config();
const express = require('express');
const cors = require('cors');
const { pool } = require('./db');

const app = express();
app.use(cors()); // dibutuhkan jika Flutter dijalankan di Chrome/Edge
app.use(express.json());

app.get('/api/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ ok: true, db: 'terhubung' });
  } catch (e) {
    res.status(500).json({ ok: false, error: 'Database tidak terhubung: ' + e.message });
  }
});

app.use('/api/auth', require('./routes/auth'));
app.use('/api/pesanan', require('./routes/pesanan'));
app.use('/api', require('./routes/laporan'));
app.use('/api', require('./routes/master'));

app.use((req, res) => res.status(404).json({ error: 'Endpoint tidak ditemukan' }));

// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  if (err.status) return res.status(err.status).json({ error: err.message });
  if (err.code === 'ER_DUP_ENTRY') return res.status(409).json({ error: 'Data sudah ada' });
  console.error(err);
  res.status(500).json({ error: 'Terjadi kesalahan pada server' });
});

const port = Number(process.env.PORT || 3000);
app.listen(port, () => console.log(`Fudtry API berjalan di http://localhost:${port}/api`));
