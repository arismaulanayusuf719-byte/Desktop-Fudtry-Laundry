import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import '../widgets/common.dart';

/// Rincian lengkap satu pesanan (siapa, apa saja, riwayat status, pembayaran).
class RincianPesananPage extends StatefulWidget {
  const RincianPesananPage({super.key, required this.no});
  final String no;

  @override
  State<RincianPesananPage> createState() => _RincianPesananPageState();
}

class _RincianPesananPageState extends State<RincianPesananPage> {
  late Future<dynamic> _data;

  @override
  void initState() {
    super.initState();
    _data = context.read<AppState>().api.get('/rincian/${widget.no}');
  }

  void _kembali() => context.canPop() ? context.pop() : context.go('/dashboard');

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'Rincian Pesanan',
        subtitle: widget.no,
        orderBaru: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextButton.icon(
            onPressed: _kembali,
            icon: const Icon(Icons.chevron_left),
            label: const Text('Kembali'),
          ),
          const SizedBox(height: 8),
          FutureBuilder<dynamic>(
            future: _data,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Padding(
                    padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()));
              }
              if (s.hasError) {
                return Padding(
                    padding: const EdgeInsets.all(32), child: Text('Gagal memuat: ${s.error}'));
              }
              return _isi(s.data as Map<String, dynamic>);
            },
          ),
        ]),
      );

  Widget _kv(String label, String nilai) => SizedBox(
        width: 260,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 11, color: C.muted)),
          const SizedBox(height: 2),
          Text(nilai.isEmpty ? '-' : nilai, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _baris(String label, String nilai, {bool tebal = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: tebal ? C.text : C.muted))),
          Text(nilai,
              style: TextStyle(
                  fontWeight: FontWeight.w700, fontSize: tebal ? 18 : 13, color: tebal ? C.navy : C.text)),
        ]),
      );

  Widget _isi(Map<String, dynamic> d) {
    final pel = d['pelanggan'] as Map<String, dynamic>;
    final items = d['items'] as List;
    final riwayat = d['riwayat'] as List;
    final bayar = d['pembayaran'] as List;
    final lunas = d['bayar'] == 'lunas';
    final antarJemput = d['jenis'] == 'Antar Jemput';

    final kiri = Column(children: [
      CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('No. Order', style: TextStyle(fontSize: 11, color: C.muted)),
                Text('${d['no']}', style: const TextStyle(fontSize: 22, color: C.navy)),
              ]),
            ),
            StatusChip.of(Status.fromId(d['statusId'] as int)),
          ]),
          const Divider(color: C.border, height: 32),
          Wrap(spacing: 24, runSpacing: 16, children: [
            _kv('Pelanggan', '${pel['nama']}'),
            _kv('No. HP', '${pel['hp']}'),
            _kv('Jenis', '${d['jenis']}'),
            _kv('Tanggal Masuk', '${d['tanggal']}'),
            _kv('Estimasi Selesai', '${d['estimasiSelesai'] ?? ''}'),
            _kv('Dilayani Oleh', '${d['kasir']}'),
            if (antarJemput) _kv('Alamat Penjemputan', '${d['alamat']}'),
            if (antarJemput && d['jadwalJemput'] != null) _kv('Jadwal Jemput', '${d['jadwalJemput']}'),
            if (antarJemput) _kv('Jumlah Kantong', '${d['kantong']}'),
            if (antarJemput) _kv('Pemisahan Pakaian', '${d['pemisahan']}'),
            _kv('Catatan', '${d['catatan']}'),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      CardBox(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.all(24),
            child: SectionTitle(title: 'Layanan Dipesan', subtitle: 'Apa saja yang dikerjakan.'),
          ),
          SimpleTable(
            cols: const [TCol('Layanan', 4), TCol('Jumlah', 2), TCol('Harga', 2), TCol('Subtotal', 2)],
            rows: [
              for (final i in items)
                [
                  Text('${i['layanan']} · ${i['varian']}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${kg((i['jumlah'] as num).toDouble())} ${i['satuan']}'),
                  Text(rp(i['harga'] as num)),
                  Text(rp(i['subtotal'] as num), style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              _baris('Subtotal', rp(d['subtotal'] as num)),
              if (antarJemput) _baris('Biaya Antar Jemput', rp(d['biayaAntarJemput'] as num)),
              const Divider(color: C.border, height: 24),
              _baris('Total', rp(d['total'] as num), tebal: true),
            ]),
          ),
        ]),
      ),
    ]);

    final kanan = Column(children: [
      CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionTitle(title: 'Pembayaran', subtitle: 'Status dan riwayat bayar.'),
          const SizedBox(height: 14),
          Row(children: [
            StatusChip(
              bg: lunas ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
              fg: lunas ? const Color(0xFF15803D) : const Color(0xFF92400E),
              label: lunas ? 'Lunas' : 'Belum Lunas',
            ),
            const SizedBox(width: 10),
            Text(d['metode'] == null ? 'Metode belum dipilih' : '${d['metode']}',
                style: const TextStyle(color: C.muted, fontSize: 13)),
          ]),
          for (final b in bayar)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(children: [
                const Icon(Icons.payments_outlined, size: 18, color: C.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${rp(b['jumlah'] as num)} · ${b['metode']}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    Text('${b['waktu']} · ${b['oleh'] ?? '-'}',
                        style: const TextStyle(fontSize: 11, color: C.muted)),
                  ]),
                ),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 16),
      CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionTitle(title: 'Riwayat Status', subtitle: 'Perjalanan pesanan.'),
          const SizedBox(height: 14),
          for (var i = 0; i < riwayat.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 12, height: 12,
                  margin: const EdgeInsets.only(top: 4, right: 12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == riwayat.length - 1 ? C.pink : C.navy,
                  ),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${riwayat[i]['status']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${riwayat[i]['waktu']} · ${riwayat[i]['oleh'] ?? '-'}',
                        style: const TextStyle(fontSize: 11, color: C.muted)),
                    if (riwayat[i]['catatan'] != null)
                      Text('${riwayat[i]['catatan']}',
                          style: const TextStyle(fontSize: 11, color: C.muted)),
                  ]),
                ),
              ]),
            ),
          if (riwayat.isEmpty) const Text('Belum ada riwayat.', style: TextStyle(color: C.muted)),
        ]),
      ),
    ]);

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 3, child: kiri),
      const SizedBox(width: 20),
      Expanded(flex: 2, child: kanan),
    ]);
  }
}
