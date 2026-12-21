import 'package:flutter/material.dart';

/// The one Impacgo HRMS logo mark, reused everywhere the app shows its own
/// branding (sidebar header, login screen) -- a single source image
/// (assets/images/logo_master.png, also the source for every web/PWA icon)
/// rendered at whatever size/corner radius the call site needs.
class AppLogo extends StatelessWidget {
  final double size;
  final double borderRadius;

  const AppLogo({super.key, required this.size, this.borderRadius = 9});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        'assets/images/logo_master.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}
