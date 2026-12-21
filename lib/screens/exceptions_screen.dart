import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/plan_providers.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/stat_card.dart';

/// Planning exceptions: material shortages, capacity overloads, late POs and
/// integration failures that need a planner's decision.
class ExceptionsScreen extends ConsumerWidget {
  const ExceptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    int sev(String v) => s.count('exceptions', where: (r) => r['severity'] == v && r['status'] != 'Resolved');
    final open = s.openExceptions;
    return PlanPage(
      title: 'Planning Exceptions',
      subtitle: 'Everything that threatens the plan, ranked by severity, with an owner and a resolution trail.',
      children: [
        statGrid([
          planStat(Icons.notifications_active_outlined, '$open', 'Open exceptions', color: 'blue'),
          planStat(Icons.priority_high_rounded, '${sev('High')}', 'High severity', color: 'red', tone: sev('High') > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.report_gmailerrorred_outlined, '${sev('Medium')}', 'Medium severity', color: 'amber'),
          planStat(Icons.task_alt_rounded, '${s.countStatus('exceptions', 'Resolved')}', 'Resolved', color: 'green'),
        ]),
        PlanTabs(viewId: 'exceptions', specs: [
          entityTabSpec(s, 'exceptions', 'Exceptions', badge: open),
        ]),
      ],
    );
  }
}
