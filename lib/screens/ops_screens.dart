import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../data/plan_core.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/charts/simple_bar_chart.dart';
import '../widgets/plan/plan_grid.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/section_card.dart';
import '../widgets/stat_card.dart';

// Screens 18-25 of SCREEN_SPEC.md (the workbench has its own file).

// ── Release & Execution Tracker ─────────────────────────────────────────
class TrackerScreen extends ConsumerWidget {
  const TrackerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final ready = s.countStatus('releaseQueue', 'Ready');
    final blocked = s.countStatus('releaseQueue', 'Blocked');
    final delayed = s.countStatus('workOrders', 'Delayed');
    return PlanPage(
      title: 'Release & Execution Tracker',
      subtitle: 'Follow each approved plan through Make and Chain: plans, work orders, requisitions, purchase orders and transfers.',
      children: [
        statGrid([
          planStat(Icons.rocket_launch_outlined, '${s.count('prodPlans', where: (r) => r['makeStatus'] == 'Released')} / ${s.count('prodPlans')}', 'Plans released to Make', color: 'green'),
          planStat(Icons.precision_manufacturing_outlined, '${s.count('workOrders', where: (r) => r['status'] != 'Completed')}', 'Work orders open', color: 'blue'),
          planStat(Icons.timer_off_outlined, '$delayed', 'Delayed work orders', color: 'red', tone: delayed > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.block_outlined, '$blocked', 'Blocked in release queue', color: 'amber', trend: '$ready ready', tone: StatTone.neutral),
        ]),
        PlanTabs(viewId: 'tracker', specs: [
          entityTabSpec(s, 'prodPlans', 'Production Plans'),
          entityTabSpec(s, 'workOrders', 'Work Orders', badge: delayed),
          entityTabSpec(s, 'prDocs', 'PRs & POs'),
          entityTabSpec(s, 'transfers', 'Transfers'),
          entityTabSpec(s, 'releaseQueue', 'Release Queue', badge: ready),
        ]),
      ],
    );
  }
}

// ── Master Data Readiness ───────────────────────────────────────────────
class ReadinessScreen extends ConsumerWidget {
  const ReadinessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    int blocked(String e) => s.countStatus(e, 'Blocked');
    final total = s.count('itemChecks') + s.count('wcChecks') + s.count('supplierChecks');
    final bad = blocked('itemChecks') + blocked('wcChecks') + blocked('supplierChecks');
    return PlanPage(
      title: 'Master Data Readiness',
      subtitle: 'What stops MRP and scheduling from planning an item, work centre or supplier. Read only: fix each blocker in Make or Chain.',
      children: [
        statGrid([
          planStat(Icons.fact_check_outlined, '${total - bad} / $total', 'Records ready to plan', color: 'green'),
          planStat(Icons.block_outlined, '$bad', 'Blocked records', color: 'red', tone: bad > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.sync_problem_outlined, '${s.list('syncStatus').fold<int>(0, (a, r) => a + numOf(r['mismatches']))}', 'Sync mismatches', color: 'amber'),
          planStat(Icons.cloud_off_outlined, '${s.countStatus('syncStatus', 'Failed')}', 'Failed reads', color: 'purple'),
        ]),
        PlanTabs(viewId: 'readiness', specs: [
          PlanTabSpec('Summary', (_) => _ReadinessSummary(store: s)),
          entityTabSpec(s, 'itemChecks', 'Item Checks', badge: blocked('itemChecks')),
          entityTabSpec(s, 'wcChecks', 'Work Centre Checks', badge: blocked('wcChecks')),
          entityTabSpec(s, 'supplierChecks', 'Supplier Checks', badge: blocked('supplierChecks')),
          entityTabSpec(s, 'syncStatus', 'Sync Status'),
        ]),
      ],
    );
  }
}

class _ReadinessSummary extends StatelessWidget {
  final PlanStore store;
  const _ReadinessSummary({required this.store});

  @override
  Widget build(BuildContext context) {
    final groups = <(String, String)>[('itemChecks', 'Items'), ('wcChecks', 'Work centres'), ('supplierChecks', 'Suppliers')];
    final blockers = <(String, String, String)>[];
    for (final (e, label) in groups) {
      for (final r in store.list(e).where((r) => r['status'] == 'Blocked')) {
        blockers.add((label, '${r['name'] ?? r['workCenter'] ?? r['supplier']}', '${r['blockers']}'));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionCard(
        title: 'Readiness by area',
        padding: EdgeInsets.zero,
        child: PlanGrid(
          columns: const ['Area', 'Ready', 'Blocked', 'Total'],
          firstWidth: 220,
          rows: [
            for (final (e, label) in groups)
              [label, store.countStatus(e, 'Ready'), store.countStatus(e, 'Blocked'), store.count(e)]
          ],
          cellColor: (r, c) => c == 2 && (store.countStatus(groups[r].$1, 'Blocked') > 0) ? AppColors.red : null,
        ),
      ),
      const SizedBox(height: 20),
      SectionCard(
        title: 'Blockers to clear',
        hint: '${blockers.length} open',
        child: blockers.isEmpty
            ? const Text('Nothing is blocking the plan.')
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final b in blockers)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 96, child: Text(b.$1, style: TextStyle(fontSize: 12, color: AppColors.textFaint, fontWeight: FontWeight.w600))),
                      Expanded(
                        child: Text.rich(TextSpan(children: [
                          TextSpan(text: '${b.$2}  ', style: const TextStyle(fontWeight: FontWeight.w700)),
                          TextSpan(text: b.$3),
                        ]), style: const TextStyle(fontSize: 13, height: 1.4)),
                      ),
                    ]),
                  ),
              ]),
      ),
    ]);
  }
}

// ── Supplier Planning ───────────────────────────────────────────────────
class SupplierScreen extends ConsumerWidget {
  const SupplierScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final rows = s.list('scorecard');
    final avg = rows.isEmpty ? 0 : rows.fold<num>(0, (a, r) => a + numOf(r['otd'])) / rows.length;
    final over = s.countStatus('commitments', 'Over Limit');
    return PlanPage(
      title: 'Supplier Planning',
      subtitle: 'How each supplier performs, how much of their capacity is committed, and the quotes behind the rates.',
      children: [
        statGrid([
          planStat(Icons.storefront_outlined, '${rows.length}', 'Suppliers scored', color: 'blue'),
          planStat(Icons.schedule_outlined, '${avg.round()}%', 'Average on-time delivery', color: 'green'),
          planStat(Icons.stacked_bar_chart_rounded, '$over', 'Over committed limit', color: 'red', tone: over > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.request_quote_outlined, '${s.countStatus('quotes', 'Open')}', 'Open quotes', color: 'amber'),
        ]),
        PlanTabs(viewId: 'suppliers', specs: [
          entityTabSpec(s, 'scorecard', 'Scorecard'),
          entityTabSpec(s, 'commitments', 'Capacity & Commitments', badge: over),
          entityTabSpec(s, 'quotes', 'Quotes'),
          PlanTabSpec('Performance Trend', (code) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SectionCard(
                  title: 'On-time delivery by supplier',
                  hint: 'Latest score, %',
                  child: SimpleBarChart(
                    values: [for (final r in rows) numOf(r['otd'])],
                    labels: [for (final r in rows) '${r['vendor']}'.split(' ').first],
                    showValues: true,
                    valueSuffix: '%',
                  ),
                ),
                const SizedBox(height: 20),
                entityTabSpec(s, 'supplierTrend', 'Performance Trend').builder(code),
              ])),
        ]),
      ],
    );
  }
}

// ── Job-work Planning ───────────────────────────────────────────────────
class JobworkScreen extends ConsumerWidget {
  const JobworkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final out = s.list('jobMaterial').fold<num>(0, (a, r) => a + numOf(r['qty']));
    final late = s.countStatus('jobMaterial', 'Delayed');
    return PlanPage(
      title: 'Job-work Planning',
      subtitle: 'Plan the operations sent to job workers (galvanizing, powder coating), the material sitting with them and their capacity.',
      children: [
        statGrid([
          planStat(Icons.send_outlined, '${s.count('jobOps', where: (r) => r['status'] == 'Sent' || r['status'] == 'Partially Received')}', 'Jobs at job workers', color: 'blue'),
          planStat(Icons.inventory_outlined, fmtNum(out), 'Units outstanding', color: 'purple'),
          planStat(Icons.timer_off_outlined, '$late', 'Delayed returns', color: 'red', tone: late > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.speed_outlined, '${s.count('jobCapacity', where: (r) => r['status'] != 'Available')}', 'Workers near capacity', color: 'amber'),
        ]),
        PlanTabs(viewId: 'jobwork', specs: [
          entityTabSpec(s, 'jobOps', 'Outsourced Operations'),
          entityTabSpec(s, 'jobMaterial', 'Material at Job Worker', badge: late),
          entityTabSpec(s, 'jobCapacity', 'Job-work Capacity'),
        ]),
      ],
    );
  }
}

// ── Distribution Network ────────────────────────────────────────────────
class DistributionScreen extends ConsumerWidget {
  const DistributionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final low = s.countStatus('stores', 'Low Stock');
    return PlanPage(
      title: 'Distribution Network',
      subtitle: 'Store stock and sales from Retail, the lanes from the finished-goods warehouse, and the transfers planned between them.',
      children: [
        statGrid([
          planStat(Icons.storefront_outlined, '${s.count('stores')}', 'Stores', color: 'blue'),
          planStat(Icons.production_quantity_limits_outlined, '$low', 'Stores low on stock', color: 'red', tone: low > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.alt_route_rounded, '${s.count('lanes', where: (r) => r['status'] == 'Active')}', 'Active lanes', color: 'purple'),
          planStat(Icons.local_shipping_outlined, '${s.count('transferPlan', where: (r) => r['status'] != 'Dispatched')}', 'Transfers to send', color: 'amber'),
        ]),
        PlanTabs(viewId: 'distribution', specs: [
          entityTabSpec(s, 'stores', 'Stores', badge: low),
          entityTabSpec(s, 'lanes', 'Lanes'),
          entityTabSpec(s, 'transferPlan', 'Transfer Plan'),
          entityTabSpec(s, 'sellThrough', 'Store Sell-through'),
        ]),
      ],
    );
  }
}

// ── Plan Versions ───────────────────────────────────────────────────────
class VersionsScreen extends ConsumerStatefulWidget {
  const VersionsScreen({super.key});

  @override
  ConsumerState<VersionsScreen> createState() => _VersionsState();
}

class _VersionsState extends ConsumerState<VersionsScreen> {
  String? _a, _b;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(planStoreProvider);
    final names = [for (final r in s.list('versions')) '${r['name']}'];
    return PlanPage(
      title: 'Plan Versions',
      subtitle: 'Freeze a plan, branch a scenario from it, compare two versions side by side and see what was rolled back.',
      children: [
        statGrid([
          planStat(Icons.layers_outlined, '${s.count('versions')}', 'Versions', color: 'blue'),
          planStat(Icons.lock_outline_rounded, '${s.count('versions', where: (r) => r['frozen'] == 'Yes')}', 'Frozen', color: 'purple'),
          planStat(Icons.edit_note_rounded, '${s.countStatus('versions', 'Draft')}', 'Drafts', color: 'amber'),
          planStat(Icons.history_rounded, '${s.count('rollbackLog')}', 'Log entries', color: 'green'),
        ]),
        PlanTabs(viewId: 'versions', specs: [
          entityTabSpec(s, 'versions', 'Versions'),
          PlanTabSpec('Compare', (_) => _Compare(store: s, names: names, a: _a, b: _b, onA: (v) => setState(() => _a = v), onB: (v) => setState(() => _b = v))),
          entityTabSpec(s, 'rollbackLog', 'Rollback Log'),
        ]),
      ],
    );
  }
}

class _Compare extends StatelessWidget {
  final PlanStore store;
  final List<String> names;
  final String? a, b;
  final ValueChanged<String?> onA, onB;
  const _Compare({required this.store, required this.names, required this.a, required this.b, required this.onA, required this.onB});

  Rec? _find(String? n) {
    for (final r in store.list('versions')) {
      if (r['name'] == n) return r;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (names.length < 2) return const SectionCard(child: Text('Create at least two versions to compare.'));
    final an = a ?? names[0], bn = b ?? names[1];
    final ra = _find(an)!, rb = _find(bn)!;
    num v(Rec r, String k) => numOf(r[k]);
    String d(num x, {bool money = false}) => '${x > 0 ? '+' : ''}${money ? fmtINR(x) : fmtNum(x)}';
    final rows = <List<Object?>>[
      ['Demand (units)', fmtNum(v(ra, 'demand')), fmtNum(v(rb, 'demand')), d(v(rb, 'demand') - v(ra, 'demand'))],
      ['Supply (units)', fmtNum(v(ra, 'supply')), fmtNum(v(rb, 'supply')), d(v(rb, 'supply') - v(ra, 'supply'))],
      ['Gap (supply − demand)', fmtNum(v(ra, 'supply') - v(ra, 'demand')), fmtNum(v(rb, 'supply') - v(rb, 'demand')), d((v(rb, 'supply') - v(rb, 'demand')) - (v(ra, 'supply') - v(ra, 'demand')))],
      ['Capacity load', '${v(ra, 'capacity')}%', '${v(rb, 'capacity')}%', '${v(rb, 'capacity') - v(ra, 'capacity') > 0 ? '+' : ''}${v(rb, 'capacity') - v(ra, 'capacity')} pts'],
      ['Plan cost', fmtINR(v(ra, 'cost')), fmtINR(v(rb, 'cost')), d(v(rb, 'cost') - v(ra, 'cost'), money: true)],
    ];
    Widget pick(String label, String value, ValueChanged<String?> on) => ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280, minWidth: 200),
          child: DropdownButtonFormField<String>(
            key: ValueKey('$label-$value'),
            isExpanded: true,
            initialValue: value,
            decoration: InputDecoration(labelText: label, isDense: true),
            items: [for (final n in names) DropdownMenuItem(value: n, child: Text(n, overflow: TextOverflow.ellipsis))],
            onChanged: on,
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionCard(
        title: 'Compare two versions',
        child: Wrap(spacing: 16, runSpacing: 12, children: [pick('Version A', an, onA), pick('Version B', bn, onB)]),
      ),
      const SizedBox(height: 20),
      SectionCard(
        title: 'Differences',
        hint: 'B compared with A',
        padding: EdgeInsets.zero,
        child: PlanGrid(
          columns: ['Measure', an, bn, 'Change'],
          rows: rows,
          firstWidth: 220,
          colWidth: 150,
          cellColor: (r, c) => c == 3 && '${rows[r][3]}'.startsWith('+') ? AppColors.amber : null,
        ),
      ),
    ]);
  }
}

// ── Cost & Budget Outlook ───────────────────────────────────────────────
class CostScreen extends ConsumerWidget {
  const CostScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    num tot(String k) => s.list('costOutlook').fold<num>(0, (a, r) => a + numOf(r[k]));
    final plan = s.list('budgetVsPlan').fold<num>(0, (a, r) => a + numOf(r['plan']));
    final bud = s.list('budgetVsPlan').fold<num>(0, (a, r) => a + numOf(r['budget']));
    final crit = s.countStatus('budgetVsPlan', 'Critical');
    return PlanPage(
      title: 'Cost & Budget Outlook',
      subtitle: 'Planned material, labour and overhead cost against the Finance budget. Read only: Plan never posts to the ledger.',
      children: [
        statGrid([
          planStat(Icons.payments_outlined, fmtINR(tot('material') + tot('labour') + tot('overhead')), 'Planned cost, 2 months', color: 'blue'),
          planStat(Icons.category_outlined, fmtINR(tot('material')), 'Material', color: 'purple'),
          planStat(Icons.account_balance_wallet_outlined, fmtINR(plan - bud), 'Plan vs budget', color: 'amber', tone: plan > bud ? StatTone.bad : StatTone.good),
          planStat(Icons.report_problem_outlined, '$crit', 'Critical budget lines', color: 'red', tone: crit > 0 ? StatTone.bad : StatTone.good),
        ]),
        PlanTabs(viewId: 'cost', specs: [
          entityTabSpec(s, 'costOutlook', 'Cost Outlook'),
          entityTabSpec(s, 'budgetVsPlan', 'Budget vs Plan', badge: crit),
          entityTabSpec(s, 'ledgerLines', 'Ledger Lines'),
        ]),
      ],
    );
  }
}

// ── Notifications & Tasks ───────────────────────────────────────────────
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final open = s.count('tasks', where: (r) => r['status'] != 'Done');
    final unread = s.countStatus('alertRows', 'Unread');
    final mentions = s.countStatus('mentions', 'Unread');
    return PlanPage(
      title: 'Notifications & Tasks',
      subtitle: 'Your open tasks, the alerts raised by notification rules, and comments that mention you.',
      children: [
        statGrid([
          planStat(Icons.task_alt_outlined, '$open', 'Open tasks', color: 'blue'),
          planStat(Icons.notifications_active_outlined, '$unread', 'Unread alerts', color: 'red', tone: unread > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.alternate_email_rounded, '$mentions', 'Unread mentions', color: 'purple'),
          planStat(Icons.event_busy_outlined, '${s.count('tasks', where: (r) => r['status'] != 'Done' && (parseAnyDate(r['due'])?.isBefore(today()) ?? false))}', 'Overdue tasks', color: 'amber'),
        ]),
        PlanTabs(viewId: 'tasks', specs: [
          entityTabSpec(s, 'tasks', 'My Tasks', badge: open),
          entityTabSpec(s, 'alertRows', 'Alerts', badge: unread),
          entityTabSpec(s, 'mentions', 'Mentions', badge: mentions),
        ]),
      ],
    );
  }
}
