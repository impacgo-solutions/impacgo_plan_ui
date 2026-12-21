import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impacgo_plan/app.dart';
import 'package:impacgo_plan/data/plan_entities.dart';
import 'package:impacgo_plan/providers/plan_providers.dart';
import 'package:impacgo_plan/shell/plan_nav.dart';
import 'package:impacgo_plan/widgets/plan/entity_form.dart';
import 'package:impacgo_plan/widgets/plan/record_dialog.dart';

const sizes = <String, Size>{
  'phone-360': Size(360, 740),
  'phone-412': Size(412, 860),
  'tablet-768': Size(768, 1024),
  'laptop-1024': Size(1024, 768),
  'desktop-1440': Size(1440, 900),
};

Future<void> settle(WidgetTester t) async {
  await t.pump(const Duration(milliseconds: 100));
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await loader.load();
  });

  for (final e in sizes.entries) {
    testWidgets('no layout errors at ${e.key}', (t) async {
      t.view.physicalSize = e.value;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      final current = <String>[];
      final all = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        var msg = d.exceptionAsString().split('\n').first;
        final deep = d.toDiagnosticsNode().toStringDeep(minLevel: DiagnosticLevel.hidden);
        final m = RegExp(r'widget was:\s*\n\s*([^\n]+\n[^\n]*)').firstMatch(deep);
        if (m != null) msg += ' @ ${m.group(1)!.replaceAll(RegExp(r"\s+"), " ")}';
        if (!current.contains(msg)) current.add(msg);
      };
      void flush(String where) {
        if (current.isNotEmpty) {
          all.add('[$where] ${current.join(' || ')}');
          current.clear();
        }
      }

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(planStoreProvider).signIn('Anita Deshmukh');
      await t.pumpWidget(UncontrolledProviderScope(container: container, child: const PlanApp()));
      await settle(t);
      flush('boot @ ${e.key}');

      final ids = [for (final g in kNav) for (final i in g.items) i.id];
      for (final id in ids) {
        container.read(currentViewProvider.notifier).state = id;
        await settle(t);
        flush('$id @ ${e.key}');
        final tabRoutes = kEntityRoutes.values.where((r) => r.view == id).map((r) => r.tab).toSet();
        for (final tab in {...tabRoutes, 'Overview', 'Month', 'Timeline', 'Gantt Board', 'Pending', 'History', 'Summary', 'Time-phased Grid', 'Item Card', 'Compare', 'Performance Trend'}) {
          final f = find.text(tab);
          if (f.evaluate().isEmpty) continue;
          await t.ensureVisible(f.first);
          await t.tap(f.first, warnIfMissed: false);
          await settle(t);
          flush('$id/$tab @ ${e.key}');
        }
      }

      final ctx = t.element(find.byType(Scaffold).first);
      final store = container.read(planStoreProvider);
      for (final def in entityDefs.values) {
        final rows = store.list(def.id);
        if (rows.isNotEmpty) {
          showRecordDialog(ctx, store, def, '${rows.first[def.codeKey]}');
          await settle(t);
          for (final tab in ['Timeline', 'Attachments', 'Comments', 'Audit Log']) {
            final f = find.text(tab);
            if (f.evaluate().isNotEmpty) {
              await t.tap(f.last, warnIfMissed: false);
              await settle(t);
            }
          }
          Navigator.of(ctx, rootNavigator: true).pop();
          await settle(t);
          flush('${def.id} detail @ ${e.key}');
        }
        if (def.canAdd) {
          showEntityForm(ctx, store, def);
          await settle(t);
          Navigator.of(ctx, rootNavigator: true).pop();
          await settle(t);
          flush('${def.id} form @ ${e.key}');
        }
      }

      FlutterError.onError = old;
      expect(all, isEmpty, reason: all.join('\n'));
    });
  }
}
