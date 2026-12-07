import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'data/app_state.dart';
import 'pages/antar_jemput_page.dart';
import 'pages/daftar_order_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/detail_antar_jemput_page.dart';
import 'pages/hak_akses_page.dart';
import 'pages/karyawan_page.dart';
import 'pages/laporan_page.dart';
import 'pages/layanan_page.dart';
import 'pages/login_page.dart';
import 'pages/order_baru_page.dart';
import 'pages/pelanggan_page.dart';
import 'pages/register_page.dart';
import 'pages/timbang_page.dart';
import 'widgets/app_shell.dart';
import 'pages/rincian_pesanan_page.dart';

/// Peta route ke nama menu hak akses (route yang tidak diizinkan dialihkan).
String? _menuOf(String loc) {
  if (loc.startsWith('/dashboard')) return 'Dashboard';
  if (loc.startsWith('/order-baru')) return 'Order Baru';
  if (loc.startsWith('/orders')) return 'Daftar Order';
  if (loc.startsWith('/antar-jemput')) return 'Antar Jemput';
  if (loc.startsWith('/pelanggan')) return 'Pelanggan';
  if (loc.startsWith('/laporan')) return 'Laporan';
  if (loc.startsWith('/karyawan')) return 'Karyawan';
  if (loc.startsWith('/hak-akses')) return '*admin';
  if (loc.startsWith('/layanan')) return 'Layanan & Harga';
  return null;
}

GoRouter buildRouter(AppState s) => GoRouter(
      initialLocation: '/login',
      refreshListenable: s,
      redirect: (context, state) {
        final loc = state.matchedLocation;
        final publik = loc == '/login' || loc == '/register';
        if (!s.loggedIn) return publik ? null : '/login';
        if (publik) return '/dashboard';
        final m = _menuOf(loc);
        if (m != null && !s.boleh(m)) {
          // arahkan ke menu pertama yang diizinkan
          for (final k in ['/dashboard', '/orders', '/antar-jemput']) {
            if (s.boleh(_menuOf(k)!)) return k;
          }
        }
        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
        GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
        ShellRoute(
          builder: (_, state, child) => AppShell(location: state.matchedLocation, child: child),
          routes: [
            GoRoute(path: '/dashboard', builder: (_, __) => const DashboardPage()),
            GoRoute(path: '/order-baru', builder: (_, __) => const OrderBaruPage()),
            GoRoute(path: '/orders', builder: (_, __) => const DaftarOrderPage()),
            GoRoute(
              path: '/antar-jemput',
              builder: (_, __) => const AntarJemputPage(),
              routes: [
                GoRoute(
                  path: ':no',
                  builder: (_, st) => DetailAntarJemputPage(no: st.pathParameters['no']!),
                  routes: [
                    GoRoute(path: 'timbang', builder: (_, st) => TimbangPage(no: st.pathParameters['no']!)),
                  ],
                ),
              ],
            ),
            GoRoute(path: '/pelanggan', builder: (_, __) => PelangganPage(api: s.api)),
            GoRoute(path: '/laporan', builder: (_, __) => LaporanPage(api: s.api)),
            GoRoute(path: '/karyawan', builder: (_, __) => const KaryawanPage()),
            GoRoute(path: '/hak-akses', builder: (_, __) => const HakAksesPage()),
            GoRoute(path: '/layanan', builder: (_, __) => const LayananPage()),
            GoRoute(
                    path: '/rincian/:no',
                    builder: (_, st) => RincianPesananPage(no: st.pathParameters['no']!),
                  ),
          ],
        ),
      ],
    );