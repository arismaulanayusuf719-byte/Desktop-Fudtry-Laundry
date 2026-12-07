import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'date_time_pill.dart';
import 'notif_bell.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.light = false});
  final bool light;
  @override
  Widget build(BuildContext context) {
    final fg = light ? Colors.white : C.navy;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 46, height: 46,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12), // ubah angka ini untuk atur kebulatan sudut
          color: light ? Colors.white : Colors.transparent,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
        ),
      ),
      const SizedBox(width: 12),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Fudtry', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: fg)),
        Text('LAUNDRY', style: TextStyle(fontSize: 11, letterSpacing: 2, color: light ? Colors.white70 : C.muted)),
      ]),
    ]);
  }
}

class CardBox extends StatelessWidget {
  const CardBox({super.key, required this.child, this.padding = const EdgeInsets.all(24)});
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.border),
        ),
        child: child,
      );
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.bg, required this.fg, required this.label});
  factory StatusChip.of(Status s, {String? label}) =>
      StatusChip(bg: s.bg, fg: s.fg, label: label ?? s.label);
  final Color bg, fg;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

class AppField extends StatelessWidget {
  const AppField({
    super.key, required this.label, this.controller, this.hint, this.obscure = false,
    this.keyboard, this.icon, this.suffix, this.onChanged, this.maxLines = 1,
  });
  final String label;
  final TextEditingController? controller;
  final String? hint;
  final bool obscure;
  final TextInputType? keyboard;
  final IconData? icon;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboard,
            maxLines: obscure ? 1 : maxLines,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: icon == null ? null : Icon(icon, size: 20, color: C.muted),
              suffixIcon: suffix,
            ),
          ),
        ],
      );
}

class FilterPill extends StatelessWidget {
  const FilterPill({super.key, required this.label, required this.count, required this.selected, required this.onTap});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? C.activeBg : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? C.navy : C.border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(fontSize: 13, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? C.navy : C.muted)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(color: const Color(0xFFF1F4F9), borderRadius: BorderRadius.circular(10)),
              child: Text('$count', style: const TextStyle(fontSize: 11, color: C.muted)),
            ),
          ]),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, this.number, required this.title, required this.subtitle});
  final int? number;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Row(children: [
        if (number != null) ...[
          Container(
            width: 32, height: 32, alignment: Alignment.center,
            decoration: BoxDecoration(color: C.activeBg, borderRadius: BorderRadius.circular(8)),
            child: Text('$number', style: const TextStyle(fontWeight: FontWeight.w700, color: C.navy)),
          ),
          const SizedBox(width: 14),
        ],
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.navy)),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: C.muted)),
        ]),
      ]);
}

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.title, required this.value, required this.icon, this.caption});
  final String title, value;
  final String? caption;
  final IconData icon;
  @override
  Widget build(BuildContext context) => CardBox(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 13, color: C.muted)),
              const SizedBox(height: 8),
              Text(value, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              if (caption != null) ...[
                const SizedBox(height: 6),
                Text(caption!, style: const TextStyle(fontSize: 11, color: C.muted)),
              ],
            ]),
          ),
          CircleAvatar(radius: 24, backgroundColor: C.activeBg, child: Icon(icon, color: C.navy)),
        ]),
      );
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key});
  final String name;
  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: 18,
        backgroundColor: C.activeBg,
        child: Text(initials(name), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.navy)),
      );
}

class TCol {
  const TCol(this.title, this.flex, {this.center = false});
  final String title;
  final int flex;
  final bool center;
}

class SimpleTable extends StatelessWidget {
  const SimpleTable({super.key, required this.cols, required this.rows});
  final List<TCol> cols;
  final List<List<Widget>> rows;
  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          color: const Color(0xFFFAFBFD),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(children: [
            for (final c in cols)
              Expanded(
                flex: c.flex,
                child: Align(
                  alignment: c.center ? Alignment.center : Alignment.centerLeft,
                  child: Text(c.title.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8, color: C.muted)),
                ),
              ),
          ]),
        ),
        if (rows.isEmpty)
          const Padding(padding: EdgeInsets.all(32), child: Text('Belum ada data.', style: TextStyle(color: C.muted))),
        for (final r in rows)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.border))),
            child: Row(children: [
              for (var i = 0; i < cols.length; i++)
                Expanded(
                  flex: cols[i].flex,
                  child: Align(alignment: cols[i].center ? Alignment.center : Alignment.centerLeft, child: r[i]),
                ),
            ]),
          ),
      ]);
}

class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key, required this.title, required this.subtitle, required this.child,
    this.actions = const [], this.orderBaru = true,
  });
  final String title, subtitle;
  final Widget child;
  final List<Widget> actions;
  final bool orderBaru;
  @override
  Widget build(BuildContext context) {
    final right = <Widget>[
    ...actions,
    const DateTimePill(),
    const NotifBell(),
    if (orderBaru)
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: C.pink),
        onPressed: () => context.go('/order-baru'),
        icon: const Icon(Icons.add, size: 20),
        label: const Text('Order Baru'),
      ),
  ];
    return Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
        decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: C.border))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: C.navy)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: C.muted)),
            ]),
          ),
          for (var i = 0; i < right.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            right[i],
          ],
        ]),
      ),
      Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(28), child: child)),
    ]);
  }
}

void toast(BuildContext c, String title, [String sub = 'Pembaruan berhasil disimpan.']) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    width: 360,
    backgroundColor: Colors.white,
    elevation: 6,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: C.border)),
    content: Row(children: [
      const CircleAvatar(radius: 16, backgroundColor: Color(0xFFDCFCE7), child: Icon(Icons.check, size: 18, color: C.green)),
      const SizedBox(width: 12),
      Expanded(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: C.text)),
          Text(sub, style: const TextStyle(fontSize: 12, color: C.muted)),
        ]),
      ),
    ]),
  ));
}

void errorToast(BuildContext c, String msg) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    width: 380,
    backgroundColor: C.red,
    content: Text(msg),
  ));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String confirm,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(radius: 32, backgroundColor: const Color(0xFFFEE2E2), child: Icon(icon, color: C.red, size: 28)),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal'))),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: C.red),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(confirm),
                ),
              ),
            ]),
          ]),
        ),
      ),
    ),
  );
  return r ?? false;
}
