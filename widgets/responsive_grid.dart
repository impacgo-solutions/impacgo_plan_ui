import 'package:flutter/material.dart';

import '../core/theme/breakpoints.dart';
import 'stat_card.dart';

/// Ported from app.js `.grid.g-2/g-3/g-4/g-5/g-6` + the `@media (max-width:1200px)`
/// collapse rule (g-6/g-5 -> 3 cols, g-4 -> 2 cols under 1200px).
class ResponsiveGrid extends StatelessWidget {
  final int columns;
  final int? collapsedColumns;
  final List<Widget> children;
  final double spacing;
  final double collapseBreakpoint;

  /// Columns below [kPhoneBreakpoint]. Defaults to 1, except a grid made
  /// only of [StatCard]s, which shows 2 compact cards per row on phones
  /// (one huge card per row pushed all real content off-screen).
  final int? phoneColumns;

  const ResponsiveGrid({
    super.key,
    required this.columns,
    this.collapsedColumns,
    required this.children,
    this.spacing = 16,
    this.collapseBreakpoint = kGridCollapseWide,
    this.phoneColumns,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Hard floor at phone widths: force a single column regardless of
        // what the call site requested. Many grids across the app never
        // needed a `collapsedColumns` in the desktop-only source, so without
        // this floor a 2-3 column grid squeezes cells down to near-nothing
        // on a real phone and overflows every time.
        int cols;
        final phone = constraints.maxWidth < kPhoneBreakpoint;
        final gap = phone ? (spacing > 10 ? 10.0 : spacing) : spacing;
        if (phone) {
          cols = phoneColumns ??
              (children.length > 1 && children.every((c) => c is StatCard) ? 2 : 1);
        } else if (constraints.maxWidth < collapseBreakpoint) {
          cols = collapsedColumns ?? columns;
        } else {
          cols = columns;
        }
        cols = cols.clamp(1, children.isEmpty ? 1 : 999);
        final effectiveCols = cols < 1 ? 1 : cols;
        final itemWidth =
            (constraints.maxWidth - gap * (effectiveCols - 1)) /
            effectiveCols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: children
              .map((c) => c is ResponsiveGridRow
                  // Starts a new row and keeps its fields together, on the
                  // same column widths as the rest of the grid.
                  ? SizedBox(
                      width: constraints.maxWidth,
                      child: Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [for (final f in c.children) SizedBox(width: itemWidth, child: f)],
                      ),
                    )
                  : SizedBox(width: itemWidth, child: c))
              .toList(),
        );
      },
    );
  }
}


/// A [ResponsiveGrid] child that begins a new row and keeps [children]
/// side by side (in order, one grid column each) -- for fields that belong
/// together, e.g. Date of Joining -> Internship Period -> End Date. Outside a
/// ResponsiveGrid it simply lays them out in a Wrap.
class ResponsiveGridRow extends StatelessWidget {
  final List<Widget> children;
  const ResponsiveGridRow({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Wrap(spacing: 16, runSpacing: 16, children: children);
}
