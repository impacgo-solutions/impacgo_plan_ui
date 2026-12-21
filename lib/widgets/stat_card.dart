import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/breakpoints.dart';
import 'section_card.dart';

/// Meaning of a stat card's trend chip -- its colour follows the meaning,
/// never the direction: green good, amber needs attention, red a problem,
/// grey neutral / zero / informational.
enum StatTone { good, warning, bad, neutral }

/// Ported from app.js stat-card markup (used on Dashboard, Attendance Reports,
/// Payroll, Leave "Apply Leave" balances, etc).
///
/// Compact (~88 px): icon + label on one row, the figure below with an
/// optional trend chip beside it. Clickable cards lift on hover.
class StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String value;
  final String label;
  final String? trend;

  /// Legacy: true = good (green), false = problem (red). Prefer [tone].
  final bool trendUp;

  /// Colour of the trend chip; overrides [trendUp] when set.
  final StatTone? tone;

  /// Drill-down to the records behind this figure (see routing/nav_intent
  /// `drillDown`). Null = not clickable (no destination / no access).
  final VoidCallback? onTap;

  const StatCard({
    super.key,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.value,
    required this.label,
    this.trend,
    this.trendUp = true,
    this.tone,
    this.onTap,
  });

  StatTone get _tone => tone ?? (trendUp ? StatTone.good : StatTone.bad);

  @override
  Widget build(BuildContext context) {
    // Phones show two cards per row (ResponsiveGrid), so everything is a
    // notch tighter there.
    final compact = context.isPhone;
    final (chipFg, chipBg) = switch (_tone) {
      StatTone.good => (AppColors.green, AppColors.greenBg),
      StatTone.warning => (AppColors.amber, AppColors.amberBg),
      StatTone.bad => (AppColors.red, AppColors.redBg),
      StatTone.neutral => (AppColors.textSoft, AppColors.bg),
    };

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: chipBg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        trend ?? '',
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: chipFg),
      ),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: compact ? 26 : 28,
              height: compact ? 26 : 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, size: compact ? 15 : 16, color: iconFg),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  height: 1.25,
                  fontSize: compact ? 12.5 : 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSoft,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 8 : 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Large values (e.g. ₹1,23,45,678) shrink to fit the card
            // instead of overflowing it.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: compact ? 20 : 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    height: 1.15,
                    color: AppColors.text,
                  ),
                ),
              ),
            ),
            if (trend != null && !compact) ...[
              const SizedBox(width: 8),
              Flexible(child: chip),
            ],
          ],
        ),
        // Phones (two cards per row): the chip gets its own line so it is
        // never cut off beside the figure.
        if (trend != null && compact) ...[
          const SizedBox(height: 6),
          chip,
        ],
      ],
    );

    return AppCard(
      onTap: onTap,
      semanticLabel: onTap == null ? null : 'View $label',
      padding: compact ? const EdgeInsets.fromLTRB(12, 12, 12, 12) : const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: content,
    );
  }
}
