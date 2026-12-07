import 'package:flutter/material.dart';
import 'common.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key, required this.icon, required this.heading, required this.sub,
    required this.child, this.cardWidth = 460,
  });
  final IconData icon;
  final String heading, sub;
  final Widget child;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width > 900;
    return Scaffold(
      body: Row(children: [
        if (wide)
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(48),
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1B3668), Color(0xFF2563EB)]),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const BrandLogo(light: true),
                const Spacer(),
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                  child: Icon(icon, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 28),
                Text(heading, style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w800, height: 1.15)),
                const SizedBox(height: 16),
                Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 16, fontStyle: FontStyle.italic)),
                const Spacer(),
              ]),
            ),
          ),
        Expanded(
          child: Container(
            color: const Color(0xFFF8FAFF),
            alignment: Alignment.center,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: cardWidth),
                child: Container(
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [BoxShadow(color: Color(0x14102A56), blurRadius: 40, offset: Offset(0, 16))],
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
