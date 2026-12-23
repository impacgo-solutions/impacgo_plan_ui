import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';
import '../data/plan_access.dart';
import '../data/plan_entities.dart';
import '../providers/plan_providers.dart';
import '../providers/theme_notifier.dart';
import '../widgets/app_logo.dart';
import 'plan_nav.dart';

/// Sidebar content (permanent rail on wide screens, Drawer below 1000 px):
/// brand, company / plant card, grouped navigation with live counts, Log Out.
class PlanSidebar extends ConsumerWidget {
  const PlanSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(planStoreProvider);
    final active = ref.watch(currentViewProvider);
    ref.watch(themeProvider);

    void go(String id) {
      ref.read(currentViewProvider.notifier).state = id;
      ref.read(recordPageProvider.notifier).state = null;
      Scaffold.maybeOf(context)?.closeDrawer();
    }

    final nav = <Widget>[];
    for (final g in kNav) {
      final items = g.items.where((i) => store.canView(i.id)).toList();
      if (items.isEmpty) continue;
      if (g.group != null) nav.add(_heading(g.group!));
      for (final i in items) {
        nav.add(_NavTile(
          icon: i.icon,
          label: i.label,
          count: navCount(store, i.id),
          active: active == i.id,
          onTap: () => go(i.id),
        ));
      }
    }

    return Container(
      color: AppColors.navy950,
      child: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 20, 18, 16),
              child: Row(
                children: [
                  AppLogo(size: 30),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Impacgo Plan',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Material(
                color: Colors.white.withValues(alpha: 0.05),
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: Tooltip(
                  message: 'Switch company / plant (now ${store.plant})',
                  child: InkWell(
                  hoverColor: Colors.white.withValues(alpha: 0.06),
                  onTap: () => showScopeDialog(context, ref),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 34,
                            height: 34,
                            color: AppColors.blue500,
                            alignment: Alignment.center,
                            child: Text(
                              initialsOf(store.company),
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                store.company,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Color(0xFFE7EAF3), fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today_outlined, size: 11, color: Color(0xFF9AA3BA)),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      DateFormat('EEE, d MMM yyyy').format(DateTime.now()),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Color(0xFF9AA3BA), fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 14),
                children: nav,
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0x24FFFFFF)))),
              child: Column(
                children: [
                  InkWell(
                    hoverColor: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => confirmAndLogout(context, ref),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      child: Row(
                        children: [
                          Icon(Icons.logout, size: 16, color: Color(0xFFAAB1C6)),
                          SizedBox(width: 10),
                          Text('Log Out', style: TextStyle(color: Color(0xFFAAB1C6), fontSize: 13, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(String label) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(color: Color(0xFF6B7690), fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.8),
        ),
      );
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final int? count;
  final bool active;
  final VoidCallback onTap;
  const _NavTile({required this.icon, required this.label, required this.count, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          decoration: BoxDecoration(
            gradient: active ? AppColors.brandGradient : null,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active
                ? [BoxShadow(color: AppColors.indigo.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 4))]
                : null,
          ),
          child: InkWell(
            hoverColor: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(icon, size: 16, color: active ? Colors.white : const Color(0xFFAAB1C6)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: active ? Colors.white : const Color(0xFFAAB1C6),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (count != null)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: active ? Colors.white.withValues(alpha: 0.18) : Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('$count', style: TextStyle(color: active ? Colors.white : const Color(0xFFDFE3EE), fontSize: 11)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> confirmAndLogout(BuildContext context, WidgetRef ref) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Log out?'),
      content: const Text('You will be returned to the sign-in screen.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Stay')),
        ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Log Out')),
      ],
    ),
  );
  if (ok != true) return;
  ref.read(planStoreProvider).signOut();
  ref.read(currentViewProvider.notifier).state = 'workspace';
  ref.read(recordPageProvider.notifier).state = null;
}

/// HRMS also offers this beside Log Out. There is no server yet, so it can
/// only end this browser's session, and the dialog says so.
Future<void> confirmAndLogoutAllDevices(BuildContext context, WidgetRef ref) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Log out of all devices?'),
      content: const Text('This demo has no sign-in server yet, so only this browser is signed out.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Stay')),
        ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Log Out')),
      ],
    ),
  );
  if (ok != true) return;
  ref.read(planStoreProvider).signOut();
  ref.read(currentViewProvider.notifier).state = 'workspace';
  ref.read(recordPageProvider.notifier).state = null;
}

/// The signed-in planner's details.
Future<void> showMyProfile(BuildContext context, WidgetRef ref) {
  final store = ref.read(planStoreProvider);
  Widget row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 12, color: AppColors.textSoft)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ]),
      );
  return showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('My Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            row('Name', store.userName),
            row('Role', store.userRole),
            row('Company', store.company),
            row('Plant / Warehouse', store.plant),
          ]),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close'))],
    ),
  );
}

/// Company / plant switcher (tenant isolation: every screen is scoped to it).
Future<void> showScopeDialog(BuildContext context, WidgetRef ref) async {
  final store = ref.read(planStoreProvider);
  var company = store.company;
  var plant = store.plant;
  final applied = await showDialog<bool>(
    context: context,
    builder: (dc) => StatefulBuilder(
      builder: (dc, setState) => AlertDialog(
        title: const Text('Planning scope', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Company', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: company,
                  isExpanded: true,
                  items: [for (final c in kCompanies) DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setState(() => company = v ?? company),
                ),
                const SizedBox(height: 14),
                const Text('Plant / Warehouse', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: plant,
                  isExpanded: true,
                  items: [for (final p in kPlants) DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setState(() => plant = v ?? plant),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dc, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dc, true), child: const Text('Apply')),
        ],
      ),
    ),
  );
  if (applied == true) store.switchScope(company, plant);
}
