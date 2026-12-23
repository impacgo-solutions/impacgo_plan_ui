import 'package:flutter/material.dart';

/// Ported from app.js `.two-col{grid-template-columns:1.6fr 1fr}` +
/// `@media(max-width:1100px){.two-col{grid-template-columns:1fr}}`.
class TwoColLayout extends StatelessWidget {
  final Widget left;
  final Widget right;
  const TwoColLayout({super.key, required this.left, required this.right});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 1100) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [left, const SizedBox(height: 16), right],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 16, child: left),
            const SizedBox(width: 18),
            Expanded(flex: 10, child: right),
          ],
        );
      },
    );
  }
}
