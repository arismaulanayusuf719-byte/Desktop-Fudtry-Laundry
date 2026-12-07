import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import 'common.dart';

class _Nav {
  const _Nav(this.label, this.icon, this.path, this.menu);
  final String label;
  final IconData icon;
  final String path, menu;
}

const _navs = [
  _Nav('Dashboard', Icons.grid_view_outlined, '/dashboard', 'Dashboard'),
  _Nav('Order Baru', Icons.add, '/order-baru', 'Order Baru'),
  _Nav('Daftar Order', Icons.assignment_outlined, '/orders', 'Daftar Order'),
  _Nav('Antar Jemput', Icons.local_shipping_outlined, '/antar-jemput', 'Antar Jemput'),
  _Nav('Pelanggan', Icons.people_outline, '/pelanggan', 'Pelanggan'),
  _Nav('Laporan', Icons.bar_chart, '/laporan', 'Laporan'),
  _Nav('Karyawan', Icons.groups_outlined, '/karyawan', 'Karyawan'),
  _Nav('Hak Akses', Icons.lock_outline, '/hak-akses', '*admin'),
  _Nav('Layanan & Harga', Icons.account_balance_wallet_outlined, '/layanan', 'Layanan & Harga'),
];

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user;
    if (u == null) return const SizedBox();
    final pending = s.karyawan.where((k) => k.status == StatusAkun.menunggu).length;

    return Scaffold(
      body: Row(children: [
        Container(
          width: 260,
          decoration: const BoxDecoration(color: Colors.white, border: Border(right: BorderSide(color: C.border))),
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.fromLTRB(8, 8, 8, 20), child: BrandLogo()),
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 0, 8),
              child: Text('MENU UTAMA', style: TextStyle(fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w600, color: C.muted)),
            ),
            Expanded(
              child: ListView(children: [
                for (final n in _navs)
                  if (s.boleh(n.menu))
                    _item(context, n.label, n.icon, location.startsWith(n.path), () => context.go(n.path),
                        badge: n.path == '/karyawan' ? pending : 0),
              ]),
            ),
            const Divider(color: C.border),
            _item(context, 'Logout', Icons.logout, false, () async {
              final ok = await confirmDialog(
                context,
                icon: Icons.logout,
                title: 'Yakin mau logout?',
                message: 'Kamu akan keluar dari akun Fudtry Laundry. Pastikan semua pekerjaan sudah tersimpan.',
                confirm: 'Ya, Logout',
              );
              if (ok) s.logout();
            }),
            const Divider(color: C.border),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                Avatar(u.nama),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u.nama, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    Text(u.jabatan, style: const TextStyle(fontSize: 11, color: C.muted)),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
        Expanded(child: child),
      ]),
    );
  }

  Widget _item(BuildContext context, String label, IconData icon, bool selected, VoidCallback onTap, {int badge = 0}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? C.activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border(left: BorderSide(color: selected ? C.navy : Colors.transparent, width: 3)),
          ),
          child: Row(children: [
            Icon(icon, size: 20, color: selected ? C.navy : C.muted),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? C.navy : C.muted))),
            if (badge > 0)
              Container(
                width: 20, height: 20, alignment: Alignment.center,
                decoration: const BoxDecoration(color: C.pink, shape: BoxShape.circle),
                child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
      ),
    );
  }
}
