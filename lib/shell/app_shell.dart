import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/breakpoints.dart';
import '../data/plan_access.dart';
import '../data/plan_entities.dart';
import '../providers/plan_providers.dart';
import '../screens/plan_router.dart';
import 'plan_nav.dart';
import 'sidebar.dart';
import 'topbar.dart';
import '../widgets/empty_state.dart';
import '../widgets/plan/record_page.dart';
import '../widgets/screen_loader.dart';

/// Responsive root: wide screens get the permanent 246 px sidebar + top bar;
/// narrower ones a Drawer + compact app bar (same breakpoint as HRMS).
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(currentViewProvider);
    final allowed = ref.watch(planStoreProvider.select((s) => s.canView(view)));
    // Moving to another screen leaves the nested record page.
    ref.listen(currentViewProvider, (_, _) => ref.read(recordPageProvider.notifier).state = null);
    final open = ref.watch(recordPageProvider);
    Widget? record;
    if (open != null) {
      final store = ref.read(planStoreProvider);
      final route = kEntityRoutes[open.entity];
      final screen = [for (final g in kNav) ...g.items].firstWhere((i) => i.id == view).label;
      record = route != null && !ref.watch(planStoreProvider.select((s) => s.canView(route.view)))
          ? const _NoAccess()
          : RecordPage(
              key: ValueKey('${open.entity}/${open.code}'),
              store: store,
              def: entityDefs[open.entity]!,
              code: open.code,
              screen: screen,
            );
    }
    // Page, sidebar and top bar are separate paint layers: scrolling or hovering in one never repaints the others.
    // Own storage bucket per screen: without it every scroll view without a PageStorageKey (the sidebar included)
    // shares one saved offset, so a new screen opened part-way down with its title hidden under the top bar.
    final body = RepaintBoundary(
      child: KeyedSubtree(
        key: ValueKey(view),
        child: PageStorage(bucket: PageStorageBucket(), child: allowed
            ? ScreenLoader(viewId: view, child: PlanRouterView(viewId: view))
            : const _NoAccess()),
      ),
    );
    final shell = LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= kSidebarBreakpoint) {
          return Scaffold(
            body: Row(
              children: [
                const SizedBox(width: 246, child: RepaintBoundary(child: PlanSidebar())),
                Expanded(
                  child: Column(
                    children: [
                      const RepaintBoundary(child: PlanTopBar(showMenuButton: false)),
                      Expanded(child: body),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: const PlanTopBar(showMenuButton: true),
          drawer: const Drawer(width: 260, child: PlanSidebar()),
          body: body,
        );
      },
    );
    // As in HRMS, a record screen covers the menu and top bar. The list stays
    // alive underneath, so Back returns to the same tab and filters.
    return Stack(fit: StackFit.expand, children: [
      Offstage(offstage: record != null, child: shell),
      if (record != null) Scaffold(body: SafeArea(child: record)),
    ]);
  }
}

class _NoAccess extends StatelessWidget {
  const _NoAccess();

  @override
  Widget build(BuildContext context) => const Center(
        child: EmptyState(
          icon: Icons.lock_outline,
          title: 'No access',
          message: 'Your role does not include this screen. Ask an administrator.',
        ),
      );
}
