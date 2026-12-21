import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../data/plan_core.dart';
import '../data/plan_entities.dart';
import '../data/plan_store.dart';
import '../providers/plan_providers.dart';
import '../widgets/plan/entity_form.dart';
import '../widgets/plan/plan_page.dart';
import '../widgets/plan/plan_tabs.dart';
import '../widgets/plan/record_dialog.dart';
import '../widgets/section_card.dart';

class _Ev {
  final String date;
  final String title;
  final String type;
  final String source;
  final String? entity;
  final String? code;
  _Ev(this.date, this.title, this.type, this.source, {this.entity, this.code});
}

Color _typeColor(String t) => switch (t) {
      'MRP' => AppColors.purple,
      'Schedule' => AppColors.blue600,
      'Shortage' => AppColors.red,
      'Procurement' => AppColors.amber,
      'Holiday' => AppColors.green,
      'Maintenance' => AppColors.teal,
      'Shift Change' => AppColors.cyan,
      _ => AppColors.indigo,
    };

List<_Ev> _events(PlanStore s) {
  final out = <_Ev>[];
  for (final r in s.list('calEvents')) {
    out.add(_Ev('${r['date']}', '${r['event']}', '${r['type']}', '${r['source'] ?? 'Plan'}', entity: 'calEvents', code: '${r['code']}'));
  }
  // Dates other modules already hold show up here too, so the calendar is
  // the one place a planner sees everything that is due.
  for (final r in s.list('schedDaily')) {
    out.add(_Ev('${r['date']}', '${r['workOrder']} · ${r['workCenter']}', 'Schedule', 'Make', entity: 'schedDaily', code: '${r['code']}'));
  }
  for (final r in s.list('shortages')) {
    if (r['status'] == 'Resolved') continue;
    out.add(_Ev('${r['neededBy']}', 'Shortage: ${r['name']}', 'Shortage', 'MRP', entity: 'shortages', code: '${r['code']}'));
  }
  for (final r in s.list('openPOs')) {
    out.add(_Ev('${r['promised']}', 'PO due: ${r['vendor']}', 'Procurement', 'Chain', entity: 'openPOs', code: '${r['code']}'));
  }
  for (final r in s.list('sopCycle')) {
    out.add(_Ev('${r['dueDate']}', '${r['step']}', 'Planning', 'S&OP', entity: 'sopCycle', code: '${r['code']}'));
  }
  for (final r in s.list('mrpRuns')) {
    out.add(_Ev('${r['date']}', 'MRP run ${r['code']}', 'MRP', 'Plan', entity: 'mrpRuns', code: '${r['code']}'));
  }
  return out;
}

/// Planning calendar: a month grid of everything dated in the plan (MRP
/// runs, schedules, shortages, PO dates, S&OP steps, holidays and shift
/// changes from HRMS), with Add Event.
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(planStoreProvider);
    return PlanPage(
      title: 'Planning Calendar',
      subtitle: 'Every dated event in the plan: MRP runs, schedules, shortages, PO dates, S&OP steps, holidays and shifts.',
      children: [
        PlanTabs(viewId: 'calendar', specs: [
          PlanTabSpec('Month', (_) => _MonthView(store: s)),
          entityTabSpec(s, 'calEvents', 'Events'),
        ]),
      ],
    );
  }
}

class _MonthView extends StatefulWidget {
  final PlanStore store;
  const _MonthView({required this.store});

  @override
  State<_MonthView> createState() => _MonthViewState();
}

class _MonthViewState extends State<_MonthView> {
  late DateTime _month = DateTime(today().year, today().month, 1);
  String? _selected;
  String _type = 'All';

  static const _types = ['All', 'MRP', 'Schedule', 'Shortage', 'Procurement', 'Planning', 'Holiday', 'Maintenance', 'Shift Change'];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final all = _events(widget.store).where((e) => _type == 'All' || e.type == _type).toList();
        final byDay = <String, List<_Ev>>{};
        for (final e in all) {
          final d = e.date.length >= 10 ? e.date.substring(0, 10) : e.date;
          byDay.putIfAbsent(d, () => []).add(e);
        }
        final first = _month;
        final lead = first.weekday - 1;
        final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
        final cells = ((lead + daysInMonth) / 7).ceil() * 7;
        final todayKey = apiDate(today());

        Widget header = Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1, 1)),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 120),
                  child: Text(DateFormat('MMMM yyyy').format(_month),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1, 1)),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              TextButton(
                onPressed: () => setState(() => _month = DateTime(today().year, today().month, 1)),
                child: const Text('Today'),
              ),
            ]),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  initialValue: _type,
                  isExpanded: true,
                  decoration: const InputDecoration(isDense: true),
                  items: [for (final t in _types) DropdownMenuItem(value: t, child: Text(t == 'All' ? 'All event types' : t, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setState(() => _type = v ?? 'All'),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => showEntityForm(context, widget.store, entityDefs['calEvents']!),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Event'),
              ),
            ]),
          ],
        );

        Widget legend = Wrap(spacing: 14, runSpacing: 6, children: [
          for (final t in _types.skip(1))
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 9, height: 9, decoration: BoxDecoration(color: _typeColor(t), shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text(t, style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
            ]),
        ]);

        Widget body = LayoutBuilder(builder: (c, box) {
          if (box.maxWidth < 620) {
            // Phones: an agenda list of the days that have events.
            final keys = byDay.keys.where((k) => k.startsWith(DateFormat('yyyy-MM').format(_month))).toList()..sort();
            if (keys.isEmpty) {
              return Padding(padding: const EdgeInsets.all(20), child: Text('Nothing scheduled this month.', style: TextStyle(color: AppColors.textSoft)));
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final k in keys) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(DateFormat('EEE, d MMM').format(DateTime.parse(k)),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: k == todayKey ? AppColors.blue600 : AppColors.textSoft)),
                ),
                for (final e in byDay[k]!) _EventRow(e, onTap: () => _open(e)),
              ],
              const SizedBox(height: 8),
            ]);
          }
          final cellH = box.maxWidth < 900 ? 84.0 : 104.0;
          return Column(children: [
            Row(children: [
              for (final d in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(child: Text(d, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSoft))),
                  ),
                ),
            ]),
            for (var w = 0; w < cells ~/ 7; w++)
              Row(children: [
                for (var d = 0; d < 7; d++)
                  Expanded(child: _cell(w * 7 + d - lead + 1, daysInMonth, byDay, todayKey, cellH)),
              ]),
          ]);
        });

        final selected = _selected == null ? null : byDay[_selected!];

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          header,
          const SizedBox(height: 12),
          SectionCard(title: DateFormat('MMMM yyyy').format(_month), padding: EdgeInsets.zero, child: body),
          const SizedBox(height: 12),
          legend,
          if (selected != null && selected.isNotEmpty) ...[
            const SizedBox(height: 16),
            SectionCard(
              title: fmtDate(_selected),
              hint: '${selected.length} event${selected.length == 1 ? '' : 's'}',
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [for (final e in selected) _EventRow(e, onTap: () => _open(e))]),
            ),
          ],
        ]);
      },
    );
  }

  void _open(_Ev e) {
    if (e.entity != null && e.code != null) {
      showRecordDialog(context, widget.store, entityDefs[e.entity!]!, e.code!);
    }
  }

  Widget _cell(int day, int daysInMonth, Map<String, List<_Ev>> byDay, String todayKey, double h) {
    if (day < 1 || day > daysInMonth) {
      return Container(height: h, decoration: BoxDecoration(color: AppColors.bg.withValues(alpha: 0.5), border: Border(top: BorderSide(color: AppColors.border), left: BorderSide(color: AppColors.border))));
    }
    final date = DateTime(_month.year, _month.month, day);
    final key = apiDate(date);
    final ev = byDay[key] ?? const <_Ev>[];
    final isToday = key == todayKey;
    return InkWell(
      onTap: ev.isEmpty ? null : () => setState(() => _selected = key),
      child: Container(
        height: h,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: _selected == key ? AppColors.blue50 : null,
          border: Border(top: BorderSide(color: AppColors.border), left: BorderSide(color: AppColors.border)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: isToday ? AppColors.blue600 : null, shape: BoxShape.circle),
            child: Text('$day', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: isToday ? Colors.white : AppColors.text)),
          ),
          const SizedBox(height: 2),
          for (final e in ev.take(h > 90 ? 3 : 2))
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(children: [
                Container(width: 6, height: 6, decoration: BoxDecoration(color: _typeColor(e.type), shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Expanded(child: Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5))),
              ]),
            ),
          if (ev.length > (h > 90 ? 3 : 2))
            Text('+${ev.length - (h > 90 ? 3 : 2)} more', style: TextStyle(fontSize: 10, color: AppColors.textSoft, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  final _Ev e;
  final VoidCallback onTap;
  const _EventRow(this.e, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(children: [
          Container(width: 4, height: 30, decoration: BoxDecoration(color: _typeColor(e.type), borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Text('${e.type} · ${e.source}', style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
            ]),
          ),
        ]),
      ),
    );
  }
}
