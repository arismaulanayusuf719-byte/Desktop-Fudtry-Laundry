import 'package:flutter/material.dart';
import '../core/format.dart';

/// Sesuai tabel status_pesanan (id 1-10) + 11, 12 yang perlu ditambahkan
/// di database untuk alur walk-in (Disetrika, Siap Diambil).
enum Status {
  menungguDijemput(1, 'Menunggu Dijemput', Color(0xFFE9ECF1), Color(0xFF475569)),
  dijemput(2, 'Dijemput', Color(0xFFFEF3C7), Color(0xFF92400E)),
  diterimaLaundry(3, 'Diterima di Laundry', Color(0xFFE9ECF1), Color(0xFF334155)),
  menungguPembayaran(4, 'Menunggu Pembayaran', Color(0xFFDBEAFE), Color(0xFF1D4ED8)),
  dicuci(5, 'Dicuci', Color(0xFFDBEAFE), Color(0xFF1E40AF)),
  dikeringkan(6, 'Dikeringkan', Color(0xFFCFFAFE), Color(0xFF0E7490)),
  siapDikirim(7, 'Siap Dikirim', Color(0xFFFEF3C7), Color(0xFF92400E)),
  dalamPengiriman(8, 'Dalam Pengiriman', Color(0xFFF3E8FF), Color(0xFF7E22CE)),
  selesai(9, 'Selesai', Color(0xFFDCFCE7), Color(0xFF15803D)),
  dibatalkan(10, 'Dibatalkan', Color(0xFFFEE2E2), Color(0xFFB91C1C)),
  disetrika(11, 'Disetrika', Color(0xFFE0E7FF), Color(0xFF4338CA)),
  siapDiambil(12, 'Siap Diambil', Color(0xFFFCE7F3), Color(0xFFBE185D));

  const Status(this.id, this.label, this.bg, this.fg);
  final int id;
  final String label;
  final Color bg;
  final Color fg;

  static Status fromId(int id) =>
      values.firstWhere((s) => s.id == id, orElse: () => Status.diterimaLaundry);
}

class ItemOrder {
  ItemOrder({
    required this.layanan,
    this.varian = 'Reguler',
    required this.satuan,
    required this.jumlah,
    required this.harga,
  });
  String layanan;
  String varian;
  String satuan;
  double jumlah;
  double harga; // snapshot harga_satuan
  double get subtotal => jumlah * harga;
}

class Pesanan {
  Pesanan({
    required this.no,
    required this.pelanggan,
    required this.hp,
    this.alamat = '',
    required this.antarJemput,
    this.koli = 1,
    this.estimasiBerat = '',
    required this.status,
    required this.items,
    this.metode,
    this.lunas = false,
    this.biayaAntarJemput = 0,
    DateTime? tgl,
    this.catatan = '',
    this.estimasiSelesai,
  }) : tgl = tgl ?? DateTime.now();

  factory Pesanan.fromJson(Map<String, dynamic> j) => Pesanan(
        no: j['no'],
        pelanggan: j['pelanggan'],
        hp: j['hp'] ?? '',
        alamat: j['alamat'] ?? '',
        antarJemput: j['antarJemput'],
        koli: j['koli'] ?? 1,
        estimasiBerat: j['estimasiBerat'] ?? '',
        status: Status.fromId(j['statusId']),
        items: [
          for (final i in (j['items'] as List))
            ItemOrder(
              layanan: i['layanan'],
              varian: i['varian'],
              satuan: i['satuan'],
              jumlah: (i['jumlah'] as num).toDouble(),
              harga: (i['harga'] as num).toDouble(),
            ),
        ],
        metode: j['metode'],
        lunas: j['lunas'],
        biayaAntarJemput: (j['biayaAntarJemput'] as num).toDouble(),
        tgl: DateTime.parse(j['tgl']).toLocal(),
        catatan: j['catatan'] ?? '',
        estimasiSelesai: j['estimasiSelesai'] == null
            ? null
            : DateTime.parse(j['estimasiSelesai']).toLocal(),
      );

  final String no;
  final String pelanggan;
  final String hp;
  final String alamat;
  final bool antarJemput;
  final int koli;
  final String estimasiBerat;
  final DateTime tgl;
  final String catatan;
  DateTime? estimasiSelesai;
  Status status;
  List<ItemOrder> items;
  String? metode; // 'Tunai' | 'QRIS' | null
  bool lunas;
  double biayaAntarJemput;

  double get subtotal => items.fold(0.0, (s, i) => s + i.subtotal);
  double get total => subtotal + biayaAntarJemput;
  bool get perluSetrika =>
      items.any((i) => i.layanan.toLowerCase().contains('setrika'));
  String get layananRingkas => items.map((i) => i.layanan).join(', ');
  String get jumlahLabel =>
      items.map((i) => '${kg(i.jumlah)} ${i.satuan}').join(', ');
  String get statusLabel =>
      (!antarJemput && status == Status.diterimaLaundry) ? 'Diterima' : status.label;
}

/// Urutan status per jenis pesanan.
List<Status> alurOf(Pesanan p) => p.antarJemput
    ? const [
        Status.menungguDijemput, Status.dijemput, Status.diterimaLaundry,
        Status.menungguPembayaran, Status.dicuci, Status.dikeringkan,
        Status.siapDikirim, Status.dalamPengiriman, Status.selesai,
      ]
    : [
        Status.diterimaLaundry, Status.dicuci, Status.dikeringkan,
        if (p.perluSetrika) Status.disetrika,
        Status.siapDiambil, Status.selesai,
      ];

Status? nextOf(Pesanan p) {
  final a = alurOf(p);
  final i = a.indexOf(p.status);
  return (i < 0 || i >= a.length - 1) ? null : a[i + 1];
}

class Layanan {
  Layanan({
    this.id,
    required this.nama,
    required this.satuan,
    required this.hargaReguler,
    this.hargaExpress,
    this.estReguler = 48,
    this.estExpress = 24,
    this.aktif = true,
  });
  factory Layanan.fromJson(Map<String, dynamic> j) => Layanan(
        id: j['id'],
        nama: j['nama'],
        satuan: j['satuan'],
        hargaReguler: (j['hargaReguler'] as num).toDouble(),
        hargaExpress: (j['hargaExpress'] as num?)?.toDouble(),
        estReguler: j['estReguler'] ?? 48,
        estExpress: j['estExpress'] ?? 24,
        aktif: j['aktif'] ?? true,
      );

  int? id;
  String nama;
  String satuan; // kg | pcs | pasang
  double hargaReguler;
  double? hargaExpress;
  int estReguler;
  int estExpress;
  bool aktif;

    @override
  bool operator ==(Object other) =>
      other is Layanan && (id != null ? id == other.id : identical(this, other));

  @override
  int get hashCode => id ?? identityHashCode(this);

  bool get punyaVarian => hargaExpress != null;
  double harga(String varian) =>
      varian == 'Express' ? (hargaExpress ?? hargaReguler) : hargaReguler;
  int hari(String varian) =>
      ((varian == 'Express' ? estExpress : estReguler) / 24).ceil();
}

enum StatusAkun { menunggu, aktif, nonaktif }

class Karyawan {
  Karyawan({
    this.id,
    required this.nama,
    required this.email,
    required this.username,
    required this.hp,
    required this.jabatan,
    this.password = '',
    this.status = StatusAkun.menunggu,
  });

  factory Karyawan.fromJson(Map<String, dynamic> j) => Karyawan(
        id: j['id'],
        nama: j['nama'],
        email: j['email'] ?? '',
        username: j['username'],
        hp: j['hp'] ?? '',
        jabatan: j['jabatan'],
        status: StatusAkun.values.byName(j['status'] ?? 'aktif'),
      );

  int? id;
  String nama, email, username, hp, jabatan, password;
  StatusAkun status;
}

class LogAktivitas {
  LogAktivitas(this.aksi, this.oleh, this.waktu);
  final String aksi, oleh;
  final DateTime waktu;
}

const jabatanList = ['Admin', 'Kasir dan Operator Cuci'];

const menuAkses = [
  'Dashboard', 'Order Baru', 'Daftar Order', 'Antar Jemput', 'Pelanggan',
  'Laporan', 'Karyawan', 'Batalkan Order', 'Ubah Harga', 'Layanan & Harga',
];

Map<String, Set<String>> defaultHak() => {
      'Admin': {...menuAkses},
      'Kasir dan Operator Cuci': {'Dashboard', 'Order Baru', 'Daftar Order', 'Antar Jemput', 'Pelanggan'},
    };
