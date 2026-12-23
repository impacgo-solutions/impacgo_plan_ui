import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/plan_store.dart';
import '../shell/plan_nav.dart';

/// The whole planning data set (see PlanStore).
final planStoreProvider = ChangeNotifierProvider<PlanStore>((ref) => PlanStore());

/// Screens: the nav id currently shown.
final currentViewProvider = StateProvider<String>((ref) => 'workspace');

/// One-shot request from one screen to another ("open the Capacity tab",
/// "highlight this record"); the receiving screen consumes and clears it.
class NavIntent {
  final String view;
  final String? tab;
  final String? entity;
  final String? code;
  const NavIntent(this.view, {this.tab, this.entity, this.code});
}

final navIntentProvider = StateProvider<NavIntent?>((ref) => null);

/// The record shown as a nested screen over the current one, if any.
class RecordRef {
  final String entity;
  final String code;
  const RecordRef(this.entity, this.code);
}

final recordPageProvider = StateProvider<RecordRef?>((ref) => null);

/// Navigate helper usable from any widget with a [WidgetRef].
void goTo(WidgetRef ref, String view, {String? tab, String? entity, String? code}) {
  ref.read(navIntentProvider.notifier).state = NavIntent(view, tab: tab, entity: entity, code: code);
  ref.read(currentViewProvider.notifier).state = view;
}

extension PlanCtx on BuildContext {
  void closeKeyboard() => FocusScope.of(this).unfocus();
}

/// Opens [entity]'s record [code] on the screen and tab that lists it.
void openRecord(WidgetRef ref, String entity, String code) {
  final r = kEntityRoutes[entity];
  if (r == null) return;
  goTo(ref, r.view, tab: r.tab, entity: entity, code: code);
}
