import 'package:flutter/material.dart';
import '../core/api.dart';
import '../models/models.dart';

/// State aplikasi yang terhubung ke API Fudtry (MySQL laundrywashpoint).
/// Perubahan status/pembayaran dibuat optimistik: UI langsung berubah, lalu
/// disinkronkan ke server. Jika server menolak, data dimuat ulang dan pesan
/// error ditampilkan.
class AppState extends ChangeNotifier {
  final Api api = Api();

  Karyawan? user;
  bool get loggedIn => user != null;

  double biayaAntarJemput = 0;
  Map<String, Set<String>> hak = defaultHak();

  final List<Karyawan> karyawan = [];
  final List<Layanan> layanan = [];
  final List<Pesanan> orders = [];
  final List<LogAktivitas> log = [];

  // ---------- util ----------
  String _msg(Object e) => e is ApiException
      ? e.message
      : 'Tidak bisa terhubung ke server. Pastikan API berjalan.';

  void _fail(Object e) {
    if (e is ApiException && e.status == 401 && loggedIn) logout();
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        width: 440,
        backgroundColor: const Color(0xFFDC2626),
        content: Text(_msg(e)),
      ));
  }

  Map<String, Set<String>> _parseHak(dynamic m) => {
        for (final e in (m as Map<String, dynamic>).entries)
          e.key: {...(e.value as List).cast<String>()},
      };

  /// Jalankan panggilan ke server, lalu muat ulang data agar sama dengan database.
  Future<void> _act(Future<void> Function() call, {Future<void> Function()? reload}) async {
    try {
      await call();
    } catch (e) {
      _fail(e);
    }
    try {
      await (reload ?? _loadOrders)();
      if (boleh('Karyawan')) await _loadLog();
    } catch (_) {}
    notifyListeners();
  }

  // ---------- load data ----------
  Future<void> _loadOrders() async {
    try {
      final r = await api.get('/pesanan') as List;
      orders
        ..clear()
        ..addAll(r.map((e) => Pesanan.fromJson(e as Map<String, dynamic>)));
    } on ApiException catch (e) {
      if (e.status != 403) rethrow;
      orders.clear();
    }
  }

  Future<void> _loadLayanan() async {
    final r = await api.get('/layanan') as List;
    layanan
      ..clear()
      ..addAll(r.map((e) => Layanan.fromJson(e as Map<String, dynamic>)));
    final p = await api.get('/pengaturan') as Map<String, dynamic>;
    biayaAntarJemput = (p['biayaAntarJemput'] as num).toDouble();
  }

  Future<void> _loadKaryawan() async {
    final r = await api.get('/karyawan') as List;
    karyawan
      ..clear()
      ..addAll(r.map((e) => Karyawan.fromJson(e as Map<String, dynamic>)));
  }

  Future<void> _loadLog() async {
    final r = await api.get('/log') as List;
    log
      ..clear()
      ..addAll(r.map((e) => LogAktivitas(
            e['aksi'] as String,
            e['oleh'] as String,
            DateTime.parse(e['waktu'] as String).toLocal(),
          )));
  }

  Future<void> _loadAll() async {
    await _loadOrders();
    await _loadLayanan();
    if (boleh('Karyawan')) {
      await _loadKaryawan();
      await _loadLog();
    }
  }

  /// Tarik ulang semua data dari server (dipakai tombol refresh bila perlu).
  Future<void> refresh({bool silent = false}) async {
    if (!loggedIn) return;
    try {
      await _loadAll();
    } catch (e) {
      if (!silent) _fail(e);
    }
    notifyListeners();
  }

  // ---------- auth ----------
  Future<String?> login(String u, String p) async {
    if (u.isEmpty || p.isEmpty) return 'Email/username dan password wajib diisi';
    try {
      final r = await api.post('/auth/login', {'username': u, 'password': p}) as Map<String, dynamic>;
      api.token = r['token'] as String;
      hak = _parseHak(r['hakAkses']);
      biayaAntarJemput = (r['biayaAntarJemput'] as num).toDouble();
      user = Karyawan.fromJson(r['user'] as Map<String, dynamic>);
      await _loadAll();
      notifyListeners(); // router baru mengalihkan ke dashboard setelah data siap
      return null;
    } catch (e) {
      user = null;
      api.token = null;
      return _msg(e);
    }
  }

  void logout() {
    user = null;
    api.token = null;
    orders.clear();
    layanan.clear();
    karyawan.clear();
    log.clear();
    notifyListeners();
  }

  Future<String?> register({
    required String nama, required String hp, required String email,
    required String username, required String jabatan, required String password,
    required String konfirmasi, required String kode,
  }) async {
    if ([nama, hp, email, username, password, kode].any((e) => e.trim().isEmpty)) {
      return 'Semua kolom wajib diisi';
    }
    if (password.length < 8) return 'Password minimal 8 karakter';
    if (password != konfirmasi) return 'Konfirmasi password tidak sama';
    try {
      await api.post('/auth/register', {
        'nama': nama, 'hp': hp, 'email': email, 'username': username,
        'jabatan': jabatan, 'password': password, 'kode': kode,
      });
      return null;
    } catch (e) {
      return _msg(e);
    }
  }

  bool boleh(String menu) {
    final u = user;
    if (u == null) return false;
    if (menu == '*admin') return u.jabatan == 'Admin';
    return u.jabatan == 'Admin' || (hak[u.jabatan]?.contains(menu) ?? false);
  }

  // ---------- pesanan ----------
  Pesanan? byNo(String no) {
    for (final p in orders) {
      if (p.no == no) return p;
    }
    return null;
  }

  int? _idLayanan(String nama) {
    for (final l in layanan) {
      if (l.nama == nama) return l.id;
    }
    return null;
  }

  List<Map<String, dynamic>> _items(List<ItemOrder> items) => [
        for (final i in items)
          {'layananId': _idLayanan(i.layanan), 'varian': i.varian, 'jumlah': i.jumlah},
      ];

  /// Simpan pesanan baru. Nomor pesanan dibuat server. Mengembalikan pesanan tersimpan.
  Future<Pesanan?> addOrder(Pesanan p) async {
    try {
      final r = await api.post('/pesanan', {
        'pelanggan': p.pelanggan,
        'hp': p.hp,
        'alamat': p.alamat,
        'antarJemput': p.antarJemput,
        'catatan': p.catatan,
        'estimasiSelesai': p.estimasiSelesai?.toUtc().toIso8601String(),
        'items': _items(p.items),
      }) as Map<String, dynamic>;
      final created = Pesanan.fromJson(r);
      orders.insert(0, created);
      if (boleh('Karyawan')) await _loadLog();
      notifyListeners();
      return created;
    } catch (e) {
      _fail(e);
      return null;
    }
  }

  void advance(Pesanan p) {
    final n = nextOf(p);
    if (n == null) return;
    p.status = n;
    notifyListeners();
    _act(() => api.post('/pesanan/${p.no}/status', {'statusId': n.id}));
  }

  void simpanTimbang(Pesanan p, List<ItemOrder> items) {
    p.items = items;
    p.biayaAntarJemput = biayaAntarJemput;
    p.status = Status.menungguPembayaran;
    p.lunas = false;
    notifyListeners();
    _act(() => api.put('/pesanan/${p.no}/timbang', {'items': _items(items)}));
  }

  /// Catat pilihan metode bayar (sama seperti pelanggan di mobile).
  /// QRIS: langsung lunas. Tunai: belum lunas, uang dikonfirmasi saat Dalam Pengiriman.
  /// Setelah itu status otomatis menjadi Dicuci.
  void bayar(Pesanan p, String metode) {
    p.metode = metode;
    if (metode == 'QRIS') p.lunas = true;
    p.status = Status.dicuci;
    notifyListeners();
    _act(() => api.post('/pesanan/${p.no}/bayar', {'metode': metode}));
  }

  /// Uang tunai sudah diterima (hanya saat status Dalam Pengiriman).
  void konfirmasiTunai(Pesanan p) {
    p.lunas = true;
    notifyListeners();
    _act(() => api.post('/pesanan/${p.no}/konfirmasi-tunai'));
  }

  // ---------- layanan ----------
  Map<String, dynamic> _layananBody(String nama, String satuan, double reguler, double? express) => {
        'nama': nama,
        'satuan': satuan,
        'hargaReguler': reguler,
        'hargaExpress': express,
      };

  void tambahLayanan(Layanan l) {
    _act(() => api.post('/layanan', _layananBody(l.nama, l.satuan, l.hargaReguler, l.hargaExpress)),
        reload: _loadLayanan);
  }

  void updateLayanan(Layanan l, {required String nama, required String satuan, required double reguler, double? express}) {
    l.nama = nama;
    l.satuan = satuan;
    l.hargaReguler = reguler;
    l.hargaExpress = express;
    notifyListeners();
    _act(() => api.put('/layanan/${l.id}', _layananBody(nama, satuan, reguler, express)),
        reload: _loadLayanan);
  }

  void toggleLayanan(Layanan l) {
    l.aktif = !l.aktif;
    notifyListeners();
    _act(() => api.post('/layanan/${l.id}/toggle'), reload: _loadLayanan);
  }

  void setBiaya(double v) {
    biayaAntarJemput = v;
    notifyListeners();
    _act(() => api.put('/pengaturan', {'biayaAntarJemput': v}), reload: _loadLayanan);
  }

  // ---------- karyawan & hak akses ----------
  void setujui(Karyawan k) => _setStatus(k, StatusAkun.aktif);
  void nonaktifkan(Karyawan k) => _setStatus(k, StatusAkun.nonaktif);
  void aktifkan(Karyawan k) => _setStatus(k, StatusAkun.aktif);

  void _setStatus(Karyawan k, StatusAkun s) {
    k.status = s;
    notifyListeners();
    _act(() => api.patch('/karyawan/${k.id}', {'status': s.name}), reload: _loadKaryawan);
  }

  void tolak(Karyawan k) {
    karyawan.remove(k);
    notifyListeners();
    _act(() => api.delete('/karyawan/${k.id}'), reload: _loadKaryawan);
  }

  void ubahJabatan(Karyawan k, String j) {
    k.jabatan = j;
    notifyListeners();
    _act(() => api.patch('/karyawan/${k.id}', {'jabatan': j}), reload: _loadKaryawan);
  }

  void simpanHak(Map<String, Set<String>> draft) {
    hak = {for (final e in draft.entries) e.key: {...e.value}};
    notifyListeners();
    _act(
      () => api.put('/hak-akses', {
        for (final e in draft.entries)
          if (e.key != 'Admin') e.key: e.value.toList(),
      }),
      reload: () async {},
    );
  }
}
