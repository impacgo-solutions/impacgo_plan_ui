import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../horizontal_scroll_area.dart';

/// A small read-only grid for pivot-style views (time-phased plan, version
/// comparison). Fixed column widths, a horizontal scroll area for narrow
/// screens, ellipsis on long text: it never overflows.
class PlanGrid extends StatelessWidget {
  final List<String> columns;
  final List<List<Object?>> rows;
  final double firstWidth;
  final double colWidth;

  /// Colour for a body cell (row, column), or null for the default.
  final Color? Function(int row, int col)? cellColor;

  /// Rows drawn in bold (totals, headline lines).
  final Set<int> boldRows;
  const PlanGrid({
    super.key,
    required this.columns,
    required this.rows,
    this.firstWidth = 190,
    this.colWidth = 92,
    this.cellColor,
    this.boldRows = const {},
  });

  Widget _cell(Object? v, double w, {bool head = false, bool first = false, Color? color, bool bold = false}) {
    final text = v == null ? '—' : '$v';
    return Container(
      width: w,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      alignment: first ? Alignment.centerLeft : Alignment.centerRight,
      decoration: BoxDecoration(
        color: head ? AppColors.bg : null,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: head ? 12 : 12.5,
          fontWeight: head || bold || first ? FontWeight.w700 : FontWeight.w500,
          color: color ?? (head ? AppColors.textSoft : AppColors.text),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = firstWidth + colWidth * (columns.length - 1);
    return HorizontalScrollArea(
      child: SizedBox(
        width: width,
        child: Column(children: [
          Row(children: [
            for (var c = 0; c < columns.length; c++) _cell(columns[c], c == 0 ? firstWidth : colWidth, head: true, first: c == 0),
          ]),
          for (var r = 0; r < rows.length; r++)
            Row(children: [
              for (var c = 0; c < columns.length; c++)
                _cell(c < rows[r].length ? rows[r][c] : null, c == 0 ? firstWidth : colWidth,
                    first: c == 0, color: cellColor?.call(r, c), bold: boldRows.contains(r)),
            ]),
        ]),
      ),
    );
  }
}

/// Label / value pairs laid out in a wrapping grid (item card, summaries).
class KeyValueGrid extends StatelessWidget {
  final List<(String, String)> items;
  const KeyValueGrid({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 560 ? 3 : 2);
      final w = (c.maxWidth - 16 * (cols - 1)) / cols;
      return Wrap(spacing: 16, runSpacing: 14, children: [
        for (final (k, v) in items)
          SizedBox(
            width: w,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textFaint)),
              const SizedBox(height: 3),
              Text(v.isEmpty ? '—' : v, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            ]),
          ),
      ]);
    });
  }
}
