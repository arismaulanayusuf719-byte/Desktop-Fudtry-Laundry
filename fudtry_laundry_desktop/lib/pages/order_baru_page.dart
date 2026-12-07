import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import '../widgets/item_editor.dart';

class OrderBaruPage extends StatefulWidget {
  const OrderBaruPage({super.key});
  @override
  State<OrderBaruPage> createState() => _OrderBaruPageState();
}

class _OrderBaruPageState extends State<OrderBaruPage> {
  final nama = TextEditingController(), hp = TextEditingController();
  final alamat = TextEditingController(), catatan = TextEditingController();
  bool antarJemput = false;
  DateTime? estimasiManual;
  late final List<ItemDraft> items;

  @override
  void initState() {
    super.initState();
    final aktif = context.read<AppState>().layanan.where((l) => l.aktif).toList();
    items = [ItemDraft(l: aktif.isEmpty ? null : aktif.first)];
  }

  @override
  void dispose() {
    for (final c in [nama, hp, alamat, catatan]) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime get estimasi {
    if (estimasiManual != null) return estimasiManual!;
    var jamMax = 0;
    for (final it in items) {
      if (it.l == null) continue;
      final h = it.varian == 'Express' ? it.l!.estExpress : it.l!.estReguler;
      if (h > jamMax) jamMax = h;
    }
    return DateTime.now().add(Duration(hours: jamMax));
  }

  Future<void> _simpan(AppState s) async {
    final list = [for (final d in items) if (d.toItem() != null && d.jumlah > 0) d.toItem()!];
    if (nama.text.trim().isEmpty || hp.text.trim().isEmpty) return errorToast(context, 'Nama dan No. HP pelanggan wajib diisi');
    if (antarJemput && alamat.text.trim().isEmpty) return errorToast(context, 'Alamat penjemputan wajib diisi');
    if (list.isEmpty) return errorToast(context, 'Tambahkan minimal satu item layanan dengan jumlah > 0');

    final p = Pesanan(
      no: '', // nomor dibuat oleh server
      pelanggan: nama.text.trim(),
      hp: hp.text.trim(),
      alamat: alamat.text.trim(),
      antarJemput: antarJemput,
      status: antarJemput ? Status.menungguDijemput : Status.diterimaLaundry,
      items: list,
      biayaAntarJemput: antarJemput ? s.biayaAntarJemput : 0,
      catatan: catatan.text.trim(),
      estimasiSelesai: estimasi,
      lunas: !antarJemput,
      estimasiBerat: list.map((e) => '${kg(e.jumlah)} ${e.satuan}').join(', '),
    );
    final created = await s.addOrder(p);
    if (created == null || !mounted) return;
    await _nota(created);
    if (mounted) context.go(antarJemput ? '/antar-jemput' : '/orders');
  }

  Future<void> _nota(Pesanan p) => showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Nota Pesanan'),
          content: SizedBox(
            width: 340,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Center(child: Text('FUDTRY LAUNDRY', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              const Divider(),
              Text(p.no, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${p.pelanggan} · ${p.hp}'),
              const Divider(),
              for (final i in p.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    Expanded(child: Text('${i.layanan} (${i.varian})\n${kg(i.jumlah)} ${i.satuan} × ${rp(i.harga)}', style: const TextStyle(fontSize: 12))),
                    Text(rp(i.subtotal)),
                  ]),
                ),
              if (p.biayaAntarJemput > 0) Row(children: [const Expanded(child: Text('Biaya antar jemput')), Text(rp(p.biayaAntarJemput))]),
              const Divider(),
              Row(children: [const Expanded(child: Text('TOTAL', style: TextStyle(fontWeight: FontWeight.w800))), Text(rp(p.total), style: const TextStyle(fontWeight: FontWeight.w800))]),
              const SizedBox(height: 8),
              Text('Estimasi selesai: ${tanggal(p.estimasiSelesai ?? DateTime.now())}', style: const TextStyle(fontSize: 12, color: C.muted)),
            ]),
          ),
          actions: [
            // TODO: ganti dengan package `printing` + `pdf` untuk cetak nyata.
            FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Selesai')),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final aktif = s.layanan.where((l) => l.aktif).toList();
    final subtotal = items.fold(0.0, (a, d) => a + d.subtotal);
    final biaya = antarJemput ? s.biayaAntarJemput : 0.0;

    Widget metodeBtn(String t, IconData i, bool val) {
      final sel = antarJemput == val;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => antarJemput = val),
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: sel ? const Color(0xFFFCE7F3) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: sel ? C.pink : C.border),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(i, size: 18, color: sel ? const Color(0xFFBE185D) : C.muted),
              const SizedBox(width: 8),
              Text(t, style: TextStyle(fontWeight: FontWeight.w600, color: sel ? const Color(0xFFBE185D) : C.muted)),
            ]),
          ),
        ),
      );
    }

    return PageFrame(
      title: 'Order Baru',
      subtitle: 'Catat detail pesanan laundry pelanggan.',
      orderBaru: false,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(children: [
            CardBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle(number: 1, title: 'Informasi Pelanggan', subtitle: 'Masukkan data pelanggan untuk pesanan ini.'),
                const SizedBox(height: 20),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: AppField(label: 'Nama Pelanggan', controller: nama, hint: 'Masukkan nama pelanggan', icon: Icons.person_outline)),
                  const SizedBox(width: 16),
                  Expanded(child: AppField(label: 'No. HP', controller: hp, hint: 'Contoh: 0812 3456 7890', icon: Icons.phone_outlined, keyboard: TextInputType.phone)),
                ]),
              ]),
            ),
            const SizedBox(height: 20),
            CardBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle(number: 2, title: 'Detail Laundry', subtitle: 'Pilih layanan dan lengkapi detail pesanan.'),
                const SizedBox(height: 20),
                const Text('Estimasi Selesai', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final d = await showDatePicker(context: context, initialDate: estimasi, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 60)));
                    if (d != null) setState(() => estimasiManual = d);
                  },
                  child: Container(
                    width: 280, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: C.border)),
                    child: Row(children: [Expanded(child: Text(tanggal(estimasi))), const Icon(Icons.calendar_today_outlined, size: 18, color: C.muted)]),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Metode Penyerahan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 8),
                Row(children: [
                  metodeBtn('Antar Sendiri', Icons.shopping_bag_outlined, false),
                  const SizedBox(width: 12),
                  metodeBtn('Antar Jemput', Icons.local_shipping_outlined, true),
                ]),
                if (antarJemput) ...[
                  const SizedBox(height: 16),
                  AppField(label: 'Alamat Penjemputan', controller: alamat, hint: 'Alamat lengkap', maxLines: 2),
                ],
                const SizedBox(height: 16),
                AppField(label: 'Catatan (Opsional)', controller: catatan, hint: 'Contoh: Pisahkan pakaian berwarna putih...', maxLines: 3),
                const SizedBox(height: 20),
                const Divider(color: C.border),
                const SizedBox(height: 12),
                const Text('Item Layanan', style: TextStyle(fontWeight: FontWeight.w700)),
                const Text('Tambahkan satu atau beberapa layanan pada pesanan ini.', style: TextStyle(fontSize: 12, color: C.muted)),
                const SizedBox(height: 12),
                ItemEditor(items: items, layanan: aktif, onChanged: () => setState(() {})),
              ]),
            ),
          ]),
        ),
        const SizedBox(width: 24),
        SizedBox(
          width: 340,
          child: CardBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SectionTitle(title: 'Ringkasan Order', subtitle: 'Rincian biaya pesanan'),
              const Divider(color: C.border, height: 28),
              for (final d in items.where((d) => d.l != null))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${d.l!.nama} · ${d.varian}', style: const TextStyle(fontSize: 13)),
                      Text('${kg(d.jumlah)} ${d.l!.satuan} × ${rp(d.l!.harga(d.varian))}', style: const TextStyle(fontSize: 11, color: C.muted)),
                    ])),
                    Text(rp(d.subtotal), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ]),
                ),
              Row(children: [const Expanded(child: Text('Subtotal', style: TextStyle(fontSize: 13))), Text(rp(subtotal), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))]),
              if (antarJemput)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [const Expanded(child: Text('Biaya Antar Jemput', style: TextStyle(fontSize: 13))), Text(rp(biaya), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))]),
                ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity, padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Total Pembayaran', style: TextStyle(fontSize: 12, color: C.muted)),
                  Text(rp(subtotal + biaya), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: C.navy)),
                ]),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFF7F9FC), borderRadius: BorderRadius.circular(12), border: Border.all(color: C.border)),
                child: Row(children: [
                  const Icon(Icons.schedule, size: 18, color: C.muted),
                  const SizedBox(width: 10),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Estimasi selesai', style: TextStyle(fontSize: 11, color: C.muted)),
                    Text(tanggal(estimasi), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ]),
                ]),
              ),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => _simpan(s), icon: const Icon(Icons.print_outlined, size: 18), label: const Text('Simpan & Cetak Nota'))),
              const SizedBox(height: 10),
              SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () => context.go('/dashboard'), icon: const Icon(Icons.close, size: 18), label: const Text('Batal'))),
              const SizedBox(height: 10),
              const Center(child: Text('Pastikan semua data sudah benar sebelum menyimpan order.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: C.muted))),
            ]),
          ),
        ),
      ]),
    );
  }
}
