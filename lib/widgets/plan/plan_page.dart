import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/plan_core.dart';
import '../../data/plan_entities.dart';
import '../../data/plan_store.dart';
import '../page_header.dart';
import '../page_scaffold.dart';
import '../responsive_grid.dart';
import '../stat_card.dart';
import 'entity_tab.dart';
import 'plan_tabs.dart';

/// The standard planning screen: scrolling page body, HRMS PageHeader, then
/// [children] stacked with the usual 16 px rhythm.
class PlanPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> actions;
  final List<Widget> children;
  const PlanPage({
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const [],
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: title, subtitle: subtitle, actions: actions),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 20),
            children[i],
          ],
        ],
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
      ),
      badge: badge,
    );

/// Value of [key] on [r] as the entity defines it (computed fields included).
Object? fv(String entity, String key, Rec r) => entityDefs[entity]!.field(key)?.valueOf(r) ?? r[key];

double fvd(String entity, String key, Rec r) => dblOf(fv(entity, key, r));
