
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'toast_host.dart';

export 'toast_host.dart' show ToastKind;

/// The one way the app shows a notification: success, error, warning or
/// info, as a toast in the app-wide [ToastHost] layer -- above dialogs,
/// dropdown menus, drawers and the sidebar -- with auto-dismiss timing per
/// kind (longer for errors and long messages, held while hovered) and a
/// close button on every toast.
///
/// [show] picks the look from the message itself, so call sites that don't
/// say which kind still get the right colour; [success] / [error] /
/// [warning] / [info] force it. [apiError] turns a caught exception into the
/// clearest message available (the server's own reason, or a plain
/// network / timeout / server-error explanation).
class ToastService {
  ToastService._();

  static void success(BuildContext context, String message) => _show(context, message, ToastKind.success);
  static void error(BuildContext context, String message) => _show(context, message, ToastKind.error);
  static void warning(BuildContext context, String message) => _show(context, message, ToastKind.warning);
  static void info(BuildContext context, String message) => _show(context, message, ToastKind.info);

  static void show(BuildContext context, String message) => _show(context, message, classify(message));

  /// Error toast for a caught exception, with the caller's own wording.
  static void apiError(BuildContext context, Object error, {required String fallback}) =>
      _show(context, fallback, ToastKind.error);

  static final _errorWords = RegExp(
    r"\b(fail(ed|s|ure)?|couldn't|could not|can't|cannot|unable|error|invalid|denied|not allowed|"
    r"forbidden|required|missing|already|not found|expired|exceed(s|ed)?|too (large|long|many)|"
    r"must|please (select|enter|choose|add|fill|provide|upload|pick)|select (a|an|at least)|"
    r"enter (a|an|the|at least)|no (permission|access)|try again|timed out|unavailable|conflict|"
    r"not (be )?(saved|sent|deleted|updated|created|uploaded))\b",
    caseSensitive: false,
  );
  static final _warningWords = RegExp(
    r"\b(warning|partially|skipped|but \d+|unsaved|discarded|no changes|nothing to)\b",
    caseSensitive: false,
  );
  static final _successWords = RegExp(
    r"\b(saved|created|updated|deleted|removed|added|approved|rejected|submitted|sent|done|assigned|"
    r"uploaded|downloaded|exported|imported|activated|deactivated|published|scheduled|cancelled|"
    r"completed|recorded|restored|copied|moved|enrolled|withdrawn|confirmed|generated|processed|"
    r"marked|reset|closed|reopened|started|ended|applied|granted|revoked|changed|renamed|success(fully)?)\b",
    caseSensitive: false,
  );

  /// Error wording wins ("Saved, but 2 uploads failed"), then warning
  /// wording ("Imported 40 rows, skipped 3"), then success.
  static ToastKind classify(String message) {
    if (_errorWords.hasMatch(message)) return ToastKind.error;
    if (_warningWords.hasMatch(message)) return ToastKind.warning;
    if (_successWords.hasMatch(message)) return ToastKind.success;
    return ToastKind.info;
  }

  static void _show(BuildContext context, String message, ToastKind kind) {
    if (ToastController.instance.attached) {
      ToastController.instance.show(message, kind);
      return;
    }
    _showSnackBar(context, message, kind);
  }

  /// Only when no [ToastHost] is mounted (a widget test pumping a bare
  /// MaterialApp): the same message as a SnackBar.
  static void _showSnackBar(BuildContext context, String message, ToastKind kind) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final accent = switch (kind) {
      ToastKind.success => AppColors.green,
      ToastKind.error => AppColors.red,
      ToastKind.warning => const Color(0xFFF59E0B),
      ToastKind.info => AppColors.blue500,
    };
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(message, style: const TextStyle(color: Colors.white, fontSize: 13)),
      backgroundColor: AppColors.navy900,
      behavior: SnackBarBehavior.floating,
      duration: ToastController.durationFor(kind, message),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: accent)),
      showCloseIcon: true,
      closeIconColor: Colors.white70,
    ));
  }
}
