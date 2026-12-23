import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/csv_export.dart';
import '../../core/utils/formatters.dart';
import '../../data/plan_access.dart';
import '../../data/plan_core.dart';
import '../../data/plan_store.dart';
import '../data_table/table_toolbar.dart';
import '../data_table/wms_data_table.dart';
import '../section_card.dart';
import '../tab_toolbar.dart';
import 'entity_actions.dart';
import 'entity_form.dart';
import 'plan_cells.dart';
import 'record_dialog.dart';

/// One list screen generated from an [EntityDef]: toolbar (search + filter
/// dropdowns), sortable paginated table, per-row workflow actions, Add /
/// Edit / Delete dialogs, CSV export and the record detail dialog.
class EntityTab extends StatefulWidget {
  final PlanStore store;
  final EntityDef def;

  /// Restricts the rows (e.g. only one plant / only open items).
  final bool Function(Rec r)? where;

  /// Values pre-filled when adding from this tab.
  final Rec? preset;

  /// Extra buttons next to Add / Export.
  final List<Widget> headerActions;

  /// Overrides the Add button label.
  final String? addLabel;

  /// Adds From / To date boxes that filter on this field ('yyyy-MM-dd...').
  final String? dateKey;

  /// Highlights and opens this record once (deep link from another screen).
  final String? openCode;

  const EntityTab({
    super.key,
    required this.store,
    required this.def,
    this.where,
    this.preset,
    this.headerActions = const [],
    this.addLabel,
    this.openCode,
    this.dateKey,
  });

  @override
  State<EntityTab> createState() => _EntityTabState();
}

class _EntityTabState extends State<EntityTab> {
  String _q = '';
  final Map<String, String> _filters = {};
  TableSort _sort = TableSort.none;
  bool _opened = false;
  DateTime? _from;
  DateTime? _to;

  Future<void> _pickDate(bool from) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (from ? _from : _to) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) setState(() => from ? _from = picked : _to = picked);
  }

  TableDateRange _range() {
    final f = _from, t = _to;
    return TableDateRange(
      startLabel: f == null ? null : fmtDate(_day(f)),
      endLabel: t == null ? null : fmtDate(_day(t)),
      onStartTap: () => _pickDate(true),
      onEndTap: () => _pickDate(false),
      chipLabel: f == null && t == null ? null : 'Dates: ${f == null ? '…' : fmtDate(_day(f))} – ${t == null ? '…' : fmtDate(_day(t))}',
      onClear: () => setState(() => _from = _to = null),
    );
  }

  static String _day(DateTime d) => d.toIso8601String().substring(0, 10);

  EntityDef get def => widget.def;

  List<FieldDef> get _cols => def.fields.where((f) => f.inTable).toList();

  @override
  void initState() {
    super.initState();
    _maybeOpen();
  }

  @override
  void didUpdateWidget(covariant EntityTab old) {
    super.didUpdateWidget(old);
    if (old.openCode != widget.openCode) {
      _opened = false;
      _maybeOpen();
    }
  }

  void _maybeOpen() {
    final code = widget.openCode;
    if (code == null || _opened) return;
    _opened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.store.find(def.id, code) != null) {
        showRecordDialog(context, widget.store, def, code);
      }
    });
  }

  List<String> _optionsFor(String key) {
    final f = def.field(key);
    if (f == null) return const [];
    if (f.options.isNotEmpty) return f.options;
    final set = <String>{};
    for (final r in widget.store.list(def.id)) {
      final v = f.valueOf(r);
      if (v != null && '$v'.isNotEmpty) set.add('$v');
    }
    return set.toList()..sort();
  }

  List<Rec> _rows() {
    var rows = widget.store.list(def.id).where((r) => widget.where?.call(r) ?? true).toList();
    for (final e in _filters.entries) {
      final f = def.field(e.key);
      if (f == null) continue;
      rows = rows.where((r) => '${f.valueOf(r)}' == e.value).toList();
    }
    final key = widget.dateKey;
    if (key != null && (_from != null || _to != null)) {
      rows = rows.where((r) {
        final day = '${r[key]}'.split(' ').first;
        return (_from == null || day.compareTo(_day(_from!)) >= 0) && (_to == null || day.compareTo(_day(_to!)) <= 0);
      }).toList();
    }
    final q = _q.trim().toLowerCase();
    if (q.isNotEmpty) {
      rows = rows.where((r) {
        for (final f in def.fields) {
          if (f.text(r).toLowerCase().contains(q)) return true;
        }
        return '${r[def.codeKey]}'.toLowerCase().contains(q);
      }).toList();
    }
    final cols = _cols;
    final keys = <int, Object? Function(Rec)>{
      for (var i = 0; i < cols.length; i++)
        i: (Rec r) {
          final v = cols[i].valueOf(r);
          if (v == null || (v is String && v.isEmpty)) return null;
          if (v is num) return v;
          if (cols[i].type == FT.date) return parseDateKey(v);
          final n = num.tryParse('$v');
          return cols[i].type == FT.text || cols[i].type == FT.select || cols[i].type == FT.badge ? '$v' : (n ?? '$v');
        },
    };
    return sortRows(rows, _sort, keys);
  }

  Object? parseDateKey(Object v) => DateTime.tryParse('$v') ?? '$v';

  Future<void> _export(List<Rec> rows) async {
    final cols = def.fields.where((f) => f.inTable || f.inDetail).toList();
    await exportCsv(
      context: context,
      suggestedFileName: def.plural.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
      headers: [for (final f in cols) f.label],
      rows: [
        for (final r in rows) [for (final f in cols) f.text(r)],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final rows = _rows();
        final cols = _cols;
        final store = widget.store;
        final mayChange = store.canEditEntity(def.id);
        final canEdit = def.canEdit && mayChange;
        final canDelete = def.canDelete && mayChange;
        final tableRows = <List<Widget>>[];
        for (final r in rows) {
          final acts = [for (final a in def.actions) if (a.visible(r) && store.canRun(def.id, a.approval)) a];
          tableRows.add([
            for (final f in cols) fieldCell(f, r),
            Row(mainAxisSize: MainAxisSize.min, children: [
              for (final a in acts)
                IconButton(
                  tooltip: a.label,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => runPlanAction(context, store, def, a, r),
                  icon: Icon(a.icon, size: 18, color: a.danger ? AppColors.red : (a.primary ? AppColors.green : AppColors.textSoft)),
                ),
              if (canEdit)
                IconButton(
                  tooltip: 'Edit',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => showEntityForm(context, store, def, existing: r),
                  icon: Icon(Icons.edit_outlined, size: 18, color: AppColors.textSoft),
                ),
              if (canDelete)
                IconButton(
                  tooltip: 'Delete',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => deletePlanRecord(context, store, def, r),
                  icon: Icon(Icons.delete_outline, size: 18, color: AppColors.red),
                ),
            ]),
          ]);
        }
        final numeric = <int>{
          for (var i = 0; i < cols.length; i++)
            if (cols[i].type == FT.number ||
                cols[i].type == FT.money ||
                cols[i].type == FT.decimal ||
                cols[i].type == FT.percent)
              i,
        };
        // No Actions column when not one row has anything to do in it.
        final hasActions = canEdit ||
            canDelete ||
            rows.any((r) => def.actions.any((a) => a.visible(r) && store.canRun(def.id, a.approval)));
        final headers = [for (final f in cols) f.label, if (hasActions) 'Actions'];
        if (!hasActions) {
          for (final row in tableRows) {
            row.removeLast();
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TabToolbar(
              actions: [
                ...widget.headerActions,
                OutlinedButton.icon(
                  onPressed: rows.isEmpty ? null : () => _export(rows),
                  icon: const Icon(Icons.download_outlined, size: 16),
                  label: const Text('Export CSV'),
                ),
                if (def.canAdd && mayChange)
                  ElevatedButton.icon(
                    onPressed: () => showEntityForm(context, store, def, preset: widget.preset),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(widget.addLabel ?? 'Add ${def.singular}'),
                  ),
              ],
              filters: TableToolbar(
                    searchHint: 'Search ${_plural(def.singular)}…',
                    onSearchChanged: (v) => setState(() => _q = v),
                    dateRange: widget.dateKey == null ? null : _range(),
                    filters: [
                      for (final k in def.filters)
                        if (def.field(k) != null)
                          TableFilter(
                            name: def.field(k)!.label,
                            value: _filters[k] ?? 'All ${def.field(k)!.label}',
                            options: ['All ${def.field(k)!.label}', ..._optionsFor(k)],
                            onChanged: (v) => setState(() {
                              if (v == 'All ${def.field(k)!.label}') {
                                _filters.remove(k);
                              } else {
                                _filters[k] = v;
                              }
                            }),
                          ),
                    ],
                  ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('${rows.length} ${rows.length == 1 ? _noun(def.singular) : _plural(def.singular)}',
                  style: TextStyle(fontSize: 13, color: AppColors.textSoft, fontWeight: FontWeight.w500)),
            ),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WmsDataTable(
                    headers: headers,
                    rows: tableRows,
                    numericCols: numeric,
                    bordered: false,
                    pageSize: def.pageSize,
                    emptyMessage: def.emptyMessage,
                    sort: _sort,
                    onSortChanged: (s) => setState(() => _sort = s),
                    sortableCols: {for (var i = 0; i < cols.length; i++) i},
                    onRowTap: (i) => showRecordDialog(context, store, def, '${rows[i][def.codeKey]}'),
                    rowDetailsTitle: (i) => def.titleOf(rows[i]),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Lower-case noun for counts ("MRP Run" -> "MRP run", "Company" -> "company").
String _noun(String singular) {
  final words = singular.split(' ');
  return [for (final w in words) (w == w.toUpperCase() && w.length > 1) ? w : w.toLowerCase()].join(' ');
}

String _plural(String singular) {
  final n = _noun(singular);
  if (RegExp(r'[^aeiou]y$').hasMatch(n)) return '${n.substring(0, n.length - 1)}ies';
  if (n.endsWith('s') || n.endsWith('x')) return '${n}es';
  return '${n}s';
}
