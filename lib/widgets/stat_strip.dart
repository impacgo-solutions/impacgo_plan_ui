import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import 'section_card.dart';
import 'stat_card.dart' show StatTone;

/// One metric in a [StatStrip] (same fields as a StatCard).
class StatStripItem {
  const StatStripItem({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.value,
    required this.label,
    this.trend,
    this.tone = StatTone.neutral,
    this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String value;
  final String label;
  final String? trend;
  final StatTone tone;
  final VoidCallback? onTap;
}

/// Several headline figures in ONE compact card, separated by hairlines --
/// for pages where a row of tall stat cards would push the actual list
/// below the fold. Wraps to 3 / 2 per row on narrower screens.
class StatStrip extends StatelessWidget {
  const StatStrip({super.key, required this.items});

  final List<StatStripItem> items;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: LayoutBuilder(
        builder: (context, c) {
          // Phones: one row that scrolls sideways (never stacks 3 rows deep).
          if (c.maxWidth <= 640 && items.length > 2) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < items.length; i++)
                      SizedBox(width: 156, child: _Metric(item: items[i], leftBorder: i > 0, topBorder: false)),
                  ],
                ),
              ),
            );
          }
          final n = items.length;
          final cols = c.maxWidth > 1100 ? n.clamp(1, 6) : (n <= 4 ? n : 3);
          final w = c.maxWidth / cols;
          return Wrap(
            children: [
              for (var i = 0; i < items.length; i++)
                SizedBox(
                  width: w,
                  child: _Metric(
                    item: items[i],
                    leftBorder: i % cols != 0,
                    topBorder: i >= cols,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Metric extends StatefulWidget {
  const _Metric({required this.item, required this.leftBorder, required this.topBorder});
  final StatStripItem item;
  final bool leftBorder;
  final bool topBorder;

  @override
  State<_Metric> createState() => _MetricState();
}

class _MetricState extends State<_Metric> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final (fg, bg) = switch (it.tone) {
      StatTone.good => (AppColors.green, AppColors.greenBg),
      StatTone.warning => (AppColors.amber, AppColors.amberBg),
      StatTone.bad => (AppColors.red, AppColors.redBg),
      StatTone.neutral => (AppColors.textFaint, null),
    };
    final body = AnimatedContainer(
      duration: AppColors.anim(AppTheme.hoverDuration),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: _hover && it.onTap != null ? AppTheme.hoverTint : Colors.transparent,
        border: Border(
          left: widget.leftBorder ? BorderSide(color: AppColors.border) : BorderSide.none,
          top: widget.topBorder ? BorderSide(color: AppColors.border) : BorderSide.none,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: it.iconBg, borderRadius: BorderRadius.circular(8)),
                child: Icon(it.icon, size: 14, color: it.iconFg),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  it.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.textSoft),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              it.value,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: AppColors.text),
            ),
          ),
          if (it.trend != null) ...[
            const SizedBox(height: 4),
            bg == null
                ? Text(
                    it.trend!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: fg),
                  )
                : Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
                    child: Text(
                      it.trend!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
                    ),
                  ),
          ],
        ],
      ),
    );
    if (it.onTap == null) return body;
    return Semantics(
      button: true,
      label: 'View ${it.label}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: it.onTap, child: body),
      ),
    );
  }
}
