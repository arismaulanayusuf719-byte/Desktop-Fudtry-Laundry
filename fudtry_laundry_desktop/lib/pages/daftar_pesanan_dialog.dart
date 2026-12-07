import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';

/// Teks yang bisa diklik (biru, bergaris bawah). onTap null = teks biasa.
class Tautan extends StatelessWidget {
  const Tautan(this.teks, this.onTap, {super.key});
  final String teks;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return Text(teks, style: const TextStyle(color: C.muted));
    return InkWell(
      onTap: onTap,
      child: Text(
        teks,
        style: const TextStyle(
          color: C.navy,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}

String _tglIndah(String iso) {
  const bulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];
  final d = DateTime.tryParse(iso);
  return d == null ? iso : '${d.day} ${bulan[d.month - 1]} ${d.year}';
}

/// Dari halaman Laporan: daftar semua pesanan pada satu hari (iso = YYYY-MM-DD).
void bukaPesananHari(BuildContext context, String iso) {
  final api = context.read<AppState>().api;
  final q = 'dari=${Uri.encodeQueryComponent('$iso 00:00')}'
      '&sampai=${Uri.encodeQueryComponent('$iso 23:59')}';
  _tampil(context, 'Pesanan ${_tglIndah(iso)}', () => api.get('/laporan/detail?$q'));
}

/// Dari halaman Pelanggan: daftar pesanan milik satu pelanggan.
void bukaPesananPelanggan(BuildContext context, int id, String nama) {
  final api = context.read<AppState>().api;
  _tampil(context, 'Pesanan $nama', () => api.get('/pelanggan/$id/pesanan'));
}

void _tampil(BuildContext induk, String judul, Future<dynamic> Function() muat) {
  showDialog(
    context: induk,
    builder: (_) => _DaftarDialog(judul: judul, muat: muat, induk: induk),
  );
}

class _DaftarDialog extends StatefulWidget {
  const _DaftarDialog({required this.judul, required this.muat, required this.induk});
  final String judul;
  final Future<dynamic> Function() muat;
  final BuildContext induk; // context halaman di belakang dialog, dipakai untuk pindah halaman

  @override
  State<_DaftarDialog> createState() => _DaftarDialogState();
}

class _DaftarDialogState extends State<_DaftarDialog> {
  late final Future<dynamic> _data = widget.muat();

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.judul),
        content: SizedBox(
          width: 640,
          height: 420,
          child: FutureBuilder<dynamic>(
            future: _data,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) return Center(child: Text('Gagal memuat: ${s.error}'));
              final data = s.data as List;
              if (data.isEmpty) {
                return const Center(child: Text('Tidak ada pesanan.', style: TextStyle(color: C.muted)));
              }
              return ListView.separated(
                itemCount: data.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: C.border),
                itemBuilder: (_, i) {
                  final r = data[i] as Map<String, dynamic>;
                  final lunas = r['bayar'] == 'lunas';
                  return ListTile(
                    onTap: () {
                      Navigator.pop(context);
                      widget.induk.push('/rincian/${r['no']}');
                    },
                    title: Text('${r['no']} · ${r['pelanggan']}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    subtitle: Text('${r['waktu']}', style: const TextStyle(fontSize: 12)),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(rp(r['total'] as num), style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${r['status']} · ${lunas ? 'Lunas' : 'Belum lunas'}',
                            style: TextStyle(fontSize: 11, color: lunas ? C.green : C.muted)),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
      );
}
