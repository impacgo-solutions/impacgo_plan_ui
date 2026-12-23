import 'package:flutter/material.dart';

/// The row above a tab's list: filters / search on the left, the tab's
/// actions on the right, on one line. Phones stack the actions above the
/// filters.
class TabToolbar extends StatelessWidget {
  const TabToolbar({super.key, this.filters, this.actions = const []});

  final Widget? filters;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LayoutBuilder(
        builder: (context, c) {
          // Without the extra tap padding the buttons line up with the filters.
          final actionRow = Theme(
            data: Theme.of(context).copyWith(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, children: actions),
          );
          if (c.maxWidth < 640) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (actions.isNotEmpty) Align(alignment: Alignment.centerLeft, child: actionRow),
                if (actions.isNotEmpty && filters != null) const SizedBox(height: 12),
                ?filters,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: filters ?? const SizedBox.shrink()),
              if (actions.isNotEmpty) ...[const SizedBox(width: 16), actionRow],
            ],
          );
        },
      ),
    );
  }
}
