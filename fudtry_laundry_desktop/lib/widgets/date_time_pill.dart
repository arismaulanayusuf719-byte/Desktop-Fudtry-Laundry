import 'dart:async';
import 'package:flutter/material.dart';
import '../core/format.dart';
import '../core/theme.dart';

/// Kotak tanggal + jam yang berjalan (diperbarui tiap detik).
class DateTimePill extends StatefulWidget {
  const DateTimePill({super.key});
  @override
  State<DateTimePill> createState() => _DateTimePillState();
}

class _DateTimePillState extends State<DateTimePill> {
  DateTime _now = DateTime.now();
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detik = _now.second.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.border),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.calendar_today_outlined, size: 16, color: C.muted),
        const SizedBox(width: 8),
        Text(tanggal(_now), style: const TextStyle(fontSize: 13, color: C.muted)),
        Container(
          width: 1, height: 16,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: C.border,
        ),
        const Icon(Icons.access_time, size: 16, color: C.muted),
        const SizedBox(width: 6),
        SizedBox(
          width: 62,
          child: Text(
            '${jam(_now)}.$detik',
            style: const TextStyle(
              fontSize: 13, color: C.text, fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ]),
    );
  }
}
