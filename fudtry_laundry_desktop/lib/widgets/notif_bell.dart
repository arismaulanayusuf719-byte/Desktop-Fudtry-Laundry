import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';

class NotifItem {
  const NotifItem({
    required this.id, required this.icon, required this.judul,
    required this.isi, required this.path,
  });
  final String id, judul, isi, path;
  final IconData icon;
}

/// ID notifikasi yang sudah dibuka (selama aplikasi berjalan).
final Set<String> _dibaca = {};

/// Notifikasi dihitung dari data pesanan dan karyawan terbaru,
/// sesuai menu yang boleh diakses user yang sedang login.
List<NotifItem> buildNotifs(AppState s) {
  final out = <NotifItem>[];

  if (s.boleh('Karyawan')) {
    for (final k in s.karyawan) {
      if (k.status == StatusAkun.menunggu) {
        out.add(NotifItem(
          id: 'kar-${k.id}',
          icon: Icons.person_add_alt_1_outlined,
          judul: 'Pendaftaran karyawan',
          isi: '${k.nama} menunggu persetujuan',
          path: '/karyawan',
        ));
      }
    }
  }

  final antarJemput = s.boleh('Antar Jemput');
  final daftarOrder = s.boleh('Daftar Order');
  for (final p in s.orders) {
    if (antarJemput && p.antarJemput) {
      if (p.status == Status.menungguDijemput) {
        out.add(NotifItem(
          id: 'jemput-${p.no}',
          icon: Icons.local_shipping_outlined,
          judul: 'Penjemputan baru',
          isi: '${p.no} · ${p.pelanggan} menunggu dijemput',
          path: '/antar-jemput',
        ));
      } else if (p.status == Status.menungguPembayaran && !p.lunas) {
        out.add(NotifItem(
          id: 'bayar-${p.no}',
          icon: Icons.payments_outlined,
          judul: 'Menunggu pembayaran',
          isi: '${p.no} · ${p.pelanggan}',
          path: '/antar-jemput/${p.no}',
        ));
      } else if (p.status == Status.dalamPengiriman && p.metode == 'Tunai' && !p.lunas) {
        out.add(NotifItem(
          id: 'tunai-${p.no}',
          icon: Icons.account_balance_wallet_outlined,
          judul: 'Konfirmasi tunai',
          isi: '${p.no} · ${p.pelanggan} sedang diantar, tunai belum diterima',
          path: '/antar-jemput/${p.no}',
        ));
      } else if (p.status == Status.siapDikirim) {
        out.add(NotifItem(
          id: 'kirim-${p.no}',
          icon: Icons.inventory_2_outlined,
          judul: 'Siap dikirim',
          isi: '${p.no} · ${p.pelanggan}',
          path: '/antar-jemput/${p.no}',
        ));
      }
    }
    if (daftarOrder && !p.antarJemput && p.status == Status.siapDiambil) {
      out.add(NotifItem(
        id: 'ambil-${p.no}',
        icon: Icons.check_circle_outline,
        judul: 'Siap diambil',
        isi: '${p.no} · ${p.pelanggan}',
        path: '/orders',
      ));
    }
  }
  return out;
}

/// Lonceng notifikasi: lencana jumlah yang belum dibuka, daftar saat diklik,
/// dan memuat ulang data dari server tiap 30 detik agar pesanan baru muncul.
class NotifBell extends StatefulWidget {
  const NotifBell({super.key});
  @override
  State<NotifBell> createState() => _NotifBellState();
}

class _NotifBellState extends State<NotifBell> {
  late final Timer _poll;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) context.read<AppState>().refresh(silent: true);
    });
  }

  @override
  void dispose() {
    _poll.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = buildNotifs(s);
    final baru = items.where((n) => !_dibaca.contains(n.id)).length;

    return PopupMenuButton<String>(
      tooltip: 'Notifikasi',
      offset: const Offset(0, 54),
      color: Colors.white,
      constraints: const BoxConstraints(minWidth: 380, maxWidth: 380),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onOpened: () => setState(() => _dibaca.addAll(items.map((n) => n.id))),
      onSelected: (path) => context.go(path),
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          height: 44,
          child: Text(
            items.isEmpty ? 'Notifikasi' : 'Notifikasi (${items.length})',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: C.navy),
          ),
        ),
        if (items.isEmpty)
          const PopupMenuItem<String>(
            enabled: false,
            child: Text('Belum ada notifikasi.', style: TextStyle(color: C.muted)),
          ),
        for (final n in items.take(8))
          PopupMenuItem<String>(
            value: n.path,
            child: Row(children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: _dibaca.contains(n.id) ? const Color(0xFFF1F4F9) : const Color(0xFFFCE7F3),
                child: Icon(n.icon, size: 18, color: _dibaca.contains(n.id) ? C.muted : const Color(0xFFBE185D)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(n.judul, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: C.text)),
                  Text(n.isi, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: C.muted)),
                ]),
              ),
            ]),
          ),
        if (items.length > 8)
          PopupMenuItem<String>(
            enabled: false,
            height: 36,
            child: Text('+${items.length - 8} notifikasi lainnya', style: const TextStyle(fontSize: 12, color: C.muted)),
          ),
      ],
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: C.border),
          ),
          child: const Icon(Icons.notifications_none, color: C.muted),
        ),
        if (baru > 0)
          Positioned(
            right: -4, top: -4,
            child: Container(
              constraints: const BoxConstraints(minWidth: 20),
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: C.pink, borderRadius: BorderRadius.circular(10)),
              child: Text(baru > 9 ? '9+' : '$baru', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
      ]),
    );
  }
}
