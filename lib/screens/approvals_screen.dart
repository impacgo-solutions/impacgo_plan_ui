import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../data/plan_access.dart';
import '../data/plan_entities.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/data_table/table_toolbar.dart';
import '../widgets/data_table/wms_data_table.dart';
import '../widgets/plan/entity_actions.dart';
import '../widgets/plan/plan_badge.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/plan/open_todo.dart';
import '../widgets/section_card.dart';

/// One inbox for every plan waiting on a decision: forecasts, purchase /
/// production / transfer suggestions, MPS plans, replenishments, scenarios.
class ApprovalsScreen extends ConsumerWidget {
  const ApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final pending = s.pendingApprovals();
    final byType = <String, int>{};
    for (final p in pending) {
      byType[p.def.approvalLabel!] = (byType[p.def.approvalLabel!] ?? 0) + 1;
    }
    return PlanPage(
      title: 'Approvals',
      subtitle: 'Approve or reject planning decisions. Approved plans are released to Make, Chain and HRMS.',
      children: [
        statGrid([
          planStat(Icons.fact_check_outlined, '${pending.length}', 'Waiting for a decision', color: 'amber'),
          planStat(Icons.category_outlined, '${byType.length}', 'Request types', color: 'blue'),
          planStat(Icons.verified_outlined, '${_decided(s, 'Approved').length}', 'Approved plans', color: 'green'),
          planStat(Icons.block_outlined, '${_decided(s, 'Rejected').length}', 'Rejected', color: 'red'),
        ]),
        PlanTabs(viewId: 'approvals', specs: [
          PlanTabSpec('Pending', (_) => _Inbox(store: s, history: false), badge: pending.length),
          PlanTabSpec('History', (_) => _Inbox(store: s, history: true)),
        ]),
      ],
    );
  }

  static List<PendingItem> _decided(PlanStore s, String status) {
    final out = <PendingItem>[];
    for (final def in entityDefs.values) {
      if (def.approvalLabel == null) continue;
      for (final r in s.list(def.id)) {
        if (r['status'] == status) out.add(PendingItem(def, r));
      }
    }
    return out;
  }
}

class _Inbox extends StatefulWidget {
  final PlanStore store;
  final bool history;
  const _Inbox({required this.store, required this.history});

  @override
  State<_Inbox> createState() => _InboxState();
}

class _InboxState extends State<_Inbox> {
  String _q = '';
  String _type = 'All Types';

  List<PendingItem> _items() {
    final s = widget.store;
    var items = widget.history
        ? [
            for (final def in entityDefs.values)
              if (def.approvalLabel != null)
                for (final r in s.list(def.id))
                  if (const {'Approved', 'Rejected', 'Released', 'Firmed'}.contains(r['status'])) PendingItem(def, r),
          ]
        : s.pendingApprovals();
    if (_type != 'All Types') items = items.where((i) => i.def.approvalLabel == _type).toList();
    final q = _q.trim().toLowerCase();
    if (q.isNotEmpty) {
      items = items.where((i) => '${i.def.titleOf(i.rec)} ${i.def.subtitleOf(i.rec)} ${i.def.approvalLabel}'.toLowerCase().contains(q)).toList();
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final items = _items();
        final types = <String>{
          for (final d in entityDefs.values)
            if (d.approvalLabel != null) d.approvalLabel!
        }.toList()
          ..sort();
        final rows = <List<Widget>>[
          for (final i in items)
            [
              Text(i.def.approvalLabel!, style: const TextStyle(fontWeight: FontWeight.w600)),
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(i.def.titleOf(i.rec), style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(i.def.subtitleOf(i.rec), style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
              ]),
              Text('${i.rec[i.def.codeKey]}', style: TextStyle(color: AppColors.textSoft)),
              Align(alignment: Alignment.centerLeft, child: PlanBadge('${i.rec['status']}')),
              if (widget.history)
                const SizedBox.shrink()
              else
                Row(mainAxisSize: MainAxisSize.min, children: [
                  for (final a in i.def.actions.where((a) => (a.primary || a.danger) && a.visible(i.rec) && widget.store.canRun(i.def.id, a.approval)))
                    IconButton(
                      tooltip: a.label,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => runPlanAction(context, widget.store, i.def, a, i.rec),
                      icon: Icon(a.icon, size: 20, color: a.danger ? AppColors.red : AppColors.green),
                    ),
                ]),
            ],
        ];
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TableToolbar(
              searchHint: 'Search requests…',
              onSearchChanged: (v) => setState(() => _q = v),
              filters: [
                TableFilter(
                  name: 'Type',
                  value: _type,
                  options: ['All Types', ...types],
                  onChanged: (v) => setState(() => _type = v),
                ),
              ],
            ),
          ),
          AppCard(
          padding: EdgeInsets.zero,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            WmsDataTable(
              headers: ['Type', 'Request', 'Reference', 'Status', if (!widget.history) 'Actions' else ''],
              rows: rows,
              bordered: false,
              pageSize: 15,
              emptyMessage: widget.history ? 'No decided requests yet.' : 'Nothing is waiting for approval.',
              onRowTap: (i) => openTodo(context, widget.store, items[i].def, '${items[i].rec[items[i].def.codeKey]}'),
              rowDetailsTitle: (i) => items[i].def.titleOf(items[i].rec),
            ),
          ]),
          ),
        ]);
      },
    );
  }
}
