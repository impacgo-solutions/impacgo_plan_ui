import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';
import '../data/plan_core.dart';
import '../data/plan_access.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/modal/form_dialog_shell.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/stat_card.dart';
import '../widgets/toast/toast_service.dart';

/// Material Requirement Planning: net requirements (shortages), the planned
/// purchase / production / transfer orders MRP suggests, and the run history.
class MrpScreen extends ConsumerWidget {
  const MrpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final runs = s.list('mrpRuns');
    final last = runs.isEmpty ? null : runs.first;
    final running = runs.any((r) => r['status'] == 'Running');
    final pendingOrders = s.countStatus('suggPurchase', 'Pending Approval') +
        s.countStatus('suggMfg', 'Pending Approval') +
        s.countStatus('suggTransfer', 'Pending Approval');
    return PlanPage(
      title: 'Material Requirement Planning',
      subtitle: 'Explode the master schedule against stock and open orders, then act on the shortages.',
      actions: [
        ElevatedButton.icon(
          onPressed: running || !s.canEdit('mrp') ? null : () => _runDialog(context, s),
          icon: Icon(running ? Icons.hourglass_top_rounded : Icons.play_arrow_rounded, size: 18),
          label: Text(running ? 'MRP running…' : 'Run MRP'),
        ),
      ],
      children: [
        statGrid([
          planStat(Icons.report_problem_outlined, '${s.openShortages}', 'Open material shortages',
              color: 'red', tone: s.openShortages > 0 ? StatTone.bad : StatTone.good, onTap: () => goTo(ref, 'mrp', tab: 'Material Shortages')),
          planStat(Icons.shopping_cart_outlined, '${s.countStatus('suggPurchase', 'Pending Approval')}', 'Purchase suggestions to approve', color: 'amber'),
          planStat(Icons.factory_outlined, '${s.countStatus('suggMfg', 'Pending Approval')}', 'Production orders to approve', color: 'blue'),
          planStat(Icons.history_rounded, last == null ? '—' : '${last['code']}'.split('-').last, last == null ? 'No MRP run yet' : 'Last run · ${last['status']}',
              color: 'green', trend: pendingOrders > 0 ? '$pendingOrders awaiting' : null, tone: StatTone.warning),
        ]),
        PlanTabs(viewId: 'mrp', specs: [
          entityTabSpec(s, 'shortages', 'Material Shortages', badge: s.openShortages),
          entityTabSpec(s, 'suggPurchase', 'Planned Purchases'),
          entityTabSpec(s, 'suggMfg', 'Planned Production'),
          entityTabSpec(s, 'suggTransfer', 'Planned Transfers'),
          entityTabSpec(s, 'mrpRuns', 'MRP Runs'),
          entityTabSpec(s, 'plannedOrders', 'Planned Orders'),
          entityTabSpec(s, 'actionMsgs', 'Action Messages', badge: s.countStatus('actionMsgs', 'Open')),
        ]),
      ],
    );
  }

  Future<void> _runDialog(BuildContext context, PlanStore store) async {
    var days = 60;
    var regenerative = false;
    var useForecast = true;
    await showDialog<bool>(
      context: context,
      builder: (dc) => StatefulBuilder(
        builder: (dc, setState) => FormDialogShell(
          title: 'Run MRP',
          saveLabel: 'Run MRP',
          maxWidth: DialogSize.md,
          onSave: () {
            final t = today();
            final end = t.add(Duration(days: days));
            final horizon = '${DateFormat('dd MMM').format(t)} – ${DateFormat('dd MMM yyyy').format(end)}';
            store.startMrpRun(horizon: horizon, regenerative: regenerative, useForecast: useForecast);
            ToastService.success(dc, 'MRP started. You will be notified when it completes.');
            return true;
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Planning horizon', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final d in const [30, 60, 90, 180])
                  ChoiceChip(
                    label: Text('$d days'),
                    selected: days == d,
                    onSelected: (_) => setState(() => days = d),
                  ),
              ]),
              const SizedBox(height: 14),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: regenerative,
                onChanged: (v) => setState(() => regenerative = v ?? false),
                title: const Text('Regenerative run'),
                subtitle: const Text('Re-plan every item, not just those that changed since the last run.', style: TextStyle(fontSize: 11.5)),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: useForecast,
                onChanged: (v) => setState(() => useForecast = v ?? true),
                title: const Text('Include approved forecasts'),
                subtitle: const Text('Plan against forecast demand as well as confirmed orders.', style: TextStyle(fontSize: 11.5)),
              ),
              const SizedBox(height: 6),
              Text('Results appear under Material Shortages and the planned-order tabs.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSoft)),
            ],
          ),
        ),
      ),
    );
  }
}
