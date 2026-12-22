import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/breakpoints.dart';
import '../responsive_grid.dart';

/// Ported from app.js `kv(pairs)` / `.kv-grid{grid-template-columns:repeat(3,1fr)}`
/// (collapses to 2 columns under 1000px, matching source's media query).
class KvGrid extends StatelessWidget {
  final List<(String, String)> pairs;
  const KvGrid({super.key, required this.pairs});

  @override
  Widget build(BuildContext context) {
    return ResponsiveGrid(
      columns: 3,
      collapsedColumns: 2,
      spacing: 16,
      collapseBreakpoint: kFormGridCollapse,
      children: pairs
          .map(
            (p) {
              // Readable label (12 medium, sentence case) over a 14 px value;
              // an empty value reads "Not set" instead of a bare dash.
              final empty = p.$2.trim().isEmpty || p.$2.trim() == '—' || p.$2.trim() == '-';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      p.$1,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textFaint),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      empty ? 'Not set' : p.$2,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: empty ? FontWeight.w400 : FontWeight.w500,
                        fontStyle: empty ? FontStyle.italic : FontStyle.normal,
                        color: empty ? AppColors.textFaint : AppColors.text,
                      ),
                    ),
                  ],
                ),
              );
            },
          )
          .toList(),
    );
  }
}
