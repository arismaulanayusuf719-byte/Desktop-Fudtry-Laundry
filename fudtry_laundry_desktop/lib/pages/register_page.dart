import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../widgets/auth_layout.dart';
import '../widgets/common.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nama = TextEditingController(), hp = TextEditingController(), email = TextEditingController();
  final user = TextEditingController(), pass = TextEditingController(), conf = TextEditingController();
  final kode = TextEditingController();
  String jabatan = 'Kasir dan Operator Cuci';
  bool setuju = false, hide1 = true, hide2 = true;
  String? err;

  Widget _two(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: a), const SizedBox(width: 16), Expanded(child: b),
      ]);

  Future<void> _daftar() async {
    final e = await context.read<AppState>().register(
          nama: nama.text.trim(), hp: hp.text.trim(), email: email.text.trim(),
          username: user.text.trim(), jabatan: jabatan, password: pass.text,
          konfirmasi: conf.text, kode: kode.text.trim(),
        );
    if (!mounted) return;
    if (e != null) {
      setState(() => err = e);
      return;
    }
    context.go('/login');
    toast(context, 'Pendaftaran terkirim', 'Tunggu persetujuan admin sebelum login.');
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      icon: Icons.groups_outlined,
      heading: 'Bergabung dan tumbuh bersama Fudtry',
      sub: 'Daftarkan akun kerja untuk melayani pelanggan dengan lebih cepat dan terorganisir.',
      cardWidth: 620,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Daftar Karyawan Baru', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Buat akun untuk mulai bekerja di Fudtry Laundry', style: TextStyle(color: C.muted)),
        const SizedBox(height: 24),
        _two(AppField(label: 'Nama Lengkap', controller: nama, hint: 'Nama lengkap'), AppField(label: 'No. HP', controller: hp, hint: '08xx xxxx xxxx', keyboard: TextInputType.phone)),
        const SizedBox(height: 16),
        _two(AppField(label: 'Email', controller: email, hint: 'nama@email.com'), AppField(label: 'Username', controller: user, hint: 'Buat username')),
        const SizedBox(height: 16),
        _two(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Jabatan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: jabatan,
              isExpanded: true,
              items: const [DropdownMenuItem(value: 'Kasir dan Operator Cuci', child: Text('Kasir dan Operator Cuci'))],
              onChanged: (v) => setState(() => jabatan = v!),
            ),
          ]),
          AppField(
            label: 'Password', controller: pass, hint: 'Minimal 8 karakter', obscure: hide1,
            suffix: IconButton(onPressed: () => setState(() => hide1 = !hide1), icon: const Icon(Icons.visibility_outlined, size: 20)),
          ),
        ),
        const SizedBox(height: 16),
        _two(
          AppField(
            label: 'Konfirmasi Password', controller: conf, hint: 'Ulangi password', obscure: hide2,
            suffix: IconButton(onPressed: () => setState(() => hide2 = !hide2), icon: const Icon(Icons.visibility_outlined, size: 20)),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppField(label: 'Kode Registrasi', controller: kode, hint: 'Masukkan kode registrasi'),
            const SizedBox(height: 4),
            const Text('Kode demo: FUDTRY2026', style: TextStyle(fontSize: 11, color: C.muted)),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Checkbox(value: setuju, onChanged: (v) => setState(() => setuju = v ?? false)),
          const Text('Saya menyetujui aturan penggunaan aplikasi', style: TextStyle(fontWeight: FontWeight.w600)),
        ]),
        if (err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(err!, style: const TextStyle(color: C.red, fontSize: 13))),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: setuju ? _daftar : null, child: const Text('Daftar'))),
        const SizedBox(height: 14),
        Center(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Text('Sudah punya akun? ', style: TextStyle(fontSize: 13, color: C.muted)),
            InkWell(onTap: () => context.go('/login'), child: const Text('Masuk', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF2563EB)))),
          ]),
        ),
      ]),
    );
  }
}
