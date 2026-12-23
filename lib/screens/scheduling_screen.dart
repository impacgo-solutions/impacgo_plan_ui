import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../data/plan_access.dart';
import '../data/plan_core.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/horizontal_scroll_area.dart';
import '../widgets/plan/plan_badge.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/section_card.dart';
import '../widgets/stat_card.dart';

/// Scheduling: the weekly timeline of operations per work centre, plus the
/// daily, weekly and monthly schedule lists published to Make.
class SchedulingScreen extends ConsumerWidget {
  const SchedulingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    final delayed = s.countStatus('schedDaily', 'Delayed');
    return PlanPage(
      title: 'Scheduling',
      subtitle: 'Sequence work orders on work centres by day, week and month, then publish the schedule to Make.',
      children: [
        statGrid([
          planStat(Icons.today_outlined, '${s.count('schedDaily')}', 'Operations scheduled', color: 'blue'),
          planStat(Icons.play_circle_outline_rounded, '${s.countStatus('schedDaily', 'In Progress')}', 'In progress', color: 'purple'),
          planStat(Icons.timer_off_outlined, '$delayed', 'Delayed operations', color: 'red', tone: delayed > 0 ? StatTone.bad : StatTone.good),
          planStat(Icons.cloud_upload_outlined, '${s.count('schedWeekly', where: (r) => r['status'] == 'Planned' || r['status'] == 'In Progress')}', 'Weeks published', color: 'green'),
        ]),
        PlanTabs(viewId: 'scheduling', specs: [
          PlanTabSpec('Gantt Board', (_) => _Timeline(store: s)),
          entityTabSpec(s, 'schedDaily', 'Daily', badge: delayed),
          entityTabSpec(s, 'schedWeekly', 'Weekly'),
          entityTabSpec(s, 'schedMonthly', 'Monthly'),
          entityTabSpec(s, 'unscheduled', 'Unscheduled', badge: s.countStatus('unscheduled', 'Open')),
        ]),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  final PlanStore store;
  const _Timeline({required this.store});

  @override
  Widget build(BuildContext context) {
    final t = today();
    final monday = t.subtract(Duration(days: t.weekday - 1));
    final days = [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))];
    final ops = store.list('schedDaily');
    final centers = <String>{for (final o in ops) '${o['workCenter']}'}.toList()..sort();
    const labelW = 150.0;

    String key(DateTime d) => apiDate(d);

    return SectionCard(
      title: 'This week by work centre',
      hint: '${DateFormat('dd MMM').format(days.first)} – ${DateFormat('dd MMM').format(days.last)}',
      padding: EdgeInsets.zero,
      child: centers.isEmpty
          ? const Padding(padding: EdgeInsets.all(24), child: Text('No operations scheduled this week.'))
          // The seven days share the card's width; below 132 px each, scroll.
          : LayoutBuilder(builder: (context, box) {
              final dayW = math.max(132.0, (box.maxWidth - labelW) / 7);
              return HorizontalScrollArea(
                child: SizedBox(
                  width: labelW + dayW * 7,
                  child: Column(children: [
                    Row(children: [
                      Container(
                        width: labelW,
                        height: 40,
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
                      ),
                      for (final d in days)
                        Container(
                          width: dayW,
                          height: 40,
                          decoration: BoxDecoration(
                            color: key(d) == key(t) ? AppColors.blue50 : null,
                            border: Border(bottom: BorderSide(color: AppColors.border), left: BorderSide(color: AppColors.border)),
                          ),
                          alignment: Alignment.center,
                          child: Text(DateFormat('EEE d MMM').format(d),
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: key(d) == key(t) ? AppColors.blue600 : AppColors.textSoft)),
                        ),
                    ]),
                    for (final c in centers)
                      IntrinsicHeight(
                        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Container(
                            width: labelW,
                            padding: const EdgeInsets.all(12),
                            alignment: Alignment.centerLeft,
                            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
                            child: Text(c, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                          for (final d in days)
                            _DayCell(
                              width: dayW,
                              store: store,
                              workCenter: c,
                              day: key(d),
                              ops: ops.where((o) => '${o['workCenter']}' == c && '${o['date']}'.startsWith(key(d))).toList(),
                            ),
                        ]),
                      ),
                  ]),
                ),
              );
            }),
    );
  }
}

/// One work-centre / day cell: drop a chip here to reschedule it. A cell with
/// more than two operations is flagged as a conflict.
class _DayCell extends StatelessWidget {
  final double width;
  final PlanStore store;
  final String workCenter;
  final String day;
  final List<Rec> ops;
  const _DayCell({required this.width, required this.store, required this.workCenter, required this.day, required this.ops});

  @override
  Widget build(BuildContext context) {
    final conflict = ops.length > 2;
    return DragTarget<Rec>(
      onWillAcceptWithDetails: (d) => '${d.data['workCenter']}' == workCenter && !'${d.data['date']}'.startsWith(day),
      onAcceptWithDetails: (d) {
        store.update('schedDaily', '${d.data['code']}', {'date': day}, note: 'Rescheduled to $day on the Gantt board');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${d.data['workOrder']} moved to $day.')));
      },
      builder: (context, cand, _) => Container(
        width: width,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: cand.isNotEmpty ? AppColors.blue50 : (conflict ? AppColors.redBg : null),
          border: Border(bottom: BorderSide(color: AppColors.border), left: BorderSide(color: AppColors.border)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final o in ops)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Draggable<Rec>(
                maxSimultaneousDrags: store.canEdit('scheduling') ? null : 0,
                data: o,
                feedback: Material(color: Colors.transparent, child: SizedBox(width: width - 12, child: _OpChip(o))),
                childWhenDragging: Opacity(opacity: 0.35, child: _OpChip(o)),
                child: _OpChip(o),
              ),
            ),
          if (conflict) Text('Conflict: ${ops.length} operations', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.red)),
        ]),
      ),
    );
  }
}

class _OpChip extends StatelessWidget {
  final Rec o;
  const _OpChip(this.o);

  @override
  Widget build(BuildContext context) {
    final kind = PlanBadge.kind('${o['status']}');
    final fg = switch (kind) {
      'green' => AppColors.green,
      'amber' => AppColors.amber,
      'red' => AppColors.red,
      'blue' => AppColors.blue600,
      _ => AppColors.textSoft,
    };
    return Tooltip(
      message: '${o['workOrder']} · ${o['item']} · ${o['qty']} units · ${o['status']}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: fg.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border(left: BorderSide(color: fg, width: 3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('${o['workOrder']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
          Text('${o['qty']} · ${'${o['shift']}'.split(' (').first}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: AppColors.textSoft)),
        ]),
      ),
    );
  }
}
