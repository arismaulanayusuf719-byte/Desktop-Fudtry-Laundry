import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import '../widgets/common.dart';

class DetailAntarJemputPage extends StatelessWidget {
  const DetailAntarJemputPage({super.key, required this.no});
  final String no;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.byNo(no);
    if (p == null) {
      return const PageFrame(title: 'Detail Antar Jemput', subtitle: '', orderBaru: false, child: Text('Pesanan tidak ditemukan.'));
    }
    final alur = alurOf(p);
    final cur = alur.indexOf(p.status);

    return PageFrame(
      title: 'Detail Antar Jemput',
      subtitle: 'Pantau dan perbarui perjalanan pesanan pelanggan.',
      orderBaru: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextButton.icon(onPressed: () => context.go('/antar-jemput'), icon: const Icon(Icons.chevron_left), label: const Text('Kembali ke Antar Jemput')),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            flex: 3,
            child: CardBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('No. Order', style: TextStyle(fontSize: 11, color: C.muted)),
                    Text(p.no, style: const TextStyle(fontSize: 22, color: C.navy)),
                  ])),
                  StatusChip.of(p.status),
                ]),
                const Divider(color: C.border, height: 32),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _info('Pelanggan', p.pelanggan, p.hp)),
                  Expanded(child: _info('Alamat Penjemputan', p.alamat)),
                ]),
                const SizedBox(height: 16),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _info('Jumlah Item', '${p.items.length} layanan')),
                  Expanded(child: _info('Total', rp(p.total))),
                ]),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: const Color(0xFFF9FAFC), borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Rincian Layanan', style: TextStyle(fontWeight: FontWeight.w600)),
                    const Divider(color: C.border, height: 24),
                    for (final i in p.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${i.layanan} · ${i.varian}', style: const TextStyle(fontSize: 13)),
                            Text('${kg(i.jumlah)} ${i.satuan} × ${rp(i.harga)}', style: const TextStyle(fontSize: 11, color: C.muted)),
                          ])),
                          Text(rp(i.subtotal), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        ]),
                      ),
                    Row(children: [const Expanded(child: Text('Biaya Antar Jemput', style: TextStyle(fontSize: 13))), Text(rp(p.biayaAntarJemput), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))]),
                  ]),
                ),
                const SizedBox(height: 16),
                _pembayaran(context, s, p),
                const SizedBox(height: 20),
                _tombolAksi(context, s, p),
              ]),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            flex: 2,
            child: CardBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Progres Pesanan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.navy)),
                const Text('Perbarui status sesuai proses laundry.', style: TextStyle(fontSize: 12, color: C.muted)),
                const SizedBox(height: 20),
                for (var i = 0; i < alur.length; i++) _step(i, alur[i], cur, i == alur.length - 1),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _info(String label, String value, [String? sub]) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 11, color: C.muted)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        if (sub != null) Text(sub, style: const TextStyle(fontSize: 11, color: C.muted)),
      ]);

  Widget _pembayaran(BuildContext context, AppState s, Pesanan p) {
    final tunaiNanti = p.metode == 'Tunai' && !p.lunas && p.status != Status.menungguPembayaran;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFF9FAFC), borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Metode Pembayaran', style: TextStyle(fontSize: 11, color: C.muted)),
          const SizedBox(height: 4),
          Text(p.metode ?? 'Belum dipilih', style: const TextStyle(fontWeight: FontWeight.w700)),
          if (tunaiNanti)
            const Text('Dibayar tunai saat pesanan diantar', style: TextStyle(fontSize: 11, color: C.muted)),
        ])),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Status Pembayaran', style: TextStyle(fontSize: 11, color: C.muted)),
          const SizedBox(height: 4),
          Text(p.lunas ? 'Lunas' : 'Belum Dibayar',
              style: TextStyle(fontWeight: FontWeight.w700, color: p.lunas ? C.green : const Color(0xFFC2410C))),
        ])),
      ]),
    );
  }

  Widget _tombolAksi(BuildContext context, AppState s, Pesanan p) {
    final n = nextOf(p);

    if (p.status == Status.diterimaLaundry) {
      return FilledButton.icon(
        onPressed: () => context.go('/antar-jemput/${p.no}/timbang'),
        icon: const Icon(Icons.scale_outlined, size: 18),
        label: const Text('Timbang & Hitung Harga'),
      );
    }
    if (p.status == Status.menungguPembayaran) return _CatatBayar(p: p);

    if (p.status == Status.dalamPengiriman && p.metode == 'Tunai' && !p.lunas) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: C.green),
        onPressed: () {
          s.konfirmasiTunai(p);
          toast(context, 'Pembayaran tunai diterima');
        },
        icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
        label: const Text('Konfirmasi Tunai Diterima'),
      );
    }
    if (n == null) return const SizedBox();
    return FilledButton.icon(
      iconAlignment: IconAlignment.end,
      onPressed: () {
        s.advance(p);
        toast(context, 'Status dikirim ke pelanggan');
        if (p.status == Status.diterimaLaundry) context.go('/antar-jemput/${p.no}/timbang');
      },
      icon: const Icon(Icons.arrow_forward, size: 18),
      label: Text('Lanjut ke “${n.label}”'),
    );
  }

  Widget _step(int i, Status st, int cur, bool last) {
    final done = i < cur;
    final now = i == cur;
    final circle = Container(
      width: 28, height: 28, alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? C.navy : (now ? const Color(0xFFFCE7F3) : Colors.white),
        border: Border.all(color: done ? C.navy : (now ? C.pink : const Color(0xFFCBD5E1)), width: 2),
      ),
      child: done
          ? const Icon(Icons.check, size: 16, color: Colors.white)
          : Text('${i + 1}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: now ? const Color(0xFFBE185D) : C.muted)),
    );
    return SizedBox(
      height: last ? 30 : 54,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          circle,
          if (!last) Expanded(child: Container(width: 2, color: done ? C.navy : C.border)),
        ]),
        const SizedBox(width: 14),
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(st.label, style: TextStyle(fontWeight: (done || now) ? FontWeight.w700 : FontWeight.w500, color: now ? const Color(0xFFBE185D) : (done ? C.text : C.muted))),
        ),
      ]),
    );
  }
}


/// Pilih metode bayar atas nama pelanggan (bila pelanggan tidak memakai aplikasi mobile).
class _CatatBayar extends StatefulWidget {
  const _CatatBayar({required this.p});
  final Pesanan p;

  @override
  State<_CatatBayar> createState() => _CatatBayarState();
}

class _CatatBayarState extends State<_CatatBayar> {
  String? metode;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(
          'Menunggu pelanggan memilih metode pembayaran di aplikasi. '
          'Jika pelanggan tidak memakai aplikasi, catat pembayarannya di sini.',
          style: TextStyle(color: C.muted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        Row(children: [
          SizedBox(
            width: 200,
            child: DropdownButtonFormField<String>(
              value: metode,
              hint: const Text('Pilih metode'),
              items: const [
                DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),
                DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
              ],
              onChanged: (v) => setState(() => metode = v),
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: metode == null
                ? null
                : () {
                    context.read<AppState>().bayar(widget.p, metode!);
                    toast(context, 'Pembayaran dicatat');
                  },
            child: const Text('Catat Pembayaran'),
          ),
        ]),
      ]);
}
