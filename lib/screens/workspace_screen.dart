import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../data/plan_access.dart';
import '../data/plan_core.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/empty_state.dart';
import '../widgets/plan/open_todo.dart';
import '../widgets/plan/entity_actions.dart';
import '../widgets/plan/plan_badge.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/section_card.dart';
import '../widgets/stat_card.dart';
import '../widgets/two_col_layout.dart';

/// Workspace: today's planning picture at a glance, with a way into every
/// shortage, approval, overload and failed event.
class WorkspaceScreen extends ConsumerWidget {
  const WorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');
    final first = s.userName.split(' ').first;
    final pending = s.pendingApprovals();
    final wcs = s.list('workCenters');
    final over = wcs.where((r) => fvd('workCenters', 'util', r) >= PlanSettings.overloadPct).length;
    final acc = s.list('accuracy');
    final accAvg = acc.isEmpty ? 0.0 : acc.map((r) => fvd('accuracy', 'accuracyPct', r)).reduce((a, b) => a + b) / acc.length;
    final failed = s.count('events', where: (e) => e['status'] == 'Failed' || e['status'] == 'Dead Letter' || e['status'] == 'Retry Pending');

    return PlanPage(
      hero: true,
      title: '$greeting, $first',
      subtitle: '${s.company} · ${s.plant}. Here is what needs a planner today.',
      actions: [
        OutlinedButton.icon(
          onPressed: () => goTo(ref, 'demand', tab: 'Forecasts'),
          icon: const Icon(Icons.trending_up_rounded, size: 16),
          label: const Text('Forecasts'),
        ),
        ElevatedButton.icon(
          onPressed: () => goTo(ref, 'mrp'),
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: const Text('Open MRP'),
        ),
      ],
      children: [
        statGrid([
          planStat(Icons.report_problem_outlined, '${s.openShortages}', 'Open material shortages', trend: 'Open',
              color: 'red', tone: s.openShortages > 0 ? StatTone.bad : StatTone.good, onTap: () => goTo(ref, 'mrp', tab: 'Material Shortages')),
          planStat(Icons.fact_check_outlined, '${pending.length}', 'Approvals waiting', trend: 'Pending',
              color: 'amber', tone: pending.isNotEmpty ? StatTone.warning : StatTone.good, onTap: () => goTo(ref, 'approvals')),
          planStat(Icons.precision_manufacturing_outlined, '$over', 'Overloaded work centres', trend: 'Over limit',
              color: 'purple', tone: over > 0 ? StatTone.bad : StatTone.good, onTap: () => goTo(ref, 'capacity', tab: 'Work Centers')),
          planStat(Icons.track_changes_outlined, '${accAvg.toStringAsFixed(0)}%', 'Forecast accuracy', trend: 'Average',
              color: 'green', onTap: () => goTo(ref, 'demand', tab: 'Forecast Accuracy')),
          planStat(Icons.timer_off_outlined, '${s.countStatus('workOrders', 'Delayed')}', 'Late work orders', trend: 'Delayed',
              color: 'red', tone: s.countStatus('workOrders', 'Delayed') > 0 ? StatTone.bad : StatTone.good, onTap: () => goTo(ref, 'tracker', tab: 'Work Orders')),
          planStat(Icons.local_shipping_outlined, '${s.countStatus('openPOs', 'Delayed')}', 'Late purchase orders', trend: 'Delayed',
              color: 'amber', tone: s.countStatus('openPOs', 'Delayed') > 0 ? StatTone.warning : StatTone.good, onTap: () => goTo(ref, 'procurement', tab: 'Open POs')),
          planStat(Icons.rocket_launch_outlined, '${s.count('prodPlans', where: (r) => r['makeStatus'] == 'Approved')}', 'Plans awaiting release', trend: 'Approved',
              color: 'blue', onTap: () => goTo(ref, 'tracker', tab: 'Production Plans')),
          planStat(Icons.rule_folder_outlined, '${s.countStatus('itemChecks', 'Blocked') + s.countStatus('wcChecks', 'Blocked') + s.countStatus('supplierChecks', 'Blocked')}', 'Master-data blockers', trend: 'Blocked',
              color: 'purple', tone: (s.countStatus('itemChecks', 'Blocked') + s.countStatus('wcChecks', 'Blocked') + s.countStatus('supplierChecks', 'Blocked')) > 0 ? StatTone.bad : StatTone.good),
        ]),
        TwoColLayout(
          left: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _FlowCard(store: s),
            const SizedBox(height: 18),
            _ApprovalsCard(store: s, items: pending),
            const SizedBox(height: 18),
            _ShortagesCard(store: s),
          ]),
          right: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _HealthCard(store: s, accuracy: accAvg, failed: failed),
            const SizedBox(height: 18),
            _UpcomingCard(store: s),
          ]),
        ),
      ],
    );
  }
}

/// Plan-to-Produce flow: where the plan stands at each step, tap to open.
class _FlowCard extends ConsumerWidget {
  final PlanStore store;
  const _FlowCard({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = store;
    final steps = <(String, String, String, IconData, String?)>[
      ('Demand', '${s.countStatus('signals', 'Confirmed')} signals', 'demand', Icons.bolt_outlined, null),
      ('Forecast', '${s.countStatus('forecasts', 'Approved')} approved', 'demand', Icons.trending_up_rounded, 'Forecasts'),
      ('MPS', '${s.countStatus('mps', 'Released')} released', 'mps', Icons.event_note_outlined, null),
      ('MRP', s.openShortages == 0 ? 'No shortages' : '${s.openShortages} shortages', 'mrp', Icons.account_tree_outlined, null),
      ('Capacity', '${s.count('workCenters')} work centres', 'capacity', Icons.precision_manufacturing_outlined, null),
      ('Procure', '${s.count('openPOs')} open POs', 'procurement', Icons.local_shipping_outlined, null),
      ('Schedule', '${s.count('schedDaily')} operations', 'scheduling', Icons.view_timeline_outlined, null),
      ('Release', '${s.count('events', where: (e) => e['direction'] == 'Outbound')} events sent', 'integration', Icons.rocket_launch_outlined, 'Event Monitor'),
    ];
    return SectionCard(
      title: 'Plan-to-Produce',
      hint: 'Open any step',
      child: LayoutBuilder(builder: (c, box) {
        final cols = box.maxWidth >= 640 ? 4 : 2;
        final w = (box.maxWidth - 12 * (cols - 1)) / cols;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (var i = 0; i < steps.length; i++)
            SizedBox(
              width: w,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => goTo(ref, steps[i].$3, tab: steps[i].$5),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(color: AppColors.blue50, borderRadius: BorderRadius.circular(8)),
                        child: Icon(steps[i].$4, size: 15, color: AppColors.blue600),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text('${i + 1}. ${steps[i].$1}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                    ]),
                    const SizedBox(height: 8),
                    Text(steps[i].$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: AppColors.textSoft)),
                  ]),
                ),
              ),
            ),
        ]);
      }),
    );
  }
}

class _ApprovalsCard extends ConsumerWidget {
  final PlanStore store;
  final List<PendingItem> items;
  const _ApprovalsCard({required this.store, required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardHeader(title: 'Waiting for your decision', hint: '${items.length} pending', onTap: () => goTo(ref, 'approvals')),
        if (items.isEmpty)
          const EmptyState(message: 'Nothing is waiting. You are all caught up.', compact: true)
        else
          for (final i in items.take(5))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: LayoutBuilder(builder: (c, box) {
                final actions = [for (final a in i.def.actions.where((a) => (a.primary || a.danger) && a.visible(i.rec) && store.canRun(i.def.id, a.approval))) a];
                final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i.def.titleOf(i.rec), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('${i.def.approvalLabel} · ${i.def.subtitleOf(i.rec)}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
                ]);
                final btns = Row(mainAxisSize: MainAxisSize.min, children: [
                  for (final a in actions)
                    IconButton(
                      tooltip: a.label,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => runPlanAction(context, store, i.def, a, i.rec),
                      icon: Icon(a.icon, size: 20, color: a.danger ? AppColors.red : AppColors.green),
                    ),
                ]);
                return Row(children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => openTodo(context, store, i.def, '${i.rec[i.def.codeKey]}'),
                      child: info,
                    ),
                  ),
                  btns,
                  Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textFaint),
                ]);
              }),
            ),
        const SizedBox(height: 6),
      ]),
    );
  }
}

class _ShortagesCard extends ConsumerWidget {
  final PlanStore store;
  const _ShortagesCard({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = store.list('shortages').where((r) => r['status'] == 'Open').take(5).toList();
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardHeader(title: 'Critical material shortages', hint: '${store.openShortages} open', onTap: () => goTo(ref, 'mrp', tab: 'Material Shortages')),
        if (open.isEmpty)
          const EmptyState(message: 'Every requirement is covered.', compact: true)
        else
          for (final r in open)
            InkWell(
              onTap: () => openRecord(ref, 'shortages', '${r['code']}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${r['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      Text('Needed by ${fmtDate(r['neededBy'])} · short ${fmtNum(numOf(r['required']) - numOf(r['available']))}',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  const PlanBadge('Open'),
                ]),
              ),
            ),
        const SizedBox(height: 6),
      ]),
    );
  }
}

class _HealthCard extends ConsumerWidget {
  final PlanStore store;
  final double accuracy;
  final int failed;
  const _HealthCard({required this.store, required this.accuracy, required this.failed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wcs = store.list('workCenters');
    final avail = wcs.fold<double>(0, (a, r) => a + dblOf(r['availableHrsWeek']));
    final planned = wcs.fold<double>(0, (a, r) => a + dblOf(r['plannedHrsWeek']));
    final util = avail == 0 ? 0.0 : planned / avail * 100;
    final pos = store.list('openPOs');
    final onTime = pos.isEmpty ? 100.0 : pos.where((r) => r['status'] != 'Delayed').length / pos.length * 100;
    final inv = store.list('invPolicies');
    final healthy = inv.isEmpty ? 100.0 : inv.where((r) => fv('invPolicies', 'status', r) == 'Healthy').length / inv.length * 100;
    Widget row(String label, double pct, String route) => InkWell(
          onTap: () => goTo(ref, route),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
                Text('${pct.round()}%', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (pct / 100).clamp(0, 1),
                  minHeight: 7,
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation(pct >= 85 ? AppColors.green : (pct >= 70 ? AppColors.amber : AppColors.red)),
                ),
              ),
            ]),
          ),
        );
    return SectionCard(
      title: 'Plan health',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        row('Forecast accuracy', accuracy, 'demand'),
        row('Capacity used this week', util, 'capacity'),
        row('POs on time', onTime, 'procurement'),
        row('Items with healthy stock', healthy, 'inventory'),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => goTo(ref, 'integration'),
          child: Row(children: [
            Icon(failed > 0 ? Icons.sync_problem_outlined : Icons.check_circle_outline_rounded, size: 18, color: failed > 0 ? AppColors.amber : AppColors.green),
            const SizedBox(width: 8),
            Expanded(
              child: Text(failed > 0 ? '$failed integration events need attention' : 'All integrations are healthy',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSoft)),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _UpcomingCard extends ConsumerWidget {
  final PlanStore store;
  const _UpcomingCard({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = apiDate(today());
    final events = [...store.list('calEvents')]
      ..removeWhere((e) => '${e['date']}'.compareTo(t) < 0)
      ..sort((a, b) => '${a['date']}'.compareTo('${b['date']}'));
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const CardHeader(title: 'Coming up'),
        if (events.isEmpty)
          const EmptyState(message: 'No upcoming events.', compact: true)
        else
          for (final e in events.take(5))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              child: Row(children: [
                Container(
                  width: 44,
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  decoration: BoxDecoration(color: AppColors.blue50, borderRadius: BorderRadius.circular(8)),
                  child: Column(children: [
                    Text(fmtDate(e['date']).split(' ').first, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.blue600)),
                    Text(fmtDate(e['date']).split(' ')[1].toUpperCase(), style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.blue600)),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${e['event']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Text('${e['type']} · ${e['source'] ?? 'Plan'}', style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
                  ]),
                ),
              ]),
            ),
        const SizedBox(height: 6),
      ]),
    );
  }
}
