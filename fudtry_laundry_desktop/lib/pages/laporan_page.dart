import 'package:flutter/material.dart';
import '../core/api.dart';
import '../widgets/common.dart';
import 'halaman_data.dart';
import 'cetak_laporan.dart';



class LaporanPage extends StatelessWidget {
  const LaporanPage({super.key, required this.api});
  final Api api;

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'Laporan',
        subtitle: 'Lihat ringkasan performa usaha laundry.',
        actions: [TombolCetak(api: api)],
        child: DataLaporan(api: api),
        
      );
}