import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import '../widgets/common.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final o = context.watch<AppState>().orders;
    int n(Iterable<Status> st) => o.where((p) => st.contains(p.status)).length;
    final proses = n([Status.dicuci, Status.dikeringkan, Status.disetrika, Status.dalamPengiriman]);
    final siap = n([Status.siapDiambil, Status.siapDikirim]);
    final selesai = n([Status.selesai]);
    final diterima = o.length - proses - siap - selesai;
    final pendapatan = o.where((p) => p.status != Status.dibatalkan).fold(0.0, (a, p) => a + p.total);

    Widget tile(IconData i, String t, String s, String path) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => context.go(path),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
              child: Row(children: [
                Container(width: 40, height: 40, decoration: BoxDecoration(color: C.activeBg, borderRadius: BorderRadius.circular(10)), child: Icon(i, color: C.navy)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(s, style: const TextStyle(fontSize: 11, color: C.muted)),
                ])),
                const Icon(Icons.chevron_right, color: C.muted),
              ]),
            ),
          ),
        );

    Widget seg(int v, Color c) => v <= 0 ? const SizedBox() : Expanded(flex: v, child: Container(color: c));
    Widget legend(String t, int v, Color c) => Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text('$t ', style: const TextStyle(fontSize: 12, color: C.muted)),
            Text('$v', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        );

    return PageFrame(
      title: 'Dashboard',
      subtitle: 'Pantau aktivitas laundry hari ini.',
      child: Column(children: [
        Row(children: [
          Expanded(child: StatCard(title: 'Order Hari Ini', value: '${o.length}', icon: Icons.shopping_bag_outlined, caption: 'Semua order tercatat')),
          const SizedBox(width: 16),
          Expanded(child: StatCard(title: 'Sedang Diproses', value: '$proses', icon: Icons.schedule, caption: 'Perlu diselesaikan')),
          const SizedBox(width: 16),
          Expanded(child: StatCard(title: 'Siap Diambil', value: '$siap', icon: Icons.check_circle_outline, caption: 'Menunggu pelanggan')),
          const SizedBox(width: 16),
          Expanded(child: StatCard(title: 'Pendapatan Hari Ini', value: rp(pendapatan), icon: Icons.account_balance_wallet_outlined, caption: 'Total semua order')),
        ]),
        const SizedBox(height: 20),
        CardBox(
          padding: EdgeInsets.zero,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(children: [
                const Expanded(child: SectionTitle(title: 'Order Terbaru', subtitle: 'Pesanan yang baru masuk hari ini.')),
                TextButton.icon(onPressed: () => context.go('/orders'), icon: const Icon(Icons.arrow_forward, size: 16), label: const Text('Lihat Semua'), iconAlignment: IconAlignment.end),
              ]),
            ),
            SimpleTable(
              cols: const [TCol('No. Order', 3), TCol('Pelanggan', 3), TCol('Layanan', 3), TCol('Berat', 2), TCol('Status', 3), TCol('Total', 2)],
              rows: [
                for (final p in o.take(5))
                  [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.no, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      Text(jam(p.tgl), style: const TextStyle(fontSize: 11, color: C.muted)),
                    ]),
                    Text(p.pelanggan, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(p.layananRingkas, style: const TextStyle(color: C.muted, fontSize: 13)),
                    Text(p.jumlahLabel, style: const TextStyle(color: C.muted, fontSize: 13)),
                    StatusChip.of(p.status, label: p.statusLabel),
                    Text(rp(p.total), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
              ],
            ),
          ]),
        ),
        const SizedBox(height: 20),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: CardBox(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Aksi Cepat', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.navy)),
              const Text('Akses menu yang sering digunakan.', style: TextStyle(fontSize: 12, color: C.muted)),
              const SizedBox(height: 16),
              Row(children: [
                tile(Icons.add, 'Buat Order Baru', 'Catat pesanan pelanggan', '/order-baru'),
                const SizedBox(width: 12),
                tile(Icons.check_circle_outline, 'Order Siap Diambil', '$siap pesanan menunggu', '/orders'),
              ]),
            ])),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: CardBox(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Status Order Hari Ini', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.navy)),
              Text('Total ${o.length} order diterima.', style: const TextStyle(fontSize: 12, color: C.muted)),
              const SizedBox(height: 16),
              Wrap(children: [
                legend('Selesai', selesai, C.navy),
                legend('Diproses', proses, const Color(0xFF60A5FA)),
                legend('Siap', siap, C.pink),
                legend('Diterima', diterima, const Color(0xFFCBD5E1)),
              ]),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 10,
                  child: o.isEmpty
                      ? Container(color: C.border)
                      : Row(children: [seg(selesai, C.navy), seg(proses, const Color(0xFF60A5FA)), seg(siap, C.pink), seg(diterima, const Color(0xFFCBD5E1))]),
                ),
              ),
            ])),
          ),
        ]),
      ]),
    );
  }
}
