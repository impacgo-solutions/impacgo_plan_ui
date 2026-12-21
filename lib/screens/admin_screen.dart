import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../data/plan_entities.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/horizontal_scroll_area.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/section_card.dart';
import '../widgets/toast/toast_service.dart';

/// Administration: roles & permissions, users, approval workflows,
/// companies, plants and the audit log.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    return PlanPage(
      title: 'Administration',
      subtitle: 'Who can do what, who approves what, which companies and plants exist, and a full audit trail.',
      children: [
        PlanTabs(viewId: 'admin', specs: [
          PlanTabSpec('Roles & Permissions', (_) => _Matrix(store: s)),
          entityTabSpec(s, 'users', 'Users'),
          entityTabSpec(s, 'workflows', 'Workflows'),
          entityTabSpec(s, 'companies', 'Companies'),
          entityTabSpec(s, 'plants', 'Plants'),
          entityTabSpec(s, 'audit', 'Audit Log'),
          entityTabSpec(s, 'notifRules', 'Notification Rules'),
        ]),
      ],
    );
  }
}

class _Matrix extends StatelessWidget {
  final PlanStore store;
  const _Matrix({required this.store});

  static const _label = {'A': 'Full access', 'V': 'View only', 'N': 'No access'};

  @override
  Widget build(BuildContext context) {
    const roleW = 210.0;
    const colW = 124.0;
    return SectionCard(
      title: 'Role permissions',
      hint: 'Select a cell to change it',
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        HorizontalScrollArea(
            child: SizedBox(
              width: roleW + colW * kRbacCols.length,
              child: Column(children: [
                Container(
                  color: AppColors.bg,
                  child: Row(children: [
                    Container(width: roleW, padding: const EdgeInsets.all(12), child: const Text('ROLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5))),
                    for (final c in kRbacCols)
                      Container(
                        width: colW,
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                        alignment: Alignment.center,
                        child: Text(c.toUpperCase(),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: AppColors.textSoft)),
                      ),
                  ]),
                ),
                for (final r in store.rbac)
                  Container(
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
                    child: Row(children: [
                      Container(width: roleW, padding: const EdgeInsets.all(12), child: Text('${r['role']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                      for (var i = 0; i < kRbacCols.length; i++)
                        SizedBox(
                          width: colW,
                          child: Center(child: _Cell(store: store, role: '${r['role']}', col: i, value: '${(r['vals'] as List)[i]}')),
                        ),
                    ]),
                  ),
              ]),
            ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Wrap(spacing: 18, runSpacing: 6, children: [
            for (final e in _label.entries)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: _color(e.key), shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text(e.value, style: TextStyle(fontSize: 12, color: AppColors.textSoft)),
              ]),
          ]),
        ),
      ]),
    );
  }

  static Color _color(String v) => v == 'A' ? AppColors.green : (v == 'V' ? AppColors.blue600 : AppColors.textFaint);
}

class _Cell extends StatelessWidget {
  final PlanStore store;
  final String role;
  final int col;
  final String value;
  const _Cell({required this.store, required this.role, required this.col, required this.value});

  @override
  Widget build(BuildContext context) {
    final c = _Matrix._color(value);
    return PopupMenuButton<String>(
      tooltip: 'Change permission',
      onSelected: (v) {
        if (v == value) return;
        store.setRbac(role, col, v);
        ToastService.success(context, 'Permission updated.');
      },
      itemBuilder: (_) => [
        for (final e in _Matrix._label.entries)
          PopupMenuItem(value: e.key, height: 38, child: Row(children: [
            Container(width: 9, height: 9, decoration: BoxDecoration(color: _Matrix._color(e.key), shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Text(e.value),
          ])),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_Matrix._label[value] ?? value, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c)),
          Icon(Icons.arrow_drop_down, size: 16, color: c),
        ]),
      ),
    );
  }
}
