import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/plan_providers.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/stat_card.dart';

/// Inventory Planning: safety stock / reorder policy per item and the
/// replenishment suggested for each store and warehouse location.
class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    String st(r) => '${fv('invPolicies', 'status', r)}';
    final critical = s.count('invPolicies', where: (r) => st(r) == 'Critical');
    final reorder = s.count('invPolicies', where: (r) => st(r) == 'Reorder');
    final excess = s.count('invPolicies', where: (r) => st(r) == 'Excess');
    final pending = s.count('replenish', where: (r) => r['status'] != 'Approved' && r['status'] != 'Released' && r['status'] != 'Rejected');
    return PlanPage(
      title: 'Inventory Planning',
      subtitle: 'Keep stock between safety level and maximum: policies per item, replenishment per location.',
      children: [
        statGrid([
          planStat(Icons.error_outline_rounded, '$critical', 'Below safety stock', color: 'red', tone: critical > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.shopping_basket_outlined, '$reorder', 'At or below reorder point', color: 'amber', tone: reorder > 0 ? StatTone.warning : StatTone.good),
          planStat(Icons.inventory_outlined, '$excess', 'Excess stock', color: 'blue', tone: StatTone.neutral),
          planStat(Icons.move_up_outlined, '$pending', 'Replenishments to action', color: 'purple'),
        ]),
        PlanTabs(viewId: 'inventory', specs: [
          entityTabSpec(s, 'invPolicies', 'Policies', badge: critical),
          entityTabSpec(s, 'replenish', 'Replenishment', badge: pending),
          entityTabSpec(s, 'stockPos', 'Stock Position'),
          entityTabSpec(s, 'excessObs', 'Excess & Obsolete'),
          entityTabSpec(s, 'abcxyz', 'ABC / XYZ'),
        ]),
      ],
    );
  }
}
