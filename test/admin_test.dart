import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impacgo_plan/data/plan_access.dart';
import 'package:impacgo_plan/app.dart';
import 'package:impacgo_plan/data/plan_entities.dart';
import 'package:impacgo_plan/data/plan_store.dart';
import 'package:impacgo_plan/providers/plan_providers.dart';
import 'package:impacgo_plan/shell/plan_nav.dart';

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<PlanStore> openAdmin(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final c = ProviderContainer();
  addTearDown(c.dispose);
  c.read(planStoreProvider).signIn('');
  await t.pumpWidget(UncontrolledProviderScope(container: c, child: const PlanApp()));
  await settle(t);
  c.read(currentViewProvider.notifier).state = 'admin';
  await settle(t);
  return c.read(planStoreProvider);
}

void main() {
  test('one permission column per screen, one level per column', () {
    final s = PlanStore();
    expect(kRbacCols, [for (final g in kNav) for (final i in g.items) i.label]);
    for (final r in s.rbac) {
      expect((r['vals'] as List).length, kRbacCols.length, reason: '${r['role']}');
    }
  });

  test('custom roles: create, rename with users, delete rules', () {
    final s = PlanStore();
    expect(s.createRole(''), 'Enter the role name');
    expect(s.createRole('demand planner'), contains('already exists'));
    expect(s.createRole('Auditor', copyFrom: 'Demand Planner'), isNull);
    expect(kRoles, contains('Auditor'));
    s.list('users').first['role'] = 'Auditor';
    expect(s.updateRole('Auditor', name: 'Stock Auditor', vals: List.filled(kRbacCols.length, 'V')), isNull);
    expect(s.list('users').first['role'], 'Stock Auditor');
    expect(s.deleteRole('Stock Auditor'), contains('another role first'));
    s.list('users').first['role'] = 'Demand Planner';
    expect(s.deleteRole('Stock Auditor'), isNull);
    expect(s.deleteRole('Demand Planner'), contains('built-in'));
    expect(PlanStore().rbac.length, kBuiltInRoles.length);
    expect(kRoles, kBuiltInRoles);
  });

  testWidgets('Roles & Permissions: locked admin, create, edit, delete from the screen', (t) async {
    final s = await openAdmin(t, const Size(1536, 1100));
    expect(find.byKey(const Key('edit-Supply Chain Manager')), findsNothing);
    await t.tap(find.byKey(const Key('create-role')));
    await settle(t);
    await t.enterText(find.byKey(const Key('role-name')), 'Auditor');
    await t.tap(find.byKey(const Key('role-create')));
    await settle(t);
    expect(find.byKey(const Key('role-row-Auditor')), findsOneWidget);

    await t.tap(find.byKey(const Key('edit-Auditor')));
    await settle(t);
    ElevatedButton save() => t.widget(find.byKey(const Key('role-save')));
    expect(save().onPressed, isNull);
    await t.tap(find.byKey(const Key('level-0-V')));
    await settle(t);
    expect(save().onPressed, isNotNull);
    await t.tap(find.byKey(const Key('role-save')));
    await settle(t);
    expect((s.rbac.last['vals'] as List).first, 'V');

    await t.tap(find.byKey(const Key('delete-Auditor')));
    await settle(t);
    await t.tap(find.byKey(const Key('confirm-delete-role')));
    await settle(t);
    expect(find.byKey(const Key('role-row-Auditor')), findsNothing);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('Users: reset password checks and records it; audit log has date boxes', (t) async {
    final s = await openAdmin(t, const Size(1536, 1100));
    await t.tap(find.text('Users'));
    await t.pumpAndSettle();
    // The row only views; the account's actions are on its own screen.
    expect(find.byIcon(Icons.more_horiz_rounded), findsNothing);
    await t.ensureVisible(find.byTooltip('View').first);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('View').first);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('record-more')));
    await t.pumpAndSettle();
    await t.tap(find.text('Reset password').last);
    await settle(t);
    await t.enterText(find.byKey(const Key('new-password')), 'short');
    await t.tap(find.widgetWithText(ElevatedButton, 'Reset password'));
    await settle(t);
    expect(find.text('Use at least 8 characters'), findsOneWidget);
    await t.enterText(find.byKey(const Key('new-password')), 'long-enough-1');
    await t.enterText(find.byKey(const Key('confirm-password')), 'long-enough-1');
    await t.tap(find.widgetWithText(ElevatedButton, 'Reset password'));
    await settle(t);
    expect(s.list('audit').first['action'], 'Reset password');
    expect(s.list('audit').first.values.join(), isNot(contains('long-enough-1')));
    await t.pump(const Duration(seconds: 6));
    await t.tap(find.byKey(const Key('record-back')));
    await t.pumpAndSettle();

    await t.tap(find.text('Audit Log'));
    await settle(t);
    expect(find.byKey(const ValueKey('table-start-date')), findsOneWidget);
    expect(find.byKey(const ValueKey('table-end-date')), findsOneWidget);
  });

  testWidgets('a role limits the sidebar, buttons and changes; sign-in picks the role', (t) async {
    t.view.physicalSize = const Size(1536, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = ProviderContainer();
    final store = c.read(planStoreProvider);
    final demand = store.list('users').firstWhere((u) => u['role'] == 'Demand Planner');
    demand['status'] = 'Inactive';
    expect(store.signIn('${demand['email']}'), isNotNull);
    demand['status'] = 'Active';
    expect(store.signIn('${demand['email']}'), isNull);
    expect(store.userRole, 'Demand Planner');
    expect(store.canView('admin'), isFalse);
    expect(store.canView('mrp'), isTrue);
    expect(store.canEdit('mrp'), isFalse);
    expect(store.canApprove('demand'), isTrue);

    await t.pumpWidget(UncontrolledProviderScope(container: c, child: const PlanApp()));
    await t.pumpAndSettle();
    expect(find.text('Administration'), findsNothing);
    c.read(currentViewProvider.notifier).state = 'admin';
    await t.pumpAndSettle();
    expect(find.text('No access'), findsOneWidget);
    c.read(currentViewProvider.notifier).state = 'mrp';
    await t.pumpAndSettle();
    final run = find.ancestor(of: find.text('Run MRP'), matching: find.byWidgetPredicate((w) => w is ElevatedButton));
    expect(t.widget<ElevatedButton>(run.first).onPressed, isNull);

    expect(store.signIn('demo@example.test'), isNull);
    expect(store.userRole, 'Supply Chain Manager');
  });

  testWidgets('Add User asks for a matching password and does not keep it', (t) async {
    t.view.physicalSize = const Size(1536, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = ProviderContainer();
    final store = c.read(planStoreProvider)..signIn('');
    await t.pumpWidget(UncontrolledProviderScope(container: c, child: const PlanApp()));
    await t.pumpAndSettle();
    c.read(currentViewProvider.notifier).state = 'admin';
    await t.pumpAndSettle();
    await t.tap(find.text('Users'));
    await t.pumpAndSettle();
    await t.tap(find.text('Add User'));
    await t.pumpAndSettle();
    final boxes = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
    final hidden = find.byWidgetPredicate((w) => w is TextField && w.obscureText);
    expect(hidden, findsNWidgets(2));
    await t.enterText(boxes.at(0), 'Test Person');
    await t.enterText(boxes.at(1), 'test.person@example.test');
    await t.enterText(hidden.at(0), 'abcd1234');
    await t.enterText(hidden.at(1), 'abcd9999');
    final before = store.list('users').length;
    await t.tap(find.text('Create User'));
    await t.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsWidgets);
    expect(store.list('users').length, before);
    await t.enterText(hidden.at(1), 'abcd1234');
    await t.tap(find.text('Create User'));
    await t.pumpAndSettle();
    expect(store.list('users').length, before + 1);
    final added = store.list('users').firstWhere((u) => u['name'] == 'Test Person');
    expect(added.containsKey('password') || added.containsKey('confirmPassword'), isFalse);
    await t.pump(const Duration(seconds: 6));
  });
}
