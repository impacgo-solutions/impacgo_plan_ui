import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impacgo_plan/app.dart';
import 'package:impacgo_plan/data/plan_entities.dart';
import 'package:impacgo_plan/providers/plan_providers.dart';
import 'package:impacgo_plan/widgets/plan/entity_form.dart';

/// Every Add and Edit pop-up opens without overflow on desktop, tablet and phone.
void main() {
  for (final size in const [Size(1536, 864), Size(820, 1180), Size(360, 740)]) {
    testWidgets('forms at ${size.width.toInt()} px', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final store = c.read(planStoreProvider)..signIn('');
      await t.pumpWidget(UncontrolledProviderScope(container: c, child: const PlanApp()));
      await t.pumpAndSettle();
      final ctx = t.element(find.byType(Scaffold).first);
      final bad = <String>[];
      var opened = 0;
      for (final def in entityDefs.values) {
        final rows = store.list(def.id);
        for (final existing in [if (def.canAdd) null, if (def.canEdit && rows.isNotEmpty) rows.first]) {
          showEntityForm(ctx, store, def, existing: existing);
          await t.pumpAndSettle();
          final error = t.takeException();
          if (error != null) bad.add('${def.id} ${existing == null ? 'add' : 'edit'}: $error');
          if (find.byType(Dialog).evaluate().isNotEmpty) {
            opened++;
            Navigator.of(ctx, rootNavigator: true).pop();
            await t.pumpAndSettle();
          }
        }
      }
      debugPrint('forms opened: $opened');
      expect(opened, greaterThan(20));
      expect(bad, isEmpty);
    });
  }

  testWidgets('pick lists, record number and clock fields', (t) async {
    t.view.physicalSize = const Size(1536, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final store = c.read(planStoreProvider)..signIn('');
    await t.pumpWidget(UncontrolledProviderScope(container: c, child: const PlanApp()));
    await t.pumpAndSettle();
    final ctx = t.element(find.byType(Scaffold).first);

    showEntityForm(ctx, store, entityDefs['signals']!);
    await t.pumpAndSettle();
    expect(find.text('Generated automatically'), findsOneWidget);
    expect(find.textContaining('e.g. '), findsWidgets);
    Navigator.of(ctx, rootNavigator: true).pop();
    await t.pumpAndSettle();

    showEntityForm(ctx, store, entityDefs['schedDaily']!);
    await t.pumpAndSettle();
    expect(find.byTooltip('Pick time'), findsNWidgets(2));
    await t.ensureVisible(find.byTooltip('Pick time').first);
    await t.tap(find.byTooltip('Pick time').first);
    await t.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.text('09:00'), findsWidgets);
    expect(t.takeException(), isNull);
  });
}
