import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import '../widgets/item_editor.dart';

class TimbangPage extends StatefulWidget {
  const TimbangPage({super.key, required this.no});
  final String no;
  @override
  State<TimbangPage> createState() => _TimbangPageState();
}

class _TimbangPageState extends State<TimbangPage> {
  late final List<ItemDraft> items;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    final p = s.byNo(widget.no);
    final aktif = s.layanan.where((l) => l.aktif).toList();
    items = [
      if (p != null)
        for (final i in p.items)
          ItemDraft(
            l: aktif.where((l) => l.nama == i.layanan).isNotEmpty ? aktif.firstWhere((l) => l.nama == i.layanan) : (aktif.isEmpty ? null : aktif.first),
            varian: i.varian,
            jumlah: i.jumlah,
          ),
    ];
    if (items.isEmpty) items.add(ItemDraft(l: aktif.isEmpty ? null : aktif.first));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.byNo(widget.no);
    if (p == null) {
      return const PageFrame(title: 'Timbang & Harga', subtitle: '', orderBaru: false, child: Text('Pesanan tidak ditemukan.'));
    }
    final aktif = s.layanan.where((l) => l.aktif).toList();
    final subtotal = items.fold(0.0, (a, d) => a + d.subtotal);
    final total = subtotal + s.biayaAntarJemput;

    return PageFrame(
      title: 'Timbang & Harga',
      subtitle: 'Konfirmasi berat aktual dan biaya laundry pelanggan.',
      orderBaru: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextButton.icon(onPressed: () => context.go('/antar-jemput'), icon: const Icon(Icons.chevron_left), label: const Text('Kembali ke Antar Jemput')),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: CardBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle(title: 'Berat & Harga Laundry', subtitle: 'Masukkan hasil penimbangan pakaian yang sudah diterima.'),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: const Color(0xFFF7F9FC), borderRadius: BorderRadius.circular(12), border: Border.all(color: C.border)),
                  child: Row(children: [
                    _kv('No. Order', p.no), _kv('Pelanggan', p.pelanggan), _kv('Jumlah Koli', '${p.koli} koli'),
                  ]),
                ),
                const SizedBox(height: 16),
                ItemEditor(items: items, layanan: aktif, onChanged: () => setState(() {})),
              ]),
            ),
          ),
          const SizedBox(width: 20),
          SizedBox(
            width: 340,
            child: CardBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Ringkasan Tagihan', style: TextStyle(fontSize: 12, color: C.muted)),
                const SizedBox(height: 12),
                for (final d in items.where((d) => d.l != null))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      Expanded(child: Text('${d.l!.nama} · ${kg(d.jumlah)} ${d.l!.satuan}', style: const TextStyle(fontSize: 13))),
                      Text(rp(d.subtotal), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    ]),
                  ),
                Row(children: [const Expanded(child: Text('Biaya Antar Jemput', style: TextStyle(fontSize: 13))), Text(rp(s.biayaAntarJemput), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))]),
                const Divider(color: C.border, height: 28),
                Row(children: [const Expanded(child: Text('Total', style: TextStyle(color: C.muted))), Text(rp(total), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.navy))]),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.smartphone, size: 18),
                    label: const Text('Simpan & Kirim ke Pelanggan'),
                    onPressed: () {
                      final list = [for (final d in items) if (d.toItem() != null && d.jumlah > 0) d.toItem()!];
                      if (list.isEmpty) return errorToast(context, 'Isi berat/jumlah minimal satu item');
                      s.simpanTimbang(p, list);
                      toast(context, 'Rincian harga dikirim ke pelanggan');
                      context.go('/antar-jemput/${p.no}');
                    },
                  ),
                ),
                const SizedBox(height: 8),
                const Center(child: Text('Pelanggan akan menerima notifikasi rincian pembayaran.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: C.muted))),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _kv(String k, String v) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: const TextStyle(fontSize: 11, color: C.muted)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );
}
