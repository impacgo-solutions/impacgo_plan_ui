import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../data/plan_core.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/section_card.dart';

/// Sales & Operations Planning: what-if scenarios and the monthly S&OP cycle
/// (demand review -> supply review -> pre-S&OP -> executive meeting).
class SopScreen extends ConsumerWidget {
  const SopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final steps = s.list('sopCycle');
    final done = steps.where((r) => r['status'] == 'Completed').length;
    final pending = s.countStatus('scenarios', 'Pending Approval');
    return PlanPage(
      title: 'Sales & Operations Planning',
      subtitle: 'Compare demand and supply scenarios, agree one plan and run the monthly S&OP cycle.',
      children: [
        statGrid([
          planStat(Icons.science_outlined, '${s.count('scenarios')}', 'Scenarios modelled', color: 'purple'),
          planStat(Icons.pending_actions_outlined, '$pending', 'Awaiting approval', color: 'amber'),
          planStat(Icons.verified_outlined, '${s.countStatus('scenarios', 'Approved')}', 'Approved plans', color: 'green'),
          planStat(Icons.flag_outlined, '$done / ${steps.length}', 'Cycle steps completed', color: 'blue'),
        ]),
        PlanTabs(viewId: 'sop', specs: [
          entityTabSpec(s, 'scenarios', 'Scenarios', badge: pending),
          PlanTabSpec('S&OP Cycle', (code) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Stepper(store: s),
                  const SizedBox(height: 20),
                  entityTabSpec(s, 'sopCycle', 'S&OP Cycle').builder(code),
                ],
              )),
          entityTabSpec(s, 'gapAnalysis', 'Gap Analysis', badge: s.countStatus('gapAnalysis', 'Open')),
          entityTabSpec(s, 'meetingPack', 'Meeting Pack'),
        ]),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  final PlanStore store;
  const _Stepper({required this.store});

  @override
  Widget build(BuildContext context) {
    final steps = store.list('sopCycle');
    if (steps.isEmpty) return const SizedBox.shrink();
    return SectionCard(
      title: 'Monthly cycle',
      hint: 'Current step is highlighted',
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(builder: (c, box) {
        final vertical = box.maxWidth < 640;
        Widget node(Rec r, int i) {
          final done = r['status'] == 'Completed';
          final active = r['status'] == 'In Progress';
          final color = done ? AppColors.green : (active ? AppColors.blue600 : AppColors.textFaint);
          return Row(mainAxisSize: vertical ? MainAxisSize.max : MainAxisSize.min, children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: done || active ? color : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 1.5),
              ),
              child: done
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : Text('${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : color)),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text('${r['step']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                Text('${r['owner']} · ${fmtDate(r['dueDate'])}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
              ]),
            ),
          ]);
        }

        if (vertical) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < steps.length; i++) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: node(steps[i], i)),
          ]);
        }
        return Wrap(spacing: 28, runSpacing: 14, children: [
          for (var i = 0; i < steps.length; i++) ConstrainedBox(constraints: const BoxConstraints(maxWidth: 230), child: node(steps[i], i)),
        ]);
      }),
    );
  }
}
