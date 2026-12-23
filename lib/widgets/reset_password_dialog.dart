import 'package:flutter/material.dart';

/// New password + confirmation for one person; pops true when both are valid.
class ResetPasswordDialog extends StatefulWidget {
  final String name;
  const ResetPasswordDialog({super.key, required this.name});

  @override
  State<ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<ResetPasswordDialog> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _save() {
    final error = _password.text.length < 8
        ? 'Use at least 8 characters'
        : (_password.text != _confirm.text ? 'The two passwords do not match' : null);
    if (error != null) return setState(() => _error = error);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Reset password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: SizedBox(
        width: 380,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Set a new password for ${widget.name}.'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('new-password'),
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'New password (at least 8 characters)'),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('confirm-password'),
            controller: _confirm,
            obscureText: true,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(labelText: 'Confirm password', errorText: _error),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        ElevatedButton(onPressed: _save, child: const Text('Reset password')),
      ],
    );
  }
}
