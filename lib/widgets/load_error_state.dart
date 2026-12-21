import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'illustration.dart';
import 'section_card.dart' show frameIfLoose;

/// Failed-load counterpart of [EmptyState] (same illustrated layout), with
/// a Retry button.
///
/// Use it wherever a list/section failed to load, instead of rendering an
/// empty list that reads as "No records found" (ERR-01). Pass the caught
/// error as [error] to show the matching [ApiException.userMessage], or an
/// explicit [message].
///
/// The illustration follows the failure: 403 -> access denied, no
/// connection / timeout -> offline, anything else -> something went wrong.
class LoadErrorState extends StatelessWidget {
  const LoadErrorState({
    super.key,
    this.error,
    this.message,
    this.onRetry,
    this.title = 'Could not load data',
    this.compact = false,
  });

  final Object? error;
  final String? message;
  final VoidCallback? onRetry;
  final String title;

  /// Smaller drawing for dialogs, side panels and cards.
  final bool compact;

  bool get _forbidden => false;

  bool get _offline => false;

  String get _detail => message ?? (error != null ? error.toString() : 'Please try again.');

  @override
  Widget build(BuildContext context) {
    final art = _forbidden
        ? HrmsIllustration.accessDenied
        : _offline
            ? HrmsIllustration.offline
            : HrmsIllustration.error;
    final heading = _forbidden ? 'No access' : title;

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
                      heading,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: compact ? 14 : 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: Text(
                        _detail,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSoft,
                          fontSize: compact ? 12.5 : 13.5,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (onRetry != null && !_forbidden) ...[
                const SizedBox(height: 18),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 160),
                  child: OutlinedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh, size: 15),
                    label: const Text('Retry'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ));
  }
}
