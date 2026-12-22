import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Ported from app.js `.progress` / `.progress > span`.
class WmsProgressBar extends StatelessWidget {
  final double fraction; // 0..1
  final double width;
  final double height;

  const WmsProgressBar({
    super.key,
    required this.fraction,
    this.width = 100,
    this.height = 7,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LinearProgressIndicator(
          value: fraction.clamp(0, 1),
          backgroundColor: AppColors.bg,
          valueColor: const AlwaysStoppedAnimation(AppColors.blue600),
        ),
      ),
    );
  }
}
