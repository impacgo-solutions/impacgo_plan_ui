import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';
import '../data/plan_core.dart';
import '../data/plan_entities.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../core/utils/formatters.dart';
import '../widgets/plan/plan_grid.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/section_card.dart';
import '../widgets/stat_card.dart';

/// Planning Workbench: one item at a time. The time-phased grid shows demand,
/// receipts and the projected position by week; pegging, where-used and the
/// item card explain where each number comes from.
class WorkbenchScreen extends ConsumerStatefulWidget {
  const WorkbenchScreen({super.key});

  @override
  ConsumerState<WorkbenchScreen> createState() => _WorkbenchState();
}

class _WorkbenchState extends ConsumerState<WorkbenchScreen> {
  String _item = 'RM-1003';

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(planStoreProvider);
    final p = _Phased.of(s, _item);
    final firstShort = p.net.indexWhere((v) => v > 0);
    final it = itemOf(_item);
    return PlanPage(
      title: 'Planning Workbench',
      subtitle: 'Pick an item to see its demand, supply and projected stock week by week, and what each number is pegged to.',
      children: [
        SectionCard(
          title: 'Item',
          hint: it == null ? '' : '${it.type} · ${it.uom}',
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: DropdownButtonFormField<String>(
                key: ValueKey(_item),
                isExpanded: true,
                initialValue: _item,
                decoration: const InputDecoration(labelText: 'Item', isDense: true),
                items: [
                  for (final c in itemCodes()) DropdownMenuItem(value: c, child: Text(itemLabel(c), overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _item = v ?? _item),
              ),
            ),
          ),
        ),
        statGrid([
          planStat(Icons.inventory_2_outlined, fmtNum(p.onHand), 'On hand now', color: 'blue'),
          planStat(Icons.trending_down_rounded, fmtNum(p.gross.fold<num>(0, (a, b) => a + b)), 'Demand, next 8 weeks', color: 'amber'),
          planStat(Icons.move_to_inbox_outlined, fmtNum(p.sched.fold<num>(0, (a, b) => a + b) + p.planned.fold<num>(0, (a, b) => a + b)), 'Supply, next 8 weeks', color: 'green'),
          planStat(Icons.warning_amber_rounded, firstShort < 0 ? 'None' : 'Week ${firstShort + 1}', 'First net requirement',
              color: 'red', tone: firstShort < 0 ? StatTone.good : StatTone.bad),
        ]),
        PlanTabs(viewId: 'workbench', specs: [
          PlanTabSpec('Time-phased Grid', (_) => _GridTab(p: p)),
          entityTabSpec(s, 'pegging', 'Pegging', where: (r) => r['item'] == _item),
          entityTabSpec(s, 'whereUsed', 'Where-used & Explosion', where: (r) => r['parent'] == _item || '${r['component']}'.startsWith(_item)),
          PlanTabSpec('Item Card', (_) => _ItemCard(store: s, code: _item)),
        ]),
      ],
    );
  }
}

/// Eight weekly buckets for one item, built from the store.
class _Phased {
  final num onHand;
  final List<String> weeks;
  final List<num> gross, sched, planned, releases, projected, net;
  _Phased(this.onHand, this.weeks, this.gross, this.sched, this.planned, this.releases, this.projected, this.net);

  static _Phased of(PlanStore s, String item) {
    final t = today();
    final monday = t.subtract(Duration(days: t.weekday - 1));
    const n = 8;
    int idx(Object? d) {
      final x = parseAnyDate(d);
      if (x == null) return -1;
      final i = x.difference(monday).inDays ~/ 7;
      return i < 0 ? 0 : i;
    }

    final gross = List<num>.filled(n, 0), sched = List<num>.filled(n, 0), planned = List<num>.filled(n, 0), rel = List<num>.filled(n, 0);
    void add(List<num> l, int i, num v) {
      if (i >= 0 && i < n) l[i] += v;
    }

    final pol = s.list('invPolicies').where((r) => r['item'] == item).toList();
    num onHand = pol.isNotEmpty ? numOf(pol.first['onHand']) : s.list('stockPos').where((r) => r['item'] == item).fold<num>(0, (a, r) => a + numOf(r['onHand']));

    var hasDemand = false;
    for (final r in s.list('shortages').where((r) => r['item'] == item && r['status'] != 'Resolved')) {
      add(gross, idx(r['neededBy']), numOf(r['required']));
      hasDemand = true;
    }
    for (final r in s.list('signals').where((r) => r['item'] == item && (r['status'] == 'Confirmed' || r['status'] == 'Forecast Only'))) {
      add(gross, idx(r['dueDate']), numOf(r['qty']));
      hasDemand = true;
    }
    if (!hasDemand) {
      final daily = pol.isNotEmpty ? numOf(pol.first['dailyUse']) : 0;
      final fc = s.list('forecasts').where((r) => r['item'] == item && r['status'] == 'Approved').fold<num>(0, (a, r) => a + numOf(r['forecastQty']));
      final weekly = daily > 0 ? daily * 7 : (fc / 4.3).round();
      for (var i = 0; i < n; i++) {
        gross[i] += weekly;
      }
    }
    for (final r in s.list('openPOs').where((r) => r['item'] == item)) {
      add(sched, idx(r['expected'] ?? r['promised']), numOf(r['qty']) - numOf(r['received']));
    }
    for (final r in s.list('workOrders').where((r) => r['item'] == item && r['status'] != 'Completed')) {
      add(sched, idx(r['due']), numOf(r['qtyPlanned']) - numOf(r['qtyDone']));
    }
    for (final r in s.list('plannedOrders').where((r) => r['item'] == item && r['status'] != 'Released')) {
      add(planned, idx(r['due']), numOf(r['qty']));
      add(rel, idx(r['start']), numOf(r['qty']));
    }
    final proj = <num>[], net = <num>[];
    num prev = onHand;
    for (var i = 0; i < n; i++) {
      net.add((gross[i] - (prev + sched[i])).clamp(0, 1 << 30));
      prev = prev + sched[i] + planned[i] - gross[i];
      proj.add(prev);
    }
    final fmt = DateFormat('dd MMM');
    return _Phased(onHand, [for (var i = 0; i < n; i++) fmt.format(monday.add(Duration(days: 7 * i)))], gross, sched, planned, rel, proj, net);
  }
}

class _GridTab extends StatelessWidget {
  final _Phased p;
  const _GridTab({required this.p});

  @override
  Widget build(BuildContext context) {
    String f(num v) => v == 0 ? '–' : fmtNum(v);
    final rows = <List<Object?>>[
      ['Gross requirements', for (final v in p.gross) f(v)],
      ['Scheduled receipts (PO / WO)', for (final v in p.sched) f(v)],
      ['Projected on hand', for (final v in p.projected) fmtNum(v)],
      ['Net requirement', for (final v in p.net) f(v)],
      ['Planned order receipts', for (final v in p.planned) f(v)],
      ['Planned order releases', for (final v in p.releases) f(v)],
    ];
    return SectionCard(
      title: 'Weekly buckets',
      hint: 'Opening on hand ${fmtNum(p.onHand)}',
      padding: EdgeInsets.zero,
      child: PlanGrid(
        columns: ['Week starting', ...p.weeks],
        firstWidth: 250,
        rows: rows,
        boldRows: const {2, 3},
        cellColor: (r, c) {
          if (r == 2 && c > 0 && p.projected[c - 1] < 0) return AppColors.red;
          if (r == 3 && c > 0 && p.net[c - 1] > 0) return AppColors.amber;
          return null;
        },
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final PlanStore store;
  final String code;
  const _ItemCard({required this.store, required this.code});

  @override
  Widget build(BuildContext context) {
    final it = itemOf(code);
    final pol = store.list('invPolicies').where((r) => r['item'] == code).toList();
    final src = store.list('sourcing').where((r) => r['item'] == code && numOf(r['priority']) == 1).toList();
    final made = it != null && it.type != 'Raw Material';
    final p0 = pol.isEmpty ? <String, dynamic>{} : pol.first;
    final stock = store.list('stockPos').where((r) => r['item'] == code).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionCard(
        title: it == null ? code : '${it.code} · ${it.name}',
        hint: 'Read from the Make and Chain item master',
        child: KeyValueGrid(items: [
          ('Code', code),
          ('Name', it?.name ?? ''),
          ('Type', it?.type ?? ''),
          ('Unit of measure', it?.uom ?? ''),
          (made ? 'Manufacturing lead (days)' : 'Purchase lead (days)', '${it?.leadTime ?? ''}'),
          ('Lot-size rule', '${p0['lotRule'] ?? ''}'),
          ('Safety stock', '${p0['safetyStock'] ?? ''}'),
          ('Preferred supplier', src.isNotEmpty ? '${src.first['supplier']}' : (made ? 'Made in house' : '')),
          ('BOM version', made ? (code == 'SA-2003' ? 'v1 (phantom)' : 'v1 (active)') : 'n/a'),
          ('Routing', made && code != 'SA-2003' ? 'RT-$code' : '—'),
          ('Rate', it == null || it.rate == 0 ? '—' : fmtINR(it.rate)),
          ('ABC class', '${p0['abc'] ?? ''}'),
        ]),
      ),
      const SizedBox(height: 20),
      SectionCard(
        title: 'Stock by warehouse',
        padding: EdgeInsets.zero,
        child: stock.isEmpty
            ? const Padding(padding: EdgeInsets.all(20), child: Text('No stock lines for this item.'))
            : PlanGrid(
                columns: const ['Warehouse', 'On hand', 'Reserved', 'In transit', 'Quarantine', 'Available'],
                firstWidth: 230,
                rows: [
                  for (final r in stock)
                    [
                      r['warehouse'],
                      fmtNum(numOf(r['onHand'])),
                      fmtNum(numOf(r['reserved'])),
                      fmtNum(numOf(r['inTransit'])),
                      fmtNum(numOf(r['quarantine'])),
                      fmtNum(numOf(r['onHand']) - numOf(r['reserved']) - numOf(r['quarantine'])),
                    ]
                ],
              ),
      ),
    ]);
  }
}
