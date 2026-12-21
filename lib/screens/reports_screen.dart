import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/csv_export.dart';
import '../data/plan_core.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/charts/donut_chart.dart';
import '../widgets/charts/simple_bar_chart.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/responsive_grid.dart';
import '../widgets/section_card.dart';

/// Reports & Analytics: forecast accuracy, capacity, demand mix, supply
/// status, inventory health, vendor performance and integration delivery,
/// each exportable to CSV.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);

    final acc = s.list('accuracy');
    final wcs = s.list('workCenters');
    final vendors = s.list('vendorPlan');

    Map<String, int> tally(String entity, String Function(Rec r) key) {
      final m = <String, int>{};
      for (final r in s.list(entity)) {
        m[key(r)] = (m[key(r)] ?? 0) + 1;
      }
      return m;
    }

    final demandBySource = <String, double>{};
    for (final r in s.list('signals')) {
      demandBySource['${r['source']}'] = (demandBySource['${r['source']}'] ?? 0) + numOf(r['qty']);
    }

    return PlanPage(
      title: 'Reports & Analytics',
      subtitle: 'How accurate, how loaded and how healthy the plan is. Export any report to CSV.',
      children: [
        ResponsiveGrid(columns: 2, collapsedColumns: 1, collapseBreakpoint: 1000, children: [
          _Report(
            title: 'Forecast accuracy by item',
            hint: 'Accuracy % per period',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'forecast_accuracy',
              headers: const ['Item', 'Period', 'Forecast', 'Actual', 'Accuracy %'],
              rows: [for (final r in acc) ['${r['name']}', '${r['period']}', '${r['forecastQty']}', '${r['actualQty']}', fvd('accuracy', 'accuracyPct', r).toStringAsFixed(1)]],
            ),
            child: SimpleBarChart(
              values: [for (final r in acc) fvd('accuracy', 'accuracyPct', r).round()],
              labels: [for (final r in acc) '${r['item']}\n${r['period']}'],
              showValues: true,
              valueSuffix: '%',
            ),
          ),
          _Report(
            title: 'Work-centre utilisation',
            hint: 'Load % this week',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'work_center_utilisation',
              headers: const ['Work centre', 'Plant', 'Available h', 'Planned h', 'Utilisation %'],
              rows: [for (final r in wcs) ['${r['workCenter']}', '${r['plant']}', '${r['availableHrsWeek']}', '${r['plannedHrsWeek']}', fvd('workCenters', 'util', r).toStringAsFixed(1)]],
            ),
            child: SimpleBarChart(
              values: [for (final r in wcs) fvd('workCenters', 'util', r).round().clamp(0, 100)],
              labels: [for (final r in wcs) _short('${r['workCenter']}')],
              showValues: true,
              valueSuffix: '%',
            ),
          ),
          _Report(
            title: 'Demand by source',
            hint: 'Units on open signals',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'demand_by_source',
              headers: const ['Source', 'Units'],
              rows: [for (final e in demandBySource.entries) [e.key, '${e.value.round()}']],
            ),
            child: _Donut([for (final e in demandBySource.entries) (e.key, e.value)]),
          ),
          _Report(
            title: 'Inventory health',
            hint: 'Items by stock status',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'inventory_health',
              headers: const ['Item', 'On hand', 'Safety stock', 'Reorder point', 'Status'],
              rows: [for (final r in s.list('invPolicies')) ['${r['name']}', '${r['onHand']}', '${r['safetyStock']}', '${r['reorderPoint']}', '${fv('invPolicies', 'status', r)}']],
            ),
            child: _Donut([
              for (final e in tally('invPolicies', (r) => '${fv('invPolicies', 'status', r)}').entries) (e.key, e.value.toDouble())
            ], colorFor: _statusColor),
          ),
          _Report(
            title: 'Planned orders by status',
            hint: 'Purchase, production and transfer suggestions',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'planned_orders',
              headers: const ['Type', 'Reference', 'Item', 'Quantity', 'Status'],
              rows: [
                for (final e in const {'suggPurchase': 'Purchase', 'suggMfg': 'Production', 'suggTransfer': 'Transfer'}.entries)
                  for (final r in s.list(e.key)) [e.value, '${r['code']}', '${r['name']}', '${r['qty']}', '${r['status']}']
              ],
            ),
            child: _Donut([
              for (final e in _planned(s).entries) (e.key, e.value.toDouble())
            ], colorFor: _statusColor),
          ),
          _Report(
            title: 'Integration delivery',
            hint: 'Events by status',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'integration_events',
              headers: const ['Event', 'Source', 'Target', 'Document', 'Attempts', 'Status'],
              rows: [for (final r in s.list('events')) ['${r['event']}', '${r['source']}', '${r['target']}', '${r['document']}', '${r['attempts']}', '${r['status']}']],
            ),
            child: _Donut([
              for (final e in tally('events', (r) => '${r['status']}').entries) (e.key, e.value.toDouble())
            ], colorFor: _statusColor),
          ),
          _Report(
            title: 'Service level by item',
            hint: 'Target % set on each stock policy',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'service_level',
              headers: const ['Item', 'Service-level target %'],
              rows: [for (final r in s.list('invPolicies')) ['${r['name']}', '${r['serviceTarget'] ?? ''}']],
            ),
            child: SimpleBarChart(
              values: [for (final r in s.list('invPolicies')) numOf(r['serviceTarget']).clamp(0, 100)],
              labels: [for (final r in s.list('invPolicies')) '${r['item']}'],
              showValues: true,
              valueSuffix: '%',
            ),
          ),
          _Report(
            title: 'Plan vs actual (production)',
            hint: 'Completed % of planned quantity per work order',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'plan_vs_actual',
              headers: const ['Work order', 'Item', 'Planned', 'Completed', 'Scrap'],
              rows: [for (final r in s.list('workOrders')) ['${r['wo']}', '${r['name']}', '${r['qtyPlanned']}', '${r['qtyDone']}', '${r['scrap']}']],
            ),
            child: SimpleBarChart(
              values: [for (final r in s.list('workOrders')) fvd('workOrders', 'pva', r).round().clamp(0, 100)],
              labels: [for (final r in s.list('workOrders')) '${r['wo']}'],
              showValues: true,
              valueSuffix: '%',
            ),
          ),
          _Report(
            title: 'Schedule adherence',
            hint: 'Daily operations by status',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'schedule_adherence',
              headers: const ['Slot', 'Work order', 'Work centre', 'Status'],
              rows: [for (final r in s.list('schedDaily')) ['${r['code']}', '${r['workOrder']}', '${r['workCenter']}', '${r['status']}']],
            ),
            child: _Donut([
              for (final e in tally('schedDaily', (r) => '${r['status']}').entries) (e.key, e.value.toDouble())
            ], colorFor: _statusColor),
          ),
          _Report(
            title: 'Stock turns',
            hint: 'Inventory turns a year per item (365 ÷ days of cover)',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'stock_turns',
              headers: const ['Item', 'Days of cover', 'Turns per year'],
              rows: [for (final r in s.list('excessObs')) ['${r['name']}', '${r['daysCover']}', (365 / (numOf(r['daysCover']) == 0 ? 1 : numOf(r['daysCover']))).toStringAsFixed(1)]],
            ),
            child: SimpleBarChart(
              values: [for (final r in s.list('excessObs')) (365 / (numOf(r['daysCover']) == 0 ? 1 : numOf(r['daysCover']))).round().clamp(0, 100)],
              labels: [for (final r in s.list('excessObs')) '${r['item']}'],
              showValues: true,
            ),
          ),
          _Report(
            title: 'Cost outlook',
            hint: 'Planned cost per period and cost centre, lakh ₹',
            onExport: () => exportCsv(
              context: context,
              suggestedFileName: 'cost_outlook',
              headers: const ['Period', 'Cost centre', 'Material', 'Labour', 'Overhead', 'Total'],
              rows: [for (final r in s.list('costOutlook')) ['${r['period']}', '${r['costCentre']}', '${r['material']}', '${r['labour']}', '${r['overhead']}', '${numOf(r['material']) + numOf(r['labour']) + numOf(r['overhead'])}']],
            ),
            child: SimpleBarChart(
              values: [for (final r in s.list('costOutlook')) ((numOf(r['material']) + numOf(r['labour']) + numOf(r['overhead'])) / 100000).round().clamp(0, 100)],
              labels: [for (final r in s.list('costOutlook')) '${'${r['costCentre']}'.split(' ').take(2).join(' ')}\n${r['period']}'],
              showValues: true,
            ),
          ),
        ]),
        SectionCard(
          title: 'Vendor on-time delivery',
          hint: 'From open and received POs',
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => exportCsv(
                  context: context,
                  suggestedFileName: 'vendor_performance',
                  headers: const ['Vendor', 'Category', 'Lead time (days)', 'On-time %', 'Rating'],
                  rows: [for (final r in vendors) ['${r['vendor']}', '${r['category']}', '${r['leadTime']}', '${r['onTimePct']}', '${r['rating']}']],
                ),
                icon: const Icon(Icons.download_outlined, size: 16),
                label: const Text('Export CSV'),
              ),
            ),
            const SizedBox(height: 8),
            for (final r in vendors)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: LayoutBuilder(builder: (c, box) {
                  final pct = dblOf(r['onTimePct']);
                  final bar = ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (pct / 100).clamp(0, 1),
                      minHeight: 8,
                      backgroundColor: AppColors.border,
                      valueColor: AlwaysStoppedAnimation(pct >= 90 ? AppColors.green : (pct >= 80 ? AppColors.amber : AppColors.red)),
                    ),
                  );
                  final name = Text('${r['vendor']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600));
                  final val = Text('${pct.round()}%', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700));
                  if (box.maxWidth < 480) {
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [Expanded(child: name), val]),
                      const SizedBox(height: 6),
                      bar,
                    ]);
                  }
                  return Row(children: [
                    SizedBox(width: 220, child: name),
                    const SizedBox(width: 14),
                    Expanded(child: bar),
                    const SizedBox(width: 14),
                    SizedBox(width: 44, child: Align(alignment: Alignment.centerRight, child: val)),
                  ]);
                }),
              ),
          ]),
        ),
        SectionCard(
          title: 'Saved reports & scheduled email',
          hint: 'Reports a planner reruns on a schedule',
          padding: EdgeInsets.zero,
          child: entityTabSpec(s, 'savedReports', 'Saved Reports').builder(null),
        ),
      ],
    );
  }

  static Map<String, int> _planned(PlanStore s) {
    final m = <String, int>{};
    for (final e in const ['suggPurchase', 'suggMfg', 'suggTransfer']) {
      for (final r in s.list(e)) {
        m['${r['status']}'] = (m['${r['status']}'] ?? 0) + 1;
      }
    }
    return m;
  }

  static String _short(String s) => s.length <= 12 ? s : '${s.substring(0, 11)}…';
}

Color _statusColor(String label, int i) {
  const known = {
    'Success': 0xFF17A673, 'Approved': 0xFF17A673, 'Healthy': 0xFF17A673, 'Released': 0xFF17A673,
    'Processing': 0xFF3B6FEF, 'Draft': 0xFF8A91A3, 'Excess': 0xFF3B6FEF,
    'Pending Approval': 0xFFE8A325, 'Retry Pending': 0xFFE8A325, 'Reorder': 0xFFE8A325, 'Suggested': 0xFFE8A325,
    'Failed': 0xFFE6493F, 'Dead Letter': 0xFFB42318, 'Critical': 0xFFE6493F, 'Rejected': 0xFFE6493F,
    'Reconciliation Required': 0xFF7C5CFC,
  };
  final v = known[label];
  return v != null ? Color(v) : _palette[i % _palette.length];
}

const _palette = [Color(0xFF3B6FEF), Color(0xFF17A673), Color(0xFFE8A325), Color(0xFF7C5CFC), Color(0xFF14B8A6), Color(0xFFEC5A9D)];

class _Report extends StatelessWidget {
  final String title;
  final String hint;
  final Widget child;
  final VoidCallback onExport;
  const _Report({required this.title, required this.hint, required this.child, required this.onExport});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardHeader(
          title: title,
          trailing: IconButton(tooltip: 'Export CSV', visualDensity: VisualDensity.compact, onPressed: onExport, icon: const Icon(Icons.download_outlined, size: 18)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Text(hint, style: TextStyle(fontSize: 12, color: AppColors.textSoft)),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), child: child),
      ]),
    );
  }
}

class _Donut extends StatelessWidget {
  final List<(String, double)> items;
  final Color Function(String label, int i)? colorFor;
  const _Donut(this.items, {this.colorFor});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty || items.every((e) => e.$2 <= 0)) {
      return Padding(padding: const EdgeInsets.all(24), child: Center(child: Text('No data yet.', style: TextStyle(color: AppColors.textSoft))));
    }
    Color c(int i) => colorFor?.call(items[i].$1, i) ?? _palette[i % _palette.length];
    final total = items.fold<double>(0, (a, e) => a + e.$2);
    return Wrap(
      spacing: 24,
      runSpacing: 14,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DonutChart(size: 120, segments: [for (var i = 0; i < items.length; i++) DonutSegment(items[i].$2, c(i))]),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 160, maxWidth: 300),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: c(i), borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 8),
                  Expanded(child: Text(items[i].$1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5))),
                  const SizedBox(width: 8),
                  Text('${(items[i].$2 / total * 100).round()}%', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.text)),
                ]),
              ),
          ]),
        ),
      ],
    );
  }
}
