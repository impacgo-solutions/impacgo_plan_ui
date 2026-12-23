import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impacgo_plan/app.dart';
import 'package:impacgo_plan/data/plan_entities.dart';
import 'package:impacgo_plan/providers/plan_providers.dart';
import 'package:impacgo_plan/widgets/plan/entity_form.dart';
import 'package:impacgo_plan/widgets/plan/record_page.dart';

void main() {
  setUpAll(() async {
    final l = FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await l.load();
  });

  testWidgets('no label is printed twice in forms or detail dialogs', (t) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final store = c.read(planStoreProvider)..signIn('Anita');
    await t.pumpWidget(UncontrolledProviderScope(container: c, child: const PlanApp()));
    await t.pump(const Duration(milliseconds: 300));
    final ctx = t.element(find.byType(Scaffold).first);
    final problems = <String>[];

    List<String> texts() => [
          for (final w in t.widgetList<Text>(find.descendant(of: find.byWidgetPredicate((w) => w is Dialog || w is RecordPage), matching: find.byType(Text))))
            if (w.data != null) w.data!.trim()
        ];
    void check(String where, {Set<String> allow = const {}}) {
      final seen = <String, int>{};
      for (final s in texts()) {
        seen[s] = (seen[s] ?? 0) + 1;
      }
      for (final e in seen.entries) {
        // Example values inside empty boxes may repeat; labels may not.
        if (e.value > 1 && !allow.contains(e.key) && !e.key.startsWith('e.g. ') && e.key != '--:--' && e.key.length > 2) problems.add('$where: "${e.key}" x${e.value}');
      }
    }

    for (final def in entityDefs.values) {
      if (def.canAdd) {
        showEntityForm(ctx, store, def);
        await t.pump(const Duration(milliseconds: 300));
        check('${def.id} form', allow: {'Select date'});
        Navigator.of(ctx, rootNavigator: true).pop();
        await t.pump(const Duration(milliseconds: 300));
      }
      final rows = store.list(def.id);
      if (rows.isNotEmpty) {
        openRecordPage(ctx, def, '${rows.first[def.codeKey]}');
        await t.pump(const Duration(milliseconds: 300));
        // Two fields may legitimately hold the same value (two dates, "Yes" twice);
        // only a repeated label is a defect, so values of this record are allowed.
        final values = {for (final f in def.fields) f.text(rows.first)};
        check('${def.id} detail', allow: {'Edit', 'Delete', 'Timeline', 'Not set', def.subtitleOf(rows.first), ...values});
        closeRecordPage(ctx);
        await t.pump(const Duration(milliseconds: 300));
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
