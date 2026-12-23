import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';

/// Top-left "back" affordance of every detail screen, as in HRMS: a square
/// back button and the breadcrumb. Esc also goes back.
class BackNavBar extends StatelessWidget {
  final String? breadcrumb;

  /// Defaults to popping the current route.
  final VoidCallback? onBack;

  const BackNavBar({super.key, this.breadcrumb, this.onBack});

  @override
  Widget build(BuildContext context) {
    final back = onBack ?? () => Navigator.of(context).maybePop();
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): back},
      child: Focus(
        autofocus: true,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              AppBackButton(onPressed: back),
              if (breadcrumb != null) ...[
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    breadcrumb!,
                    key: const Key('record-path'),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.textFaint),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 34px square outlined back button with hover / pressed feedback.
class AppBackButton extends StatefulWidget {
  final VoidCallback onPressed;
  final String tooltip;

  const AppBackButton({super.key, required this.onPressed, this.tooltip = 'Back (Esc)'});

  @override
  State<AppBackButton> createState() => _AppBackButtonState();
}

class _AppBackButtonState extends State<AppBackButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: _hovered ? AppColors.blue50 : AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: _hovered ? AppColors.blue500 : AppColors.border),
          ),
          child: InkWell(
            key: const Key('record-back'),
            borderRadius: BorderRadius.circular(10),
            onTap: widget.onPressed,
            child: SizedBox(
              width: 34,
              height: 34,
              child: Icon(Icons.arrow_back_rounded, size: 18, color: _hovered ? AppColors.blue600 : AppColors.text),
            ),
          ),
        ),
      ),
    );
  }
}

