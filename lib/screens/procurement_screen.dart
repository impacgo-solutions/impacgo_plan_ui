import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/plan_core.dart';
import '../providers/plan_providers.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/stat_card.dart';

/// Procurement Planning: vendor plan and open-PO coverage. Planning does not
/// raise POs; approved purchase suggestions go to Chain as requisitions.
class ProcurementScreen extends ConsumerWidget {
  const ProcurementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final delayed = s.count('openPOs', where: (r) => r['status'] == 'Delayed');
    final openQty = s.list('openPOs').fold<num>(0, (a, r) => a + (numOf(r['qty']) - numOf(r['received'])));
    final reqs = s.countStatus('suggPurchase', 'Approved');
    return PlanPage(
      title: 'Procurement Planning',
      subtitle: 'Plan what to buy from whom, and track open purchase orders against the dates MRP needs.',
      actions: [
        OutlinedButton.icon(
          onPressed: () => goTo(ref, 'mrp', tab: 'Planned Purchases'),
          icon: const Icon(Icons.shopping_cart_outlined, size: 16),
          label: const Text('Planned purchases'),
        ),
      ],
      children: [
        statGrid([
          planStat(Icons.storefront_outlined, '${s.count('vendorPlan')}', 'Vendors in plan', color: 'blue'),
          planStat(Icons.receipt_long_outlined, '${s.count('openPOs')}', 'Open purchase orders', color: 'purple'),
          planStat(Icons.schedule_outlined, '$delayed', 'Delayed deliveries', color: 'red', tone: delayed > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.send_outlined, '$reqs', 'Requisitions sent to Chain', color: 'green', trend: '${openQty.round()} units open', tone: StatTone.neutral),
        ]),
        PlanTabs(viewId: 'procurement', specs: [
          entityTabSpec(s, 'vendorPlan', 'Vendor Plan'),
          entityTabSpec(s, 'openPOs', 'Open POs', badge: delayed),
          entityTabSpec(s, 'purchReqs', 'Requisitions'),
          entityTabSpec(s, 'expedite', 'Expedite Board', badge: s.countStatus('expedite', 'Open')),
          entityTabSpec(s, 'sourcing', 'Sourcing'),
        ]),
      ],
    );
  }
}
