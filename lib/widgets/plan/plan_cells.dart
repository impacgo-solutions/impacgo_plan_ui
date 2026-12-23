import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/plan_core.dart';
import 'plan_badge.dart';

/// A thin progress bar + value (utilisation, completion, accuracy).
class PlanMeter extends StatelessWidget {
  final double pct; // 0..100+
  final String? label;
  final double width;

  /// True for scores where more is better (accuracy, on-time delivery, service
  /// level); false for load, where a high value is the warning.
  final bool higherIsBetter;

  /// Lets the bar shrink where the space is narrower than [width].
  final bool shrink;
  const PlanMeter(this.pct, {super.key, this.label, this.width = 96, this.higherIsBetter = false, this.shrink = false});

  @override
  Widget build(BuildContext context) {
    final p = pct.clamp(0, 100) / 100;
    final color = higherIsBetter
        ? (pct >= 90 ? AppColors.green : (pct >= 80 ? AppColors.amber : AppColors.red))
        : (pct > 100 ? AppColors.red : (pct >= 90 ? AppColors.amber : AppColors.green));
    final bar = SizedBox(
      width: width,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: p.toDouble(),
          minHeight: 6,
          backgroundColor: AppColors.border,
          valueColor: AlwaysStoppedAnimation(color),
        ),
      ),
    );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (shrink) Flexible(child: bar) else bar,
      const SizedBox(width: 8),
      Text(label ?? '${pct.round()}%',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.text)),
    ]);
  }
}

/// Progress fields that are scores (high is good), as opposed to load (high is a warning).
const _scoreKeys = {'accuracy', 'accuracyPct', 'onTimePct', 'serviceLevel'};

/// The widget shown for [f] of record [r] in a table cell or detail grid.
Widget fieldCell(FieldDef f, Rec r, {bool detail = false}) {
  final v = f.valueOf(r);
  final empty = v == null || (v is String && v.isEmpty);
  if (empty) return Text('—', style: TextStyle(color: AppColors.textFaint));
  switch (f.type) {
    case FT.badge:
      return Align(alignment: Alignment.centerLeft, child: PlanBadge('$v'));
    case FT.progress:
      return PlanMeter(dblOf(v), width: detail ? 140 : 80, shrink: detail, higherIsBetter: _scoreKeys.contains(f.key));
    case FT.select:
      final t = f.optionLabel?.call('$v') ?? '$v';
      return _two(f, r, t, detail);
    case FT.money:
    case FT.number:
    case FT.decimal:
    case FT.percent:
    case FT.date:
      return Text(f.text(r), style: const TextStyle(fontWeight: FontWeight.w500));
    default:
      return _two(f, r, f.text(r), detail);
  }
}

/// Longest a text column gets in a table before it wraps to a second line, so
/// one long sentence cannot push the other columns off the screen.
const _maxTextCell = 250.0;

Widget _two(FieldDef f, Rec r, String t, bool detail) {
  final sub = f.subKey == null ? null : r[f.subKey];
  final text = Text(
    t,
    style: TextStyle(fontWeight: f.strong ? FontWeight.w600 : FontWeight.w500),
    softWrap: true,
    maxLines: detail ? null : 2,
    overflow: detail ? null : TextOverflow.ellipsis,
  );
  // The record dialog (row tap) shows the full text.
  final main = detail ? text : ConstrainedBox(constraints: const BoxConstraints(maxWidth: _maxTextCell), child: text);
  if (sub == null || '$sub'.isEmpty) return main;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      main,
      Text('$sub', style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
    ],
  );
}
