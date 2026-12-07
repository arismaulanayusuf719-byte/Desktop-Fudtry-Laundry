import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import '../widgets/common.dart';

class AntarJemputPage extends StatefulWidget {
  const AntarJemputPage({super.key});
  @override
  State<AntarJemputPage> createState() => _AntarJemputPageState();
}

class _AntarJemputPageState extends State<AntarJemputPage> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final all = s.orders.where((p) => p.antarJemput).toList();
    final list = all.where((p) {
      final k = q.toLowerCase();
      return k.isEmpty || p.no.toLowerCase().contains(k) || p.pelanggan.toLowerCase().contains(k) || p.alamat.toLowerCase().contains(k);
    }).toList();
    int n(List<Status> st) => all.where((p) => st.contains(p.status)).length;

    return PageFrame(
      title: 'Antar Jemput',
      subtitle: 'Kelola pesanan penjemputan dan pengantaran pelanggan.',
      orderBaru: false,
      child: Column(children: [
        Row(children: [
          Expanded(child: StatCard(title: 'Menunggu Dijemput', value: '${n([Status.menungguDijemput])}', icon: Icons.local_shipping_outlined)),
          const SizedBox(width: 16),
          Expanded(child: StatCard(title: 'Sedang Diproses', value: '${n([Status.dijemput, Status.diterimaLaundry, Status.menungguPembayaran, Status.dicuci, Status.dikeringkan, Status.siapDikirim, Status.dalamPengiriman])}', icon: Icons.shopping_bag_outlined)),
          const SizedBox(width: 16),
          Expanded(child: StatCard(title: 'Selesai Hari Ini', value: '${n([Status.selesai])}', icon: Icons.check_circle_outline)),
        ]),
        const SizedBox(height: 20),
        CardBox(
          padding: EdgeInsets.zero,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(children: [
                const Expanded(child: SectionTitle(title: 'Pesanan Antar Jemput', subtitle: 'Daftar permintaan penjemputan pakaian pelanggan.')),
                SizedBox(
                  width: 280,
                  child: TextField(onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(hintText: 'Cari pesanan...', prefixIcon: Icon(Icons.search, size: 20))),
                ),
              ]),
            ),
            SimpleTable(
              cols: const [TCol('No. Order', 3), TCol('Pelanggan', 3), TCol('Alamat', 4), TCol('Jumlah Koli', 2), TCol('Perkiraan Berat', 2), TCol('Perkiraan Layanan', 3), TCol('Status', 3), TCol('Aksi', 3)],
              rows: [
                for (final p in list)
                  [
                    Text(p.no, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.pelanggan, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(p.hp, style: const TextStyle(fontSize: 11, color: C.muted)),
                    ]),
                    Text(p.alamat, style: const TextStyle(fontSize: 13, color: C.muted)),
                    Text('${p.koli} koli', style: const TextStyle(color: C.muted)),
                    Text(p.estimasiBerat, style: const TextStyle(color: C.muted)),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.layananRingkas, style: const TextStyle(color: C.muted, fontSize: 13)),
                      const Text('Harga dihitung setelah ditimbang', style: TextStyle(fontSize: 10, color: C.muted)),
                    ]),
                    StatusChip.of(p.status),
                    _aksi(context, s, p),
                  ],
              ],
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _aksi(BuildContext context, AppState s, Pesanan p) {
    final small = FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), backgroundColor: const Color(0xFF475569));
    if (p.status == Status.menungguDijemput) {
      return FilledButton(style: small, onPressed: () { s.advance(p); toast(context, 'Pesanan dijemput'); }, child: const Text('Jemput', style: TextStyle(fontSize: 12)));
    }
    if (p.status == Status.dijemput) {
      return FilledButton(
        style: small,
        onPressed: () { s.advance(p); toast(context, 'Pesanan diterima di laundry'); context.go('/antar-jemput/${p.no}/timbang'); },
        child: const Text('Terima di Laundry', style: TextStyle(fontSize: 12)),
      );
    }
    return TextButton(onPressed: () => context.go('/antar-jemput/${p.no}'), child: const Text('Lihat Detail', style: TextStyle(fontSize: 12)));
  }
}
