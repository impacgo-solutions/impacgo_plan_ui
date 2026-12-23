import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/plan_core.dart';
import '../../data/plan_store.dart';
import '../../providers/plan_providers.dart';
import '../../shell/plan_nav.dart';
import 'record_dialog.dart';

/// Opens a to-do item where it lives: its screen, tab and record. A record
/// whose screen is not in the app opens in place instead of doing nothing.
void openTodo(BuildContext context, PlanStore store, EntityDef def, String code) {
  final route = kEntityRoutes[def.id];
  if (route == null) {
    showRecordDialog(context, store, def, code);
    return;
  }
  final c = ProviderScope.containerOf(context, listen: false);
  c.read(navIntentProvider.notifier).state = NavIntent(route.view, tab: route.tab, entity: def.id, code: code);
  c.read(currentViewProvider.notifier).state = route.view;
}
