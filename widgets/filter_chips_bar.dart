import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// One active filter, shown as a removable chip — e.g. "Department: SaaS
/// Products" with an "x" that resets just that filter back to its default.
class ActiveFilter {
  final String label;
  final VoidCallback onClear;
  const ActiveFilter({required this.label, required this.onClear});
}

/// Shows the filters currently narrowing a list (search excluded — that has
/// its own inline clear "×") as removable chips, plus a "Clear all" action
/// once more than one is active. Renders nothing when no filter is active,
/// so it never adds empty space to a toolbar with all filters at "All ...".
class FilterChipsBar extends StatelessWidget {
  final List<ActiveFilter> filters;
  final VoidCallback? onClearAll;

  const FilterChipsBar({super.key, required this.filters, this.onClearAll});

  @override
  Widget build(BuildContext context) {
    if (filters.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final f in filters)
            Container(
              padding: const EdgeInsets.only(left: 10, right: 4, top: 4, bottom: 4),
              decoration: BoxDecoration(
                color: AppColors.blue50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.blue100),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    f.label,
                    style: TextStyle(fontSize: 11.5, color: AppColors.blue600, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 2),
                  InkWell(
                    onTap: f.onClear,
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Icon(Icons.close, size: 13, color: AppColors.blue600),
                    ),
                  ),
                ],
              ),
            ),
          if (filters.length > 1 && onClearAll != null)
            InkWell(
              onTap: onClearAll,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Text(
                  'Clear all',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textFaint,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
