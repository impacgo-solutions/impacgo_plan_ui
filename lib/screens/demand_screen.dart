import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/plan_providers.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';

/// Demand Planning: signals consumed from Sales/CRM/Retail, statistical
/// forecasts and their approval, forecast models, seasonality and accuracy.
class DemandScreen extends ConsumerWidget {
  const DemandScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final acc = s.list('accuracy');
    final avg = acc.isEmpty ? 0.0 : acc.map((r) => fvd('accuracy', 'accuracyPct', r)).reduce((a, b) => a + b) / acc.length;
    final pending = s.countStatus('forecasts', 'Pending Approval');
    return PlanPage(
      title: 'Demand Planning',
      subtitle: 'Turn sales, CRM and retail demand into an approved forecast the whole plan runs on.',
      children: [
        statGrid([
          planStat(Icons.bolt_outlined, '${s.countStatus('signals', 'Confirmed')}', 'Confirmed demand signals', color: 'blue'),
          planStat(Icons.pending_actions_outlined, '$pending', 'Forecasts awaiting approval',
              color: 'amber', tone: pending > 0 ? null : null),
          planStat(Icons.track_changes_outlined, '${avg.toStringAsFixed(1)}%', 'Average forecast accuracy', color: 'green'),
          planStat(Icons.psychology_outlined, '${s.countStatus('models', 'Active')}', 'Active forecast models', color: 'purple'),
        ]),
        PlanTabs(viewId: 'demand', specs: [
          entityTabSpec(s, 'signals', 'Demand Signals'),
          entityTabSpec(s, 'forecasts', 'Forecasts', badge: pending),
          entityTabSpec(s, 'models', 'Forecast Models'),
          entityTabSpec(s, 'seasonal', 'Seasonality'),
          entityTabSpec(s, 'accuracy', 'Forecast Accuracy'),
          entityTabSpec(s, 'demandNet', 'Demand Netting'),
          entityTabSpec(s, 'promos', 'Promotions & Events'),
        ]),
      ],
    );
  }
}
