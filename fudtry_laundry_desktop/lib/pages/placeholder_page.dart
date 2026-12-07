import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key, required this.title, required this.subtitle, required this.icon,
    required this.cardTitle, required this.cardText, this.actions = const [],
  });
  final String title, subtitle, cardTitle, cardText;
  final IconData icon;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => PageFrame(
        title: title,
        subtitle: subtitle,
        actions: actions,
        child: CardBox(
          padding: const EdgeInsets.symmetric(vertical: 120),
          child: SizedBox(
            width: double.infinity,
            child: Column(children: [
              Container(width: 66, height: 66, decoration: BoxDecoration(color: C.activeBg, borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: C.navy, size: 30)),
              const SizedBox(height: 16),
              Text(cardTitle, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 6),
              Text(cardText, style: const TextStyle(fontSize: 12, color: C.muted)),
            ]),
          ),
        ),
      );
}
