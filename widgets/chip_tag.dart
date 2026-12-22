import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Ported from app.js `.chip` — plain bordered pill, not Flutter's Chip (which
/// carries delete-icon/selection semantics the source doesn't have).
class ChipTag extends StatelessWidget {
  final String label;
  const ChipTag(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textSoft,
        ),
      ),
    );
  }
}
