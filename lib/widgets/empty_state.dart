import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'illustration.dart';
import 'section_card.dart' show frameIfLoose;

/// Empty-state block: illustration, title, message, optional action -- the
/// order recommended by the illustration set's README (art centred above
/// the title, then the message, then one button).
///
/// - [illustration] picks the art explicitly; when null it is chosen from
///   the caption ([illustrationForText]), so callers passing only
///   [message] get fitting art with no changes.
/// - [showIllustration] false falls back to the small [icon] circle (for
///   dropdowns, pickers and other tight spots).
/// - [compact] uses a smaller drawing (dialogs, side panels, cards).
/// - Without a [title], the [message] itself is shown as the headline.
class EmptyState extends StatelessWidget {
  final String message;
  final IconData? icon;
  final String? title;
  final Widget? action;
  final HrmsIllustration? illustration;
  final bool showIllustration;
  final bool compact;

  const EmptyState({
    super.key,
    required this.message,
    this.icon,
    this.title,
    this.action,
    this.illustration,
    this.showIllustration = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!showIllustration) return _iconLayout();

    final art = illustration ?? illustrationForText('${title ?? ''} $message');
    final headline = title ?? message;
    final detail = title == null ? null : message;
    // A long sentence used as the headline (no title) reads better a
    // touch lighter than a short "No X yet" title.
    final longHeadline = title == null && headline.length > 48;

    return frameIfLoose(context, compact: compact, Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 20 : 32, horizontal: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IllustrationView(art, width: compact ? 150 : 220),
              SizedBox(height: compact ? 10 : 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 90),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      headline,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: compact ? 14 : (longHeadline ? 14.5 : 16),
                        fontWeight: longHeadline ? FontWeight.w600 : FontWeight.w700,
                        letterSpacing: longHeadline ? 0 : -0.2,
                        height: 1.35,
                      ),
                    ),
                    if (detail != null) ...[
                      const SizedBox(height: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: Text(
                          detail,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSoft,
                            fontSize: compact ? 12.5 : 13.5,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: 18),
                FadeSlideIn(delay: const Duration(milliseconds: 160), child: action!),
              ],
            ],
          ),
        ),
      ),
    ));
  }

  /// The original icon-in-a-circle layout.
  Widget _iconLayout() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: AppColors.blue50, shape: BoxShape.circle),
                child: Icon(icon, size: 22, color: AppColors.blue600),
              ),
              const SizedBox(height: 12),
            ],
            if (title != null) ...[
              Text(
                title!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.text, fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              message,
              style: TextStyle(color: AppColors.textFaint, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 14), action!],
          ],
        ),
      ),
    );
  }
}
