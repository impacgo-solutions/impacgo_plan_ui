import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'illustration.dart';

/// A centred, illustrated confirmation dialog in the same style as the
/// welcome dialog: art, headline, one supporting line and a single
/// full-width button. Purely presentational -- it never calls the backend.
///
/// Use the named helpers ([showSuccessDialog], [showComingSoonDialog])
/// rather than this directly so the copy stays consistent.
Future<void> showIllustratedDialog(
  BuildContext context, {
  required HrmsIllustration illustration,
  required String title,
  required String message,
  String buttonLabel = 'Done',
  Key? key,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => IllustratedDialog(
      key: key,
      illustration: illustration,
      title: title,
      message: message,
      buttonLabel: buttonLabel,
    ),
  );
}

/// "All done!" after a request is submitted.
Future<void> showSuccessDialog(
  BuildContext context, {
  String title = 'All done!',
  required String message,
  String buttonLabel = 'Done',
}) =>
    showIllustratedDialog(
      context,
      key: const Key('successDialog'),
      illustration: HrmsIllustration.success,
      title: title,
      message: message,
      buttonLabel: buttonLabel,
    );

/// "Coming soon" for a feature that is not available yet.
Future<void> showComingSoonDialog(BuildContext context, {required String feature}) =>
    showIllustratedDialog(
      context,
      key: const Key('comingSoonDialog'),
      illustration: HrmsIllustration.maintenance,
      title: 'Coming soon',
      message: "$feature isn't available yet. We're working on it and it will be ready shortly.",
      buttonLabel: 'Got it',
    );

class IllustratedDialog extends StatelessWidget {
  const IllustratedDialog({
    super.key,
    required this.illustration,
    required this.title,
    required this.message,
    this.buttonLabel = 'Done',
  });

  final HrmsIllustration illustration;
  final String title;
  final String message;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 22, 28, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: IllustrationView(illustration, width: 230)),
              const SizedBox(height: 14),
              FadeSlideIn(
                delay: const Duration(milliseconds: 90),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.textSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  autofocus: true,
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(buttonLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
