import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/plan/plan_badge.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/section_card.dart';
import '../widgets/stat_card.dart';

/// Capacity Planning: finite-capacity view of work centres, machines,
/// workforce (from HRMS) and shifts.
class CapacityScreen extends ConsumerWidget {
  const CapacityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final wcs = s.list('workCenters');
    final over = wcs.where((r) => fvd('workCenters', 'util', r) >= PlanSettings.overloadPct).length;
    final near = wcs.where((r) {
      final u = fvd('workCenters', 'util', r);
      return u >= PlanSettings.nearCapacityPct && u < PlanSettings.overloadPct;
    }).length;
    final avail = wcs.fold<double>(0, (a, r) => a + dblOf2(r['availableHrsWeek']));
    final planned = wcs.fold<double>(0, (a, r) => a + dblOf2(r['plannedHrsWeek']));
    final overall = avail == 0 ? 0.0 : planned / avail * 100;
    final gaps = s.count('resources', where: (r) => fvd('resources', 'gap', r) < 0 || dblOf2(r['required']) > dblOf2(r['available']));
    return PlanPage(
      title: 'Capacity Planning',
      subtitle: 'Check planned load against work-centre, machine and workforce capacity before releasing orders.',
      children: [
        statGrid([
          planStat(Icons.speed_rounded, '${overall.toStringAsFixed(0)}%', 'Overall utilisation', color: 'blue'),
          planStat(Icons.dangerous_outlined, '$over', 'Overloaded work centres', color: 'red', tone: over > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.warning_amber_rounded, '$near', 'Near capacity', color: 'amber', tone: near > 0 ? StatTone.warning : StatTone.good),
          planStat(Icons.groups_outlined, '$gaps', 'Workforce gaps (HRMS)', color: 'purple', tone: gaps > 0 ? StatTone.warning : StatTone.good),
        ]),
        PlanTabs(viewId: 'capacity', specs: [
          PlanTabSpec('Overview', (_) => _Overview(store: s)),
          entityTabSpec(s, 'workCenters', 'Work Centers', badge: over),
          entityTabSpec(s, 'machines', 'Machines'),
          entityTabSpec(s, 'resources', 'Workforce', badge: gaps),
          entityTabSpec(s, 'shifts', 'Shifts'),
          entityTabSpec(s, 'loadLevel', 'Load Leveling', badge: s.countStatus('loadLevel', 'Suggested')),
          entityTabSpec(s, 'maintWindows', 'Maintenance'),
        ]),
      ],
    );
  }
}

double dblOf2(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

class _Overview extends StatelessWidget {
  final PlanStore store;
  const _Overview({required this.store});

  @override
  Widget build(BuildContext context) {
    final wcs = store.list('workCenters');
    final sorted = [...wcs]..sort((a, b) => fvd('workCenters', 'util', b).compareTo(fvd('workCenters', 'util', a)));
    return SectionCard(
      title: 'Load by work centre',
      hint: 'Planned hours vs available hours this week',
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in sorted)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: LayoutBuilder(builder: (c, box) {
                final narrow = box.maxWidth < 560;
                final util = fvd('workCenters', 'util', r);
                final name = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r['workCenter']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                    Text('${r['plant']} · ${r['plannedHrsWeek']} / ${r['availableHrsWeek']} h',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
                  ],
                );
                final bar = ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: (util.clamp(0, 100)) / 100,
                    minHeight: 10,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation(util >= PlanSettings.overloadPct
                        ? AppColors.red
                        : (util >= PlanSettings.nearCapacityPct ? AppColors.amber : AppColors.green)),
                  ),
                );
                final tail = Row(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                      width: 44,
                      child: Text('${util.round()}%', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                  const SizedBox(width: 10),
                  PlanBadge('${fv('workCenters', 'status', r)}'),
                ]);
                if (narrow) {
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [Expanded(child: name), tail]),
                    const SizedBox(height: 8),
                    bar,
                  ]);
                }
                return Row(children: [
                  SizedBox(width: 280, child: name),
                  const SizedBox(width: 16),
                  Expanded(child: bar),
                  const SizedBox(width: 16),
                  SizedBox(width: 190, child: Align(alignment: Alignment.centerRight, child: tail)),
                ]);
              }),
            ),
          if (wcs.isEmpty) const Text('No work centres configured.'),
          const SizedBox(height: 6),
          Text(
            'Thresholds: near capacity at ${PlanSettings.nearCapacityPct.round()}%, overloaded at ${PlanSettings.overloadPct.round()}% (Planning Settings).',
            style: TextStyle(fontSize: 12, color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}
