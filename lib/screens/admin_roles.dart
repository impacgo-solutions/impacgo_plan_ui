import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../data/plan_access.dart';
import '../data/plan_entities.dart';
import '../data/plan_store.dart';
import '../shell/plan_nav.dart';
import '../widgets/horizontal_scroll_area.dart';
import '../widgets/plan/header_slot.dart';
import '../widgets/section_card.dart';
import '../widgets/toast/toast_service.dart';

/// Administration > Roles & Permissions, laid out like HRMS, Retail and
/// Chain: one row per role against every screen as read-only N / V / E / A
/// pills, an edit and a delete icon per role, a "Custom Role" button and a
/// per-role "Edit Role" dialog holding the level pickers.
class RolesTab extends StatelessWidget {
  final PlanStore store;
  const RolesTab({super.key, required this.store});

  static const levels = {'N': 'No Access', 'V': 'View Only', 'E': 'Edit', 'A': 'Approve'};

  /// Shorter column headings so no word breaks in the middle.
  static const _short = {
    'Demand Planning': 'Demand',
    'Capacity Planning': 'Capacity',
    'Inventory Planning': 'Inventory',
    'Procurement Planning': 'Procure-\nment',
    'Integration Hub': 'Integration',
    'Planning Settings': 'Settings',
    'Administration': 'Admin',
  };

  static Color color(String v) => switch (v) {
        'A' => AppColors.green,
        'E' => AppColors.blue600,
        'V' => AppColors.amber,
        _ => AppColors.textFaint,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        HeaderSlotScope.of(context)?.publish(this, [
          if (store.canEdit('admin'))
            ElevatedButton.icon(
              key: const Key('create-role'),
              onPressed: () => showDialog<void>(context: context, builder: (_) => _NewRoleDialog(store: store)),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Custom Role'),
            ),
        ]);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 10,
          children: [
            Text('Access levels: ${levels.entries.map((e) => '${e.key} = ${e.value}').join(' · ')}',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSoft)),

          ],
        ),
        const SizedBox(height: 14),
        AppCard(padding: EdgeInsets.zero, child: _table()),
      ]);
      },
    );
  }

  Widget _table() {
    const roleW = 172.0;
    const actionsW = 80.0;
    const minColW = 69.0;
    final n = kRbacCols.length;
    return LayoutBuilder(builder: (context, box) {
      final colW = math.max(minColW, (box.maxWidth - roleW - actionsW) / n);
      final line = BorderSide(color: AppColors.border);
      TextStyle head() => TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textSoft, height: 1.3);
      return HorizontalScrollArea(
        child: SizedBox(
          width: roleW + colW * n + actionsW,
          child: Column(children: [
            Container(
              color: AppColors.bg,
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                SizedBox(width: roleW, child: Padding(padding: const EdgeInsets.only(left: 16), child: Text('Role', style: head()))),
                for (final c in kRbacCols)
                  SizedBox(
                    width: colW,
                    child: Tooltip(
                      message: c,
                      child: Text(_short[c] ?? c, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: head()),
                    ),
                  ),
                SizedBox(width: actionsW, child: Text('Actions', textAlign: TextAlign.center, style: head())),
              ]),
            ),
            for (final r in store.rbac)
              Container(
                key: Key('role-row-${r['role']}'),
                constraints: const BoxConstraints(minHeight: 52),
                decoration: BoxDecoration(border: Border(top: line)),
                child: Row(children: [
                  SizedBox(
                    width: roleW,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${r['role']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        if (r['custom'] == true) Text('Custom role', style: TextStyle(fontSize: 11, color: AppColors.textFaint)),
                      ]),
                    ),
                  ),
                  for (var i = 0; i < n; i++)
                    SizedBox(width: colW, child: Center(child: _Pill((r['vals'] as List)[i] as String, key: Key('pill-${r['role']}-$i')))),
                  SizedBox(width: actionsW, child: _actions(context, r)),
                ]),
              ),
          ]),
        ),
      );
    });
  }

  Widget _actions(BuildContext context, Map<String, dynamic> r) {
    final role = '${r['role']}';
    if (role == kRoles.first) {
      return Tooltip(message: 'This role always has full access', child: Icon(Icons.lock_outline, size: 17, color: AppColors.textFaint));
    }
    if (!store.canEdit('admin')) return const Text('—');
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      IconButton(
        key: Key('edit-$role'),
        tooltip: 'Edit $role',
        visualDensity: VisualDensity.compact,
        onPressed: () => showDialog<void>(context: context, builder: (_) => _EditRoleDialog(store: store, role: r)),
        icon: Icon(Icons.edit_outlined, size: 17, color: AppColors.textSoft),
      ),
      IconButton(
        key: Key('delete-$role'),
        tooltip: 'Delete $role',
        visualDensity: VisualDensity.compact,
        onPressed: () => _delete(context, role),
        icon: Icon(Icons.delete_outline, size: 17, color: AppColors.red),
      ),
    ]);
  }

  Future<void> _delete(BuildContext context, String role) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete Role?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text('This permanently deletes the "$role" role. It cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
          ElevatedButton(key: const Key('confirm-delete-role'), onPressed: () => Navigator.of(c).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = store.deleteRole(role);
    if (error == null) {
      ToastService.success(context, 'Role deleted.');
    } else {
      ToastService.error(context, error);
    }
  }
}

class _Pill extends StatelessWidget {
  final String level;
  const _Pill(this.level, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = RolesTab.color(level);
    return Tooltip(
      message: RolesTab.levels[level] ?? level,
      child: Container(
        width: 26,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
        child: Text(level, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c)),
      ),
    );
  }
}

/// "Custom Role": a name, an optional description and an optional role to
/// copy the permissions from (none: the new role has no access at all).
class _NewRoleDialog extends StatefulWidget {
  final PlanStore store;
  const _NewRoleDialog({required this.store});

  @override
  State<_NewRoleDialog> createState() => _NewRoleDialogState();
}

class _NewRoleDialogState extends State<_NewRoleDialog> {
  final _name = TextEditingController();
  final _desc = TextEditingController();
  String _copy = '';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _create() {
    final error = widget.store.createRole(_name.text, description: _desc.text, copyFrom: _copy.isEmpty ? null : _copy);
    if (error != null) return setState(() => _error = error);
    ToastService.success(context, 'Role created.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Custom Role', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: SizedBox(
        width: 420,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            key: const Key('role-name'),
            controller: _name,
            decoration: InputDecoration(labelText: 'Role Name', hintText: 'e.g. Regional Planner', errorText: _error),
          ),
          const SizedBox(height: 12),
          TextField(key: const Key('role-desc'), controller: _desc, maxLines: 2, decoration: const InputDecoration(labelText: 'Description (optional)')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _copy,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Copy permissions from'),
            items: [
              const DropdownMenuItem(value: '', child: Text('No access (start empty)')),
              for (final r in widget.store.rbac) DropdownMenuItem(value: '${r['role']}', child: Text('${r['role']}')),
            ],
            onChanged: (v) => _copy = v ?? '',
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(key: const Key('role-create'), onPressed: _create, child: const Text('Create Role')),
      ],
    );
  }
}

/// "Edit Role - X": a level picker for every screen, under its sidebar
/// section (and name / description for a custom role).
class _EditRoleDialog extends StatefulWidget {
  final PlanStore store;
  final Map<String, dynamic> role;
  const _EditRoleDialog({required this.store, required this.role});

  @override
  State<_EditRoleDialog> createState() => _EditRoleDialogState();
}

class _EditRoleDialogState extends State<_EditRoleDialog> {
  late final String _old = '${widget.role['role']}';
  late final bool _custom = widget.role['custom'] == true;
  late final _name = TextEditingController(text: _old);
  late final _desc = TextEditingController(text: '${widget.role['desc'] ?? ''}');
  late final List<String> _vals = List<String>.from(widget.role['vals'] as List);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _name.text.trim() != _old ||
      _desc.text.trim() != '${widget.role['desc'] ?? ''}' ||
      _vals.join() != (widget.role['vals'] as List).join();

  void _save() {
    final error = widget.store.updateRole(_old, name: _custom ? _name.text : null, description: _desc.text, vals: _vals);
    if (error != null) return setState(() => _error = error);
    ToastService.success(context, 'Changes saved.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    var col = 0;
    final rows = <Widget>[];
    for (final g in kNav) {
      rows.add(Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text((g.group ?? 'Home').toUpperCase(),
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: AppColors.textFaint)),
      ));
      for (final item in g.items) {
        rows.add(_picker(col++, item.label));
      }
    }
    return AlertDialog(
      scrollable: true,
      title: Text('Edit Role - $_old', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: SizedBox(
        width: 460,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_custom) ...[
            TextField(
              key: const Key('role-name'),
              controller: _name,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(labelText: 'Role Name', errorText: _error),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _desc,
              maxLines: 2,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Description (optional)'),
            ),
          ],
          ...rows,
        ]),
      ),
      actions: [
        if (_dirty) Text('Unsaved changes', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.amber)),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(key: const Key('role-save'), onPressed: _dirty ? _save : null, child: const Text('Save Changes')),
      ],
    );
  }

  Widget _picker(int col, String screen) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(screen, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
          for (final e in RolesTab.levels.entries)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Tooltip(
                message: e.value,
                child: InkWell(
                  key: Key('level-$col-${e.key}'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _vals[col] = e.key),
                  child: Container(
                    width: 30,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: RolesTab.color(e.key).withValues(alpha: _vals[col] == e.key ? 0.14 : 0),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        width: _vals[col] == e.key ? 2 : 1,
                        color: _vals[col] == e.key ? RolesTab.color(e.key) : AppColors.border,
                      ),
                    ),
                    child: Text(e.key, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: RolesTab.color(e.key))),
                  ),
                ),
              ),
            ),
        ]),
      );
}
