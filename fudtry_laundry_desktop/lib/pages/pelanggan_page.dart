import 'package:flutter/material.dart';
import '../core/api.dart';
import '../widgets/common.dart';
import 'halaman_data.dart';

class PelangganPage extends StatelessWidget {
  const PelangganPage({super.key, required this.api});
  final Api api;

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'Pelanggan',
        subtitle: 'Daftar pelanggan laundry.',
        actions: const [],
        child: DataPelanggan(api: api),
      );
}