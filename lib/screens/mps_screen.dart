import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/plan_providers.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/stat_card.dart';

/// Master Production Schedule: what will be built each period, and the
/// available-to-promise that Sales can commit to.
class MpsScreen extends ConsumerWidget {
  const MpsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final short = s.count('atp', where: (r) => fvd('atp', 'atp', r) < 0);
    final pending = s.countStatus('mps', 'Pending Approval');
    return PlanPage(
      title: 'Master Production Schedule',
      subtitle: 'Firm the production plan per item and period, release it to MRP and Make, and see what is promisable.',
      children: [
        statGrid([
          planStat(Icons.pending_actions_outlined, '$pending', 'Awaiting approval', color: 'amber'),
          planStat(Icons.lock_outline_rounded, '${s.countStatus('mps', 'Firmed')}', 'Firmed plans', color: 'purple'),
          planStat(Icons.verified_outlined, '${s.countStatus('mps', 'Released')}', 'Released to Make', color: 'green'),
          planStat(Icons.remove_shopping_cart_outlined, '$short', 'Periods short on ATP',
              color: 'red', tone: short > 0 ? StatTone.bad : StatTone.good),
        ]),
        PlanTabs(viewId: 'mps', specs: [
          entityTabSpec(s, 'mps', 'Master Schedule', badge: pending),
          entityTabSpec(s, 'atp', 'Available to Promise', badge: short),
          entityTabSpec(s, 'roughCut', 'Rough-cut Capacity'),
          entityTabSpec(s, 'timeFences', 'Time Fences'),
        ]),
      ],
    );
  }
}
