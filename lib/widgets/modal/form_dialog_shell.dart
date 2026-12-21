import 'package:flutter/material.dart';

import '../../core/theme/breakpoints.dart';
import '../form/required_field.dart';
import '../toast/toast_service.dart';

/// The three standard dialog widths: confirmations / tiny forms, regular
/// forms, and wide forms with tables or two columns. On a phone every
/// dialog simply takes the full width available.
abstract final class DialogSize {
  static const double sm = 420;
  static const double md = 560;
  static const double lg = 760;
}

/// Shared shell for the small "Add X" dialogs added in this pass — title bar
/// with a close button, scrollable body, Cancel/Save footer. `onSave` returns
/// `false` to keep the dialog open (e.g. on validation failure, after
/// showing its own toast), or `true` to close it.
///
/// Every [RequiredField] in the body is checked before `onSave` /
/// `onSaveAsync` runs: missing ones turn red with a message under them, the
/// body scrolls to the first, and nothing is submitted until they're filled.
///
/// `onSaveAsync`, if provided, takes precedence over `onSave` — awaited
/// before deciding whether to pop, and disables the Save button while in
/// flight so a slow API call can't be double-submitted. Existing callers
/// that only pass the synchronous `onSave` are completely unaffected.
class FormDialogShell extends StatefulWidget {
  final String title;
  final String saveLabel;
  final Widget child;
  final bool Function()? onSave;
  final Future<bool> Function()? onSaveAsync;
  final double maxWidth;
  final double maxHeight;

  const FormDialogShell({
    super.key,
    required this.title,
    required this.child,
    this.onSave,
    this.onSaveAsync,
    this.saveLabel = 'Save',
    this.maxWidth = DialogSize.md,
    this.maxHeight = 560,
  }) : assert(
         onSave != null || onSaveAsync != null,
         'FormDialogShell requires either onSave or onSaveAsync',
       );

  @override
  State<FormDialogShell> createState() => _FormDialogShellState();
}

class _FormDialogShellState extends State<FormDialogShell> {
  bool _saving = false;
  final _validation = FormValidationController();

  Future<void> _handleSave() async {
    if (_saving) return;
    final missing = _validation.validate();
    if (missing > 0) {
      ToastService.warning(
        context,
        // The field's own message: "<Label> is required." for an empty
        // essential field, or a format problem ("Enter a valid email …").
        missing == 1
            ? _validation.errorMessages.first
            : 'Please fix the $missing fields highlighted in red.',
      );
      return;
    }
    if (widget.onSaveAsync != null) {
      setState(() => _saving = true);
      var shouldClose = false;
      try {
        shouldClose = await widget.onSaveAsync!();
      } catch (error) {
        // A save handler that throws must never leave Save disabled
        // forever (FE5) -- keep the dialog open with what the user typed
        // and say why.
        if (mounted) ToastService.show(context, 'Something went wrong. Please try again.');
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      if (!mounted) return;
      // Forward the actual save result to the caller's showDialog<bool>()
      // future -- popping with no argument always resolves it to null,
      // which every "if (saved) await _load()" caller then treats as
      // false, silently skipping the post-save refresh even though the
      // save itself succeeded.
      if (shouldClose) Navigator.of(context).pop(true);
      return;
    }
    final saved = widget.onSave!();
    if (saved) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final phone = context.isPhone;
    final screenHeight = MediaQuery.sizeOf(context).height;
    return Dialog(
      child: ConstrainedBox(
        // On a phone, use most of the screen height instead of a fixed cap.
        constraints: BoxConstraints(
          maxWidth: widget.maxWidth,
          maxHeight: phone ? screenHeight - 40 : widget.maxHeight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(phone ? 16 : 22, phone ? 10 : 16, phone ? 8 : 22, phone ? 10 : 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(phone ? 16 : 22),
                child: FormValidationScope(controller: _validation, child: widget.child),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.all(phone ? 12 : 16),
              // Wrap, not Row: on a 360px phone a long save label ("Save
              // Employee", "Submit Timesheet") plus Cancel is wider than
              // the dialog -- the Row overflowed and pushed Save partly
              // off-screen. Wrap keeps both buttons on one line whenever
              // they fit (identical to the old Row) and stacks them
              // otherwise, so Save is always fully reachable.
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : _handleSave,
                    icon: _saving
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check, size: 15),
                    label: Text(widget.saveLabel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
