import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../filter_chips_bar.dart';
import '../filter_dropdown.dart';
import '../search_field.dart';

/// A single controlled filter dropdown for [TableToolbar] — `value` and
/// `onChanged` are owned by the caller (usually a screen's State), so
/// picking an option actually re-filters the caller's list instead of just
/// changing what the dropdown displays. [options.first] is treated as the
/// filter's "off"/default state (e.g. "All Status") — [TableToolbar] shows
/// a removable chip whenever [value] differs from it.
class TableFilter {
  final String name;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  /// False when another control already shows this filter as a chip (e.g.
  /// a date shortcut whose dates appear in the [TableDateRange] chip).
  final bool showChip;
  const TableFilter({
    required this.name,
    required this.value,
    required this.options,
    required this.onChanged,
    this.showChip = true,
  });
}

/// Start Date / End Date boxes for [TableToolbar], styled like its date
/// display and fully caller-owned: the labels are already formatted, the
/// taps open the caller's pickers, and [chipLabel] (when non-null) shows a
/// removable chip that calls [onClear].
class TableDateRange {
  final String? startLabel;
  final String? endLabel;
  final VoidCallback onStartTap;
  final VoidCallback onEndTap;
  final String? chipLabel;
  final VoidCallback onClear;
  const TableDateRange({
    required this.startLabel,
    required this.endLabel,
    required this.onStartTap,
    required this.onEndTap,
    required this.chipLabel,
    required this.onClear,
  });
}

/// Ported from app.js `.table-toolbar` (search input + `<select>` filters).
/// Every field here is fully wired to caller-owned state: the search box
/// calls [onSearchChanged] on every keystroke and [filters] are controlled
/// dropdowns (value + onChanged supplied by the caller), so both actually
/// narrow down the table underneath. Built on [AppSearchField]/
/// [AppFilterDropdown] for real focus/hover feedback instead of static,
/// always-the-same-grey boxes.
class TableToolbar extends StatelessWidget {
  final String searchHint;
  final ValueChanged<String>? onSearchChanged;

  /// The search text to show initially (a search restored after a refresh).
  final String? searchInitialValue;
  final List<TableFilter> filters;
  final String?
  dateValue; // renders a read-only date-display field, e.g. "today's date"
  /// Optional Start Date / End Date pickers, shown before [filters].
  final TableDateRange? dateRange;

  const TableToolbar({
    super.key,
    this.searchHint = 'Search…',
    this.onSearchChanged,
    this.searchInitialValue,
    this.filters = const [],
    this.dateValue,
    this.dateRange,
  });

  static Widget _dateBox({
    Key? key,
    required String text,
    required bool placeholder,
    String? tooltip,
    VoidCallback? onTap,
  }) {
    final box = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 13,
            color: AppColors.textFaint,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: placeholder ? AppColors.textFaint : AppColors.textSoft,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return box;
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: box,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeFilters = filters.where((f) => f.showChip && f.value != f.options.first).toList();
    final range = dateRange;
    final rangeChip = range?.chipLabel;
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppSearchField(
                width: 220,
                hintText: searchHint,
                onChanged: onSearchChanged,
                initialValue: searchInitialValue,
              ),
              if (dateValue != null)
                _dateBox(text: dateValue!, placeholder: false),
              if (range != null) ...[
                _dateBox(
                  key: const ValueKey('table-start-date'),
                  text: range.startLabel ?? 'Start Date',
                  placeholder: range.startLabel == null,
                  tooltip: 'Start Date',
                  onTap: range.onStartTap,
                ),
                _dateBox(
                  key: const ValueKey('table-end-date'),
                  text: range.endLabel ?? 'End Date',
                  placeholder: range.endLabel == null,
                  tooltip: 'End Date',
                  onTap: range.onEndTap,
                ),
              ],
              for (final filter in filters)
                AppFilterDropdown<String>(
                  // HRMS wording: the filter's name sits in the box ("Status All").
                  label: filter.options.first.startsWith('All ') ? filter.name : null,
                  labelBuilder: (v) => v == filter.options.first && v.startsWith('All ') ? 'All' : v,
                  value: filter.value,
                  options: filter.options,
                  onChanged: filter.onChanged,
                ),
            ],
          ),
          FilterChipsBar(
            filters: [
              if (rangeChip != null)
                ActiveFilter(label: rangeChip, onClear: range!.onClear),
              for (final f in activeFilters)
                ActiveFilter(
                  label: '${f.name}: ${f.value}',
                  onClear: () => f.onChanged(f.options.first),
                ),
            ],
            onClearAll: () {
              if (rangeChip != null) range!.onClear();
              for (final f in activeFilters) {
                f.onChanged(f.options.first);
              }
            },
          ),
        ],
      ),
    );
  }
}
