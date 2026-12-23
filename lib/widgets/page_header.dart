import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

/// The one page-header pattern: title (24 semibold), one-line description
/// (14), actions on the right. Phones stack the actions under the text.
///
/// Icon-only actions (refresh etc.) get a consistent 40 px outlined icon
/// button look with their tooltip, instead of a bare floating glyph.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  /// Outlined 40 px look for icon-only header actions.
  static Widget _iconActionTheme(Widget child) => Builder(
        builder: (context) => IconButtonTheme(
          data: IconButtonThemeData(
            style: IconButton.styleFrom(
              fixedSize: const Size(AppTheme.controlHeight, AppTheme.controlHeight),
              minimumSize: const Size(AppTheme.controlHeight, AppTheme.controlHeight),
              iconSize: 18,
              foregroundColor: AppColors.textSoft,
              backgroundColor: AppColors.card,
              hoverColor: AppTheme.hoverTint,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                side: BorderSide(color: AppColors.border),
              ),
            ),
          ),
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.space3),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < 640
            ? _stacked(constraints.maxWidth)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _titleBlock(24, 14)),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(width: AppTheme.space2),
                    // Only as wide as the buttons need, so the title and
                    // subtitle get the rest of the row.
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.5),
                      child: _iconActionTheme(
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: actions,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _titleBlock(double titleSize, double subtitleSize) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              height: 1.25,
              color: AppColors.text,
            ),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Text(
                  subtitle!,
                  // Phones (the 13 px stacked layout): at most two lines.
                  maxLines: subtitleSize < 14 ? 2 : null,
                  overflow: subtitleSize < 14 ? TextOverflow.ellipsis : null,
                  style: TextStyle(fontSize: subtitleSize, height: 1.45, color: AppColors.textSoft),
                ),
              ),
            ),
        ],
      );

  Widget _stacked(double width) {
    final iconActions = actions.whereType<IconButton>().toList();
    final buttons = actions.where((a) => a is! IconButton).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _titleBlock(20, 13)),
            if (iconActions.isNotEmpty)
              _iconActionTheme(Wrap(spacing: 8, children: iconActions)),
          ],
        ),
        if (buttons.isNotEmpty) ...[
          const SizedBox(height: 12),
          _iconActionTheme(Wrap(spacing: 8, runSpacing: 8, children: buttons)),
        ],
      ],
    );
  }
}
