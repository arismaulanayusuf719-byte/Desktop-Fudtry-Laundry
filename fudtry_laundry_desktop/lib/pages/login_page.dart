import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../widgets/auth_layout.dart';
import '../widgets/common.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _u = TextEditingController();
  final _p = TextEditingController();
  bool _hide = true, _remember = false;
  String? _err;

  Future<void> _submit() async {
    final err = await context.read<AppState>().login(_u.text.trim(), _p.text);
    if (mounted) setState(() => _err = err);
  }

  @override
  void dispose() {
    _u.dispose();
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      icon: Icons.water_drop_outlined,
      heading: 'Fudtry Laundry Management',
      sub: 'Pantau pesanan, transaksi, dan aktivitas laundry dengan lebih mudah.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Masuk ke Fudtry', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Silakan login untuk melanjutkan', style: TextStyle(color: C.muted)),
        const SizedBox(height: 28),
        AppField(label: 'Email atau Username', controller: _u, hint: 'Masukkan email atau username', icon: Icons.mail_outline),
        const SizedBox(height: 18),
        AppField(
          label: 'Password', controller: _p, hint: 'Masukkan password', icon: Icons.lock_outline, obscure: _hide,
          suffix: IconButton(onPressed: () => setState(() => _hide = !_hide), icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20)),
          onChanged: (_) {},
        ),
        const SizedBox(height: 8),
        Row(children: [
          Checkbox(value: _remember, onChanged: (v) => setState(() => _remember = v ?? false)),
          const Text('Ingat saya', style: TextStyle(fontSize: 13)),
        ]),
        if (_err != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_err!, style: const TextStyle(color: C.red, fontSize: 13))),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _submit, child: const Text('Masuk'))),
        const SizedBox(height: 16),
        Center(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Text('Karyawan baru? ', style: TextStyle(fontSize: 13, color: C.muted)),
            InkWell(onTap: () => context.go('/register'), child: const Text('Daftar di sini', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF2563EB)))),
          ]),
        ),
        const SizedBox(height: 14),
        const Center(child: Text('Akun demo: admin / password', style: TextStyle(fontSize: 11, color: C.muted))),
      ]),
    );
  }
}
