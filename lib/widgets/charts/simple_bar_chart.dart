import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Ported from app.js `barsSVG(values, labels)` — values are 0-100 percentages
/// of a fixed 150px-tall track, matching the source's `.bars{height:150px}`.
class SimpleBarChart extends StatelessWidget {
  final List<int> values;
  final List<String> labels;

  /// Drill-down on bar i (e.g. that day's attendance records); null = static.
  final void Function(int index)? onBarTap;

  /// Shown over faint placeholder bars when there is nothing to plot (no
  /// values, or every value is 0) -- instead of an empty card.
  final String emptyMessage;

  /// Print each bar's value above it (with [valueSuffix], e.g. "%").
  final bool showValues;
  final String valueSuffix;

  const SimpleBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.onBarTap,
    this.emptyMessage = 'No data for this period yet',
    this.showValues = false,
    this.valueSuffix = '',
  });

  Widget _empty() {
    const heights = [0.35, 0.55, 0.45, 0.7, 0.5, 0.3, 0.6];
    final faint = AppColors.isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFEDF1F8);
    return SizedBox(
      height: 170,
      child: Stack(
        children: [
          Positioned.fill(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final h in heights)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FractionallySizedBox(
                        heightFactor: h,
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          decoration: BoxDecoration(
                            color: faint,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6), bottom: Radius.circular(3)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.insights_rounded, size: 16, color: AppColors.textFaint),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      emptyMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.textSoft),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty || values.every((v) => v <= 0)) return _empty();
    // No fixed outer height: the bar track is a fixed 150px (matching source),
    // the label sizes to its own intrinsic height below it — avoids brittle
    // overflow at narrow widths where a label might need to wrap.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(min(values.length, labels.length), (i) {
        final bar = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showValues) ...[
                Text(
                  '${values[i]}$valueSuffix',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.text),
                ),
                const SizedBox(height: 4),
              ],
              SizedBox(
                height: 150,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    heightFactor: (values[i].clamp(0, 100)) / 100,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 30),
                      decoration: BoxDecoration(
                        color: AppColors.blue600,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(6),
                          topRight: Radius.circular(6),
                          bottomLeft: Radius.circular(3),
                          bottomRight: Radius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                labels[i],
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: AppColors.textFaint),
              ),
            ],
          ),
        );
        return Expanded(
          child: onBarTap == null
              ? bar
              : InkWell(
                  onTap: () => onBarTap!(i),
                  borderRadius: BorderRadius.circular(8),
                  child: bar,
                ),
        );
      }),
    );
  }
}
