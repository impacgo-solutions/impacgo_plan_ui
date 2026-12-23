import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/plan_core.dart';
import '../../data/plan_entities.dart';
import '../../data/plan_store.dart';
import '../page_header.dart';
import '../page_scaffold.dart';
import '../responsive_grid.dart';
import '../screen_loader.dart';
import '../section_card.dart';
import '../stat_card.dart';
import 'entity_tab.dart';
import 'header_slot.dart';
import 'plan_tabs.dart';

/// The standard planning screen: scrolling page body, HRMS PageHeader, then
/// [children] stacked with the usual 16 px rhythm.
class PlanPage extends ConsumerStatefulWidget {
  final String title;
  final String subtitle;
  final List<Widget> actions;
  final List<Widget> children;

  /// The tinted greeting card of the HRMS dashboard around the header.
  final bool hero;
  const PlanPage({
    this.hero = false,
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const [],
    required this.children,
  });

  @override
  ConsumerState<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends ConsumerState<PlanPage> {
  final _slot = HeaderSlot();

  @override
  void dispose() {
    _slot.dispose();
    super.dispose();
  }

  Widget _header() => ValueListenableBuilder<List<Widget>>(
        valueListenable: _slot,
        builder: (context, tabActions, _) {
          // A plain IconButton, so PageHeader keeps it at the top right as in HRMS.
          // HRMS order: the one filled button sits last, at the far right.
          final pageLast = widget.actions.any((a) => a is ElevatedButton) && !tabActions.any((a) => a is ElevatedButton);
          final actions = <Widget>[
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh, size: 18),
              onPressed: () => ref.read(reloadProvider.notifier).state++,
            ),
            if (!pageLast) ...widget.actions,
            ...tabActions,
            if (pageLast) ...widget.actions,
          ];
          return widget.hero
              ? _Hero(title: widget.title, subtitle: widget.subtitle, actions: actions)
              : PageHeader(title: widget.title, subtitle: widget.subtitle, actions: actions);
        },
      );

  @override
  Widget build(BuildContext context) {
    return HeaderSlotScope(
      slot: _slot,
      child: PageScaffold(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(),
            for (var i = 0; i < widget.children.length; i++) ...[
              if (i > 0) const SizedBox(height: 20),
              widget.children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Same card as the HRMS dashboard's DashboardHero.
class _Hero extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> actions;
  const _Hero({required this.title, required this.subtitle, required this.actions});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: AppCard(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.isDark
              ? [AppColors.blue100, AppColors.indigoBg, AppColors.card]
              : const [Color(0xFFE6EDFF), Color(0xFFF1F0FF), Color(0xFFFFFFFF)],
        ),
        // PageHeader brings its own 24 px bottom gap.
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        child: PageHeader(title: title, subtitle: subtitle, actions: actions),
      ),
    );
  }
}

/// A StatCard in one of the HRMS colour pairs: blue, green, amber, red,
/// purple, teal, indigo, cyan.
StatCard planStat(
  IconData icon,
  String value,
  String label, {
  String color = 'blue',
  String? trend,
  StatTone? tone,
  VoidCallback? onTap,
}) {
  final (bg, fg) = switch (color) {
    'green' => (AppColors.greenBg, AppColors.green),
    'amber' => (AppColors.amberBg, AppColors.amber),
    'red' => (AppColors.redBg, AppColors.red),
    'purple' => (AppColors.purpleBg, AppColors.purple),
    'teal' => (AppColors.tealBg, AppColors.teal),
    'indigo' => (AppColors.indigoBg, AppColors.indigo),
    'cyan' => (AppColors.cyanBg, AppColors.cyan),
    _ => (AppColors.blue50, AppColors.blue600),
  };
  return StatCard(
    icon: icon,
    iconBg: bg,
    iconFg: fg,
    value: value,
    label: label,
    trend: trend,
    tone: tone ?? StatTone.neutral,
    onTap: onTap,
  );
}

/// Four stat cards: 4 columns on desktop, 2 below the grid breakpoint.
Widget statGrid(List<Widget> cards) => ResponsiveGrid(columns: cards.length >= 4 ? 4 : cards.length, collapsedColumns: 2, children: cards);

/// A tab that is simply the entity's generated list screen.
PlanTabSpec entityTabSpec(
  PlanStore store,
  String entity,
  String label, {
  bool Function(Rec r)? where,
  Rec? preset,
  int badge = 0,
  List<Widget> headerActions = const [],
  String? addLabel,
  String? dateKey,
}) =>
    PlanTabSpec(
      label,
      (code) => EntityTab(
        store: store,
        def: entityDefs[entity]!,
        openCode: code,
        where: where,
        preset: preset,
        headerActions: headerActions,
        addLabel: addLabel,
      dateKey: dateKey,
      ),
      badge: badge,
    );

/// Value of [key] on [r] as the entity defines it (computed fields included).
Object? fv(String entity, String key, Rec r) => entityDefs[entity]!.field(key)?.valueOf(r) ?? r[key];

double fvd(String entity, String key, Rec r) => dblOf(fv(entity, key, r));
