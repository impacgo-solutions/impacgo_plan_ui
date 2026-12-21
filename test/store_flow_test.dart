import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impacgo_plan/data/plan_core.dart';
import 'package:impacgo_plan/data/plan_entities.dart';
import 'package:impacgo_plan/data/plan_store.dart';

Future<void> runAction(WidgetTester t, PlanStore s, String entity, String label, Rec r) async {
  late BuildContext ctx;
  await t.pumpWidget(MaterialApp(home: Builder(builder: (c) {
    ctx = c;
    return const SizedBox();
  })));
  final def = entityDefs[entity]!;
  final a = def.actions.firstWhere((a) => a.label.startsWith(label) && a.visible(r));
  await a.run(ActionContext(ctx, s, (_) {}), r);
}

void main() {
  testWidgets('approving a forecast changes status, audits and publishes an event', (t) async {
    final s = PlanStore();
    final pending = s.list('forecasts').firstWhere((r) => r['status'] == 'Pending Approval');
    final before = s.list('events').length;
    await runAction(t, s, 'forecasts', 'Approve', pending);
    expect(s.find('forecasts', '${pending['code']}')!['status'], 'Approved');
    expect(s.list('events').length, before + 1);
    expect(s.list('events').first['event'], 'ForecastApproved');
    expect(s.list('events').first['status'], 'Processing');
    await t.pump(const Duration(seconds: 2));
    expect(s.list('events').first['status'], 'Success');
    expect(s.timelineOf('forecasts', '${pending['code']}'), isNotEmpty);
    expect(s.list('audit').first['action'], contains('Approve'));
  });

  testWidgets('rejecting moves a plan to Rejected without an event', (t) async {
    final s = PlanStore();
    final p = s.list('suggPurchase').firstWhere((r) => r['status'] == 'Pending Approval');
    final before = s.list('events').length;
    await runAction(t, s, 'suggPurchase', 'Reject', p);
    expect(s.find('suggPurchase', '${p['code']}')!['status'], 'Rejected');
    expect(s.list('events').length, before);
  });

  testWidgets('MRP run goes Running -> Completed and notifies', (t) async {
    final s = PlanStore();
    final unread = s.unreadNotifications;
    final run = s.startMrpRun(horizon: '09 Dec – 07 Feb 2027', regenerative: false, useForecast: true);
    expect(run['status'], 'Running');
    await t.pump(const Duration(seconds: 3));
    expect(s.find('mrpRuns', '${run['code']}')!['status'], 'Completed');
    expect(s.unreadNotifications, unread + 1);
  });

  testWidgets('failed event can be retried to success', (t) async {
    final s = PlanStore();
    final failed = s.list('events').firstWhere((e) => e['status'] == 'Failed' || e['status'] == 'Dead Letter' || e['status'] == 'Retry Pending');
    final attempts = failed['attempts'] as int;
    s.retryEvent('${failed['code']}');
    expect(failed['status'], 'Processing');
    expect(failed['attempts'], attempts + 1);
    await t.pump(const Duration(seconds: 2));
    expect(failed['status'], 'Success');
  });

  test('add, edit, delete a record keeps codes unique', () {
    final s = PlanStore();
    final a = s.add('calEvents', {'date': dOff(3), 'event': 'Test event', 'type': 'Planning'});
    final b = s.add('calEvents', {'date': dOff(4), 'event': 'Another', 'type': 'MRP'});
    expect(a['code'], isNot(b['code']));
    s.update('calEvents', '${a['code']}', {'event': 'Renamed'});
    expect(s.find('calEvents', '${a['code']}')!['event'], 'Renamed');
    s.remove('calEvents', '${a['code']}');
    expect(s.find('calEvents', '${a['code']}'), isNull);
  });

  test('settings change the capacity thresholds used by status', () {
    final s = PlanStore();
    expect(capacityStatus(88), 'Near Capacity');
    s.saveSettings({'nearCapacityPct': 95, 'overloadPct': 110});
    expect(capacityStatus(88), 'Available');
    expect(capacityStatus(100), 'Near Capacity');
  });

  test('permissions matrix edits persist', () {
    final s = PlanStore();
    s.setRbac('Demand Planner', 3, 'V');
    final row = s.rbac.firstWhere((r) => r['role'] == 'Demand Planner');
    expect((row['vals'] as List)[3], 'V');
  });

  test('global approvals inbox lists every pending plan', () {
    final s = PlanStore();
    final items = s.pendingApprovals();
    expect(items, isNotEmpty);
    expect(items.every((i) => i.rec['status'] == 'Pending Approval'), isTrue);
  });
}
