import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

/// The app's one segmented control (view switches such as Daily / Weekly /
/// Monthly, All / Mine): a light track with the selected option raised as
/// a white pill. 36 px tall; 150 ms transitions.
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({super.key, required this.options, required this.value, required this.onChanged, this.labelOf});

  final List<T> options;
  final T value;
  final ValueChanged<T> onChanged;
  final String Function(T)? labelOf;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.isDark ? AppColors.bg : const Color(0xFFEEF1F6),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Flexible: natural width when there is room, shrinking with an
          // ellipsis (never overflowing) when the parent is narrow.
          for (final o in options)
            Flexible(
              child: Semantics(
                button: true,
                selected: o == value,
                child: GestureDetector(
                  onTap: o == value ? null : () => onChanged(o),
                  child: MouseRegion(
                    cursor: o == value ? SystemMouseCursors.basic : SystemMouseCursors.click,
                    child: AnimatedContainer(
                      duration: AppColors.anim(AppTheme.hoverDuration),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: o == value ? AppColors.card : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: o == value && !AppColors.isDark
                            ? const [
                                BoxShadow(color: Color(0x14101828), blurRadius: 3, offset: Offset(0, 1)),
                                BoxShadow(color: Color(0x0A101828), blurRadius: 1),
                              ]
                            : null,
                      ),
                      // widthFactor 1: each option is as wide as its label (a
                      // Flexible would otherwise stretch it to fill the row).
                      child: Align(
                        widthFactor: 1,
                        child: Text(
                          labelOf?.call(o) ?? '$o',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: o == value ? FontWeight.w600 : FontWeight.w500,
                            color: o == value ? AppColors.text : AppColors.textSoft,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
