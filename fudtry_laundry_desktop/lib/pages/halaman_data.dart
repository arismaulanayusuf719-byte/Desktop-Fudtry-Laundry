import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'daftar_pesanan_dialog.dart';

const _garis = Color(0xFFE2E8F0);

String rupiah(num n) =>
    'Rp ${n.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

String tanggalIndo(String s) {
  const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  final d = DateTime.parse(s);
  return '${d.day} ${bulan[d.month - 1]} ${d.year}';
}

// ---------- pemuat data ----------
class _Muat extends StatefulWidget {
  const _Muat({super.key, required this.api, required this.path, required this.isi});
  final Api api;
  final String path;
  final Widget Function(dynamic data, VoidCallback muatUlang) isi;

  @override
  State<_Muat> createState() => _MuatState();
}

class _MuatState extends State<_Muat> {
  late Future<dynamic> _data = widget.api.get(widget.path);

  void _muatUlang() {
    setState(() {
      _data = widget.api.get(widget.path);
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
        future: _data,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) {
            return Center(
              child: TextButton(
                onPressed: _muatUlang,
                child: Text('Gagal memuat: ${s.error}. Coba lagi'),
              ),
            );
          }
          return SingleChildScrollView(child: widget.isi(s.data, _muatUlang));
        },
      );
}

// ---------- komponen ----------
class _Statistik extends StatelessWidget {
  const _Statistik(this.label, this.nilai, this.ikon);
  final String label, nilai;
  final IconData ikon;

  @override
  Widget build(BuildContext context) => Expanded(
        child: CardBox(
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(fontSize: 13, color: C.muted)),
                const SizedBox(height: 8),
                Text(nilai, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              ]),
            ),
            CircleAvatar(
              radius: 22,
              backgroundColor: C.activeBg,
              child: Icon(ikon, color: C.navy, size: 22),
            ),
          ]),
        ),
      );
}

class _Tabel extends StatelessWidget {
  const _Tabel({
    required this.judul, required this.keterangan, required this.kolom,
    required this.flex, required this.baris, required this.aksi,
  });
  final String judul, keterangan;
  final List<String> kolom;
  final List<int> flex;
  final List<List<Widget>> baris;
  final Widget aksi;

  Widget _row(List<Widget> sel, {Color? warna}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: warna,
          border: const Border(bottom: BorderSide(color: _garis)),
        ),
        child: Row(children: [
          for (var i = 0; i < sel.length; i++)
            Expanded(
              flex: flex[i],
              child: Padding(padding: const EdgeInsets.only(right: 12), child: sel[i]),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) => CardBox(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(judul,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.navy)),
                  const SizedBox(height: 4),
                  Text(keterangan, style: const TextStyle(fontSize: 12, color: C.muted)),
                ]),
              ),
              aksi,
            ]),
          ),
          _row([
            for (final k in kolom)
              Text(k.toUpperCase(),
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: C.muted)),
          ], warna: const Color(0xFFFAFBFD)),
          for (final b in baris) _row(b),
          if (baris.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('Belum ada data', style: TextStyle(color: C.muted))),
            ),
        ]),
      );
}

// ---------- pelanggan ----------
class DataPelanggan extends StatelessWidget {
  const DataPelanggan({super.key, required this.api});
  final Api api;

  @override
  Widget build(BuildContext context) => _Muat(
        key: const ValueKey('pelanggan'),
        api: api,
        path: '/pelanggan',
        isi: (d, muatUlang) => _IsiPelanggan(data: d as List, muatUlang: muatUlang),
      );
}

class _IsiPelanggan extends StatefulWidget {
  const _IsiPelanggan({required this.data, required this.muatUlang});
  final List data;
  final VoidCallback muatUlang;

  @override
  State<_IsiPelanggan> createState() => _IsiPelangganState();
}

class _IsiPelangganState extends State<_IsiPelanggan> {
  String cari = '';

  @override
  Widget build(BuildContext context) {
    final pernah = widget.data.where((p) => (p['jumlahPesanan'] as num) > 0).length;
    final hasil = widget.data.where(
        (p) => '${p['nama']} ${p['hp']} ${p['alamat']}'.toLowerCase().contains(cari.toLowerCase()));

    return Column(children: [
      Row(children: [
        _Statistik('Total Pelanggan', '${widget.data.length}', Icons.people_outline),
        const SizedBox(width: 12),
        _Statistik('Pernah Order', '$pernah', Icons.shopping_bag_outlined),
        const SizedBox(width: 12),
        _Statistik('Belum Order', '${widget.data.length - pernah}', Icons.person_outline),
      ]),
      const SizedBox(height: 16),
      _Tabel(
        judul: 'Daftar Pelanggan',
        keterangan: 'Data pelanggan yang tersimpan.',
        aksi: Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 220,
            child: TextField(
              onChanged: (v) => setState(() => cari = v),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Cari pelanggan...',
                prefixIcon: const Icon(Icons.search),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _garis),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: C.navy),
                ),
              ),
            ),
          ),
          IconButton(onPressed: widget.muatUlang, icon: const Icon(Icons.refresh)),
        ]),
        kolom: const ['Nama', 'No. HP', 'Alamat', 'Pesanan'],
        flex: const [3, 3, 5, 2],
        baris: [
          for (final p in hasil)
            [
              Text('${p['nama']}', style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('${p['hp']}'),
              Text('${p['alamat']}'.isEmpty ? '-' : '${p['alamat']}',
                  overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted)),
              Tautan('${p['jumlahPesanan']} order',
              (p['jumlahPesanan'] as num) > 0
                  ? () => bukaPesananPelanggan(context, p['id'] as int, '${p['nama']}')
                  : null),
            ],
        ],
      ),
    ]);
  }
}

// ---------- laporan ----------
class DataLaporan extends StatelessWidget {
  const DataLaporan({super.key, required this.api});
  final Api api;

  @override
  Widget build(BuildContext context) => _Muat(
        key: const ValueKey('laporan'),
        api: api,
        path: '/laporan',
        isi: (d, muatUlang) => Column(children: [
          Row(children: [
            _Statistik('Jumlah Pesanan', '${d['jumlahPesanan']}', Icons.shopping_bag_outlined),
            const SizedBox(width: 12),
            _Statistik('Total Tagihan', rupiah(d['totalTagihan'] as num), Icons.receipt_long_outlined),
            const SizedBox(width: 12),
            _Statistik('Sudah Lunas', rupiah(d['totalLunas'] as num), Icons.check_circle_outline),
          ]),
          const SizedBox(height: 16),
          _Tabel(
            judul: 'Rekap Harian',
            keterangan: 'Ringkasan hingga 30 hari transaksi terakhir.',
            aksi: IconButton(onPressed: muatUlang, icon: const Icon(Icons.refresh)),
            kolom: const ['Tanggal', 'Jumlah Pesanan', 'Total'],
            flex: const [4, 3, 3],
            baris: [
              for (final h in d['harian'] as List)
                [
                  Tautan(tanggalIndo('${h['tanggal']}'),
                   () => bukaPesananHari(context, '${h['tanggal']}')),
                  Text('${h['jumlah']} order'),
                  Text(rupiah(h['total'] as num),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
            ],
          ),
        ]),
      );
}