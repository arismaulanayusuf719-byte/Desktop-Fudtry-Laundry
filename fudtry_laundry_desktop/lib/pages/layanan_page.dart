import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import '../widgets/common.dart';

class LayananPage extends StatefulWidget {
  const LayananPage({super.key});
  @override
  State<LayananPage> createState() => _LayananPageState();
}

class _LayananPageState extends State<LayananPage> {
  late final TextEditingController biaya;

  @override
  void initState() {
    super.initState();
    biaya = TextEditingController(text: context.read<AppState>().biayaAntarJemput.round().toString());
  }

  @override
  void dispose() {
    biaya.dispose();
    super.dispose();
  }

  Future<void> _form(Layanan? l) async {
    final s = context.read<AppState>();
    final nama = TextEditingController(text: l?.nama ?? '');
    final hr = TextEditingController(text: l == null ? '' : l.hargaReguler.round().toString());
    final he = TextEditingController(text: l?.hargaExpress == null ? '' : l!.hargaExpress!.round().toString());
    var satuan = l?.satuan ?? 'kg';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(l == null ? 'Tambah Layanan' : 'Edit Layanan'),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AppField(label: 'Nama Layanan', controller: nama, hint: 'Contoh: Cuci Karpet'),
              const SizedBox(height: 14),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Satuan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: satuan,
                  items: [for (final x in ['kg', 'pcs', 'pasang']) DropdownMenuItem(value: x, child: Text(x))],
                  onChanged: (v) => setSt(() => satuan = v!),
                ),
              ]),
              const SizedBox(height: 14),
              AppField(label: 'Harga Reguler (Rp)', controller: hr, keyboard: TextInputType.number),
              const SizedBox(height: 14),
              AppField(label: 'Harga Express (Rp, opsional)', controller: he, keyboard: TextInputType.number),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;

    final reg = double.tryParse(hr.text.trim()) ?? 0;
    final exp = double.tryParse(he.text.trim());
    if (nama.text.trim().isEmpty || reg <= 0) {
      errorToast(context, 'Nama dan harga reguler wajib diisi');
      return;
    }
    if (l == null) {
      s.tambahLayanan(Layanan(nama: nama.text.trim(), satuan: satuan, hargaReguler: reg, hargaExpress: exp));
      toast(context, 'Layanan ditambahkan');
      return;
    }
    if (l.hargaReguler != reg || l.hargaExpress != exp) {
      final yakin = await confirmDialog(
        context,
        icon: Icons.account_balance_wallet_outlined,
        title: 'Ubah harga?',
        message: 'Yakin mau mengubah harga? Perubahan hanya berlaku untuk pesanan baru.',
        confirm: 'Ya, Ubah Harga',
      );
      if (!yakin || !mounted) return;
    }
    s.updateLayanan(l, nama: nama.text.trim(), satuan: satuan, reguler: reg, express: exp);
    toast(context, 'Layanan diperbarui');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return PageFrame(
      title: 'Layanan & Harga',
      subtitle: 'Kelola katalog layanan dan harga laundry.',
      child: Column(children: [
        CardBox(
          padding: EdgeInsets.zero,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(children: [
                const Expanded(child: SectionTitle(title: 'Katalog Layanan', subtitle: 'Harga yang tersimpan akan digunakan untuk pesanan baru.')),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF475569)),
                  onPressed: () => _form(null),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah Layanan'),
                ),
              ]),
            ),
            SimpleTable(
              cols: const [TCol('Nama', 3), TCol('Satuan', 2), TCol('Harga', 2), TCol('Varian', 6), TCol('Status', 2), TCol('Aksi', 3)],
              rows: [
                for (final l in s.layanan)
                  [
                    Text(l.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(l.satuan, style: const TextStyle(color: C.muted)),
                    Text(rp(l.hargaReguler), style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      l.punyaVarian ? 'Reguler (${l.hari('Reguler')} hari, ${rp(l.hargaReguler)}) · Express (${l.hari('Express')} hari, ${rp(l.hargaExpress!)})' : '—',
                      style: const TextStyle(color: C.muted, fontSize: 13),
                    ),
                    l.aktif
                        ? const StatusChip(bg: Color(0xFFE9ECF1), fg: Color(0xFF334155), label: 'Aktif')
                        : const StatusChip(bg: Color(0xFFFEE2E2), fg: Color(0xFFB91C1C), label: 'Nonaktif'),
                    Row(children: [
                      TextButton(onPressed: () => _form(l), child: const Text('Edit')),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                        onPressed: () => s.toggleLayanan(l),
                        child: Text(l.aktif ? 'Nonaktifkan' : 'Aktifkan', style: const TextStyle(fontSize: 12)),
                      ),
                    ]),
                  ],
              ],
            ),
          ]),
        ),
        const SizedBox(height: 20),
        CardBox(
          child: Row(children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: const Color(0xFFFCE7F3), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.local_shipping_outlined, color: Color(0xFFBE185D))),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Biaya Antar Jemput', style: TextStyle(fontWeight: FontWeight.w700, color: C.navy)),
                Text('Biaya tetap yang ditambahkan ke pesanan antar jemput.', style: TextStyle(fontSize: 12, color: C.muted)),
              ]),
            ),
            SizedBox(width: 260, child: TextField(controller: biaya, keyboardType: TextInputType.number, decoration: const InputDecoration(prefixText: 'Rp  '))),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: () {
                s.setBiaya(double.tryParse(biaya.text.trim()) ?? 0);
                toast(context, 'Biaya antar jemput disimpan');
              },
              child: const Text('Simpan'),
            ),
          ]),
        ),
      ]),
    );
  }
}
