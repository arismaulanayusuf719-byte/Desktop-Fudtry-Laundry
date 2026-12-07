import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../models/models.dart';
import '../widgets/common.dart';

class KaryawanPage extends StatefulWidget {
  const KaryawanPage({super.key});
  @override
  State<KaryawanPage> createState() => _KaryawanPageState();
}

class _KaryawanPageState extends State<KaryawanPage> {
  String q = '';
  StatusAkun? filter;
  int _rev = 0; // dinaikkan agar dropdown kembali ke nilai semula saat dibatalkan

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final all = s.karyawan;
    int n(StatusAkun a) => all.where((k) => k.status == a).length;
    final list = all.where((k) {
      final t = q.toLowerCase();
      return (filter == null || k.status == filter) &&
          (t.isEmpty || k.nama.toLowerCase().contains(t) || k.username.toLowerCase().contains(t) || k.jabatan.toLowerCase().contains(t));
    }).toList();

    return PageFrame(
      title: 'Karyawan',
      subtitle: 'Kelola akun dan persetujuan akses karyawan.',
      orderBaru: false,
      child: Column(children: [
        CardBox(
          padding: EdgeInsets.zero,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  SizedBox(width: 380, child: TextField(onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(hintText: 'Cari nama, username, atau jabatan...', prefixIcon: Icon(Icons.search, size: 20)))),
                  const Spacer(),
                  Text('${n(StatusAkun.aktif)} akun aktif', style: const TextStyle(fontSize: 12, color: C.muted)),
                ]),
                const SizedBox(height: 16),
                Wrap(spacing: 8, children: [
                  FilterPill(label: 'Semua', count: all.length, selected: filter == null, onTap: () => setState(() => filter = null)),
                  FilterPill(label: 'Menunggu Persetujuan', count: n(StatusAkun.menunggu), selected: filter == StatusAkun.menunggu, onTap: () => setState(() => filter = StatusAkun.menunggu)),
                  FilterPill(label: 'Aktif', count: n(StatusAkun.aktif), selected: filter == StatusAkun.aktif, onTap: () => setState(() => filter = StatusAkun.aktif)),
                  FilterPill(label: 'Nonaktif', count: n(StatusAkun.nonaktif), selected: filter == StatusAkun.nonaktif, onTap: () => setState(() => filter = StatusAkun.nonaktif)),
                ]),
              ]),
            ),
            SimpleTable(
              cols: const [TCol('Nama', 4), TCol('Jabatan', 3), TCol('Username', 3), TCol('No. HP', 3), TCol('Status', 3), TCol('Aksi', 3)],
              rows: [for (final k in list) _row(context, s, k)],
            ),
          ]),
        ),
        const SizedBox(height: 20),
        CardBox(
          padding: EdgeInsets.zero,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.all(24), child: SectionTitle(title: 'Riwayat Aktivitas', subtitle: 'Aktivitas administratif terbaru di Fudtry Laundry.')),
            for (final l in s.log.take(8))
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.border))),
                child: Row(children: [
                  const CircleAvatar(radius: 16, backgroundColor: Color(0xFFF1F4F9), child: Icon(Icons.history, size: 16, color: C.muted)),
                  const SizedBox(width: 14),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.aksi, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    Text('${l.oleh} · ${waktuRelatif(l.waktu)}', style: const TextStyle(fontSize: 11, color: C.muted)),
                  ]),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }

  List<Widget> _row(BuildContext context, AppState s, Karyawan k) {
    final isAdmin = k.jabatan == 'Admin';
    final self = s.user?.id != null && s.user?.id == k.id;
    const small = EdgeInsets.symmetric(horizontal: 14, vertical: 10);

    final chip = switch (k.status) {
      StatusAkun.aktif => const StatusChip(bg: Color(0xFFE9ECF1), fg: Color(0xFF334155), label: 'Aktif'),
      StatusAkun.menunggu => const StatusChip(bg: Color(0xFFFEF3C7), fg: Color(0xFF92400E), label: 'Menunggu Persetujuan'),
      StatusAkun.nonaktif => const StatusChip(bg: Color(0xFFFEE2E2), fg: Color(0xFFB91C1C), label: 'Nonaktif'),
    };

    final aksi = switch (k.status) {
      StatusAkun.aktif => OutlinedButton(
          style: OutlinedButton.styleFrom(padding: small),
          onPressed: self ? null : () => s.nonaktifkan(k),
          child: const Text('Nonaktifkan', style: TextStyle(fontSize: 12)),
        ),
      StatusAkun.menunggu => Row(mainAxisSize: MainAxisSize.min, children: [
          FilledButton(
            style: FilledButton.styleFrom(padding: small),
            onPressed: () async {
              if (k.jabatan == 'Admin') {
                final ok = await confirmDialog(
                  context,
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Setujui sebagai Admin?',
                  message: '${k.nama} akan mendapat akses penuh sebagai Admin, termasuk mengelola karyawan dan hak akses.',
                  confirm: 'Ya, Setujui',
                );
                if (!ok || !mounted) return;
              }
              s.setujui(k);
              toast(context, 'Akun disetujui', k.nama);
            },
            child: const Text('Setujui', style: TextStyle(fontSize: 12)),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(padding: small),
            onPressed: () async {
              final ok = await confirmDialog(context, icon: Icons.person_off_outlined, title: 'Tolak pendaftaran?', message: 'Pendaftaran ${k.nama} akan dihapus.', confirm: 'Ya, Tolak');
              if (ok) s.tolak(k);
            },
            child: const Text('Tolak', style: TextStyle(fontSize: 12)),
          ),
        ]),
      StatusAkun.nonaktif => TextButton(onPressed: () => s.aktifkan(k), child: const Text('Aktifkan')),
    };

    return [
      Row(children: [
        Avatar(k.nama),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(k.email, style: const TextStyle(fontSize: 11, color: C.muted)),
        ])),
      ]),
      SizedBox(
        width: 230,
        child: DropdownButtonFormField<String>(
          key: ValueKey('${k.id}-${k.jabatan}-$_rev'),
          value: k.jabatan,
          isDense: true,
          isExpanded: true,
          items: [for (final j in jabatanList) DropdownMenuItem(value: j, child: Text(j, style: const TextStyle(fontSize: 13)))],
          onChanged: isAdmin
              ? null
              : (v) async {
                  if (v == null || v == k.jabatan) return;
                  final keAdmin = v == 'Admin';
                  final ok = await confirmDialog(
                    context,
                    icon: keAdmin ? Icons.admin_panel_settings_outlined : Icons.badge_outlined,
                    title: keAdmin ? 'Jadikan Admin?' : 'Ubah jabatan?',
                    message: keAdmin
                        ? '${k.nama} akan mendapat akses penuh, termasuk mengelola karyawan dan hak akses. Jabatan Admin tidak bisa diturunkan lewat aplikasi.'
                        : 'Jabatan ${k.nama} akan diubah menjadi $v.',
                    confirm: keAdmin ? 'Ya, Jadikan Admin' : 'Ya, Ubah Jabatan',
                  );
                  if (!mounted) return;
                  if (ok) {
                    s.ubahJabatan(k, v);
                  } else {
                    setState(() => _rev++);
                  }
                },
        ),
      ),
      Text(k.username, style: const TextStyle(fontWeight: FontWeight.w700)),
      Text(k.hp, style: const TextStyle(color: C.muted)),
      chip,
      aksi,
    ];
  }
}
