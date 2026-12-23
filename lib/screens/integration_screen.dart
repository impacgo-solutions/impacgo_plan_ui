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

class _Sys {
  final String name;
  final IconData icon;
  final String role;

  /// How Plan actually reaches the module (from the module source).
  final String via;
  const _Sys(this.name, this.icon, this.role, this.via);
}

const _systems = <_Sys>[
  _Sys('Make', Icons.precision_manufacturing_outlined,
      'Receives approved plans as production plans and releases them to work orders; Plan reads work-order progress, downtime, BOMs, routings and work centres.',
      'REST · /api/mfg · JWT'),
  _Sys('Chain', Icons.local_shipping_outlined,
      'Receives purchase requests, stock transfers and PO expedites; Plan reads stock, PO and receipt status.',
      'REST · /data · JWT (role, sid)'),
  _Sys('Finance', Icons.account_balance_outlined,
      'Read-only: budgets and ledger lines for the cost outlook. Plan never posts to Finance.',
      'REST · /api/fin · JWT or connector key'),
  _Sys('HRMS', Icons.badge_outlined,
      'Plan reads shifts, assignments and attendance; hiring needs go to HRMS as job openings.',
      'REST · /api/shifts, /api/job-openings · JWT'),
  _Sys('Sales/CRM', Icons.point_of_sale_outlined,
      'Sales orders are Chain documents; Plan reads confirmed orders through Make\'s sales-order lookup.',
      'Read · /api/mfg/sales-orders'),
  _Sys('Retail', Icons.storefront_outlined,
      'Plan reads store sales, stock movements and store stock through Retail\'s gateway.',
      'REST · /api/v1/gateway · X-API-Key + X-Tenant'),
  _Sys('Reporting', Icons.insights_outlined,
      'Approved forecasts and scenarios are kept in Plan\'s own tables; nothing is sent to another module.',
      'Internal · plan_* tables'),
];

/// Integration Hub: health of every connection, the event monitor, data
/// contracts and reconciliation (Integration Master Blueprint).
class IntegrationScreen extends ConsumerWidget {
  const IntegrationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final events = s.list('events');
    final ok = events.where((e) => e['status'] == 'Success').length;
    final rate = events.isEmpty ? 100.0 : ok / events.length * 100;
    final retry = s.count('events', where: (e) => e['status'] == 'Retry Pending' || e['status'] == 'Failed');
    final dead = s.countStatus('events', 'Dead Letter');
    final recon = s.count('recon', where: (r) => r['status'] == 'Exception');
    return PlanPage(
      title: 'Integration Hub',
      subtitle: 'API calls and reads between Plan and Make, Chain, Finance, HRMS, Sales and Retail.',
      children: [
        statGrid([
          planStat(Icons.check_circle_outline_rounded, '${rate.toStringAsFixed(0)}%', 'Delivery success rate', color: 'green'),
          planStat(Icons.sync_problem_outlined, '$retry', 'Retrying or failed', color: 'amber', tone: retry > 0 ? StatTone.warning : StatTone.good),
          planStat(Icons.mark_email_unread_outlined, '$dead', 'Dead-letter events', color: 'red', tone: dead > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.rule_folder_outlined, '$recon', 'Reconciliation exceptions', color: 'purple', tone: recon > 0 ? StatTone.warning : StatTone.good),
        ]),
        PlanTabs(viewId: 'integration', specs: [
          PlanTabSpec('Overview', (_) => _Overview(store: s)),
          entityTabSpec(s, 'events', 'Event Monitor', badge: retry + dead),
          entityTabSpec(s, 'contracts', 'Data Contracts', addLabel: 'Add Contract'),
          entityTabSpec(s, 'recon', 'Reconciliation', badge: recon),
          entityTabSpec(s, 'connections', 'Connections'),
          entityTabSpec(s, 'syncJobs', 'Sync Jobs'),
        ]),
      ],
    );
  }
}

class _Overview extends StatelessWidget {
  final PlanStore store;
  const _Overview({required this.store});

  @override
  Widget build(BuildContext context) {
    final events = store.list('events');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionCard(
        title: 'Connected systems',
        hint: 'Calls out and reads in',
        child: LayoutBuilder(builder: (c, box) {
          final cols = box.maxWidth >= 1000 ? 3 : (box.maxWidth >= 620 ? 2 : 1);
          // Row by row, so the cards in a row are all the same height.
          return Column(children: [
            for (var r = 0; r < _systems.length; r += cols)
              Padding(
                padding: EdgeInsets.only(top: r == 0 ? 0 : 14),
                child: IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (var k = 0; k < cols; k++) ...[
                      if (k > 0) const SizedBox(width: 14),
                      Expanded(
                        child: r + k < _systems.length ? _SystemCard(sys: _systems[r + k], events: events) : const SizedBox.shrink(),
                      ),
                    ],
                  ]),
                ),
              ),
          ]);
        }),
      ),
      const SizedBox(height: 20),
      SectionCard(
        title: 'Integration rules',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final t in const [
            'Plan never posts to Finance. Financial documents are created by Make and Chain.',
            'The ERP has no event bus yet, so Plan keeps its own outbox and calls each module\'s API. Every call carries an idempotency key and a correlation ID; Chain saves documents by number, so a retry rewrites the same document.',
            'Failed deliveries retry with back-off, then move to Dead Letter for a planner to resolve.',
            'Make already has production plans, MRP and a capacity check. Plan feeds Make an approved plan and does not create work orders on its own.',
            'Chain and Make keep stock in different tables today, so reconciliation can show differences until one stock model is agreed.',
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 2), child: Icon(Icons.check_rounded, size: 16, color: AppColors.green)),
                const SizedBox(width: 10),
                Expanded(child: Text(t, style: TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.textSoft))),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class _SystemCard extends StatelessWidget {
  final _Sys sys;
  final List events;
  const _SystemCard({required this.sys, required this.events});

  @override
  Widget build(BuildContext context) {
    final inb = events.where((e) => e['source'] == sys.name).length;
    final out = events.where((e) => e['target'] == sys.name).length;
    final bad = events.where((e) => (e['source'] == sys.name || e['target'] == sys.name) && (e['status'] == 'Failed' || e['status'] == 'Dead Letter')).length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: AppColors.blue50, borderRadius: BorderRadius.circular(9)),
            child: Icon(sys.icon, size: 17, color: AppColors.blue600),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(sys.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
          PlanBadge(bad > 0 ? 'Delayed' : 'Active', label: bad > 0 ? 'Attention' : 'Healthy'),
        ]),
        const SizedBox(height: 10),
        Text(sys.role, style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSoft)),
        const SizedBox(height: 8),
        Text(sys.via, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textFaint)),
        const SizedBox(height: 10),
        Row(children: [
          Icon(Icons.south_west_rounded, size: 14, color: AppColors.textFaint),
          const SizedBox(width: 4),
          Text('$inb in', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(width: 14),
          Icon(Icons.north_east_rounded, size: 14, color: AppColors.textFaint),
          const SizedBox(width: 4),
          Text('$out out', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      ]),
    );
  }
}
