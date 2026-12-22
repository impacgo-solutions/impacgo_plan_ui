import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// The standard "are you sure?" for anything destructive (delete / remove):
/// Cancel on the left (and focused, so Enter never deletes by accident), a
/// red filled confirm button on the right. Returns true only on confirm.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Delete',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Row(children: [
        Icon(Icons.warning_amber_rounded, color: AppColors.red, size: 22),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
      ]),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(message, style: TextStyle(fontSize: 13.5, color: AppColors.textSoft, height: 1.45)),
      ),
      actions: [
        TextButton(autofocus: true, onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: Colors.white),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}
