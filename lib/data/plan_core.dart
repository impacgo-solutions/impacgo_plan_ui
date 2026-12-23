import 'package:flutter/material.dart';

import '../core/utils/formatters.dart';

/// A record is a plain map. Every list in the Plan module (forecasts, MRP
/// shortages, work-centre loads...) is a list of these, described by an
/// [EntityDef] that drives the table columns, the add/edit form, the
/// detail dialog, filters and CSV export from one place.
typedef Rec = Map<String, dynamic>;

/// Field kinds. They decide how a value is shown in a table cell and which
/// input the add / edit form uses.
enum FT { text, longText, number, money, percent, date, select, badge, progress, decimal }

class FieldDef {
  final String key;
  final String label;
  final FT type;
  final List<String> options;

  /// Shown as a column in the table.
  final bool inTable;

  /// Editable in the add / edit form.
  final bool inForm;

  /// Shown in the detail dialog's overview.
  final bool inDetail;

  /// The form must have a value for it.
  final bool required;

  /// Form field spans the whole row.
  final bool full;

  /// A password: asked only when adding, hidden while typed, never saved.
  final bool secret;

  /// Key of the password field this one must repeat.
  final String? matches;

  /// Bold first-line text in the table (name columns).
  final bool strong;

  /// Muted second line under the value in the table: key of another field.
  final String? subKey;

  final String? hint;
  final num? min;
  final num? max;
  final String? unit;

  /// Computed value for the table / detail only (never typed).
  final Object? Function(Rec r)? compute;

  /// Display text for a select option (e.g. item code -> 'FG-4001 · Name').
  final String Function(String option)? optionLabel;

  /// Another field to default to when this select changes is handled by
  /// [EntityDef.beforeSave]; this flag just marks a free-text-or-pick field.
  final bool numericText;

  const FieldDef(
    this.key,
    this.label, {
    this.type = FT.text,
    this.options = const [],
    this.inTable = true,
    this.inForm = true,
    this.inDetail = true,
    this.required = false,
    this.full = false,
    this.strong = false,
    this.secret = false,
    this.matches,
    this.subKey,
    this.hint,
    this.min,
    this.max,
    this.unit,
    this.compute,
    this.optionLabel,
    this.numericText = false,
  });

  Object? valueOf(Rec r) => compute != null ? compute!(r) : r[key];

  /// Plain text for CSV, detail view and search.
  String text(Rec r) {
    final v = valueOf(r);
    if (v == null || (v is String && v.isEmpty)) return '—';
    switch (type) {
      case FT.money:
        return v is num ? fmtINR(v) : '$v';
      case FT.number:
        return v is num ? fmtNum(v) + (unit != null ? ' $unit' : '') : '$v';
      case FT.decimal:
        return v is num ? v.toStringAsFixed(2) : '$v';
      case FT.percent:
      case FT.progress:
        return v is num ? '${v is int ? v : v.toStringAsFixed(1)}%' : '$v';
      case FT.date:
        return fmtDate(v);
      default:
        return '$v';
    }
  }
}

String fmtNum(num n) {
  if (n is int || n == n.roundToDouble()) {
    final s = n.round().abs().toString();
    final neg = n < 0 ? '-' : '';
    if (s.length <= 3) return '$neg$s';
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '$neg${parts.join(',')},$last3';
  }
  return n.toStringAsFixed(2);
}

/// A row-level workflow action (Approve, Release to Make, Resolve...).
class ActionDef {
  final String label;
  final IconData icon;
  final bool danger;

  /// Needs Approve access; other actions need Edit.
  final bool approval;
  final bool primary;
  final bool Function(Rec r) visible;

  /// Runs the action. The UI layer wraps it with confirmation + toast.
  final Future<void> Function(ActionContext c, Rec r) run;

  /// When non-null a confirmation dialog is shown first.
  final String? confirm;
  const ActionDef({
    required this.label,
    required this.icon,
    required this.run,
    required this.visible,
    this.danger = false,
    this.approval = false,
    this.primary = false,
    this.confirm,
  });
}

/// Handed to [ActionDef.run] so actions can talk to the store and the UI.
class ActionContext {
  final BuildContext context;
  final dynamic store; // PlanStore (kept dynamic to avoid an import cycle)
  final void Function(String message) toast;
  const ActionContext(this.context, this.store, this.toast);
}

class EntityDef {
  final String id;
  final String singular;
  final String plural;
  final String module; // nav label used in audit logs / events
  final String prefix; // id prefix for generated codes
  final String codeKey; // field that identifies a record
  final List<FieldDef> fields;
  final List<String> filters; // field keys offered as dropdown filters
  final bool canAdd;
  final bool canEdit;
  final bool canDelete;
  final List<ActionDef> actions;
  final String Function(Rec r)? title;
  final String Function(Rec r)? subtitle;
  final String emptyMessage;
  final String? approvalLabel; // set when 'Pending Approval' rows belong in the Approvals inbox
  final int pageSize;

  /// Runs on the record just before it is saved from the form (derive names,
  /// default statuses...).
  final void Function(Rec r)? beforeSave;

  /// Default values for a new record.
  final Rec Function()? defaults;

  const EntityDef({
    required this.id,
    required this.singular,
    required this.plural,
    required this.module,
    required this.fields,
    this.prefix = 'REC',
    this.codeKey = 'code',
    this.filters = const [],
    this.canAdd = true,
    this.canEdit = true,
    this.canDelete = true,
    this.actions = const [],
    this.title,
    this.subtitle,
    this.emptyMessage = 'No records found.',
    this.approvalLabel,
    this.pageSize = 25,
    this.beforeSave,
    this.defaults,
  });

  /// Same entity with extra fields appended (used to extend the base
  /// definitions without editing each one).
  EntityDef withFields(List<FieldDef> extra, {List<ActionDef> moreActions = const []}) => EntityDef(
        id: id,
        singular: singular,
        plural: plural,
        module: module,
        fields: [...fields, ...extra],
        prefix: prefix,
        codeKey: codeKey,
        filters: filters,
        canAdd: canAdd,
        canEdit: canEdit,
        canDelete: canDelete,
        actions: [...actions, ...moreActions],
        title: title,
        subtitle: subtitle,
        emptyMessage: emptyMessage,
        approvalLabel: approvalLabel,
        pageSize: pageSize,
        beforeSave: beforeSave,
        defaults: defaults,
      );

  FieldDef? field(String key) {
    for (final f in fields) {
      if (f.key == key) return f;
    }
    return null;
  }

  String titleOf(Rec r) => title != null ? title!(r) : '${r[codeKey] ?? r['name'] ?? singular}';
  String subtitleOf(Rec r) => subtitle != null ? subtitle!(r) : singular;
}

/// Date helpers: every seed date is an offset from today so the demo data
/// always reads as current.
DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

String dOff(int days) => apiDate(today().add(Duration(days: days)));

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String monthLabel(int monthsAhead) {
  final t = today();
  final d = DateTime(t.year, t.month + monthsAhead, 1);
  return '${_mon[d.month - 1]} ${d.year}';
}

String monthLong(int monthsAhead) {
  const full = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'
  ];
  final t = today();
  final d = DateTime(t.year, t.month + monthsAhead, 1);
  return '${full[d.month - 1]} ${d.year}';
}

int numOf(Object? v) => v is num ? v.round() : int.tryParse('$v') ?? 0;
double dblOf(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
