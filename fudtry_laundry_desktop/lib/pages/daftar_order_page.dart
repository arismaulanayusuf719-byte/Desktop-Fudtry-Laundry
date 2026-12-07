import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/format.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'package:go_router/go_router.dart';

class DaftarOrderPage extends StatefulWidget {
  const DaftarOrderPage({super.key});
  @override
  State<DaftarOrderPage> createState() => _DaftarOrderPageState();
}

class _DaftarOrderPageState extends State<DaftarOrderPage> {
  String q = '';
  Status? filter;

  static const _filters = [
    Status.diterimaLaundry, Status.dicuci, Status.dikeringkan,
    Status.siapDikirim, Status.disetrika, Status.siapDiambil,
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    // Daftar Order = pesanan walk-in. Pesanan antar jemput ada di menu Antar Jemput.
    final all = s.orders.toList();
    final list = all.where((p) {
      final okS = filter == null || p.status == filter;
      final k = q.toLowerCase();
      return okS && (k.isEmpty || p.no.toLowerCase().contains(k) || p.pelanggan.toLowerCase().contains(k));
    }).toList();

    return PageFrame(
      title: 'Daftar Order',
      subtitle: 'Kelola dan pantau semua pesanan laundry.',
      child: CardBox(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 380,
                child: TextField(
                  onChanged: (v) => setState(() => q = v),
                  decoration: const InputDecoration(hintText: 'Cari no. order atau pelanggan...', prefixIcon: Icon(Icons.search, size: 20)),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilterPill(label: 'Semua', count: all.length, selected: filter == null, onTap: () => setState(() => filter = null)),
                for (final f in _filters)
                  FilterPill(
                    label: f == Status.diterimaLaundry ? 'Diterima' : f.label,
                    count: all.where((p) => p.status == f).length,
                    selected: filter == f,
                    onTap: () => setState(() => filter = f),
                  ),
              ]),
            ]),
          ),
          SimpleTable(
            cols: const [TCol('No. Order', 3), TCol('Pelanggan', 3), TCol('Layanan', 3), TCol('Status', 3), TCol('Total', 2), TCol('', 3)],
            rows: [
              for (final p in list)
                [
                  Text(p.no, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(p.pelanggan, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(p.antarJemput ? '${p.layananRingkas} · Antar Jemput' : p.layananRingkas,
                        style: const TextStyle(color: C.muted, fontSize: 13)),
                  StatusChip.of(p.status, label: p.statusLabel),
                  Text(rp(p.total), style: const TextStyle(fontWeight: FontWeight.w700)),
                  _aksi(context, s, p),
                ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text('Menampilkan ${list.length} dari ${all.length} order', style: const TextStyle(fontSize: 12, color: C.muted)),
          ),
        ]),
      ),
    );
  }

  Widget _aksi(BuildContext context, AppState s, Pesanan p) {
    final n = nextOf(p);
    if (p.antarJemput) {
    return TextButton(
      onPressed: () => context.go('/antar-jemput/${p.no}'),
      child: const Text('Lihat Detail', style: TextStyle(fontSize: 12)),
    );
    }
    if (n == null) return const Text('—', style: TextStyle(color: C.muted));
    return FilledButton(
      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), backgroundColor: const Color(0xFF475569)),
      onPressed: () {
        s.advance(p);
        toast(context, 'Status diperbarui', '${p.no} → ${p.statusLabel}');
      },
      child: Text('Lanjut: ${n.label}', style: const TextStyle(fontSize: 12)),
    );
  }
  
}

