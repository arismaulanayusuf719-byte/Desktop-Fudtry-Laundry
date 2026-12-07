import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/api.dart';
import 'halaman_data.dart';

const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
];
const _jenis = ['Harian', 'Mingguan', 'Bulanan', 'Tahunan', 'Kustom'];

String _dua(int n) => n.toString().padLeft(2, '0');
String _tgl(DateTime d) => '${_dua(d.day)}-${_dua(d.month)}-${d.year}';
String _jam(DateTime d) => '${_dua(d.hour)}:${_dua(d.minute)}';
String _param(DateTime d) => '${d.year}-${_dua(d.month)}-${_dua(d.day)} ${_jam(d)}';

class TombolCetak extends StatelessWidget {
  const TombolCetak({super.key, required this.api});
  final Api api;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFEC4899),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
        label: const Text('Cetak Laporan'),
        onPressed: () => showDialog(context: context, builder: (_) => _DialogPeriode(api: api)),
      );
}

class _DialogPeriode extends StatefulWidget {
  const _DialogPeriode({required this.api});
  final Api api;

  @override
  State<_DialogPeriode> createState() => _DialogPeriodeState();
}

class _DialogPeriodeState extends State<_DialogPeriode> {
  String jenis = 'Harian';
  DateTime acuan = DateTime.now();
  late DateTime awal = DateTime(acuan.year, acuan.month, acuan.day);
  late DateTime akhir = DateTime(acuan.year, acuan.month, acuan.day, 23, 59);
  bool proses = false;
  String? pesan;

  DateTime get dari {
    switch (jenis) {
      case 'Harian':
        return DateTime(acuan.year, acuan.month, acuan.day);
      case 'Mingguan': // Senin
        return DateTime(acuan.year, acuan.month, acuan.day - (acuan.weekday - 1));
      case 'Bulanan':
        return DateTime(acuan.year, acuan.month, 1);
      case 'Tahunan':
        return DateTime(acuan.year, 1, 1);
      default:
        return awal;
    }
  }

  DateTime get sampai {
    switch (jenis) {
      case 'Harian':
        return DateTime(acuan.year, acuan.month, acuan.day, 23, 59);
      case 'Mingguan': // Minggu
        return DateTime(dari.year, dari.month, dari.day + 6, 23, 59);
      case 'Bulanan':
        return DateTime(acuan.year, acuan.month + 1, 0, 23, 59);
      case 'Tahunan':
        return DateTime(acuan.year, 12, 31, 23, 59);
      default:
        return akhir;
    }
  }

  Future<void> _pilihTanggal(DateTime nilai, ValueChanged<DateTime> simpan) async {
    final d = await showDatePicker(
        context: context, initialDate: nilai, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (d != null && mounted) {
      setState(() => simpan(DateTime(d.year, d.month, d.day, nilai.hour, nilai.minute)));
    }
  }

  Future<void> _pilihJam(DateTime nilai, ValueChanged<DateTime> simpan) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(nilai),
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t != null && mounted) {
      setState(() => simpan(DateTime(nilai.year, nilai.month, nilai.day, t.hour, t.minute)));
    }
  }

  Widget _tombolTanggal(DateTime nilai, ValueChanged<DateTime> simpan) => OutlinedButton.icon(
        onPressed: () => _pilihTanggal(nilai, simpan),
        icon: const Icon(Icons.calendar_today, size: 16),
        label: Text(_tgl(nilai)),
      );

  Widget _baris(String label, DateTime nilai, ValueChanged<DateTime> simpan) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          SizedBox(width: 70, child: Text(label)),
          _tombolTanggal(nilai, simpan),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => _pilihJam(nilai, simpan),
            icon: const Icon(Icons.access_time, size: 16),
            label: Text(_jam(nilai)),
          ),
        ]),
      );

  Widget _pilihanTahun() => DropdownButton<int>(
        value: acuan.year,
        items: [
          for (var t = 2020; t <= DateTime.now().year + 1; t++)
            DropdownMenuItem(value: t, child: Text('$t')),
        ],
        onChanged: (t) => setState(() => acuan = DateTime(t!, acuan.month, 1)),
      );

  Widget _input() {
    switch (jenis) {
      case 'Harian':
        return _tombolTanggal(acuan, (v) => acuan = v);
      case 'Mingguan':
        return Column(children: [
          const Text('Pilih satu tanggal di minggu yang diinginkan'),
          const SizedBox(height: 8),
          _tombolTanggal(acuan, (v) => acuan = v),
        ]);
      case 'Bulanan':
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          DropdownButton<int>(
            value: acuan.month,
            items: [
              for (var i = 1; i <= 12; i++)
                DropdownMenuItem(value: i, child: Text(_bulan[i - 1])),
            ],
            onChanged: (m) => setState(() => acuan = DateTime(acuan.year, m!, 1)),
          ),
          const SizedBox(width: 16),
          _pilihanTahun(),
        ]);
      case 'Tahunan':
        return _pilihanTahun();
      default:
        return Column(children: [
          _baris('Dari', awal, (v) => awal = v),
          _baris('Sampai', akhir, (v) => akhir = v),
        ]);
    }
  }

  Future<void> _cetak() async {
    if (sampai.isBefore(dari)) {
      setState(() => pesan = 'Waktu akhir harus setelah waktu awal');
      return;
    }
    setState(() {
      proses = true;
      pesan = null;
    });
    try {
      final q = 'dari=${Uri.encodeQueryComponent(_param(dari))}'
          '&sampai=${Uri.encodeQueryComponent(_param(sampai))}';
      final data = await widget.api.get('/laporan/detail?$q') as List;
      if (data.isEmpty) {
        if (mounted) {
          setState(() {
            proses = false;
            pesan = 'Tidak ada pesanan pada periode ini';
          });
        }
        return;
      }
      await Printing.sharePdf(
        bytes: await _buatPdf(data),
        filename: 'laporan_${jenis.toLowerCase()}_${_tgl(dari)}_sd_${_tgl(sampai)}.pdf',
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          proses = false;
          pesan = 'Gagal membuat PDF: $e';
        });
      }
    }
  }

  Future<Uint8List> _buatPdf(List data) {
    final doc = pw.Document();
    final kini = DateTime.now();
    num total = 0, lunas = 0;
    for (final r in data) {
      total += r['total'] as num;
      if (r['bayar'] == 'lunas') lunas += r['total'] as num;
    }

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      maxPages: 1000,
      footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Halaman ${c.pageNumber} dari ${c.pagesCount}',
            style: const pw.TextStyle(fontSize: 9)),
      ),
      build: (_) => [
        pw.Text('Fudtry Laundry - Laporan $jenis',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.Text('Periode: ${_tgl(dari)} ${_jam(dari)} s.d. ${_tgl(sampai)} ${_jam(sampai)}'),
        pw.Text('Dicetak: ${_tgl(kini)} ${_jam(kini)}'),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: ['No. Order', 'Tanggal & Jam', 'Pelanggan', 'Status', 'Bayar', 'Total'],
          data: [
            for (final r in data)
              [
                '${r['no']}', '${r['waktu']}', '${r['pelanggan']}',
                '${r['status']}', '${r['bayar']}', rupiah(r['total'] as num),
              ],
          ],
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          cellStyle: const pw.TextStyle(fontSize: 10),
          cellAlignments: {5: pw.Alignment.centerRight},
        ),
        pw.SizedBox(height: 12),
        pw.Text('Jumlah pesanan: ${data.length}'),
        pw.Text('Total tagihan: ${rupiah(total)}'),
        pw.Text('Sudah lunas: ${rupiah(lunas)}'),
        pw.Text('Belum lunas: ${rupiah(total - lunas)}'),
      ],
    ));
    return doc.save();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Pilih Periode Laporan'),
        content: SizedBox(
          width: 440,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final j in _jenis)
                ChoiceChip(
                  label: Text(j),
                  selected: jenis == j,
                  onSelected: (_) => setState(() {
                    jenis = j;
                    pesan = null;
                  }),
                ),
            ]),
            const SizedBox(height: 16),
            _input(),
            const SizedBox(height: 16),
            Text('${_tgl(dari)} ${_jam(dari)}  s.d.  ${_tgl(sampai)} ${_jam(sampai)}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (pesan != null) Text(pesan!, style: const TextStyle(color: Colors.red)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
            onPressed: proses ? null : _cetak,
            child: Text(proses ? 'Memproses...' : 'Unduh PDF'),
          ),
        ],
      );
}