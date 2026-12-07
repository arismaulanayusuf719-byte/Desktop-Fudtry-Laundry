import 'package:flutter/material.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';


class ItemDraft {
  ItemDraft({this.l, this.varian = 'Reguler', this.jumlah = 1});
  Layanan? l;
  String varian;
  double jumlah;
  double get subtotal => l == null ? 0 : l!.harga(varian) * jumlah;

  ItemOrder? toItem() => l == null
      ? null
      : ItemOrder(layanan: l!.nama, varian: varian, satuan: l!.satuan, jumlah: jumlah, harga: l!.harga(varian));
}

/// Daftar item layanan (dipakai di Order Baru dan Timbang & Harga).
class ItemEditor extends StatelessWidget {
  const ItemEditor({super.key, required this.items, required this.layanan, required this.onChanged});
  final List<ItemDraft> items;
  final List<Layanan> layanan;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < items.length; i++) _row(i),
      OutlinedButton.icon(
        onPressed: layanan.isEmpty ? null : () {
          items.add(ItemDraft(l: layanan.first));
          onChanged();
        },
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Tambah Item'),
      ),
    ]);
  }

  Widget _row(int i) {
    final it = items[i];
    // Data layanan dimuat ulang berkala; pakai objek terbaru dengan id yang sama.
    final cur = it.l;
    if (cur != null) {
      for (final l in layanan) {
        if (l.id != null && l.id == cur.id) {
          it.l = l;
          break;
        }
      }
    }
    final punyaVarian = it.l?.punyaVarian ?? false;
    return Container(
      key: ObjectKey(it),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFF7F9FC), borderRadius: BorderRadius.circular(12), border: Border.all(color: C.border)),
      child: Row(children: [
        Container(
          width: 28, height: 28, alignment: Alignment.center,
          decoration: BoxDecoration(color: C.activeBg, borderRadius: BorderRadius.circular(8)),
          child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.navy)),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: DropdownButtonFormField<Layanan>(
            value: layanan.contains(it.l) ? it.l : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Layanan'),
            items: [for (final l in layanan) DropdownMenuItem(value: l, child: Text(l.nama))],
            onChanged: (v) {
              it.l = v;
              if (!(v?.punyaVarian ?? false)) it.varian = 'Reguler';
              onChanged();
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: DropdownButtonFormField<String>(
            key: ValueKey('${it.hashCode}-${it.l?.nama}-${it.varian}'),
            value: it.varian,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Varian'),
            items: [
              for (final v in ['Reguler', if (punyaVarian) 'Express'])
                DropdownMenuItem(value: v, child: Text(it.l == null ? v : '$v · ${it.l!.hari(v)} hari')),
            ],
            onChanged: punyaVarian ? (v) { it.varian = v!; onChanged(); } : null,
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 120,
          child: TextFormField(
            initialValue: kg(it.jumlah),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Jumlah', suffixText: it.l?.satuan ?? ''),
            onChanged: (v) {
              it.jumlah = double.tryParse(v.replaceAll(',', '.')) ?? 0;
              onChanged();
            },
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 100,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Subtotal', style: TextStyle(fontSize: 11, color: C.muted)),
            Text(rp(it.subtotal), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ]),
        ),
        IconButton(
          onPressed: items.length == 1 ? null : () { items.removeAt(i); onChanged(); },
          icon: const Icon(Icons.close, size: 18),
        ),
      ]),
    );
  }
}
