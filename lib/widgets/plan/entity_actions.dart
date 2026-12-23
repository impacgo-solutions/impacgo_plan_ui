import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/plan_access.dart';
import '../../data/plan_core.dart';
import '../../data/plan_store.dart';
import '../confirm_dialog.dart';
import '../toast/toast_service.dart';

/// Runs a workflow [action] on [rec] with its confirmation and toast.
Future<void> runPlanAction(
  BuildContext context,
  PlanStore store,
  EntityDef def,
  ActionDef action,
  Rec rec,
) async {
  if (!store.canRun(def.id, action.approval)) {
    ToastService.error(context, store.deniedMessage(def.id));
    return;
  }
  if (action.confirm != null) {
    final ok = action.danger
        ? await confirmDestructive(context,
            title: action.label, message: action.confirm!, confirmLabel: action.label)
        : await _confirm(context, action.label, action.confirm!);
    if (!ok || !context.mounted) return;
  }
  final ctx = ActionContext(context, store, (m) => ToastService.success(context, m));
  await action.run(ctx, rec);
}

Future<bool> _confirm(BuildContext context, String title, String message) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(message, style: TextStyle(fontSize: 13.5, color: AppColors.textSoft, height: 1.45)),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
        ElevatedButton(onPressed: () => Navigator.of(c).pop(true), child: Text(title)),
      ],
    ),
  );
  return ok ?? false;
}

/// Deletes [rec] after confirmation.
Future<bool> deletePlanRecord(BuildContext context, PlanStore store, EntityDef def, Rec rec) async {
  if (!store.canEditEntity(def.id)) {
    ToastService.error(context, store.deniedMessage(def.id));
    return false;
  }
  if (def.id == 'users' && rec['name'] == store.userName) {
    ToastService.error(context, 'You cannot delete your own account.');
    return false;
  }
  final ok = await confirmDestructive(
    context,
    title: 'Delete ${def.singular}',
    message: 'Delete "${def.titleOf(rec)}"? This cannot be undone.',
  );
  if (!ok) return false;
  store.remove(def.id, '${rec[def.codeKey]}');
  if (context.mounted) ToastService.success(context, '${def.singular} deleted.');
  return true;
}
